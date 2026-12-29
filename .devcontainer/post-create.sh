#!/usr/bin/env bash
set -euo pipefail

WORKSPACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$WORKSPACE_DIR"

CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
if [ -d "$CLAUDE_DIR" ] && [ ! -w "$CLAUDE_DIR" ]; then
	echo "==> Fixing ownership on persisted Claude config volume ($CLAUDE_DIR)"
	sudo chown -R "$(id -u):$(id -g)" "$CLAUDE_DIR"
fi

echo "==> Trusting workspace for git (bind-mounted volumes can be owned by a different uid)"
if ! git config --global --get-all safe.directory 2>/dev/null | grep -Fxq "$WORKSPACE_DIR"; then
	git config --global --add safe.directory "$WORKSPACE_DIR"
fi

echo "==> Updating npm to v12 (the base image's bundled npm lags behind package.json's engines requirement)"
npm install -g npm@12

echo "==> Installing npm dependencies (npm ci)"
npm ci

echo "==> Installing Playwright browser (chromium, with OS dependencies)"
npx playwright install --with-deps chromium

echo "==> Installing Chrome for Testing (used by the Playwright MCP server)"
npx -y @playwright/mcp@latest install-browser chrome-for-testing

echo "==> Installing Claude Code CLI"
# npm v12 blocks postinstall scripts by default, and @anthropic-ai/claude-code
# downloads its native binary in postinstall.
npm install -g --allow-scripts=@anthropic-ai/claude-code @anthropic-ai/claude-code

echo "==> Installing Cloudflare Skills and MCP servers for Claude Code"
if ! claude plugin marketplace list 2>/dev/null | grep -q "cloudflare/skills"; then
	claude plugin marketplace add cloudflare/skills
fi
if ! claude plugin list 2>/dev/null | grep -q "cloudflare@cloudflare"; then
	claude plugin install cloudflare@cloudflare
fi

echo "==> Registering chrome-devtools MCP server for Claude Code (resolves Playwright's chromium dynamically)"
CHROME_DEVTOOLS_WRAPPER="$WORKSPACE_DIR/.devcontainer/chrome-devtools-mcp.sh"
if claude mcp get chrome-devtools 2>/dev/null | grep -Fq "$CHROME_DEVTOOLS_WRAPPER"; then
	echo "    chrome-devtools MCP already registered"
else
	claude mcp remove --scope user chrome-devtools >/dev/null 2>&1 || true
	claude mcp add --scope user chrome-devtools -- bash "$CHROME_DEVTOOLS_WRAPPER"
fi

if [ ! -f .env ] && [ -f .env.example ]; then
	echo "==> Seeding .env from .env.example (fill in secrets before running npm run publish:standard)"
	cp .env.example .env
fi

echo "==> Checking GitHub CLI auth status"
gh auth status || echo "    Not logged in yet — run 'gh auth login' to enable 'gh' commands."

echo "==> Done. Run 'npm start' to launch the dev server on http://localhost:8080"
