#!/bin/bash
# Quick VSP restart (kills and restarts in expert mode)

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
"$PROJECT_ROOT/scripts/vsp.sh" restart expert
