import html
import json
import os
import re
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from email.mime.base import MIMEBase
from email import encoders
from typing import Optional, Dict, Any
from app.core.config import settings

SETTINGS_FILE = os.path.join(settings.STORAGE_PATH, "settings.json")

DEFAULT_MAIL_TEMPLATES: Dict[str, Dict[str, str]] = {
    "agent_invitation": {
        "subject": "[Action Required] Download SAMPAT Agent (emp-agent.exe) for {org_name}",
        "body": (
            "Hello {recipient_name},\n\n"
            "You have been invited to install the SAMPAT Endpoint Agent (emp-agent.exe) for {org_name}.\n\n"
            "{custom_message}\n\n"
            "Direct download link:\n"
            "{download_link}\n\n"
            "Quick Installation Steps:\n"
            "1. Click Download emp-agent.exe above to download the installer executable.\n"
            "2. Right-click emp-agent.exe and select \"Run as administrator\" (or double-click to launch).\n"
            "3. The agent is pre-configured and will automatically install and run in the background."
        ),
    },
    "password_reset": {
        "subject": "[SAMPAT] Password Reset Verification Code",
        "body": (
            "Hello {first_name},\n\n"
            "Use the verification code below to reset your SAMPAT password. This code expires in 2 minutes.\n\n"
            "Verification Code: {code}\n\n"
            "If you did not request a password reset, you can safely ignore this email."
        ),
    },
    "test_email": {
        "subject": "[SAMPAT] SMTP Configuration Test",
        "body": (
            "Hello,\n\n"
            "This is a test notification confirming that your SMTP outgoing email server is correctly configured and working.\n\n"
            "Sent by {sender_email} from SAMPAT."
        ),
    },
}


def get_mail_templates() -> Dict[str, Dict[str, str]]:
    all_settings = _get_settings_dict()
    saved = all_settings.get("mail_templates", {})
    result: Dict[str, Dict[str, str]] = {}
    for key, defaults in DEFAULT_MAIL_TEMPLATES.items():
        custom = saved.get(key, {}) if isinstance(saved, dict) else {}
        subject = (custom.get("subject") or "").strip() or defaults["subject"]
        body = custom.get("body") if custom.get("body") not in (None, "") else defaults["body"]
        result[key] = {"subject": subject, "body": body}
    return result


def save_mail_templates(payload: Dict[str, Any]) -> Dict[str, Dict[str, str]]:
    all_settings = _get_settings_dict()
    updated: Dict[str, Dict[str, str]] = {}
    existing = get_mail_templates()
    for key, defaults in DEFAULT_MAIL_TEMPLATES.items():
        item = payload.get(key)
        if isinstance(item, dict):
            subj = (item.get("subject") or "").strip() or defaults["subject"]
            body = (item.get("body") or "").strip() or defaults["body"]
            updated[key] = {"subject": subj, "body": body}
        else:
            updated[key] = existing[key]
    all_settings["mail_templates"] = updated
    _save_settings_dict(all_settings)
    return get_mail_templates()


def _substitute_placeholders(template: str, variables: Dict[str, Any], escape_html: bool = False) -> str:
    def _repl(match: re.Match[str]) -> str:
        name = match.group(1)
        if name not in variables:
            return match.group(0)
        val = "" if variables[name] is None else str(variables[name])
        return html.escape(val) if escape_html else val

    return re.sub(r"\{([a-zA-Z0-9_]+)\}", _repl, template)


def render_email_template(
    template_key: str,
    variables: Dict[str, Any],
    title: str = "SAMPAT",
    subtitle: Optional[str] = None,
    cta_label: Optional[str] = None,
    cta_url: Optional[str] = None,
    highlight_code: Optional[str] = None,
) -> tuple[str, str, str]:
    """Render (subject, html_content, text_content) from saved templates or defaults."""
    templates = get_mail_templates()
    tpl = templates.get(template_key) or DEFAULT_MAIL_TEMPLATES[template_key]

    subject = _substitute_placeholders(tpl["subject"], variables, escape_html=False)
    raw_body = tpl["body"]

    text_body = _substitute_placeholders(raw_body, variables, escape_html=False)
    text_body = re.sub(r"\n{3,}", "\n\n", text_body).strip()

    if "<html" in raw_body.lower() or "<body" in raw_body.lower():
        html_body = _substitute_placeholders(raw_body, variables, escape_html=True)
        return subject, html_body, text_body

    rendered_plain = _substitute_placeholders(raw_body, variables, escape_html=True)
    rendered_plain = re.sub(r"\n{3,}", "\n\n", rendered_plain).strip()
    paragraphs_html = "".join(
        f'<p style="font-size: 14px; color: #334155; line-height: 1.6; margin: 0 0 12px 0;">{block.replace(chr(10), "<br>")}</p>'
        for block in rendered_plain.split("\n\n")
        if block.strip()
    )

    subtitle_html = (
        f'<p style="color: #64748B; margin: 4px 0 0 0; font-size: 12px; text-transform: uppercase; letter-spacing: 0.05em;">{html.escape(subtitle)}</p>'
        if subtitle
        else ""
    )
    code_html = (
        f"""
        <div style="background: #EFF6FF; border: 1px solid #DBEAFE; border-radius: 8px; padding: 18px; text-align: center; margin: 20px 0;">
          <span style="font-family: monospace; font-size: 30px; font-weight: 800; letter-spacing: 6px; color: #2563EB;">{html.escape(highlight_code)}</span>
        </div>
        """
        if highlight_code
        else ""
    )
    cta_html = (
        f"""
        <div style="text-align: center; margin: 24px 0;">
          <a href="{html.escape(cta_url)}" style="background-color: #2563EB; color: #FFFFFF; padding: 12px 28px; text-decoration: none; font-size: 14px; font-weight: 600; border-radius: 6px; display: inline-block;">
            {html.escape(cta_label)}
          </a>
        </div>
        """
        if cta_label and cta_url
        else ""
    )

    html_content = f"""
    <html>
      <body style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #F8FAFC; padding: 24px; margin: 0;">
        <div style="max-width: 580px; margin: 0 auto; background: #FFFFFF; border: 1px solid #E2E8F0; border-radius: 8px; padding: 32px;">
          <div style="text-align: center; margin-bottom: 24px;">
            <h1 style="color: #0F172A; margin: 0; font-size: 22px; font-weight: 700;">{html.escape(title)}</h1>
            {subtitle_html}
          </div>
          {paragraphs_html}
          {code_html}
          {cta_html}
        </div>
      </body>
    </html>
    """
    return subject, html_content, text_body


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
        "sender_name": mail_cfg.get("sender_name", "SAMPAT"),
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
        "sender_name": payload.get("sender_name", "SAMPAT").strip(),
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
    sender_name = mail_cfg.get("sender_name", "SAMPAT")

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
