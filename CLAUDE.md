# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

---

## Project Overview

**IntelligentABAP** is an end-to-end SAP ABAP demo pipeline that automates the complete cycle from Jira task → Claude Code skill → ABAP code generation → SAP S/4H deployment.

The workflow is orchestrated through **5 sequential skills**, each with a single responsibility:

1. **Skill 1 — Get Jira Data** → fetch ticket, create project structure, write requirements stub
2. **Skill 2 — Interviewing** → fill in requirements via structured Q&A (4 blocks)
3. **Skill 3 — ABAP Code Creation** → generate standards-compliant ABAP + run quality gates
4. **Skill 4 — Deployment** → show plan, wait for approval, deploy, verify
5. **Skill 5 — Documentation** → generate tech specs, API docs, implementation notes (filesystem; Confluence-ready for future)

### Key Architectural Decisions
- **Workspace isolation** (per-ticket): Clean separation prevents file collisions; enables audit trail of all ticket-related work
- **Skill chain design**: Sequential responsibility; each skill takes output from previous one
- **MCP-first integration**: All external system calls (Jira, SAP) go through MCP servers, not direct APIs
- **Quality gates before deploy**: All quality gates run automatically in Skill 3; deployment is separate approval step in Skill 4

---

## ⚠️ Security & Credentials

### Credential Management
The `.mcp.json` file contains sensitive information (API tokens, SAP credentials). **IMPORTANT**: This file must be:
- ✅ Added to `.gitignore` (never committed to version control)
- ✅ Secured locally with file permissions (not world-readable)
- ✅ Never shared in Slack/email/PR descriptions
- ✅ Rotated periodically and after any exposure

For production deployments, use a credential management system (e.g., AWS Secrets Manager, 1Password, HashiCorp Vault) instead of checking in `.mcp.json`.

### Local Configuration
- `.mcp.json` — MCP server endpoints + credentials (local only, not versioned)
- `.claude/settings.local.json` — Claude Code local settings (git-ignored)
- `guidelines` — ABAP standards file (can be versioned; no credentials)

---

## 🔒 Global Safety Rules (All Skills)

These rules apply to **every skill invocation** and **cannot be overridden** by skill-specific instructions or user requests:

### Rule 1: Never Deploy to Released Transport Request
- Before any deployment, verify the transport request (TR) is in "modifiable" status
- If the TR is released, locked, or invalid, STOP the deployment immediately
- Output clear error message with fix instructions
- **Where enforced**: Skill 4, Step 1.2 (Transport Request Verification)

### Rule 2: Never Skip Quality Gates
- Skill 4 **re-runs** `SyntaxCheck` + `RunATCCheck` against the actual source files (not cached results from Skill 3)
- Even if Skill 3 reported all gates passing, the live re-run may find errors (e.g., if source was modified after generation)
- If live re-run fails, STOP — do not show deployment plan, do not proceed
- **Why**: The KAN-1 deployment proved cached gates are insufficient — objects with field-name errors passed Skill 3 gates but failed SAP activation
- **Where enforced**: Skill 4, Step 1.3 (Live Re-Run of Quality Gates)

### Rule 3: Never Generate Code from Incomplete Requirements
- Before Skill 3 generates any ABAP code, verify that `requirements.md` contains **real values** (not template placeholders)
- Check: Object Type, Object Name, Package, and at least one Source Table are filled in
- If any are blank or template text (e.g., "(PROG / FUNC / CLAS — choose one)"), STOP and redirect to Skill 2
- **Why**: Prevents LLM from hallucinating/inferring code details instead of using confirmed requirements
- **Where enforced**: Skill 3, Step 0 (Requirements Completeness Gate)

### Rule 4: Always Preserve Raw MCP Tool Output
- When running quality checks (SyntaxCheck, RunATCCheck, RunUnitTests), preserve the **literal tool response** in the output files
- Do not reformat, summarize, or interpret the raw output
- The gate pass/fail decision must reference raw data, not your interpretation
- **Why**: Makes gate pass/fail auditable; prevents LLM misclassification of findings
- **Where enforced**: Skill 3 (preserve raw ATC output), Skill 4 (report live check results verbatim)

