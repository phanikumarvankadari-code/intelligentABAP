# Deployment Guidelines — Skill 4

These guidelines enforce safety and auditability for all deployments through the IntelligentABAP pipeline.

---

## Pre-Flight Validation (Step 1)

### 1.1 Meta.json Schema Validation

Every deployment starts with schema validation of the metadata file:

| Field | Required | Valid Values | Check |
|-------|----------|--------------|-------|
| `objectType` | ✅ Yes | PROG, FUNC, CLAS, INTF, DDLS | Must be exact match |
| `package` | ✅ Yes | Z*, $TMP | Must match pattern (rejects SAP basis packages) |
| `source_file` | ✅ Yes | Local path | Must exist on disk |
| `transport_request` | ✅ Yes | TR name or empty string | Must be verifiable (see 1.2) |

**If validation fails:** STOP immediately. Output error with specific field that failed and required format.

### 1.2 Transport Request Verification

**If `transport_request` is NOT empty:**
- Call MCP tool `GetTransport` to verify TR exists on SAP system
- Confirm TR status is "modifiable" (not released/locked)
- If TR is invalid or released → STOP with clear error message

**If `transport_request` is blank or "none":**
- Confirm that `package` is exactly `$TMP` (local development)
- Local objects in non-$TMP packages cannot deploy without a TR

**Reference:** CLAUDE.md Rule 1 (Never Deploy to Released Transport Request)

### 1.3 Live Quality Gate Re-Run

**Critical:** Quality gates are RE-RUN against the actual source files, not Skill 3's cached results.

**For each object in deployment_order:**

1. **SyntaxCheck**
   - Call `SyntaxCheck` MCP tool on the source file
   - If syntax errors found → STOP
   - Output: exact error location and message

2. **RunATCCheck**
   - Call `RunATCCheck` MCP tool
   - If Priority-1 findings exist → STOP
   - Output: verbatim ATC findings (not reinterpreted)

**Why this matters:** The KAN-1 deployment revealed that Skill 3 gates can pass with errors that only SAP activation detects. Re-running catches modifications made after Skill 3, prevents stale cached results, and ensures deployment safety.

**Reference:** CLAUDE.md Rule 2 (Never Skip Quality Gates)

---

## Deployment Confirmation (Step 2)

### Multi-Word Confirmation Phrase

Single-word "deploy" is NOT accepted. User must type:

```
DEPLOY [TICKET_ID] [OBJECT_NAME]
```

**Example:** `DEPLOY KAN-1 ZMAT_STOCK_REPORT`

**Why:** Prevents accidental deployment from context window contamination (the word "deploy" appearing in error messages, requirements, etc.).

**Implementation:** After showing the deployment plan, wait for this exact phrase. Reject any variation:
- ✅ `DEPLOY KAN-1 ZMAT_STOCK_REPORT` — ACCEPT
- ❌ `deploy` — REJECT ("requires full phrase")
- ❌ `yes deploy` — REJECT ("requires exact phrase")
- ❌ `DEPLOY KAN-1` — REJECT ("missing object name")

**Reference:** CLAUDE.md Rule 5 (Confirm Deployment with Multi-Word Phrase)

---

## Deployment Execution (Step 3)

### Deployment Sequence & Partial Deploy Tracking

For **multi-object deployments** (e.g., CDS view → Class → Program):

**For each object:**
1. Call `DeployFromFile` MCP tool
2. Immediately record result (success/failure + timestamp + URL or error) to `outputs/deployment_summary.md`
3. If successful → continue to next object
4. If failed → STOP sequence (do NOT continue to next object)

### Partial Deploy Failure Recovery

If any object fails mid-sequence:

1. **List successful deployments** with SAP object URLs:
   - ZI_MAT_STOCK: ✅ `/sap/bc/adt/ddl/sources/zi_mat_stock`
   - ZCL_MAT_STOCK: ✅ `/sap/bc/adt/oo/classes/zcl_mat_stock`

