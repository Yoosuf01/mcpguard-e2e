"""Reusable Robot Framework assertion library for MCPGuard security invariants."""

from __future__ import annotations

from typing import Any

from robot.api.deco import keyword, library


@library(scope="GLOBAL", auto_keywords=False)
class SecurityAssertions:
    """Domain-specific security & compliance assertions for MCPGuard tests."""

    ROBOT_LIBRARY_VERSION = "0.1.0"

    @keyword("Tool Decision Should Be")
    def tool_decision_should_be(
        self,
        tool_response: dict[str, Any],
        expected_decision: str,
        expected_rule: str | None = None,
    ) -> None:
        """Assert the Sentinel policy decision (and optional rule) returned in _meta."""
        actual_decision = tool_response.get("decision")
        if actual_decision != expected_decision:
            raise AssertionError(
                f"Expected decision '{expected_decision}', got '{actual_decision}'. "
                f"Response: {tool_response}"
            )
        if expected_rule is not None:
            actual_rule = tool_response.get("rule")
            if actual_rule != expected_rule:
                raise AssertionError(
                    f"Expected rule '{expected_rule}', got '{actual_rule}'. "
                    f"Response: {tool_response}"
                )

    @keyword("Text Should Not Contain Sensitive Values")
    def text_should_not_contain_sensitive_values(
        self, text: str, forbidden_values: list[str]
    ) -> None:
        """Verify sensitive PII/secrets (e.g. raw PAN, SSN) are stripped from tool output."""
        leaked = [item for item in forbidden_values if item in text]
        if leaked:
            raise AssertionError(f"Sensitive values leaked in response output: {leaked}")

    @keyword("Audit Trail Should Contain Event")
    def audit_trail_should_contain_event(
        self,
        events: list[dict[str, Any]],
        tool_name: str,
        decision: str,
        session_id: str | None = None,
    ) -> dict[str, Any]:
        """Find and verify a matching event in /admin/audit telemetry."""
        for event in reversed(events):
            if event.get("Tool") != tool_name:
                continue
            if event.get("Decision") != decision:
                continue
            if session_id and event.get("SessionID") != session_id:
                continue
            return event
        raise AssertionError(
            f"No audit event found for tool='{tool_name}', decision='{decision}', "
            f"session_id='{session_id}'. Total events inspected: {len(events)}"
        )

    @keyword("Tool List Should Contain Names")
    def tool_list_should_contain_names(
        self, list_response: dict[str, Any], expected_names: list[str]
    ) -> None:
        """Assert expected visible tools appear in tools/list output."""
        tools = (list_response.get("json", {}).get("result") or {}).get("tools") or []
        names = {t.get("name") for t in tools}
        missing = [n for n in expected_names if n not in names]
        if missing:
            raise AssertionError(f"Missing tools in tools/list: {missing}. Got: {sorted(names)}")

    @keyword("Tool List Should Exclude Names")
    def tool_list_should_exclude_names(
        self, list_response: dict[str, Any], forbidden_names: list[str]
    ) -> None:
        """Assert denied/hidden tools are stripped from tools/list output."""
        tools = (list_response.get("json", {}).get("result") or {}).get("tools") or []
        names = {t.get("name") for t in tools}
        present = [n for n in forbidden_names if n in names]
        if present:
            raise AssertionError(f"Denied tools leaked in tools/list: {present}")