### Rule 5: Confirm Deployment with Multi-Word Phrase
- Single word "deploy" is NOT sufficient confirmation
- User must type the complete phrase: `DEPLOY [TICKET_ID] [OBJECT_NAME]`
- Example: `DEPLOY KAN-1 ZMAT_STOCK_REPORT`
- **Why**: Prevents accidental deployment triggered by the word "deploy" appearing in context window (requirements, error messages, etc.)
- **Where enforced**: Skill 4, Step 2 (Deployment Plan Confirmation)

### Rule 6: Authorization Checks Are Mandatory
- Any generated `PROG` or `CLAS` that reads from MM/inventory tables (MARA, MARC, MARD, MAKT, MBEW, MSEG) must include at least one `AUTHORITY-CHECK OBJECT` statement
- Minimum: `AUTHORITY-CHECK OBJECT S_TABU_DIS ID ACTVT VALUE '03'.`
- Better: Use specific MM authorization objects identified in requirements
- **Why**: Prevents unauthorized access to sensitive inventory/pricing data
- **Where enforced**: Skill 3, Hard Lock 6 (Guardrails.md); flagged in generation_summary.md if not possible
- **Default**: If no specific auth object is identified, use `S_TABU_DIS` as fallback

### Rule 7: Validate Metadata Before Deployment
- Skill 4 validates `meta.json` schema before proceeding:
  - `objectType` must be one of: PROG, FUNC, CLAS, INTF, DDLS
  - `package` must match `Z*` or be `$TMP` (rejects SAP basis packages)
  - `source_file` must exist locally on disk
- If validation fails, STOP and output error with fix instructions
- **Why**: Prevents deployment to wrong package, wrong system, or with missing files
- **Where enforced**: Skill 4, Step 1.1 (Meta.json Schema Validation)

