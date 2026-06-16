# SAP ABAP Demo — Full Conversation Handoff

> Continue this in Claude Code. All context, decisions, and skill files are documented here.

---

## Project goal

Build a complete end-to-end demo pipeline:

**Jira tasks → Claude Code skills → ABAP code generation → SAP S/4H deployment**

---

## Decisions made

| Topic | Decision |
|-------|----------|
| SAP target system | newserver s4h |
| Jira status | Ready — two tasks to be created manually (or via Jira MCP once connected) |
| Skill architecture | 4 SKILL.md files, each with a single responsibility |
| Coding standard | ABAP 7.50+, Z namespace, cl_salv_table ALV, no SELECT * |
| Deployment gate | Explicit user approval required before every deploy |
| Quality gates | Syntax check → ATC (0 Priority-1) → Unit tests, in that order |

---

## Jira tasks to create

Create these two tickets in your Jira project before running the demo:

- **Task 1**: `get material stock report`
- **Task 2**: `make a change in the report`

---

## Project folder structure

Set this up locally:

```
sap-demo/
  .mcp.json                          ← MCP server config (see below)
  skills/
    skill-1-get-jira-data/SKILL.md
    skill-2-interviewing/SKILL.md
    skill-3-abap-code-creation/SKILL.md
    skill-4-deployment/SKILL.md
  inputs/                            ← Skill 1 writes here; Skill 3 reads here
  outputs/                           ← Skill 3 writes ATC findings + summary here
```

---

## .mcp.json

```json
{
  "mcpServers": {
    "jira": {
      "url": "https://your-jira-instance.atlassian.net/mcp"
    },
    "sap-s4h": {
      "url": "https://your-newserver-s4h-endpoint/mcp"
    }
  }
}
```

Replace URLs with your actual endpoints. The SAP MCP tools available are:
`WriteSource`, `DeployFromFile`, `SyntaxCheck`, `RunATCCheck`, `RunUnitTests`, `Activate`.

---

## Skill 1 — Get Jira Data

**File**: `skills/skill-1-get-jira-data/SKILL.md`

**What it does**: Connects to Jira, fetches the ticket, creates the local project
structure, and writes a pre-filled requirements stub to `inputs/<TICKET_ID>_requirements.md`.

**How to invoke in Claude Code**:
```
Read skills/skill-1-get-jira-data/SKILL.md and fetch ticket <TICKET_ID> from Jira
```

**Output**:
```
inputs/<TICKET_ID>_requirements.md   ← stub with Jira metadata + blank technical fields
```

---

## Skill 2 — Interviewing

**File**: `skills/skill-2-interviewing/SKILL.md`

**What it does**: Asks structured questions across 4 blocks (object basics → business
logic → data → edge cases) and fills in every blank field in the requirements stub.
One block at a time, confirms before moving on.

**How to invoke in Claude Code**:
```
Read skills/skill-2-interviewing/SKILL.md and interview me about inputs/<TICKET_ID>_requirements.md
```

**Output**:
```
inputs/<TICKET_ID>_requirements.md   ← fully completed, zero blank fields
```

---

## Skill 3 — ABAP Code Creation

**File**: `skills/skill-3-abap-code-creation/SKILL.md`

**What it does**: Generates standards-compliant ABAP from the completed requirements
doc. Runs 3 quality gates before handing off. Writes files only — never deploys.

**How to invoke in Claude Code**:
```
Read skills/skill-3-abap-code-creation/SKILL.md and generate ABAP for inputs/<TICKET_ID>_requirements.md
```

**Output**:
```
inputs/<OBJECT_NAME>.abap            ← generated ABAP source
inputs/<OBJECT_NAME>_meta.json       ← object metadata for Skill 4
outputs/atc_findings.txt             ← ATC results (even if clean)
outputs/generation_summary.md        ← what was built and why
```

### Coding guidelines enforced by Skill 3

**Naming conventions**

| Object | Rule | Example |
|--------|------|---------|
| Programs | Z + max 30 chars | `ZMAT_STOCK_REPORT` |
| Classes | ZCL_ prefix | `ZCL_MAT_STOCK` |
| Interfaces | ZIF_ prefix | `ZIF_STOCK_PROVIDER` |
| Methods | snake_case verbs | `get_stock_data` |
| Local variables | lv_ / lt_ / ls_ / lr_ | `lv_matnr`, `lt_result` |
| Constants | lc_ or gc_ + uppercase | `gc_max_rows` |
| Field symbols | `<fs_` prefix | `<fs_line>` |

