#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

export MCPGUARD_ADMIN_TOKEN="${MCPGUARD_ADMIN_TOKEN:-dev-admin-token-change-me-16chars}"
export MCPGUARD_HS256_SECRET="${MCPGUARD_HS256_SECRET:-dev-secret-change-me-dev-secret-change-me-32b}"
export MCPGUARD_POLICY_FILE="$ROOT_DIR/fixtures/policy-e2e.yaml"
export E2E_HEADLESS="${E2E_HEADLESS:-true}"

MCPGUARD_DIR="${MCPGUARD_DIR:-/Users/husnihussain/Downloads/mcpguard}"
SHIELD_BIN="${SHIELD_BIN:-$MCPGUARD_DIR/shield/bin/shield}"
UPSTREAM_BIN="${UPSTREAM_BIN:-$MCPGUARD_DIR/shield/bin/demo-upstream}"

if [[ ! -x "$SHIELD_BIN" || ! -x "$UPSTREAM_BIN" ]]; then
  echo "Building MCPGuard binaries from $MCPGUARD_DIR/shield ..."
  (cd "$MCPGUARD_DIR/shield" && go build -o bin/shield ./cmd/shield && go build -o bin/demo-upstream ./cmd/demo-upstream)
fi

rm -rf "$ROOT_DIR/results" "$ROOT_DIR/allure-results"
mkdir -p "$ROOT_DIR/results" "$ROOT_DIR/allure-results"

UPSTREAM_PID=""
SHIELD_PID=""
cleanup() {
  [[ -n "$SHIELD_PID" ]] && kill "$SHIELD_PID" 2>/dev/null || true
  [[ -n "$UPSTREAM_PID" ]] && kill "$UPSTREAM_PID" 2>/dev/null || true
}
trap cleanup EXIT

"$UPSTREAM_BIN" >"$ROOT_DIR/results/demo-upstream.log" 2>&1 &
UPSTREAM_PID=$!

"$SHIELD_BIN" -config "$ROOT_DIR/fixtures/shield-e2e.yaml" >"$ROOT_DIR/results/shield.log" 2>&1 &
SHIELD_PID=$!

if [[ -x "$ROOT_DIR/.venv/bin/robot" ]]; then
  ROBOT_BIN="$ROOT_DIR/.venv/bin/robot"
else
  ROBOT_BIN="robot"
fi

"$ROBOT_BIN" \
  --outputdir "$ROOT_DIR/results" \
  --xunit "$ROOT_DIR/results/xunit.xml" \
  --listener "allure_robotframework:$ROOT_DIR/allure-results" \
  "$ROOT_DIR/tests"