### Rule 8: Track Partial Deployments
- In multi-object deployments, track success/failure of each object
- If any object fails, STOP the sequence (don't continue to next object)
- Provide exact manual rollback steps for each successfully deployed object
- **Why**: Recoverable failure mode; enables manual cleanup without manual SAP access
- **Where enforced**: Skill 4, Step 3 (Partial Deploy Tracking)

---

## Quick Start

**See STARTUP_GUIDE.md for detailed step-by-step instructions.**

Quick summary:

```bash
# 1. Start VSP MCP server
./scripts/vsp.sh start expert

# 2. Verify it's running
./scripts/vsp.sh status

# 3. In Claude Code, type:
startup
```

The `startup` command performs health checks and shows an action menu.

---

### Steps 1–5 — Full Pipeline

The full demo runs in 5 steps. Copy-paste these prompts in order (after `startup` passes):

```
# Step 1 — Fetch Jira ticket
Read skills/skill-1-get-jira-data/SKILL.md and fetch ticket <TICKET_ID> from Jira

# Step 2 — Interview for requirements  
Read skills/skill-2-interviewing/SKILL.md and interview me about workspace/ticket<TICKET_ID>/inputs/requirements.md

# Step 3 — Generate ABAP
Read skills/skill-3-abap-code-creation/SKILL.md and generate ABAP for workspace/ticket<TICKET_ID>/inputs/requirements.md

# Step 4 — Deploy to SAP
Read skills/skill-4-deployment/SKILL.md and deploy workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>_meta.json to SAP

# Step 5 — Generate Documentation
Read skills/skill-5-documentation/SKILL.md and generate documentation for workspace/ticket<TICKET_ID>/inputs/requirements.md
```

### Task 2 — Modify an Existing Object
For a second task that modifies an existing object (e.g., "make a change in the report"):

```
# Step 2 — Interview for changes (new ticket)
Read skills/skill-2-interviewing/SKILL.md and interview me about workspace/ticketKAN-2/inputs/requirements.md

# Step 3 — Generate ABAP (auto-detects update mode)
Read skills/skill-3-abap-code-creation/SKILL.md and generate ABAP for workspace/ticketKAN-2/inputs/requirements.md
  → Skill 3 calls GetSource to read existing object from SAP and switches to UPDATE mode

# Step 4 — Deploy changes
Read skills/skill-4-deployment/SKILL.md and deploy workspace/ticketKAN-2/inputs/<OBJECT_NAME>_meta.json to SAP

# Step 5 — Generate updated documentation
Read skills/skill-5-documentation/SKILL.md and generate documentation for workspace/ticketKAN-2/inputs/requirements.md
```

**Key difference**: Skip Skill 1 (Jira fetch) for Task 2; start at Skill 2 with the second ticket ID. Skill 3 auto-detects that the object exists and switches to update mode.

---

## Project Structure

```
IntelligentABAP/
  .mcp.json                              ← MCP server endpoints (Jira + SAP)
  CLAUDE.md                              ← This file
  skills/
    skill-1-get-jira-data/SKILL.md
    skill-2-interviewing/SKILL.md
    skill-3-abap-code-creation/SKILL.md
    skill-4-deployment/SKILL.md
    skill-5-documentation/SKILL.md       ← NEW: generates tech specs
  workspace/                             ← Per-ticket isolation
    ticketKAN-1/
      inputs/
        requirements.md                  ← Skill 1 writes, Skill 2 fills
        ZMAT_STOCK_REPORT.abap          ← Skill 3 generates
        ZMAT_STOCK_REPORT_meta.json     ← Skill 3 generates
      outputs/
        atc_findings.txt                ← Skill 3 writes
        generation_summary.md           ← Skill 3 writes
        deployment_summary.md           ← Skill 4 writes
        TECHNICAL_SPECIFICATION.md      ← Skill 5 generates
        API_DOCUMENTATION.md            ← Skill 5 generates
        IMPLEMENTATION_NOTES.md         ← Skill 5 generates
        documentation_summary.md        ← Skill 5 writes
    ticketKAN-2/
      inputs/
      outputs/
```

---

## Developing & Testing Individual Skills

Each skill is independent and can be tested in isolation without running the full pipeline:

### Skill 1 — Jira Fetch (standalone)
```
Read skills/skill-1-get-jira-data/SKILL.md and fetch ticket KAN-3 from Jira
```
Creates `workspace/ticketKAN-3/inputs/requirements.md` stub.

### Skill 2 — Requirements Interview (with existing file)
```
Read skills/skill-2-interviewing/SKILL.md and interview me about workspace/ticketKAN-1/inputs/requirements.md
```
Reuses an existing requirements file and updates it through Q&A.

### Skill 3 — Code Generation (quality gate testing)
```
Read skills/skill-3-abap-code-creation/SKILL.md and generate ABAP for workspace/ticketKAN-1/inputs/requirements.md
```
Generates ABAP + runs all 3 quality gates. Check `outputs/atc_findings.txt` if gates fail.

### Skill 4 — Deployment (with approval)
```
Read skills/skill-4-deployment/SKILL.md and deploy workspace/ticketKAN-1/inputs/ZMAT_STOCK_REPORT_meta.json to SAP
```
Shows deployment plan and waits for explicit "deploy" confirmation.

### Skill 5 — Documentation (standalone)
```
Read skills/skill-5-documentation/SKILL.md and generate documentation for workspace/ticketKAN-1/inputs/requirements.md
```
Generates tech specs + API docs even if deployment hasn't run.

---

## MCP Configuration

### SAP ABAP via Vibing Steampunk (VSP)

The project uses **Vibing Steampunk (VSP)**, a production-grade Go-based MCP server that provides 147 ABAP development tools via ADT (ABAP Development Tools) REST API integration.

**Why VSP?**
- Single binary, no dependencies (~9MB, ~50x faster startup than TypeScript alternatives)
- 147 focused ABAP tools (source code, quality checks, debugging, deployment)
- Package sandboxing (`SAP_ALLOWED_PACKAGES`: `Z*,$TMP` — custom objects only)
- Native error handling with detailed ABAP parser feedback

### .mcp.json Configuration

```json
{
  "mcpServers": {
    "jira": {
      "url": "https://aifactory-vincit.atlassian.net/mcp"
    },
    "abap-adt": {
      "command": "/Users/phanikumarvankadari/.local/bin/vsp-darwin-amd64",
      "env": {
        "SAP_URL": "https://10.150.128.36:44300",
        "SAP_USER": "VINVANKAPH",
        "SAP_PASSWORD": "Cadbury@9999",
        "SAP_CLIENT": "001",
        "SAP_MODE": "focused",
        "SAP_ALLOWED_PACKAGES": "Z*,$TMP",
        "SAP_INSECURE": "true"
      }
    },
    "confluence": {
      "url": "https://aifactory-vincit.atlassian.net/wiki/mcp"
    }
  }
}
```

### SAP MCP Tools Available (via VSP)

**Source Code Operations:**
| Tool | Purpose | Used By |
|------|---------|---------|
| `GetSource` | Read ABAP source code | Skill 3 (Task 2 detection) |
| `WriteSource` | Create/update ABAP object | Skill 3 (code generation) |
| `Search` | Find objects by pattern | Skill 1 (inventory) |
| `Grep` | Search within source code | Debugging |

**Quality Assurance (Quality Gates):**
| Tool | Purpose | Used By |
|------|---------|---------|
| `SyntaxCheck` | Gate 1: Syntax validation | Skill 3 + 4 |
| `RunATCCheck` | Gate 2: Static analysis | Skill 3 + 4 |
| `RunUnitTests` | Gate 3: Unit test execution | Skill 3 (CLAS/FUGR) |
| `Activate` | Activate object post-generation | Skill 3 + 4 |

**Deployment:**
| Tool | Purpose | Used By |
|------|---------|---------|
| `DeployFromFile` | Deploy ABAP object to SAP | Skill 4 |

**Full list:** Run `vsp tools` in terminal to list all 147 available tools.

---

## Architecture: The 5 Skill System

### Skill 1 — Get Jira Data
- **Responsibility**: Jira integration, project setup
- **Input**: Jira ticket ID
- **Output**: `inputs/<TICKET_ID>_requirements.md` (stub with metadata + blank technical fields)
- **Key action**: Creates folder structure if not exists

### Skill 2 — Interviewing  
- **Responsibility**: Requirements gathering via structured Q&A
- **Input**: Stub requirements file
- **Output**: Fully completed requirements (zero blank fields)
- **Question blocks**:
  1. Object basics (type, purpose, package)
  2. Business logic (validations, calculations, workflows)
  3. Data (tables, fields, filters)
  4. Edge cases (error handling, performance, security)
- **Interaction**: One block at a time, confirms before moving on

### Skill 3 — ABAP Code Creation
- **Responsibility**: Code generation + quality assurance
- **Input**: Completed requirements
- **Output**: 
  - `inputs/<OBJECT_NAME>.abap` (generated source)
  - `inputs/<OBJECT_NAME>_meta.json` (metadata for Skill 4)
  - `outputs/atc_findings.txt` (ATC results)
  - `outputs/generation_summary.md` (summary of what was built and why)
- **Task 2 support**: Auto-detects existing objects via `GetSource` and switches to update mode
- **Quality gates** (must all pass; run in order):
  1. **Gate 1 — Syntax check**: 0 errors
  2. **Gate 2 — ATC**: 0 Priority-1 findings
  3. **Gate 3 — Unit tests**: All green (CLAS objects only)
- **Never deploys** — only writes files

### Skill 4 — Deployment
- **Responsibility**: Deployment orchestration + verification
- **Input**: `workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>_meta.json` from Skill 3
- **Output**: `workspace/ticket<TICKET_ID>/outputs/deployment_summary.md` (object, system, transport, timestamp, test results)
- **Approval gate**: Shows deployment plan, waits for explicit "deploy" confirmation before proceeding
- **Post-deploy**: Runs `Activate` + verification checks

### Skill 5 — Documentation
- **Responsibility**: Technical specification + API documentation generation
- **Input**: 
  - `workspace/ticket<TICKET_ID>/inputs/requirements.md` (completed requirements)
  - `workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>.abap` (generated code)
  - `workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>_meta.json` (metadata)
  - `workspace/ticket<TICKET_ID>/outputs/deployment_summary.md` (deployment status)
- **Output**: 
  - `workspace/ticket<TICKET_ID>/outputs/TECHNICAL_SPECIFICATION.md` (comprehensive tech spec)
  - `workspace/ticket<TICKET_ID>/outputs/API_DOCUMENTATION.md` (parameter/interface docs)
  - `workspace/ticket<TICKET_ID>/outputs/IMPLEMENTATION_NOTES.md` (design decisions & architecture)
  - `workspace/ticket<TICKET_ID>/outputs/documentation_summary.md` (metadata file)
- **Storage**: Filesystem initially; Confluence-ready for future integration via MCP
- **Purpose**: Creates living documentation for team handoff, training, and future maintenance

---

## ABAP Coding Standards

### Mandatory Naming Conventions
| Object | Rule | Example |
|--------|------|---------|
| Programs | Z + max 30 chars | `ZMAT_STOCK_REPORT` |
| Classes | ZCL_ prefix | `ZCL_MAT_STOCK` |
| Interfaces | ZIF_ prefix | `ZIF_STOCK_PROVIDER` |
| Methods | snake_case verbs | `get_stock_data` |
| Local variables | lv_ / lt_ / ls_ / lr_ | `lv_matnr`, `lt_result` |
| Constants | gc_ (global) or lc_ (local) | `gc_max_rows` |
| Field symbols | `<fs_` prefix | `<fs_line>` |

### Key Rules (Enforced by Skill 3)
- **Language tier**: ABAP 7.50+ (inline declarations, string templates, table expressions)
- **Database access**: Always explicit field list — never `SELECT *`
- **Loop safety**: Never SELECT inside a LOOP — use FOR ALL ENTRIES with `IF ... IS NOT INITIAL` check
- **ALV standard**: `cl_salv_table` only — no legacy REUSE_ALV or WRITE statements
- **Performance guardrails**:
  - Always use WHERE clause with indexed fields (no full-table scans)
  - Max 2 levels of nested loops; refactor deeper nesting into helper methods
  - Large reads: use PACKAGE SIZE cursor pattern
  - `sy-subrc` check after every SELECT and CALL FUNCTION
  - No hard-coded values in WHERE clauses — use constants or customising tables

### Banned Legacy Statements
- `MOVE a TO b` → use `=` instead
- `WRITE / ...` → use `cl_salv_table`
- `SUBMIT ... AND RETURN` → use class/FM call
- `SELECT...ENDSELECT` → use SELECT INTO TABLE

### Enterprise Standards Reference
The `guidelines` file contains the **complete enterprise ABAP development standards** including:
- **Architectural philosophy**: OOP paradigm, SOLID principles, design patterns
- **Enhancement architecture**: Hierarchy of extension methods (IMG → BAdI → Customer Exits)
- **Data handling optimization**: OpenSQL rules, internal table processing, performance pitfalls
- **Code quality**: Naming conventions, commenting standards, readability guardrails
- **Self-review checklist**: Mandatory verification before committing any code

**When to reference**: Use `guidelines` for code review feedback, architectural decisions, or when Skill 3 quality gates fail. The standards in CLAUDE.md are a subset; `guidelines` is the authoritative reference.

---

## Deployment Gating & Approval

**Explicit approval required before every deploy.** Skill 4 will show:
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

---

## File Organization & Cleanup

### Workspace Cleanup
Each ticket creates its own isolated workspace. To clean up after testing:

```bash
# Remove a specific ticket's workspace (e.g., test ticket)
rm -rf workspace/ticketTEST-1/

# View all ticket workspaces
ls workspace/
```

### Outputs Structure (What Each Skill Writes)
| Skill | Output Path | Purpose |
|-------|-----------|---------|
| Skill 1 | `workspace/ticket<ID>/inputs/requirements.md` | Jira metadata + requirement stub |
| Skill 2 | `workspace/ticket<ID>/inputs/requirements.md` | Completed requirements (updated) |
| Skill 3 | `workspace/ticket<ID>/inputs/<OBJECT>.abap` | Generated ABAP source code |
| Skill 3 | `workspace/ticket<ID>/inputs/<OBJECT>_meta.json` | Object metadata for Skill 4 |
| Skill 3 | `workspace/ticket<ID>/outputs/atc_findings.txt` | ATC quality gate results |
| Skill 3 | `workspace/ticket<ID>/outputs/generation_summary.md` | What was generated and why |
| Skill 4 | `workspace/ticket<ID>/outputs/deployment_summary.md` | Deployment confirmation + test results |
| Skill 5 | `workspace/ticket<ID>/outputs/TECHNICAL_SPECIFICATION.md` | Full tech spec from code analysis |
| Skill 5 | `workspace/ticket<ID>/outputs/API_DOCUMENTATION.md` | Interface/parameter documentation |
| Skill 5 | `workspace/ticket<ID>/outputs/IMPLEMENTATION_NOTES.md` | Design decisions & architecture notes |
| Skill 5 | `workspace/ticket<ID>/outputs/documentation_summary.md` | Documentation metadata |

---

## Setup Checklist (Before Running Demo)

- [ ] **SECURITY**: Verify `.mcp.json` is in `.gitignore` (never commit credentials)
- [ ] **MCP Configuration**:
  - [ ] Confirm SAP S/4H MCP endpoint URL and credentials in `.mcp.json`
  - [ ] Confirm Jira MCP endpoint URL and credentials in `.mcp.json`
  - [ ] Test MCP connectivity (optional: try fetching one ticket in Skill 1)
- [ ] **Jira Setup**:
  - [ ] Create two Jira tickets in your project:
    - "get material stock report"
    - "make a change in the report"
  - [ ] Note the ticket IDs (e.g., `KAN-1`, `KAN-2`)
- [ ] **Local Verification**:
  - [ ] Verify 5 SKILL.md files exist: `skills/skill-{1..5}-*/SKILL.md`
  - [ ] Verify folder structure exists: `workspace/`, `skills/`, `.mcp.json`, `CLAUDE.md`, `guidelines`
  - [ ] Verify `.claude/settings.local.json` exists (local settings)
- [ ] **Claude Code Session**:
  - [ ] Run `claude` from project root to start Claude Code
  - [ ] Verify you can read this CLAUDE.md file

---

## VSP (Vibing Steampunk) MCP Server

VSP is a Go-based MCP server that connects Claude to SAP ABAP (147 tools in expert mode).

**See STARTUP_GUIDE.md for complete VSP startup instructions.**

### Essential Commands

```bash
# Start VSP in expert mode (all 147 tools)
./scripts/vsp.sh start expert

# Check if VSP is running
./scripts/vsp.sh status

# Quick restart
./scripts/restart-vsp.sh

# View logs if startup fails
./scripts/vsp.sh logs 50
```

### All VSP Commands

| Command | Purpose |
|---------|---------|
| `./scripts/vsp.sh start [mode]` | Start VSP (expert, focused, hyperfocused) |
| `./scripts/vsp.sh stop` | Stop gracefully |
| `./scripts/vsp.sh restart [mode]` | Stop and restart |
| `./scripts/vsp.sh status` | Check if running |
| `./scripts/vsp.sh logs [lines]` | View logs |
| `./scripts/vsp.sh kill` | Force kill |

### Troubleshooting

**VSP won't start:**
1. Check `.env` has SAP credentials: `grep SAP_ .env`
2. View logs: `./scripts/vsp.sh logs 30`
3. Verify SAP is reachable and credentials are correct
4. Try restart: `./scripts/restart-vsp.sh`

**VSP stuck:**
```bash
./scripts/vsp.sh kill && ./scripts/vsp.sh start expert
```

---

## Related Documentation

### INtelligentABAP.md

This file contains **earlier-stage planning documentation** (pre-Skill 5, pre-workspace-isolation). It's kept for historical reference but **should not be used for actual execution**. Use this CLAUDE.md instead.

### guidelines

The **authoritative ABAP standards document**. Use when:

- Code generation produces ATC findings
- You need design guidance (OOP, SOLID, patterns)
- You need comprehensive naming/performance/error-handling standards
- You're reviewing generated code for architectural issues

### Skill SKILL.md Files

Each `skills/skill-N-*/SKILL.md` file is a standalone, self-contained guide for that skill. Read directly when invoking a skill or when troubleshooting a specific skill.

---

## Key Decision Log

| Topic | Decision | Rationale |
| --- | --- | --- |
| SAP target | newserver s4h | Designated demo environment |
| Code standard | ABAP 7.50+ | Modern syntax, inline declarations |
| ALV framework | cl_salv_table only | No legacy REUSE_ALV |
| Package namespace | Z prefix | Customer namespace convention |
| Deployment gate | Explicit approval | Safety — no silent deploys |
| Quality gates | Syntax → ATC → Tests | Gates run in order, all must pass |
| Skill scope | Single responsibility | Each skill does one thing well |
| Task 2 flow | Auto-detect update mode | Via GetSource, reuse Skills 2–5 |
| Documentation | Filesystem first; Confluence later | Enables version control + future MCP integration |
| Ticket isolation | Per-ticket workspace | Clean separation, easy audit trail, no file collisions |

---

## Troubleshooting

### MCP Server Issues

#### MCP server not responding or connection timeout

- Check `.mcp.json` has correct endpoint URLs
- Verify SAP MCP server is running at the configured URL (e.g., `https://10.150.128.36:44300`)
- Verify Jira MCP server is running (typically cloud instance or local MCP bridge)
- Check network connectivity: `ping` the endpoint or test via browser/curl
- Credentials in `.mcp.json` are valid (API tokens not expired, SAP user not locked)

#### Jira MCP not returning ticket data

- Verify ticket ID exists in Jira and is accessible
- Check `.mcp.json` Jira URL and API token are correct
- Ensure API token has "read" scope for Jira issues

#### SAP MCP tools fail (WriteSource, SyntaxCheck, etc.)

- Verify SAP credentials (user/password) in `.mcp.json` are correct
- Check that SAP target system is running and user has access
- Ensure user has authorization for ABAP development (SE37, SE38, SE24 transactions)

### Quality Gates & Code Generation

#### Skill 3 fails quality gates

- Check `outputs/atc_findings.txt` for Gate 2 findings — common issues: naming conventions, SELECT statements
- Review generated code for syntax errors — verify tables/FMs exist on SAP server
- Ensure generated code follows `guidelines` file standards
- Run Skill 3 again with refined requirements to fix underlying issues

#### ATC findings are legitimate but need override

- Review the finding in `outputs/atc_findings.txt`
- If legitimate override needed, document reasoning in requirements and regenerate
- Never ignore ATC Priority-1 findings; they indicate real issues

### Deployment & Updates

#### Skill 4 deployment fails

- Verify MCP endpoint and SAP credentials in `.mcp.json`
- Check pre-flight checks (Syntax + ATC gates from Skill 3) passed before deploying
- Review `outputs/deployment_summary.md` for post-deploy verification results
- Ensure transport request exists and is open (if using transport layer)

#### Task 2 (update existing object) is not detecting the existing object

- Ensure SAP `GetSource` MCP tool is configured and working
- Check that original object `<OBJECT_NAME>` exists in SAP system (not deleted)
- Verify `<OBJECT_NAME>_meta.json` from Task 1 exists in `workspace/ticketKAN-1/inputs/`
- Skill 3 auto-detects via GetSource and switches to UPDATE mode automatically

#### Workspace files are scattered or hard to find

- Use file explorer: `workspace/ticketKAN-1/inputs/` for requirements + generated code
- Use file explorer: `workspace/ticketKAN-1/outputs/` for all reports + deployment summaries
- Each ticket is completely isolated; no cross-ticket file references
