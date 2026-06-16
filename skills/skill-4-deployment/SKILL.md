# Skill 4 — Deployment

## Purpose
Orchestrate deployment of generated ABAP code to SAP S/4H. Show deployment plan, wait for explicit approval, deploy, run post-deployment verification, and write summary.

---

## Input
- **`workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>_meta.json`** — metadata from Skill 3

## Output
- **`workspace/ticket<TICKET_ID>/outputs/deployment_summary.md`** — deployment record with object, system, transport, timestamp, and verification results

---

## Deployment Process

### Step 1: Pre-Flight Validation (NEW — CRITICAL GUARDRAILS)

#### 1.1 Meta.json Schema Validation

Load `workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>_meta.json` and validate:

**Required checks:**
- `objectType` is one of: `PROG`, `FUNC`, `CLAS`, `INTF`, `DDLS` — STOP if not
- `package` matches pattern `Z*` or is `$TMP` — STOP if not (rejects SAP basis packages)
- `source_file` path exists locally on disk — STOP if file missing
- `transport_request` field exists (can be empty for local `$TMP` objects, but field must be present)

**If any check fails:**
- Output: `"❌ Metadata validation failed: [specific error]. Update meta.json and re-run Skill 4."`
- Do NOT proceed to Step 1.2 or beyond

#### 1.2 Transport Request Verification

**If `transport_request` is NOT empty:**
- Call MCP tool `GetTransport` with the TR name
- Verify the TR exists and status is "modifiable" (not released/locked)
- If TR is invalid/released → STOP with: `"❌ Transport request [TR] is not open or does not exist. Update meta.json with valid TR or use $TMP for local objects."`

**If `transport_request` is blank or "none":**
- Confirm that `package` is exactly `$TMP` (local development)
- If package is NOT `$TMP` → STOP with: `"❌ Local objects require package $TMP. Cannot use [package] without a transport request."`

#### 1.3 Live Re-Run of Quality Gates (CRITICAL)

**Do NOT trust Skill 3's cached gate results.** Re-run both gates against the current source files:

1. Call `SyntaxCheck` MCP tool on each source file in `deployment_order` sequence
   - If syntax check FAILS → STOP immediately
   - Output: `"❌ Syntax error detected during pre-deployment check. Fix errors in Skill 3 and re-run."`
   - Show the exact error

2. Call `RunATCCheck` MCP tool on each object
   - If ATC returns Priority-1 findings → STOP immediately
   - Output: `"❌ ATC Priority-1 findings detected during pre-deployment check. Fix issues in Skill 3 and re-run."`
   - Show the exact findings (verbatim tool output, not interpreted summary)

