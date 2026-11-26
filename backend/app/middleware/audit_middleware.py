"""
Audit middleware — logs every state-changing API request to the audit_logs table.
Rate limiting via Redis is also implemented here using a sliding window counter.
"""
from __future__ import annotations

import time
import json
from fastapi import Request, Response, status
from fastapi.responses import JSONResponse
from starlette.middleware.base import BaseHTTPMiddleware, RequestResponseEndpoint
import redis.asyncio as aioredis
import jwt

from app.core.config import settings

# Endpoints to audit (mutating methods only)
AUDIT_METHODS = {"POST", "PUT", "PATCH", "DELETE"}

# Rate limit: max 200 requests per 60-second window per IP
RATE_LIMIT_MAX = 200
RATE_LIMIT_WINDOW = 60

# Redis client (shared singleton)
_redis_client: aioredis.Redis | None = None


async def get_redis() -> aioredis.Redis:
    global _redis_client
    if _redis_client is None:
        _redis_client = aioredis.from_url(settings.REDIS_URL, decode_responses=True)
    return _redis_client


class AuditAndRateLimitMiddleware(BaseHTTPMiddleware):
    async def dispatch(self, request: Request, call_next: RequestResponseEndpoint) -> Response:
        # ---- Rate Limiting ----
        client_ip = request.client.host if request.client else "unknown"
        redis = await get_redis()
        rate_key = f"rate:{client_ip}"

        try:
            current = await redis.incr(rate_key)
            if current == 1:
                await redis.expire(rate_key, RATE_LIMIT_WINDOW)
            if current > RATE_LIMIT_MAX:
                return JSONResponse(
                    status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                    content={"detail": "Rate limit exceeded. Try again later."},
                    headers={"Retry-After": str(RATE_LIMIT_WINDOW)},
                )
        except Exception:
            pass  # Don't block requests if Redis is unreachable

        # ---- Process Request ----
        response = await call_next(request)

        # ---- Audit Logging (mutating requests only) ----
        if request.method in AUDIT_METHODS:
            try:
                user_id = None
                auth_header = request.headers.get("Authorization", "")
                if auth_header.startswith("Bearer "):
                    token = auth_header.split(" ", 1)[1]
                    try:
                        payload = jwt.decode(
                            token,
                            settings.JWT_SECRET_KEY,
                            algorithms=[settings.JWT_ALGORITHM]
                        )
                        user_id = payload.get("sub")
                    except jwt.PyJWTError:
                        pass

                audit_entry = {
                    "user_id": user_id,
                    "action": f"{request.method} {request.url.path}",
                    "entity_affected": request.url.path.split("/")[-1],
                    "ip_address": client_ip,
                    "status_code": response.status_code,
                    "timestamp": time.time(),
                }

                # Push audit to Redis list (workers consume to DB)
                await redis.rpush("audit_log_list", json.dumps(audit_entry))
            except Exception:
                pass  # Audit failure must never break the request

        return response
