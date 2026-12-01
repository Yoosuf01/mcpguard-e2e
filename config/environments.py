"""Environment variables loader for Robot Framework (local / docker / ci)."""

import os


def get_variables() -> dict:
    return {
        "GATEWAY_URL": os.getenv("MCPGUARD_GATEWAY_URL", "http://127.0.0.1:8080"),
        "ADMIN_URL": os.getenv("MCPGUARD_ADMIN_URL", "http://127.0.0.1:8081"),
        "ADMIN_TOKEN": os.getenv("MCPGUARD_ADMIN_TOKEN", "dev-admin-token-change-me-16chars"),
        "HS256_SECRET": os.getenv(
            "MCPGUARD_HS256_SECRET", "dev-secret-change-me-dev-secret-change-me-32b"
        ),
        "JWT_ISSUER": os.getenv("MCPGUARD_JWT_ISSUER", "https://identity.mcpguard.local"),
        "JWT_AUDIENCE": os.getenv("MCPGUARD_JWT_AUDIENCE", "mcpguard-shield"),
        "HEADLESS": os.getenv("E2E_HEADLESS", "true").lower() in ("1", "true", "yes"),
        "BROWSER_TIMEOUT": os.getenv("E2E_BROWSER_TIMEOUT", "10s"),
    }
