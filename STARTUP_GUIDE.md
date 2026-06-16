# IntelligentABAP — Startup Guide

Quick start guide to get the pipeline running.

---

## 1. Check Prerequisites (Optional)

Before starting, verify your environment is ready:

```bash
./scripts/check-prerequisites.sh
```

This checks:
- ✅ VSP binary exists
- ✅ .env file configured
- ✅ SAP credentials set
- ✅ Jira/Confluence credentials set
- ✅ Workspace directory exists
- ✅ All skill files present

---

## 2. Start VSP MCP Server

VSP must be running before you can use Jira/SAP skills.

### Quick Start — Expert Mode (147 tools)

```bash
./scripts/vsp.sh start expert
```

### Quick Restart

```bash
./scripts/restart-vsp.sh
```

### Start in Specific Mode

```bash
# Focused mode (limited tools)
./scripts/vsp.sh start focused

# Expert mode (all 147 tools) — recommended
./scripts/vsp.sh start expert

# Hyperfocused mode (single universal tool)
./scripts/vsp.sh start hyperfocused
```

---

## 3. Verify VSP is Running

```bash
./scripts/vsp.sh status
```

**Expected output:**
```
✅ VSP is running (PID: 12345)
```

---

## 4. View VSP Logs

If VSP fails to start, check the logs:

```bash
# View last 50 lines
./scripts/vsp.sh logs 50

# Or follow live logs
tail -f /tmp/vsp.log
```

**Common issues:**
- `401 Unauthorized` → Check SAP credentials in `.env`
- `Connection refused` → SAP server unreachable (VPN issue?)
- `No route to host` → VPN not connected

---

## 5. Run Pipeline in Claude Code

Once VSP is running, use Claude Code to run the full pipeline:

```
# Type this into Claude Code

startup
```

This triggers the startup health check. If all systems are green, you'll see an action menu.

---

## 6. Running Individual Skills

Each skill can be run independently:

```
# Skill 1: Fetch ticket from Jira
Read skills/skill-1-get-jira-data/SKILL.md and fetch ticket KAN-2 from Jira

# Skill 2: Interview for requirements
Read skills/skill-2-interviewing/SKILL.md and interview me about workspace/ticketKAN-2/inputs/requirements.md

# Skill 3: Generate ABAP code
Read skills/skill-3-abap-code-creation/SKILL.md and generate ABAP for workspace/ticketKAN-2/inputs/requirements.md

# Skill 4: Deploy to SAP
Read skills/skill-4-deployment/SKILL.md and deploy workspace/ticketKAN-2/inputs/<OBJECT_NAME>_meta.json to SAP

# Skill 5: Generate documentation
Read skills/skill-5-documentation/SKILL.md and generate documentation for workspace/ticketKAN-2/inputs/requirements.md
```

---

## VSP Tool Commands Reference

| Command | Purpose |
|---------|---------|
| `./scripts/vsp.sh start [mode]` | Start VSP (expert\|focused\|hyperfocused) |
| `./scripts/vsp.sh stop` | Stop VSP gracefully |
| `./scripts/vsp.sh restart [mode]` | Stop and start VSP |
| `./scripts/vsp.sh status` | Check if VSP is running |
| `./scripts/vsp.sh logs [lines]` | View VSP logs (default: 20 lines) |
| `./scripts/vsp.sh kill` | Force kill VSP process |

---

## Typical Session Workflow

### Session 1: Setup & Verification

```bash
# 1. Build VSP (one-time only)
cd ./vibing-steampunk && make build
cd ..

# 2. Create .env from template
cp .env.example .env
# Edit .env with your SAP credentials
nano .env

# 3. Start VSP
./scripts/vsp.sh start expert

# 4. Verify it's running
./scripts/vsp.sh status
```

### Session 2+: Pipeline Execution

```bash
# 1. Start VSP (if not already running)
./scripts/vsp.sh start expert

# 2. Verify status
./scripts/vsp.sh status

# 3. Open Claude Code and type
startup

# 4. Choose action from menu
# → Run full pipeline for a ticket
# → Run individual skill
# → etc.
```

---

## Troubleshooting

### VSP won't start

```bash
# Check logs
./scripts/vsp.sh logs 30

# Verify credentials in .env
grep SAP_ .env

# Try again
./scripts/vsp.sh start expert
```

### VSP stuck or not responsive

```bash
# Force kill and restart
./scripts/vsp.sh kill
./scripts/vsp.sh start expert

# Or use the wrapper
./scripts/restart-vsp.sh
```

### SAP authentication failed

```bash
# Check credentials are correct
cat .env | grep SAP_

# Verify password is set
grep '^SAP_PASSWORD=' .env

# Update if needed
nano .env

# Restart VSP
./scripts/restart-vsp.sh
```

### View what went wrong

```bash
# Watch logs in real-time
tail -f /tmp/vsp.log

# In another terminal, try to start
./scripts/vsp.sh start expert

# Watch the log output for errors
```

---

## Environment Setup (.env)

Create a `.env` file from the template:

```bash
cp .env.example .env
nano .env
```

Required variables:
```
SAP_URL=https://10.150.128.36:44300
SAP_USER=your_username
SAP_PASSWORD=your_password
SAP_CLIENT=001
SAP_MODE=expert
SAP_INSECURE=true

JIRA_EMAIL=your_email@company.com
JIRA_API_TOKEN=your_jira_api_token

CONFLUENCE_EMAIL=your_email@company.com
CONFLUENCE_API_TOKEN=your_confluence_api_token
```

**Never commit `.env` to git** — it contains credentials!

---

## Next Steps

1. ✅ Start VSP: `./scripts/vsp.sh start expert`
2. ✅ Verify: `./scripts/vsp.sh status`
3. ✅ Run Claude Code: `claude` (from project root)
4. ✅ Type: `startup` (in Claude Code)
5. ✅ Follow the action menu
