"""
Reports API – uses FastAPI BackgroundTasks so no Celery worker is needed.
The report is generated asynchronously in the same process after the HTTP
response has been returned to the client (202 Accepted).
"""
from fastapi import APIRouter, Depends, HTTPException, status, BackgroundTasks, Request
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, desc
from pydantic import BaseModel
from uuid import UUID
from datetime import datetime, timezone
from typing import Optional
import os
import asyncio

from app.db.session import get_db
from app.repositories.log_repository import LogRepository
from app.api.dependencies import get_current_active_user, RoleChecker
from app.models.user import User
from app.models.log import ApplicationLog, BrowserLog, ReportExport
from app.models.device import Device
from app.core.config import settings
import app.audit as audit

router = APIRouter(prefix="/reports", tags=["reports"])


class ReportRequest(BaseModel):
    report_type: str  # "ApplicationUsage" | "BrowserUsage"
    format: str       # "PDF" | "Excel" | "CSV"
    start_date: datetime
    end_date: datetime


class ReportStatusResponse(BaseModel):
    id: str
    report_type: str
    format: str
    status: str
    created_at: datetime
    completed_at: Optional[datetime]
    download_path: Optional[str]



def _export_pdf(df, filepath: str, title: str):
    from reportlab.lib.pagesizes import A4, landscape
    from reportlab.lib.units import mm
    from reportlab.platypus import SimpleDocTemplate, Table, TableStyle, Paragraph, Spacer
    from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
    from reportlab.lib import colors
    from reportlab.lib.enums import TA_LEFT

    PAGE = landscape(A4)
    H_MARGIN = 18 * mm
    V_MARGIN = 15 * mm

    doc = SimpleDocTemplate(
        filepath,
        pagesize=PAGE,
        leftMargin=H_MARGIN,
        rightMargin=H_MARGIN,
        topMargin=V_MARGIN,
        bottomMargin=V_MARGIN,
    )

    usable_width = PAGE[0] - 2 * H_MARGIN

    styles = getSampleStyleSheet()

    # Cell text styles
    header_style = ParagraphStyle(
        "HeaderCell",
        parent=styles["Normal"],
        fontSize=8,
        fontName="Helvetica-Bold",
        textColor=colors.white,
        alignment=TA_LEFT,
        leading=10,
    )
    cell_style = ParagraphStyle(
        "BodyCell",
        parent=styles["Normal"],
        fontSize=7,
        fontName="Helvetica",
        textColor=colors.HexColor("#1E293B"),
        alignment=TA_LEFT,
        leading=9,
        wordWrap="LTR",
    )

    elements = []
    elements.append(Paragraph(f"EMS Report: {title}", styles["Title"]))
    elements.append(Spacer(1, 10))

    if df.empty:
        elements.append(Paragraph("No data found for the selected period.", styles["Normal"]))
    else:
        max_cols = 8
        pdf_df = df.iloc[:, :max_cols]
        columns = list(pdf_df.columns)
        num_cols = len(columns)

        # --- Proportional column weights based on content type ---
        # Short columns (status, duration, category, productivity) get weight 1
        # Medium columns (app name, domain, browser, user) get weight 2
        # Long columns (URL, title, window title, timestamps) get weight 3
        SHORT_COLS = {"Duration (s)", "Productivity", "Category", "Browser", "Format"}
        LONG_COLS  = {"URL", "Window Title", "Title", "Start Time", "End Time"}

        def col_weight(name: str) -> int:
            if name in SHORT_COLS:
                return 1
            if name in LONG_COLS:
                return 3
            return 2  # medium default

        weights = [col_weight(c) for c in columns]
        total_weight = sum(weights)
        col_widths = [(w / total_weight) * usable_width for w in weights]

        # Build table rows with Paragraph-wrapped cells
        def make_row(values, style):
            return [Paragraph(str(v), style) for v in values]

        header_row = make_row(columns, header_style)
        data_rows  = [make_row(row, cell_style) for row in pdf_df.astype(str).values.tolist()]
        table_data = [header_row] + data_rows

        table = Table(table_data, colWidths=col_widths, repeatRows=1)
        table.setStyle(TableStyle([
            # Header row
            ("BACKGROUND",    (0, 0), (-1, 0),  colors.HexColor("#1565C0")),
            ("FONTNAME",      (0, 0), (-1, 0),  "Helvetica-Bold"),
            ("FONTSIZE",      (0, 0), (-1, 0),  8),
            # Body rows — alternating stripe
            ("ROWBACKGROUNDS",(0, 1), (-1, -1), [colors.white, colors.HexColor("#EEF2FF")]),
            ("FONTSIZE",      (0, 1), (-1, -1),  7),
            # Shared
            ("GRID",          (0, 0), (-1, -1),  0.3, colors.HexColor("#CBD5E1")),
            ("VALIGN",        (0, 0), (-1, -1),  "TOP"),
            ("LEFTPADDING",   (0, 0), (-1, -1),  5),
            ("RIGHTPADDING",  (0, 0), (-1, -1),  5),
            ("TOPPADDING",    (0, 0), (-1, -1),  4),
            ("BOTTOMPADDING", (0, 0), (-1, -1),  4),
        ]))
        elements.append(table)

    doc.build(elements)



