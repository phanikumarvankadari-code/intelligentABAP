#!/bin/bash
# IntelligentABAP — Quick Prerequisites Check
# Usage: ./scripts/check-prerequisites.sh
# Run from project root to test all dependencies

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

echo "=========================================="
echo "  IntelligentABAP - Prerequisites Check"
echo "=========================================="
echo

# Color codes
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

PASS_COUNT=0
FAIL_COUNT=0

check() {
  local name=$1
  local cmd=$2
  local detail=$3

  if (eval "$cmd" > /dev/null 2>&1); then
    echo -e "${GREEN}✅${NC} $name"
    [ -n "$detail" ] && echo "   $detail"
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    echo -e "${RED}❌${NC} $name"
    [ -n "$detail" ] && echo "   FIX: $detail"
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
}

# Phase 1: Local
echo "LOCAL"
check "VSP binary exists" "test -f vibing-steampunk/build/vsp" "Run: cd vibing-steampunk && make build"
check ".env file exists" "test -f .env" "Copy .env.example to .env and fill in credentials"
check "SAP_USER set" "grep -q '^SAP_USER=' .env" "Add SAP_USER to .env"
check "SAP_PASSWORD set" "grep -q '^SAP_PASSWORD=' .env" "Add SAP_PASSWORD to .env"
echo

# Phase 2: Network & VPN
echo "VPN / SAP"
SAP_URL=$(grep '^SAP_URL=' .env | cut -d= -f2)
SAP_USER=$(grep '^SAP_USER=' .env | cut -d= -f2)
SAP_PASSWORD=$(grep '^SAP_PASSWORD=' .env | cut -d= -f2)

HTTP_CODE=$(curl -sk -o /dev/null -w "%{http_code}" "$SAP_URL" 2>/dev/null || echo "000")
if [ "$HTTP_CODE" != "000" ]; then
  echo -e "${GREEN}✅${NC} SAP host reachable"
  echo "   HTTP $HTTP_CODE from $SAP_URL"
  ((PASS_COUNT++))
else
  echo -e "${RED}❌${NC} SAP host reachable"
  echo "   FIX: Check VPN is active and SAP_URL is correct"
  ((FAIL_COUNT++))
fi
echo

# Phase 3: Jira
echo "JIRA"
if [ -n "$JIRA_EMAIL" ] && [ -n "$JIRA_API_TOKEN" ]; then
  echo -e "${GREEN}✅${NC} Jira credentials in environment"
  ((PASS_COUNT++))
elif grep -q "JIRA_EMAIL=" .env 2>/dev/null; then
  echo -e "${GREEN}✅${NC} Jira credentials in .env"
  ((PASS_COUNT++))
else
  echo -e "${RED}❌${NC} Jira credentials"
  echo "   FIX: Set JIRA_EMAIL and JIRA_API_TOKEN in .env"
  ((FAIL_COUNT++))
fi
echo

# Phase 4: Confluence
echo "CONFLUENCE"
if [ -n "$CONFLUENCE_EMAIL" ] && [ -n "$CONFLUENCE_API_TOKEN" ]; then
  echo -e "${GREEN}✅${NC} Confluence credentials in environment"
  ((PASS_COUNT++))
elif grep -q "CONFLUENCE_EMAIL=" .env 2>/dev/null; then
  echo -e "${GREEN}✅${NC} Confluence credentials in .env"
  ((PASS_COUNT++))
else
  echo -e "${RED}❌${NC} Confluence credentials"
  echo "   FIX: Set CONFLUENCE_EMAIL and CONFLUENCE_API_TOKEN in .env"
  ((FAIL_COUNT++))
fi
echo

# Phase 5: Workspace
echo "WORKSPACE"
check "workspace/ exists" "test -d workspace" "Create workspace directory"
check "Skill 1 exists" "test -f skills/skill-1-get-jira-data/SKILL.md" "Skill file missing"
check "Skill 2 exists" "test -f skills/skill-2-interviewing/SKILL.md" "Skill file missing"
check "Skill 3 exists" "test -f skills/skill-3-abap-code-creation/SKILL.md" "Skill file missing"
check "Skill 4 exists" "test -f skills/skill-4-deployment/SKILL.md" "Skill file missing"
check "Skill 5 exists" "test -f skills/skill-5-documentation/SKILL.md" "Skill file missing"
echo

# Phase 6: VSP MCP Server
echo "VSP MCP SERVER"
set +e  # Temporarily disable exit-on-error for VSP check
scripts/vsp.sh status > /dev/null 2>&1
VSP_STATUS=$?
set -e  # Re-enable exit-on-error

if [ $VSP_STATUS -eq 0 ]; then
  echo -e "${GREEN}✅${NC} VSP running"
  ((PASS_COUNT++))
else
  echo -e "${RED}❌${NC} VSP not running"
  echo "   To start: ./scripts/vsp.sh start expert"
  ((FAIL_COUNT++))
fi
echo

# Summary
echo "=========================================="
echo "SUMMARY: $PASS_COUNT passed, $FAIL_COUNT failed"
echo "=========================================="
echo

if [ $FAIL_COUNT -eq 0 ]; then
  echo -e "${GREEN}✅ All prerequisites met!${NC}"
  echo "   Type 'startup' in Claude Code to begin"
  exit 0
else
  echo -e "${RED}❌ Fix the issues above, then run this script again${NC}"
  exit 1
fi
