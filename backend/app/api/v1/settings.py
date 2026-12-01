from fastapi import APIRouter, Depends, HTTPException, status, Request
from pydantic import BaseModel, EmailStr
from typing import Optional
from sqlalchemy.ext.asyncio import AsyncSession
from app.db.session import get_db
from app.api.dependencies import get_current_active_user, AdminOrAboveChecker
from app.models.user import User
from app.services import email_service
import app.audit as audit

router = APIRouter(prefix="/settings", tags=["settings"])
_admin_or_above = AdminOrAboveChecker()


class MailConfigPayload(BaseModel):
    smtp_host: str
    smtp_port: int = 587
    encryption: str = "tls"
    smtp_user: str = ""
    smtp_password: Optional[str] = None
    sender_email: str = ""
    sender_name: str = "SAMPAT"


class MailConfigResponse(BaseModel):
    smtp_host: str
    smtp_port: int
    encryption: str
    smtp_user: str
    has_password: bool
    sender_email: str
    sender_name: str


class TestMailPayload(BaseModel):
    recipient_email: str


class MailTemplateItem(BaseModel):
    subject: str
    body: str


class MailTemplatesPayload(BaseModel):
    agent_invitation: MailTemplateItem
    password_reset: MailTemplateItem
    test_email: MailTemplateItem


@router.get("/mail", response_model=MailConfigResponse)
@router.get("/mail/", response_model=MailConfigResponse, include_in_schema=False)
async def get_mail_settings(
    current_user: User = Depends(_admin_or_above)
):
    return email_service.get_mail_config()


@router.post("/mail", response_model=MailConfigResponse)
@router.post("/mail/", response_model=MailConfigResponse, include_in_schema=False)
async def update_mail_settings(
    request: Request,
    payload: MailConfigPayload,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    cfg = email_service.save_mail_config(payload.model_dump())
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="MAIL_SETTINGS_UPDATED",
        entity_affected="Settings",
        details={"smtp_host": cfg.get("smtp_host"), "smtp_port": cfg.get("smtp_port"), "smtp_user": cfg.get("smtp_user")},
        ip_address=ip_addr,
    )
    return cfg


@router.post("/mail/test")
@router.post("/mail/test/", include_in_schema=False)
async def send_test_email(
    request: Request,
    payload: TestMailPayload,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    subject, html_content, text_content = email_service.render_email_template(
        "test_email",
        variables={"sender_email": current_user.email},
        title="SAMPAT",
        subtitle="SMTP Configuration Test",
    )
    try:
        email_service.send_email(
            to_email=payload.recipient_email,
            subject=subject,
            html_content=html_content,
            text_content=text_content,
        )
        ip_addr = request.client.host if request.client else None
        await audit.record(
            db,
            user_id=current_user.id,
            action="TEST_EMAIL_SENT",
            entity_affected="Settings",
            details={"recipient_email": payload.recipient_email},
            ip_address=ip_addr,
        )
        return {"status": "success", "message": f"Test email sent successfully to {payload.recipient_email}"}
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Failed to send test email: {str(e)}"
        )


@router.get("/mail-templates", response_model=MailTemplatesPayload)
@router.get("/mail-templates/", response_model=MailTemplatesPayload, include_in_schema=False)
async def get_mail_templates_endpoint(
    current_user: User = Depends(_admin_or_above),
):
    return email_service.get_mail_templates()


@router.post("/mail-templates", response_model=MailTemplatesPayload)
@router.post("/mail-templates/", response_model=MailTemplatesPayload, include_in_schema=False)
async def update_mail_templates_endpoint(
    request: Request,
    payload: MailTemplatesPayload,
    current_user: User = Depends(_admin_or_above),
    db: AsyncSession = Depends(get_db),
):
    saved = email_service.save_mail_templates(payload.model_dump())
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="MAIL_TEMPLATES_UPDATED",
        entity_affected="Settings",
        details={"templates": list(saved.keys())},
        ip_address=ip_addr,
    )
    return saved
