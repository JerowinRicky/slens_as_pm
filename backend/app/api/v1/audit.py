from fastapi import APIRouter, Depends, Query, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, desc
from sqlalchemy.orm import selectinload
from typing import List

from app.db.session import get_db
from app.models.log import AuditLog
from app.schemas.log import AuditLogResponse
from app.api.dependencies import get_current_active_user
from app.models.user import User

router = APIRouter(prefix="/audit", tags=["audit"])

@router.get("/", response_model=List[AuditLogResponse])
async def get_audit_logs(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db)
):
    """Retrieve audit logs. Restricted to Admins/Managers (organization filtered) and SuperAdmin (global)."""
    if current_user.role not in ("SuperAdmin", "Admin", "Manager"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You do not have permission to view audit logs."
        )

    query = (
        select(AuditLog)
        .options(selectinload(AuditLog.user))
        .order_by(desc(AuditLog.timestamp))
    )

    if current_user.role != "SuperAdmin":
        query = query.join(User, AuditLog.user_id == User.id).where(
            User.organization_id == current_user.organization_id
        )

    query = query.offset(skip).limit(limit)
    result = await db.execute(query)
    return list(result.scalars().all())
