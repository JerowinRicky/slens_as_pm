"""
Audit logging helper -- call record() after any sensitive action.
It is non-blocking (fire-and-forget inside the existing DB session).
"""
from __future__ import annotations
from typing import Optional
from uuid import UUID
from sqlalchemy.ext.asyncio import AsyncSession
from app.repositories.log_repository import LogRepository


async def record(
    db: AsyncSession,
    *,
    user_id: Optional[UUID],
    action: str,
    entity_affected: Optional[str] = None,
    details: Optional[dict] = None,
    ip_address: Optional[str] = None,
) -> None:
    """Write one audit-log entry inside the current session transaction."""
    try:
        repo = LogRepository(db)
        await repo.create_audit_log(
            user_id=user_id,
            action=action,
            entity_affected=entity_affected,
            details=details,
            ip_address=ip_address,
        )
    except Exception:
        # Never let audit-log failures break the main request
        pass
