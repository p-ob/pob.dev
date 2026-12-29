#!/usr/bin/env bash
set -euo pipefail

# Resolve Playwright's current Chromium binary dynamically so @playwright/test
# upgrades never leave the chrome-devtools MCP pointing at a removed revision.
WORKSPACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHROMIUM_PATH="$(node -e "console.log(require(process.argv[1]).chromium.executablePath())" "$WORKSPACE_DIR/node_modules/playwright-core")"

exec npx -y chrome-devtools-mcp@latest \
	--executablePath="$CHROMIUM_PATH" \
	--headless=true \
	--isolated \
	--chromeArg=--no-sandbox \
	"$@"
