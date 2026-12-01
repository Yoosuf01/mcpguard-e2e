*** Settings ***
Documentation     Browser UI E2E tests (Playwright via robotframework-browser) validating
...               Sentinel Console authentication, Live Audit Trail filtering, Tool Pins,
...               and instant Session Kill Switch revocation end-to-end.
Resource          ../resources/common.resource
Resource          ../resources/pages/sentinel_console.resource

Suite Setup       Initialize E2E Test Environment
Suite Teardown    Teardown E2E Test Environment

Force Tags        ui    console    playwright


*** Test Cases ***
Authenticate Console And Inspect Tool Pins And Live Audit Trail
    [Documentation]    Generate policy decisions via MCP, sign into Sentinel Console in Chromium,
    ...                verify pinned SHA-256 tool hashes, and filter audit telemetry by session.
    [Tags]    ui    audit    pins    smoke
    ${agent}=    Mint Agent Token    agent_id=customer-support-bot    scope=db:read
    ${list_res}=    Call MCP Method    ${agent}[token]    tools/list
    Should Be Equal As Integers    ${list_res}[status_code]    200

    ${query_args}=    Create Dictionary    sql=SELECT name FROM customers
    ${allow_res}=    Call MCP Tool    ${agent}[token]    postgres__query    ${query_args}
    Tool Decision Should Be    ${allow_res}    allow

    ${drop_args}=    Create Dictionary    sql=DROP TABLE customers
    ${deny_res}=    Call MCP Tool    ${agent}[token]    postgres__execute    ${drop_args}
    Tool Decision Should Be    ${deny_res}    deny

    Open Sentinel Console And Authenticate
    Filter Audit Trail    customer-support-bot
    Wait For Elements State    css=#auditTableBody tr:has-text("postgres__query"):has-text("${agent}[session_id]")    visible
    Wait For Elements State    css=#auditTableBody tr:has-text("postgres__execute"):has-text("${agent}[session_id]")    visible

    Switch To Console Tab    ${TAB_PINS_BTN}    tab-pins
    Click    ${PINS_REFRESH_BTN}
    Wait For Elements State    css=#pinsTableBody tr:has-text("tool|postgres|query"):has-text("VERIFIED & PINNED")    visible

Revoke Active Agent Session From Kill Switch UI And Verify Immediate 401 Lockout
    [Documentation]    Verify an authenticated agent call succeeds, revoke its session ID via the
    ...                Sentinel Console UI Kill Switch tab, and assert immediate HTTP 401 rejection.
    [Tags]    ui    killswitch    security
    ${agent}=    Mint Agent Token    agent_id=customer-support-bot    scope=db:read
    ${query_args}=    Create Dictionary    sql=SELECT 1
    ${before_res}=    Call MCP Tool    ${agent}[token]    postgres__query    ${query_args}
    Tool Decision Should Be    ${before_res}    allow

    Open Sentinel Console And Authenticate
    Revoke Agent Session Via UI    ${agent}[session_id]

    ${after_res}=    Call MCP Tool    ${agent}[token]    postgres__query    ${query_args}
    Should Be Equal As Integers    ${after_res}[status_code]    401
