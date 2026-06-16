# Skill 1 — Get Jira Data

## Purpose
Connect to Jira, fetch a ticket by ID, create the local project structure, and write a pre-filled requirements stub to `inputs/<TICKET_ID>_requirements.md`.

---

## Input
- **Jira ticket ID** (e.g., `KAN-1`, `DEMO-1`, `AIWORK-42`)

## Output
- **`workspace/ticket<TICKET_ID>/inputs/requirements.md`** — stub with Jira metadata + blank technical fields ready for Skill 2 to fill
- Creates folder structure `workspace/ticket<TICKET_ID>/inputs/` and `workspace/ticket<TICKET_ID>/outputs/`

---

## Steps

### 1. Fetch Ticket from Jira
Use the Jira MCP server to fetch the ticket. Call the Jira tool (via MCP) with:
- Ticket ID (provided by user)
- Extract: summary, description, assignee, priority, created date

### 2. Initialize Project Structure
Create the ticket-specific workspace:
```
workspace/ticket<TICKET_ID>/
  inputs/
  outputs/
```

### 3. Create Requirements Stub
Write `workspace/ticket<TICKET_ID>/inputs/requirements.md` with this structure:

```markdown
# Requirements — <TICKET_ID>

## Jira Metadata
- **Ticket ID**: <TICKET_ID>
- **Summary**: <from Jira>
- **Description**: <from Jira>
- **Assignee**: <from Jira>
- **Priority**: <from Jira>
- **Created**: <from Jira>

---

## Object Basics
- **Object Type**: (PROG / FUNC / CLAS / REPT — choose one)
- **Object Name**: (Z-prefixed, max 30 chars)
- **Package**: (e.g., $TMP, Z_REPORTS, Z_STOCK)
- **Purpose**: (one-liner)
- **Will transport to production?**: (Yes / No)
- **Transport Request ID**: (if Yes above; e.g., PROD100, K912345, or TBD)

---

## Business Logic
- **Main function**: (what does this object do?)
- **Validations**: (any data checks? Y/N)
- **Calculations**: (any math? Y/N)
- **Workflows**: (any multi-step processes? Y/N)
- **Error handling**: (how to handle failures?)

---

## Data Access
- **Source tables**: (which tables to read?)
- **Key fields**: (which fields matter?)
- **Filter criteria**: (any WHERE conditions?)
- **Volume**: (small/medium/large dataset?)
- **Write operations**: (INSERT/UPDATE/DELETE? Y/N)

---

## Edge Cases & Performance
- **Max records**: (expected volume?)
- **Timeout risk**: (any long-running operations?)
- **Security**: (any sensitive fields?)
- **Testing**: (unit test needed? Y/N)

---

## Notes
(Any additional context from the ticket)
```

### 4. Confirm to User
Report:
- ✅ Ticket fetched from Jira
- ✅ Workspace created: `workspace/ticket<TICKET_ID>/`
- ✅ File created: `workspace/ticket<TICKET_ID>/inputs/requirements.md`
- ✅ All blank fields ready for Skill 2

---

## How to Invoke This Skill

```
Read skills/skill-1-get-jira-data/SKILL.md and fetch ticket <TICKET_ID> from Jira
```

Replace `<TICKET_ID>` with the actual ticket ID (e.g., `KAN-1`).

**Example:**
```
Read skills/skill-1-get-jira-data/SKILL.md and fetch ticket KAN-1 from Jira
```

---

## Jira MCP Tools Used
- `GetIssue` or equivalent Jira MCP tool to fetch ticket metadata
