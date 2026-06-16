# Skill Startup — Prerequisites Check & Action Menu

## Purpose

Verify all external systems (SAP, Jira, Confluence, VSP, VPN) are reachable and configured correctly before starting the pipeline. Block ticket processing if any check fails.

---

## Invocation

```
startup
```

When user types `startup`, Claude reads this file and runs all checks automatically.

---

## Execution Steps

### Phase 1: Local Environment Checks

```bash
# Check 1: VSP binary exists
ls -la ~/.local/bin/vsp* 2>/dev/null

# Check 2: VSP binary is executable
~/.local/bin/vsp-darwin-amd64 --version 2>&1

# Check 3: .env file exists
test -f .env && echo "✅ .env found" || echo "❌ .env not found"

# Check 4: SAP credentials are non-empty
grep -E "^SAP_(USER|PASSWORD|URL|CLIENT)" .env | wc -l
```

**Success criteria:**
- ✅ VSP binary found and executable (any version)
- ✅ `.env` file exists in project root
- ✅ All 4 SAP_* variables are set (non-empty)

---

### Phase 2: Network & VPN Checks

```bash
# Check 1: SAP host is reachable
curl -sk -o /dev/null -w "%{http_code}" https://10.150.128.36:44300 2>&1

# Check 2: SAP auth is valid (VSP search test)
source .env
SAP_URL="$SAP_URL" SAP_USER="$SAP_USER" SAP_PASSWORD="$SAP_PASSWORD" \
  ~/.local/bin/vsp-darwin-amd64 search "ZTEST_" 2>&1 | head -5
```

**Success criteria:**
- ✅ curl returns any HTTP code (200/401/500 = reachable; "No route"/"timeout" = fail)
- ✅ VSP search returns results or empty list (no 401 error)

---

### Phase 3: Jira MCP Checks

```
# Check 1: Atlassian MCP is connected
Call mcp__atlassian__atlassianUserInfo
```

**Success criteria:**
- ✅ Returns user info object (email, account ID, display name)
- ❌ Returns error or timeout → Re-authenticate

```
# Check 2: Target project KAN is accessible
Call mcp__atlassian__getVisibleJiraProjects
  Filter: find project key = "KAN"
```

**Success criteria:**
- ✅ KAN project found with name "SAP AI Core"
- ❌ Project not found → Create project or check access

```
# Check 3: Target ticket KAN-2 exists
Call mcp__atlassian__getJiraIssue
  issueIdOrKey: "KAN-2"
```

**Success criteria:**
- ✅ Ticket fetched, summary shown
- ❌ 404 → Create ticket KAN-2

---

### Phase 4: Confluence MCP Checks

```
# Check 1: Confluence MCP is connected
Call mcp__atlassian__getConfluenceSpaces
```

**Success criteria:**
- ✅ Returns list of spaces
- ❌ Returns error → Re-authenticate

```
# Check 2: Target space KAN-FS exists
From space list, find: spaceKey = "KAN-FS"
```

**Success criteria:**
- ✅ Space found
- ❌ Space not found → Create space or check config

---

### Phase 5: Workspace & Skills Checks

```bash
# Check 1: Workspace directory exists
test -d workspace && echo "✅ workspace/ exists" || echo "❌ workspace/ missing"

# Check 2: All 5 skill files present
for i in 1 2 3 4 5; do
  test -f skills/skill-$i-*/SKILL.md && echo "✅ Skill $i found" || echo "❌ Skill $i missing"
done

# Check 3: STATUS.md writeable
test -w workspace/ && echo "✅ Can write to workspace/" || echo "❌ workspace/ not writeable"
```

**Success criteria:**
- ✅ workspace/ directory exists
- ✅ All 5 skills found (skill-1-get-jira-data, ..., skill-5-documentation)
- ✅ workspace/ is writable

---

## Status Log (`workspace/STATUS.md`)

After all checks complete, write a status log in markdown format:

```markdown
# IntelligentABAP — System Status
**Last checked**: 2026-06-14 12:35:00
**Overall**: ✅ ALL SYSTEMS GO — Ready to process tickets

## Checks

| System | Check | Status | Detail |
|--------|-------|--------|--------|
| Local | VSP binary | ✅ PASS | v1.4.2 at ~/.local/bin/vsp-darwin-amd64 |
| Local | .env file | ✅ PASS | SAP + Atlassian credentials present |
| VPN/SAP | SAP reachable | ✅ PASS | https://10.150.128.36:44300 → HTTP 401 |
| VPN/SAP | SAP auth | ✅ PASS | VINVANKAPH authenticated |
| Jira | MCP connected | ✅ PASS | aifactory-vincit.atlassian.net |
| Jira | Project KAN | ✅ PASS | SAP AI Core — found |
| Jira | Ticket KAN-2 | ✅ PASS | "Create Material stock report" |
| Confluence | MCP connected | ✅ PASS | aifactory-vincit.atlassian.net |
| Confluence | Space KAN-FS | ✅ PASS | Ready |
| Workspace | Directories | ✅ PASS | workspace/ + skills/ complete |

## Ready to Process Tickets
- KAN-1: Create Material Stock report in ABAP - ALV grid
- KAN-2: Create Material stock report
```

**If any check fails, set Overall = ❌ BLOCKED and show fix instructions.**

---

## Action Menu

**If Overall = ✅ ALL SYSTEMS GO:**

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  ✅ All systems ready!
  Status saved to: workspace/STATUS.md
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Ready to process Jira tickets:
  KAN-1 — Create Material Stock report in ABAP - ALV grid
  KAN-2 — Create Material stock report

What would you like to do?

[1] Start full pipeline for KAN-2 (Skills 1 → 5)
[2] Start full pipeline for KAN-1 (Skills 1 → 5)
[3] Run a specific skill only
[4] Browse SAP Z* packages
[5] Create a new Jira ticket
[6] Re-run startup checks
```

**If Overall = ❌ BLOCKED:**

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  ❌ System not ready — fix issues first
  Status saved to: workspace/STATUS.md
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Failing checks:
  ❌ SAP reachable — HTTP error: No route to 10.150.128.36
     FIX: Check VPN is active, then type 'startup' again

  ❌ Jira Project KAN — Not found in your projects
     FIX: Create Jira project with key 'KAN', then type 'startup' again

Pipeline is BLOCKED until all checks pass.

[1] Retry checks (type 'startup' again)
[2] Get help
```

---

## Notes

- Each check is independent — failure in one doesn't stop others from running
- SAP check uses VSP binary directly (not MCP) to test credentials and connectivity
- Status log is persisted to disk — useful for CI/CD and audit trails
- The action menu gates pipeline execution — users cannot start Skill 1 unless Overall = ✅

---

## How to Invoke

```
startup
```

That's it! Claude reads this file automatically and runs all checks.