2. **List failed deployment** with exact error:
   - ZMAT_STOCK_REPORT: ❌ "Syntax error at line 42: 'unknown statement SELEC'"

3. **Provide manual rollback steps** for each successful object:
   ```
   Rollback Instructions:
   - ZI_MAT_STOCK: SE11 → Find object → Delete
   - ZCL_MAT_STOCK: SE24 → Find class → Delete
   - ZMAT_STOCK_REPORT: Not deployed (no rollback needed)
   ```

4. **Output:** "Deployment stopped. [N] objects deployed, 1 failed. See deployment_summary.md for rollback instructions."

**Reference:** CLAUDE.md Rule 8 (Track Partial Deployments)

---

## Authorization & Security

### Authorization Checks in Generated Code

Any generated PROG or CLAS reading MM/inventory tables must include:

```abap
AUTHORITY-CHECK OBJECT S_TABU_DIS
  ID ACTVT VALUE '03'.  " Read
IF sy-subrc <> 0.
  MESSAGE 'Insufficient authorization.' TYPE 'E'.
  RETURN.
ENDIF.
```

**Expected auth objects (from requirements):**
- MM: `M_MATE_WRK`, `M_MSEG_BWA`, `M_MARC_CHG`
- Finance: `F_BKPF_*, F_BSEG_*`
- Fallback: `S_TABU_DIS`

**Status in deployment_summary.md:**
- ✅ if auth check present
- ⚠️ if not present (flag in deployment plan; recommend adding in next iteration)

**Reference:** CLAUDE.md Rule 6 (Authorization Checks Are Mandatory)

---

## Deployment Summary

After deployment (success or failure), write `outputs/deployment_summary.md` containing:

| Section | Content |
|---------|---------|
| Deployment Details | Date, ticket ID, object name, type, package, target system, transport request |
| Pre-Flight Checks | Live re-run results (not cached) — Syntax, ATC, tests |
| Deployment Steps | Each object: deployed ✅ or failed ❌, timestamp, URL or error |
| Post-Deploy Verification | Activation status, object accessibility |
| Rollback Instructions | If partial failure, exact steps to clean up successful objects |
| Next Steps | For Task 2, skill recommendations, etc. |

---

## Related Documents

- **CLAUDE.md** — Global Safety Rules (apply to all skills)
- **Guardrails.md** — Skill 3 generation guardrails (Hard Locks 1-7)
- **SKILL.md** — Skill 4 detailed execution steps
### �� Release Management & Transport Guidelines

You have access to SAP CTS tools (`CreateTransport`, `ListTransports`, etc.). You must handle transports defensively using these parameters:

1. **Transport Naming Convention:** All Transport Requests you create must strictly use the following pattern (Max 60 characters):
   `[AI-VSP] <MODULE> | <TICKET_ID> | <Short Description>`
   *Example:* `[AI-VSP] FI | TICKET-1204 | Add customer name to layout`

2. **Check Before Creating:** Before invoking `CreateTransport`, you must call `ListTransports` to verify if an open, eligible transport matching your `[AI-VSP]` signature already exists for this task. If it does, reuse it.

3. **Stage Locally First:** Develop new logic inside local objects (`$TMP`) using local scratchpads first. Only transfer the code to a transportable package after verifying it compiles cleanly and passes syntax checks.

4. **Release Block:** You are authorized to save, lock, and activate objects into a Transport Request. You are **forbidden** from running `ReleaseTransport` unless the user explicitly typing a confirmation bypass in the active chat prompt.

5. **Transport scope per package:** One transport touches one
   application's layers (the leaves under a single `ZMASTER_<AREA>_<APP>`
   namespace — see [GUIDELINES_ABAP.md](GUIDELINES_ABAP.md) §��).
   Cross-application transports require the user's explicit approval
   and must be named per §1 with `<MODULE>` set to `<AREA>-<APP>`,
   e.g. `[AI-VSP] SLS-OSOSTK | TICKET-… | …`.