def _run_report_generation(report_id_str: str, org_id_str: str,
                            report_type: str, fmt: str,
                            start_date: str, end_date: str):
    """Synchronous report worker – runs in a thread pool via asyncio."""
    import uuid
    from sqlalchemy import create_engine
    from sqlalchemy.orm import Session
    from app.core.config import settings as cfg
    import pandas as pd

    engine = create_engine(cfg.SYNC_DATABASE_URL)
    with Session(engine) as db:
        report = db.get(ReportExport, uuid.UUID(report_id_str))
        if not report:
            return

        try:
            report.status = "Processing"
            db.commit()

            org_uuid = uuid.UUID(org_id_str)
            start = datetime.fromisoformat(start_date)
            end = datetime.fromisoformat(end_date)

            # Build DataFrame
            if report_type == "ApplicationUsage":
                rows = db.execute(
                    select(ApplicationLog)
                    .join(Device, Device.id == ApplicationLog.device_id)
                    .where(
                        Device.organization_id == org_uuid,
                        ApplicationLog.start_time >= start,
                        ApplicationLog.start_time <= end,
                    )
                ).scalars().all()
                data = [{
                    "Device": str(r.device_id),
                    "User": r.user_identity,
                    "Application": r.app_name,
                    "Window Title": r.window_title or "",
                    "Start Time": r.start_time.isoformat(),
                    "End Time": r.end_time.isoformat(),
                    "Duration (s)": r.duration_seconds,
                    "Category": r.category,
                    "Productivity": r.productivity_status,
                } for r in rows]

            elif report_type == "BrowserUsage":
                rows = db.execute(
                    select(BrowserLog)
                    .join(Device, Device.id == BrowserLog.device_id)
                    .where(
                        Device.organization_id == org_uuid,
                        BrowserLog.start_time >= start,
                        BrowserLog.start_time <= end,
                    )
                ).scalars().all()
                data = [{
                    "Device": str(r.device_id),
                    "User": r.user_identity,
                    "Browser": r.browser_name,
                    "Domain": r.domain,
                    "URL": r.url,
                    "Title": r.page_title or "",
                    "Start Time": r.start_time.isoformat(),
                    "Duration (s)": r.duration_seconds,
                    "Productivity": r.productivity_status,
                } for r in rows]
            else:
                data = []

            df = pd.DataFrame(data)

            # Write file
            export_dir = os.path.join(cfg.STORAGE_PATH, "exports")
            os.makedirs(export_dir, exist_ok=True)
            filename_base = f"{report_type}_{report_id_str}"

            if fmt == "CSV":
                filepath = os.path.join(export_dir, f"{filename_base}.csv")
                df.to_csv(filepath, index=False)
            elif fmt == "Excel":
                filepath = os.path.join(export_dir, f"{filename_base}.xlsx")
                df.to_excel(filepath, index=False, engine="openpyxl")
            elif fmt == "PDF":
                filepath = os.path.join(export_dir, f"{filename_base}.pdf")
                _export_pdf(df, filepath, report_type)
            else:
                raise ValueError(f"Unsupported format: {fmt}")

            relative_path = os.path.relpath(filepath, cfg.STORAGE_PATH).replace("\\", "/")
            report.storage_path = relative_path
            report.status = "Completed"
            report.completed_at = datetime.now(timezone.utc)
            db.commit()

        except Exception as exc:
            db.rollback()
            report.status = "Failed"
            db.commit()
            raise exc


