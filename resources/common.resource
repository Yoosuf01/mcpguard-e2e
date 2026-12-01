*** Settings ***
Documentation     Shared suite lifecycle, Playwright browser initialization, and API client setup.
Variables         ../config/environments.py
Library           Browser    timeout=${BROWSER_TIMEOUT}
Library           Collections
Library           ../libraries/McpGatewayClient.py
...                   gateway_url=${GATEWAY_URL}
...                   admin_url=${ADMIN_URL}
...                   hs256_secret=${HS256_SECRET}
...                   issuer=${JWT_ISSUER}
...                   audience=${JWT_AUDIENCE}
Library           ../libraries/SecurityAssertions.py


*** Keywords ***
Initialize E2E Test Environment
    [Documentation]    Verify MCPGuard is healthy and launch a clean headless Chromium context.
    Wait Until Gateway Healthy    timeout_seconds=20
    New Browser    browser=chromium    headless=${HEADLESS}    channel=chromium
    New Context    viewport={'width': 1280, 'height': 840}

Teardown E2E Test Environment
    [Documentation]    Close Playwright browser contexts cleanly after suite execution.
    Close Browser    ALL
