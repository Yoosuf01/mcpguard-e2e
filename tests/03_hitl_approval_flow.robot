*** Settings ***
Documentation     Cross-layer E2E Human-in-the-Loop (HITL) tests: agent triggers parked call,
...               operator inspects pending request card in Sentinel Console UI, approves or denies,
...               and verifies single-use execution semantics back at the MCP gateway.
Resource          ../resources/common.resource
Resource          ../resources/pages/approvals_tab.resource

Suite Setup       Initialize E2E Test Environment
Suite Teardown    Teardown E2E Test Environment

Force Tags        ui    hitl    e2e


*** Test Cases ***
Approve Parked Sensitive Tool Call In Browser UI And Verify One-Time Consumption
    [Documentation]    Invoke postgres__export_report (require_approval=true), approve the pending
    ...                card in Sentinel Console via Playwright, confirm retry executes once, and
    ...                confirm subsequent identical calls require fresh approval.
    [Tags]    hitl    smoke
    ${agent}=    Mint Agent Token    agent_id=customer-support-bot    scope=db:read
    ${args}=    Create Dictionary    sql=SELECT count(*) FROM customers

    ${first}=    Call MCP Tool    ${agent}[token]    postgres__export_report    ${args}
    Tool Decision Should Be    ${first}    pending
    Should Not Be Empty    ${first}[approval_id]

    Open Sentinel Console And Authenticate
    Pending Approval Card Should Be Visible    postgres__export_report    ${agent}[session_id]
    Approve Pending Call In UI    postgres__export_report    ${agent}[session_id]

    ${second}=    Call MCP Tool    ${agent}[token]    postgres__export_report    ${args}
    Tool Decision Should Be    ${second}    allow

    # Approval was single-use; repeating the same call parks a new request
    ${third}=    Call MCP Tool    ${agent}[token]    postgres__export_report    ${args}
    Tool Decision Should Be    ${third}    pending

Deny Parked Sensitive Tool Call In Browser UI And Keep Agent Blocked
    [Documentation]    Park a sensitive tool call, reject it from Sentinel Console, and verify the
    ...                agent remains blocked on retry.
    [Tags]    hitl
    ${agent}=    Mint Agent Token    agent_id=customer-support-bot    scope=db:read
    ${args}=    Create Dictionary    sql=SELECT * FROM customers

    ${parked}=    Call MCP Tool    ${agent}[token]    postgres__export_report    ${args}
    Tool Decision Should Be    ${parked}    pending

    Open Sentinel Console And Authenticate
    Pending Approval Card Should Be Visible    postgres__export_report    ${agent}[session_id]
    Deny Pending Call In UI    postgres__export_report    ${agent}[session_id]

    ${retry}=    Call MCP Tool    ${agent}[token]    postgres__export_report    ${args}
    Tool Decision Should Be    ${retry}    deny
    Should Contain    ${retry}[text]    a human denied this exact call