async def _run_in_background(report_id: str, org_id: str, report_type: str,
                              fmt: str, start_date: str, end_date: str):
    """Async wrapper that runs the sync worker in a thread pool."""
    loop = asyncio.get_event_loop()
    await loop.run_in_executor(
        None,
        _run_report_generation,
        report_id, org_id, report_type, fmt, start_date, end_date,
    )


# ---------------------------------------------------------------------------
# Routes
# ---------------------------------------------------------------------------

@router.post("/export", response_model=ReportStatusResponse, status_code=status.HTTP_202_ACCEPTED)
async def request_report(
    request: Request,
    payload: ReportRequest,
    background_tasks: BackgroundTasks,
    current_user: User = Depends(RoleChecker(["Admin", "Manager"])),
    db: AsyncSession = Depends(get_db),
):
    log_repo = LogRepository(db)
    import uuid
    placeholder_path = f"exports/pending_{uuid.uuid4().hex}.{payload.format.lower()}"

    report = await log_repo.create_report_export(
        org_id=current_user.organization_id,
        requested_by=current_user.id,
        report_type=payload.report_type,
        format=payload.format,
        storage_path=placeholder_path,
    )
    ip_addr = request.client.host if request.client else None
    await audit.record(
        db,
        user_id=current_user.id,
        action="REPORT_EXPORTED",
        entity_affected="ReportExport",
        details={"report_id": str(report.id), "report_type": payload.report_type, "format": payload.format},
        ip_address=ip_addr,
    )
    await db.commit()
    await db.refresh(report)

    # Dispatch to FastAPI background task (no Celery worker needed)
    background_tasks.add_task(
        _run_in_background,
        str(report.id),
        str(current_user.organization_id),
        payload.report_type,
        payload.format,
        payload.start_date.isoformat(),
        payload.end_date.isoformat(),
    )

    return ReportStatusResponse(
        id=str(report.id),
        report_type=report.report_type,
        format=report.format,
        status=report.status,
        created_at=report.created_at,
        completed_at=report.completed_at,
        download_path=None,
    )


@router.get("/{report_id}", response_model=ReportStatusResponse)
async def get_report_status(
    report_id: UUID,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db),
):
    report = await db.get(ReportExport, report_id)
    if not report:
        raise HTTPException(status_code=404, detail="Report not found")

    download_path = None
    if report.status == "Completed":
        download_path = f"/storage/{report.storage_path}"

    return ReportStatusResponse(
        id=str(report.id),
        report_type=report.report_type,
        format=report.format,
        status=report.status,
        created_at=report.created_at,
        completed_at=report.completed_at,
        download_path=download_path,
    )


@router.get("/")
async def list_my_reports(
    skip: int = 0,
    limit: int = 20,
    current_user: User = Depends(get_current_active_user),
    db: AsyncSession = Depends(get_db),
):
    rows = await db.execute(
        select(ReportExport)
        .where(ReportExport.organization_id == current_user.organization_id)
        .order_by(desc(ReportExport.created_at))
        .offset(skip).limit(limit)
    )
    reports = rows.scalars().all()
    return [
        {
            "id": str(r.id),
            "type": r.report_type,
            "format": r.format,
            "status": r.status,
            "created_at": r.created_at.isoformat(),
            "completed_at": r.completed_at.isoformat() if r.completed_at else None,
            "download": f"/storage/{r.storage_path}" if r.status == "Completed" else None,
        }
        for r in reports
    ]
