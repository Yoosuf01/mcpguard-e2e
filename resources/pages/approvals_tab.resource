*** Settings ***
Documentation     Page Object keywords for the HITL Approvals Inbox tab in Sentinel Console.
Resource          ./sentinel_console.resource


*** Variables ***
${APPROVALS_REFRESH_BTN}     css=#tab-approvals button:has-text("Refresh")
${APPROVALS_LIST}            css=#approvalsList


*** Keywords ***
Refresh Pending Approvals
    [Documentation]    Switch to Approvals Inbox and click Refresh.
    Switch To Console Tab    ${TAB_APPROVALS_BTN}    tab-approvals
    Click    ${APPROVALS_REFRESH_BTN}

Pending Approval Card Should Be Visible
    [Documentation]    Assert a pending HITL card appears with the expected tool and session ID.
    [Arguments]    ${tool_name}    ${session_id}
    Refresh Pending Approvals
    Wait For Elements State
    ...    css=#approvalsList .card:has-text("${tool_name}"):has-text("${session_id}")
    ...    visible

Approve Pending Call In UI
    [Documentation]    Click Approve Call on the matching card and confirm toast feedback.
    [Arguments]    ${tool_name}    ${session_id}
    ${card}=    Set Variable    css=#approvalsList .card:has-text("${tool_name}"):has-text("${session_id}")
    Wait For Elements State    ${card}    visible
    Click    ${card} >> button:has-text("Approve Call")
    Wait For Elements State    ${TOAST_BANNER}:has-text("was approved")    visible

Deny Pending Call In UI
    [Documentation]    Click Deny Call on the matching card and confirm toast feedback.
    [Arguments]    ${tool_name}    ${session_id}
    ${card}=    Set Variable    css=#approvalsList .card:has-text("${tool_name}"):has-text("${session_id}")
    Wait For Elements State    ${card}    visible
    Click    ${card} >> button:has-text("Deny Call")
    Wait For Elements State    ${TOAST_BANNER}:has-text("was denied")    visible