3. If both gates pass → Continue to Step 1.4 to show deployment plan (with the NEW re-run results, not Skill 3's cached results)

#### 1.4 Extract Metadata

Extract and display:
- Object name, type, package
- Source file path
- Description
- Transport requirements (verified)
- Pre-flight gate results (LIVE, not cached from Skill 3)

### Step 2: Show Deployment Plan & Wait for Explicit Confirmation

Display the plan with results from the LIVE re-run in Step 1.3 (NOT Skill 3's cached results):

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  DEPLOYMENT PLAN — Explicit Confirmation Required
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Object        : ZMAT_STOCK_REPORT
  Type          : PROG
  Package       : $TMP
  Target        : newserver_s4h (https://10.150.128.36:44300)
  Transport     : none (local development)
  
  Pre-flight Checks (LIVE re-run from Step 1.3):
    ✅ Syntax check: PASS
    ✅ ATC check: PASS (0 Priority-1 findings)
    ✅ Unit tests: N/A (PROG type)
  
  Action: Deploy ZMAT_STOCK_REPORT to SAP S/4H
  
  ⚠️  To proceed, type the full confirmation:
      DEPLOY KAN-1 ZMAT_STOCK_REPORT
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

**Confirmation Requirements:**
- User must type the EXACT phrase: `DEPLOY [TICKET_ID] [OBJECT_NAME]`
- Example: `DEPLOY KAN-1 ZMAT_STOCK_REPORT`
- Single word "deploy" is NOT accepted — this prevents accidental deployment from context window contamination
- Do NOT proceed without the complete multi-part phrase

### Step 3: Deploy Using SAP MCP (with Partial Deploy Tracking)

Once user confirms with full phrase, call SAP MCP tool: `DeployFromFile`

**For each object in `deployment_order` sequence:**

1. Call `DeployFromFile` with:
   - **sourceFile**: `workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>.abap`
   - **objectName**: `<OBJECT_NAME>` (from metadata)
   - **objectType**: `PROG|FUNC|CLAS|REPT|DDLS` (from metadata)
   - **package**: `$TMP` or custom (from metadata)
   - **activate**: `true` (automatically activate after deploy)

2. **Immediately after each deploy** (success or failure):
   - Write the result to `outputs/deployment_summary.md`:
     - Timestamp, object name, status (✅ SUCCESS or ❌ FAILED)
     - For success: SAP object URL (e.g., `/sap/bc/adt/programs/programs/ZMAT_STOCK_REPORT`)
     - For failure: exact error message from MCP tool
   
3. **If deploy succeeds:** Continue to next object in sequence (if multi-object)

4. **If deploy fails:** 
   - STOP the deployment sequence (do NOT continue to next object)
   - Write to `outputs/deployment_summary.md`:
     - Which objects succeeded (with URLs)
     - Which object failed and why
     - **Manual cleanup steps** for each successful object, e.g.:
       ```
       Rollback Instructions:
       - Object ZI_MAT_STOCK deployed successfully to URL /sap/bc/adt/...
         Rollback: SE11 → ZMAT_STOCK → Delete
       - Object ZCL_MAT_STOCK deployed successfully to URL /sap/bc/adt/...
         Rollback: SE24 → ZCL_MAT_STOCK → Delete
       - Object ZMAT_STOCK_REPORT FAILED: [error message]
         No rollback needed (not deployed)
       ```
   - Output to user: `"❌ Deployment stopped at [OBJECT_NAME]. Fix error in Skill 3 and re-run Skill 4. See deployment_summary.md for rollback instructions."`
   - Do NOT continue to Step 4

### Step 4: Post-Deployment Verification
Call SAP MCP tool: `Activate`

**Parameters:**
- **objectName**: `<OBJECT_NAME>`
- **objectType**: `PROG|FUNC|CLAS|REPT`

**Expected result**: Object is active and ready for use.

If object is already active (from Step 3), `Activate` confirms status. If activation fails, report error.

---

## Deployment Summary File

Write `workspace/ticket<TICKET_ID>/outputs/deployment_summary.md`:

```markdown
# Deployment Summary

## Deployment Details
- **Timestamp**: 2026-05-27 14:45:00 UTC
- **Object**: ZMAT_STOCK_REPORT
- **Type**: PROG
- **Package**: $TMP
- **System**: newserver_s4h (https://10.150.128.36:44300)
- **Status**: ✅ DEPLOYED & ACTIVATED

## Pre-Deployment Checks
- Syntax check: ✅ Pass
- ATC check: ✅ 0 Priority-1 findings
- Unit tests: ✅ N/A (PROG type)

## Deployment Steps
1. ✅ Source uploaded: inputs/ZMAT_STOCK_REPORT.abap
2. ✅ Object created: ZMAT_STOCK_REPORT
3. ✅ Object activated: Ready for use
4. ✅ Post-deployment verification: PASSED

## Next Steps
- Object is now available in SAP S/4H system
- Can be tested immediately by end users
- For Task 2, use Skill 2–4 again with the second Jira ticket

---

Generated by IntelligentABAP Skill 4 on 2026-05-27
Deployed to: newserver_s4h
```

---

## Task 2 (Update Existing Object) Support

When re-running Skill 4 for Task 2:

1. Skill 3 will have updated the same `<OBJECT_NAME>_meta.json` in the NEW ticket workspace
2. Source file `workspace/ticketKAN-2/inputs/<OBJECT_NAME>.abap` will be updated
3. Skill 4 reads the updated metadata
4. Show deployment plan again (same format, but notes "UPDATE" instead of "CREATE")
5. Wait for "deploy" approval again
6. Call `DeployFromFile` (SAP recognizes object exists and updates it)
7. Activate and verify
8. Write deployment summary to `workspace/ticketKAN-2/outputs/deployment_summary.md`

---

## How to Invoke This Skill

```
Read skills/skill-4-deployment/SKILL.md and deploy workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>_meta.json to SAP
```

Replace `<TICKET_ID>` and `<OBJECT_NAME>` with values from Skill 3.

**Example:**
```
Read skills/skill-4-deployment/SKILL.md and deploy workspace/ticketKAN-1/inputs/ZMAT_STOCK_REPORT_meta.json to SAP
```

---

## Critical Notes

- **Explicit approval required**: User must type "deploy" — no auto-deploy.
- **All pre-flight checks must pass**: Syntax, ATC, unit tests (if applicable).
- **No rollback**: Once deployed, the object is live. Plan accordingly.
- **Activation**: Always activate the object after deployment (included in `DeployFromFile` call).
- **Post-deployment**: Verify in SAP that object is active and accessible.

---

## SAP MCP Tools Used
- `DeployFromFile` — deploy source to SAP
- `Activate` — activate object (verify post-deploy)
