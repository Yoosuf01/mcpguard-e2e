"""Robot Framework keyword library for MCPGuard JSON-RPC & Admin REST interactions."""

from __future__ import annotations

import json
import time
import uuid
from typing import Any

import jwt
import requests
from robot.api.deco import keyword, library


@library(scope="SUITE", auto_keywords=False)
class McpGatewayClient:
    """Reusable client library for minting agent JWTs and calling MCPGuard endpoints."""

    ROBOT_LIBRARY_VERSION = "0.1.0"

    def __init__(
        self,
        gateway_url: str = "http://127.0.0.1:8080",
        admin_url: str = "http://127.0.0.1:8081",
        hs256_secret: str = "dev-secret-change-me-dev-secret-change-me-32b",
        issuer: str = "https://identity.mcpguard.local",
        audience: str = "mcpguard-shield",
    ) -> None:
        self.gateway_url = gateway_url.rstrip("/")
        self.admin_url = admin_url.rstrip("/")
        self.hs256_secret = hs256_secret
        self.issuer = issuer
        self.audience = audience
        self._session = requests.Session()
        self._rpc_id = 0

    @keyword("Wait Until Gateway Healthy")
    def wait_until_gateway_healthy(self, timeout_seconds: int = 20) -> None:
        """Poll the Gateway /healthz endpoint until HTTP 200 is returned."""
        deadline = time.monotonic() + timeout_seconds
        last_error: str | None = None
        while time.monotonic() < deadline:
            try:
                resp = self._session.get(f"{self.gateway_url}/healthz", timeout=2)
                if resp.status_code == 200:
                    return
                last_error = f"HTTP {resp.status_code}: {resp.text}"
            except requests.RequestException as exc:
                last_error = str(exc)
            time.sleep(0.3)
        raise AssertionError(
            f"MCPGuard did not become healthy within {timeout_seconds}s: {last_error}"
        )

    @keyword("Mint Agent Token")
    def mint_agent_token(
        self,
        agent_id: str = "customer-support-bot",
        subject: str = "alice@example.com",
        scope: str = "db:read",
        session_id: str | None = None,
        ttl_seconds: int = 600,
    ) -> dict[str, str]:
        """Create a signed HS256 delegation JWT matching Shield's verifier claims."""
        sid = session_id or f"sess_e2e_{uuid.uuid4().hex[:10]}"
        now = int(time.time())
        claims = {
            "iss": self.issuer,
            "aud": self.audience,
            "sub": subject,
            "act": {"sub": agent_id},
            "sid": sid,
            "scope": scope,
            "iat": now,
            "exp": now + int(ttl_seconds),
        }
        token = jwt.encode(claims, self.hs256_secret, algorithm="HS256")
        if isinstance(token, bytes):
            token = token.decode("utf-8")
        return {"token": token, "session_id": sid, "agent_id": agent_id}

    @keyword("Call MCP Method")
    def call_mcp_method(
        self,
        token: str | None,
        method: str,
        params: dict[str, Any] | None = None,
        extra_headers: dict[str, str] | None = None,
    ) -> dict[str, Any]:
        """Send a JSON-RPC 2.0 request to POST /mcp and return parsed metadata."""
        self._rpc_id += 1
        payload = {
            "jsonrpc": "2.0",
            "id": self._rpc_id,
            "method": method,
            "params": params or {},
        }
        headers = {"Content-Type": "application/json"}
        if token:
            headers["Authorization"] = f"Bearer {token}"
        if extra_headers:
            headers.update(extra_headers)

        resp = self._session.post(
            f"{self.gateway_url}/mcp",
            data=json.dumps(payload),
            headers=headers,
            timeout=10,
        )
        body = resp.json() if resp.headers.get("content-type", "").startswith("application/json") else {}
        return {"status_code": resp.status_code, "json": body, "raw_text": resp.text}

    @keyword("Call MCP Tool")
    def call_mcp_tool(
        self,
        token: str | None,
        tool_name: str,
        arguments: dict[str, Any] | None = None,
        extra_headers: dict[str, str] | None = None,
    ) -> dict[str, Any]:
        """Invoke tools/call via /mcp and normalize text, decision, rule, and approval_id."""
        res = self.call_mcp_method(
            token=token,
            method="tools/call",
            params={"name": tool_name, "arguments": arguments or {}},
            extra_headers=extra_headers,
        )
        body = res["json"]
        result = body.get("result") or {}
        meta = result.get("_meta") or {}
        content_blocks = result.get("content") or []
        text = "\n".join(
            block.get("text", "") for block in content_blocks if isinstance(block, dict)
        )
        return {
            "status_code": res["status_code"],
            "json": body,
            "text": text,
            "is_error": bool(result.get("isError")) or "error" in body,
            "decision": meta.get("dev.sentinel/decision", ""),
            "rule": meta.get("dev.sentinel/rule", ""),
            "approval_id": meta.get("dev.sentinel/approval_id", ""),
        }

    @keyword("Get Admin Audit Events")
    def get_admin_audit_events(self, admin_token: str) -> list[dict[str, Any]]:
        """Fetch recent policy audit records from GET /admin/audit."""
        resp = self._session.get(
            f"{self.admin_url}/admin/audit",
            headers={"Authorization": f"Bearer {admin_token}"},
            timeout=5,
        )
        resp.raise_for_status()
        return resp.json() or []

    @keyword("Get Admin Pending Approvals")
    def get_admin_pending_approvals(self, admin_token: str) -> list[dict[str, Any]]:
        """Fetch pending HITL approvals from GET /admin/approvals."""
        resp = self._session.get(
            f"{self.admin_url}/admin/approvals",
            headers={"Authorization": f"Bearer {admin_token}"},
            timeout=5,
        )
        resp.raise_for_status()
        return resp.json() or []

    @keyword("Get Admin Tool Pins")
    def get_admin_tool_pins(self, admin_token: str) -> dict[str, str]:
        """Fetch pinned upstream tool SHA-256 hashes from GET /admin/pins."""
        resp = self._session.get(
            f"{self.admin_url}/admin/pins",
            headers={"Authorization": f"Bearer {admin_token}"},
            timeout=5,
        )
        resp.raise_for_status()
        return resp.json() or {}
