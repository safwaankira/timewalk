#!/usr/bin/env bash
# Builds the Vast.ai MCP server (groupthink-dev/vastai-blade-mcp, MIT) with the
# Timewalk tools and spend guard patched in. Usage: bash install.sh [target-dir]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DIR="${1:-$HOME/vastai-timewalk-mcp}"
PIN=f6ae011  # upstream commit the patch was written against

git clone -q https://github.com/groupthink-dev/vastai-blade-mcp "$DIR"
cd "$DIR"
git checkout -q "$PIN"
git -c user.name=timewalk -c user.email=timewalk@localhost am -q "$HERE/timewalk-vastai-mcp.patch"
npm ci
npm test
npm run build
echo "Built: $DIR/dist/index.js"
