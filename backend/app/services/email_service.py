import json
import os
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from email.mime.base import MIMEBase
from email import encoders
from typing import Optional, Dict, Any
from app.core.config import settings

SETTINGS_FILE = os.path.join(settings.STORAGE_PATH, "settings.json")


def _get_settings_dict() -> Dict[str, Any]:
    if os.path.exists(SETTINGS_FILE):
        try:
            with open(SETTINGS_FILE, "r", encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            return {}
    return {}


def _save_settings_dict(data: Dict[str, Any]) -> None:
    os.makedirs(os.path.dirname(SETTINGS_FILE), exist_ok=True)
    with open(SETTINGS_FILE, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)


def get_mail_config() -> Dict[str, Any]:
    all_settings = _get_settings_dict()
    mail_cfg = all_settings.get("mail", {})
    return {
        "smtp_host": mail_cfg.get("smtp_host", ""),
        "smtp_port": mail_cfg.get("smtp_port", 587),
        "encryption": mail_cfg.get("encryption", "tls"),  # 'tls', 'ssl', or 'none'
        "smtp_user": mail_cfg.get("smtp_user", ""),
        "has_password": bool(mail_cfg.get("smtp_password")),
        "sender_email": mail_cfg.get("sender_email", ""),
        "sender_name": mail_cfg.get("sender_name", "Bizmarg SLens"),
    }


def save_mail_config(payload: Dict[str, Any]) -> Dict[str, Any]:
    all_settings = _get_settings_dict()
    current_mail = all_settings.get("mail", {})

    # If new password is provided, save it; if omitted or masked, keep current
    smtp_pass = payload.get("smtp_password")
    if not smtp_pass or smtp_pass == "********":
        smtp_pass = current_mail.get("smtp_password", "")

    new_mail = {
        "smtp_host": payload.get("smtp_host", "").strip(),
        "smtp_port": int(payload.get("smtp_port", 587)),
        "encryption": payload.get("encryption", "tls").strip().lower(),
        "smtp_user": payload.get("smtp_user", "").strip(),
        "smtp_password": smtp_pass,
        "sender_email": payload.get("sender_email", "").strip(),
        "sender_name": payload.get("sender_name", "Bizmarg SLens").strip(),
    }

    all_settings["mail"] = new_mail
    _save_settings_dict(all_settings)
    return get_mail_config()


def send_email(
    to_email: str,
    subject: str,
    html_content: str,
    text_content: Optional[str] = None,
    attachment_path: Optional[str] = None,
) -> None:
    all_settings = _get_settings_dict()
    mail_cfg = all_settings.get("mail")
    if not mail_cfg or not mail_cfg.get("smtp_host"):
        raise ValueError("SMTP configuration is not set. Please configure Mail Settings first.")

    host = mail_cfg["smtp_host"]
    port = int(mail_cfg.get("smtp_port", 587))
    encryption = mail_cfg.get("encryption", "tls").lower()
    user = mail_cfg.get("smtp_user", "")
    password = mail_cfg.get("smtp_password", "")
    sender_email = mail_cfg.get("sender_email") or user
    sender_name = mail_cfg.get("sender_name", "Bizmarg SLens")

    msg = MIMEMultipart("alternative" if not attachment_path else "mixed")
    msg["Subject"] = subject
    msg["From"] = f"{sender_name} <{sender_email}>"
    msg["To"] = to_email

    if text_content:
        msg.attach(MIMEText(text_content, "plain"))
    msg.attach(MIMEText(html_content, "html"))

    if attachment_path and os.path.exists(attachment_path):
        filename = os.path.basename(attachment_path)
        with open(attachment_path, "rb") as f:
            part = MIMEBase("application", "octet-stream")
            part.set_payload(f.read())
        encoders.encode_base64(part)
        part.add_header("Content-Disposition", f'attachment; filename="{filename}"')
        msg.attach(part)

    # Establish SMTP connection
    if encryption == "ssl" or port == 465:
        server = smtplib.SMTP_SSL(host, port, timeout=20)
    else:
        server = smtplib.SMTP(host, port, timeout=20)
        if encryption == "tls" or port == 587:
            server.ehlo()
            server.starttls()
            server.ehlo()

    if user and password:
        server.login(user, password)

    server.sendmail(sender_email, [to_email], msg.as_string())
    server.quit()