**Language tier**: ABAP 7.50+ (inline declarations, string templates, table expressions, CONSTRUCTOR operators)

**Banned legacy statements**:
```abap
MOVE a TO b.           " use = instead
WRITE / ...            " use cl_salv_table
SELECT * INTO TABLE.   " always specify field list
SUBMIT ... AND RETURN. " use class/FM call
```

**Database access rules**:
- Always explicit field list — never `SELECT *`
- Never SELECT inside a LOOP — use FOR ALL ENTRIES
- Always add `UP TO n ROWS` for reports
- Always check `sy-subrc` after every SELECT and CALL FUNCTION
- Use `@` host variable notation (new Open SQL)

**ALV standard**: `cl_salv_table` only — no classic REUSE_ALV, no WRITE statements

**Performance guardrails**:
- Always WHERE clause — no full-table scans
- Max 2 levels of nested loops
- No hard-coded values in WHERE clauses — use constants or customising tables
- Large reads use PACKAGE SIZE cursor pattern

**Quality gates (run in order, all must pass before Skill 4)**:

```
Gate 1 — Syntax check     → 0 errors
Gate 2 — ATC              → 0 Priority-1 findings
Gate 3 — Unit tests       → all green (CLAS objects only)
```

---

## Skill 4 — Deployment

**File**: `skills/skill-4-deployment/SKILL.md`

**What it does**: Shows a deployment plan, waits for explicit approval, then calls
`DeployFromFile`. Runs post-deployment verification and writes a deployment summary.

**How to invoke in Claude Code**:
```
Read skills/skill-4-deployment/SKILL.md and deploy inputs/<OBJECT_NAME>_meta.json to SAP
```

**Approval gate** — Claude Code will show this and wait for "deploy":
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  DEPLOYMENT PLAN — please confirm
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Object   : ZMAT_STOCK_REPORT  (PROG)
  Package  : $TMP
  Transport: none (local)
  Target   : newserver_s4h
  Pre-flight: ✅ syntax OK  ✅ ATC clean

  Type "deploy" to proceed.
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

**Output**:
```
outputs/deployment_summary.md        ← object, system, transport, timestamp, test results
```

---

## Full execution flow (copy-paste these prompts in order)

```
# Step 1 — Fetch Jira ticket
Read skills/skill-1-get-jira-data/SKILL.md and fetch ticket <TICKET_ID> from Jira

# Step 2 — Interview for requirements
Read skills/skill-2-interviewing/SKILL.md and interview me about inputs/<TICKET_ID>_requirements.md

# Step 3 — Generate ABAP
Read skills/skill-3-abap-code-creation/SKILL.md and generate ABAP for inputs/<TICKET_ID>_requirements.md

# Step 4 — Deploy to SAP (will ask for approval)
Read skills/skill-4-deployment/SKILL.md and deploy inputs/<OBJECT_NAME>_meta.json to SAP
```

For Task 2 (make a change in the report), repeat Steps 2–4 with the second ticket.
Skill 3 will detect the object exists and switch to update mode automatically.

---

## MCP tools reference (SAP)

| Tool | When used | Skill |
|------|-----------|-------|
| `WriteSource` | upsert ABAP object | 3 (quality gates) |
| `DeployFromFile` | deploy from local file | 4 |
| `SyntaxCheck` | Gate 1 | 3 + 4 |
| `RunATCCheck` | Gate 2 | 3 + 4 |
| `RunUnitTests` | Gate 3 | 3 + 4 |
| `Activate` | post-deploy verification | 4 |
| `GetSource` | read existing object for changes | 3 (Task 2) |

---

## Open items before running the demo

- [ ] Confirm newserver s4h MCP endpoint URL for `.mcp.json`
- [ ] Create Jira tickets: "get material stock report" and "make a change in the report"
- [ ] Install Claude Code: `npm install -g @anthropic-ai/claude-code`
- [ ] Copy the 4 SKILL.md files into `skills/` subfolders
- [ ] Run `claude` from the `sap-demo/` project root

