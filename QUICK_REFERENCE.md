# IntelligentABAP — Quick Reference Card

## 3-Step Quick Start

```bash
# Step 1: Start VSP
./scripts/vsp.sh start expert

# Step 2: Verify it's running
./scripts/vsp.sh status

# Step 3: In Claude Code, type:
startup
```

---

## VSP Commands (Copy-Paste)

```bash
# Start VSP (expert mode = 147 tools)
./scripts/vsp.sh start expert

# Restart VSP (kills old, starts new)
./scripts/restart-vsp.sh

# Check if VSP is running
./scripts/vsp.sh status

# View logs (if startup failed)
./scripts/vsp.sh logs 50

# Stop VSP
./scripts/vsp.sh stop

# Force kill VSP (if stuck)
./scripts/vsp.sh kill
```

---

## Claude Code Skill Commands (Copy-Paste)

```
# Run health check + see action menu
startup

# Skill 1: Fetch Jira ticket
Read skills/skill-1-get-jira-data/SKILL.md and fetch ticket KAN-2 from Jira

# Skill 2: Interview for requirements
Read skills/skill-2-interviewing/SKILL.md and interview me about workspace/ticketKAN-2/inputs/requirements.md

# Skill 3: Generate ABAP
Read skills/skill-3-abap-code-creation/SKILL.md and generate ABAP for workspace/ticketKAN-2/inputs/requirements.md

# Skill 4: Deploy to SAP
Read skills/skill-4-deployment/SKILL.md and deploy workspace/ticketKAN-2/inputs/<OBJECT_NAME>_meta.json to SAP

# Skill 5: Generate docs
Read skills/skill-5-documentation/SKILL.md and generate documentation for workspace/ticketKAN-2/inputs/requirements.md
```

---

## Troubleshooting (Quick Decision Tree)

**VSP won't start?**
```bash
# View what went wrong
./scripts/vsp.sh logs 50

# Common issue: wrong SAP credentials
# Fix: nano .env

# Try again
./scripts/restart-vsp.sh
```

**VSP status shows error?**
```bash
# Check SAP connectivity
grep ^SAP_URL= .env
# Visit that URL in browser to verify it's reachable

# Check credentials
grep ^SAP_ .env
# Verify password is current in SAP system
```

**Skill 3 fails quality gates?**
```bash
# Check ATC findings
cat workspace/ticketKAN-2/outputs/atc_findings.txt

# Common issues:
# - SELECT * (use explicit fields)
# - Wrong table name
# - Missing ABAP 7.50 syntax

# Fix requirements.md and regenerate
```

**Skills fail with "MCP server not responding"?**
```bash
# Verify VSP is still running
./scripts/vsp.sh status

# If not running, restart
./scripts/vsp.sh start expert

# If running but still failing, check logs
./scripts/vsp.sh logs 50
```

---

## File Locations

| What | Where |
|------|-------|
| VSP tool | `./scripts/vsp.sh` |
| Startup guide | `STARTUP_GUIDE.md` |
| SAP credentials | `.env` (never commit) |
| Jira tickets workspace | `workspace/ticketKAN-*/` |
| Generated code | `workspace/ticketKAN-*/inputs/*.abap` |
| Quality gate results | `workspace/ticketKAN-*/outputs/atc_findings.txt` |
| Deployment logs | `workspace/ticketKAN-*/outputs/deployment_summary.md` |
| VSP logs (real-time) | `/tmp/vsp.log` |

---

## One-Liners for Common Tasks

```bash
# Is VSP running right now?
./scripts/vsp.sh status

# Get VSP PID
./scripts/vsp.sh status | grep PID

# What did VSP output when it started?
./scripts/vsp.sh logs

# Kill VSP and start fresh
./scripts/vsp.sh kill && ./scripts/vsp.sh start expert

# Watch VSP logs in real-time
tail -f /tmp/vsp.log

# Check ATC findings for a ticket
cat workspace/ticketKAN-1/outputs/atc_findings.txt

# See what ABAP code was generated
cat workspace/ticketKAN-1/inputs/*.abap
```

---

## Default Configuration

| Variable | Value | Purpose |
|----------|-------|---------|
| `SAP_MODE` | `expert` | Use all 147 tools |
| `SAP_CLIENT` | `001` | SAP client |
| `SAP_INSECURE` | `true` | Allow self-signed certs |
| Ticket ID | `KAN-2` | Example ticket (update as needed) |

---

## Need More Help?

- **Detailed guide:** `STARTUP_GUIDE.md`
- **Architecture overview:** `CLAUDE.md`
- **ABAP coding standards:** `guidelines`
- **Skill documentation:** `skills/skill-*/SKILL.md`

All files checked into git (except `.env`).
