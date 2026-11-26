from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, EmailStr
from typing import Optional
from app.api.dependencies import get_current_active_user, AdminOrAboveChecker
from app.models.user import User
from app.services import email_service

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


@router.get("/mail", response_model=MailConfigResponse)
@router.get("/mail/", response_model=MailConfigResponse, include_in_schema=False)
async def get_mail_settings(
    current_user: User = Depends(_admin_or_above)
):
    return email_service.get_mail_config()


@router.post("/mail", response_model=MailConfigResponse)
@router.post("/mail/", response_model=MailConfigResponse, include_in_schema=False)
async def update_mail_settings(
    payload: MailConfigPayload,
    current_user: User = Depends(_admin_or_above)
):
    return email_service.save_mail_config(payload.model_dump())


@router.post("/mail/test")
@router.post("/mail/test/", include_in_schema=False)
async def send_test_email(
    payload: TestMailPayload,
    current_user: User = Depends(_admin_or_above)
):
    html_content = f"""
    <html>
      <body style="font-family: Arial, sans-serif; padding: 20px; color: #333;">
        <h2 style="color: #13368A;">Bizmarg SLens — SMTP Test Successful</h2>
        <p>Hello,</p>
        <p>This is a test notification confirming that your SMTP outgoing email server is correctly configured and working.</p>
        <hr style="border: 0; border-top: 1px solid #ddd; margin: 20px 0;">
        <p style="font-size: 12px; color: #777;">Sent by {current_user.email} from SAMPAT.</p>
      </body>
    </html>
    """
    try:
        email_service.send_email(
            to_email=payload.recipient_email,
            subject="[Bizmarg SLens] SMTP Configuration Test",
            html_content=html_content,
            text_content="Bizmarg SLens — SMTP Test Successful. Your outgoing mail server is correctly configured."
        )
        return {"status": "success", "message": f"Test email sent successfully to {payload.recipient_email}"}
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Failed to send test email: {str(e)}"
        )
