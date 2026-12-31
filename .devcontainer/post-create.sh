#!/usr/bin/env bash
set -euo pipefail

WORKSPACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$WORKSPACE_DIR"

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

if [ ! -f .env ] && [ -f .env.example ]; then
	echo "==> Seeding .env from .env.example (fill in secrets before running npm run publish:standard)"
	cp .env.example .env
fi

echo "==> Checking GitHub CLI auth status"
gh auth status || echo "    Not logged in yet — run 'gh auth login' to enable 'gh' commands."

echo "==> Done. Run 'npm start' to launch the dev server on http://localhost:8080"
