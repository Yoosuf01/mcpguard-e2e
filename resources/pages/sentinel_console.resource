*** Settings ***
Documentation     Page Object keywords and selectors for the MCPGuard Sentinel Console UI.
Resource          ../common.resource


*** Variables ***
${CONSOLE_URL}               ${ADMIN_URL}/admin/console
${TOKEN_INPUT}               css=#adminTokenInput
${SAVE_KEY_BTN}              css=header button:has-text("Save Key")
${TOAST_BANNER}              css=#toast
${APPROVAL_COUNT_BADGE}      css=#approvalCountBadge
${TAB_APPROVALS_BTN}         css=.nav-tabs button:has-text("Approvals Inbox")
${TAB_AUDIT_BTN}             css=.nav-tabs button:has-text("Live Audit Trail")
${TAB_KILLSWITCH_BTN}        css=.nav-tabs button:has-text("Session Kill Switch")
${TAB_PINS_BTN}              css=.nav-tabs button:has-text("Tool Pins")
${AUDIT_FILTER_INPUT}        css=#auditFilter
${AUDIT_REFRESH_BTN}         css=#tab-audit button:has-text("Refresh")
${AUDIT_TABLE_BODY}          css=#auditTableBody
${REVOKE_SESSION_INPUT}      css=#revokeSessionInput
${REVOKE_SESSION_BTN}        css=#tab-killswitch button:has-text("Revoke Session")
${PINS_REFRESH_BTN}          css=#tab-pins button:has-text("Refresh")
${PINS_TABLE_BODY}           css=#pinsTableBody


*** Keywords ***
Open Sentinel Console And Authenticate
    [Documentation]    Navigate to Sentinel Console, enter Admin Bearer Token, and save it.
    [Arguments]    ${admin_token}=${ADMIN_TOKEN}
    New Page    ${CONSOLE_URL}
    Wait For Elements State    css=h1:has-text("Sentinel Console")    visible
    Fill Text    ${TOKEN_INPUT}    ${admin_token}
    Click    ${SAVE_KEY_BTN}
    Wait For Elements State    ${TOAST_BANNER}:has-text("Admin token saved")    visible

Switch To Console Tab
    [Documentation]    Activate a navigation tab and verify its panel is visible.
    [Arguments]    ${tab_button}    ${panel_id}
    Click    ${tab_button}
    Wait For Elements State    css=#${panel_id}.active    visible

Filter Audit Trail
    [Documentation]    Refresh audit table, wait for events to load, and apply a text filter triggering onkeyup.
    [Arguments]    ${query}
    Switch To Console Tab    ${TAB_AUDIT_BTN}    tab-audit
    Click    ${AUDIT_REFRESH_BTN}
    Wait For Elements State    css=#auditTableBody tr td code >> nth=0    visible
    Fill Text    ${AUDIT_FILTER_INPUT}    ${query}
    Keyboard Key    press    End

Revoke Agent Session Via UI
    [Documentation]    Trigger the Redis/in-memory Session Kill Switch from the Kill Switch tab.
    [Arguments]    ${session_id}
    Switch To Console Tab    ${TAB_KILLSWITCH_BTN}    tab-killswitch
    Fill Text    ${REVOKE_SESSION_INPUT}    ${session_id}
    Click    ${REVOKE_SESSION_BTN}
    Wait For Elements State    ${TOAST_BANNER}:has-text("successfully revoked")    visible
