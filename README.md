# MCPGuard E2E — Robot Framework + Playwright Acceptance Suite

End-to-end automated acceptance framework for **[MCPGuard](https://github.com/Yoosuf01/mcpguard)** built with **Robot Framework**, **`robotframework-browser` (Playwright)**, custom **Python keyword libraries**, **Allure reporting**, and **JUnit/Xray XML output** integrated via **GitHub Actions**.

## Architecture

This repository is intentionally decoupled from the Go gateway codebase so browser binaries, Page Objects, Python test libraries, and QA reporting run independently of the core `<35 MB` Go proxy binary.

```text
mcpguard-e2e/
├── config/
│   └── environments.py                  # Dynamic env/CI configuration loader
├── fixtures/
│   ├── shield-e2e.yaml                  # Gateway target configuration
│   └── policy-e2e.yaml                  # Policy ruleset (DLP, SSRF, HITL approvals)
├── libraries/
│   ├── McpGatewayClient.py              # Custom @library: HS256 JWT minter, JSON-RPC /mcp & Admin REST client
│   └── SecurityAssertions.py            # Reusable @library: decision, PII masking, & audit assertions
├── resources/
│   ├── common.resource                  # Suite lifecycle & Playwright Chromium setup/teardown
│   └── pages/
│       ├── sentinel_console.resource    # Page Object: Sentinel Console auth, audit filter, pins & kill switch
│       └── approvals_tab.resource       # Page Object: HITL Approvals Inbox cards & approve/deny actions
├── tests/
│   ├── 01_gateway_policy_and_security.robot  # API & security protocol suite
│   ├── 02_sentinel_console_ui.robot          # Playwright UI suite (auth, audit trail, pins, kill switch)
│   └── 03_hitl_approval_flow.robot           # Cross-layer UI + API HITL one-time approval lifecycle
└── scripts/
    └── run_local.sh                     # Starts demo upstreams + Shield, runs Robot + Allure + xunit.xml
```

## Coverage Matrix

| Suite | Layer | What It Verifies |
|---|---|---|
| `01_gateway_policy_and_security.robot` | API / MCP Protocol | Missing/tampered Bearer `401`, Discovery prompt-injection drop, hidden denied tools, PAN/SSN PII redaction, SSRF private-IP block (`169.254.169.254`), indirect prompt-injection flagging |
| `02_sentinel_console_ui.robot` | Browser UI (Playwright) | Console Bearer token auth, `Live Audit Trail` filtering by agent/tool & session row inspection, `Tool Pins & Drift` SHA-256 display, `Session Kill Switch` instant `401` lockout |
| `03_hitl_approval_flow.robot` | Cross-Layer (UI + API) | Agent call parks (`pending`) → card appears in Sentinel Console → operator clicks **Approve Call** → agent executes **once** (`allow`) → next call parks again; **Deny Call** keeps agent blocked |

## Quick Start (Local)

Requires Go (or prebuilt `MCPGuard` binaries under `MCPGUARD_DIR`), Python `3.11+`, and Node.js.

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
rfbrowser init chromium

chmod +x scripts/run_local.sh
MCPGUARD_DIR=/path/to/mcpguard ./scripts/run_local.sh
```

Reports generated per run:
- **Robot Report / Log:** `results/report.html` & `results/log.html`
- **Jira Xray / CI JUnit XML:** `results/xunit.xml`
- **Allure Raw Results:** `allure-results/` (serve with `allure serve allure-results`)
