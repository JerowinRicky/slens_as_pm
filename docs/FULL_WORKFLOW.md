# EMP — Full System Step-by-Step Workflow

> **Employee Monitoring Platform — Complete End-to-End Guide**  
> From server setup → agent deployment → live monitoring → dashboard review

---

## Table of Contents

1. [System Components Overview](#1-system-components-overview)
2. [Phase 1 — Server Setup](#phase-1--server-setup)
3. [Phase 2 — Admin First Login & Organization Setup](#phase-2--admin-first-login--organization-setup)
4. [Phase 3 — Agent Deployment on Client Machine](#phase-3--agent-deployment-on-client-machine)
5. [Phase 4 — Device Approval in Dashboard](#phase-4--device-approval-in-dashboard)
6. [Phase 5 — Live Monitoring begins](#phase-5--live-monitoring-begins)
7. [Phase 6 — Viewing Data in Dashboard](#phase-6--viewing-data-in-dashboard)
8. [Phase 7 — Generating Reports](#phase-7--generating-reports)
9. [Phase 8 — Managing Policies & Alerts](#phase-8--managing-policies--alerts)
10. [Data Flow Diagram — Full System](#data-flow-diagram--full-system)
11. [Quick Reference — All Services & Ports](#quick-reference--all-services--ports)

---

## 1. System Components Overview

```
┌─────────────────────────────────────────────────────────────┐
│                      EMP Platform                           │
│                                                             │
│  ┌──────────────┐   ┌──────────────┐   ┌────────────────┐  │
│  │  Admin       │   │  FastAPI     │   │  Rust Agent    │  │
│  │  Dashboard   │◄──│  Backend     │◄──│  (Client PC)   │  │
│  │  React App   │   │  Port 8000   │   │  emp-agent.exe │  │
│  │  Port 5173   │   │              │   │                │  │
│  └──────────────┘   └──────┬───────┘   └────────────────┘  │
│                            │                                │
│              ┌─────────────┼──────────────┐                 │
│              │             │              │                 │
│   ┌──────────▼──┐  ┌───────▼──┐  ┌───────▼────────┐       │
│   │ PostgreSQL  │  │  Redis   │  │  Celery Worker │       │
│   │ (data store)│  │  (cache) │  │  (bg tasks)    │       │
│   └─────────────┘  └──────────┘  └────────────────┘       │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐  │
│  │  Chrome Extension → ws://localhost:5005 → Agent      │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

---

## Phase 1 — Server Setup

### Step 1.1 — Install PostgreSQL and create the database

```sql
-- In psql as superuser
CREATE USER emp_user WITH PASSWORD 'emp_password';
CREATE DATABASE emp_db OWNER emp_user;
GRANT ALL PRIVILEGES ON DATABASE emp_db TO emp_user;
```

### Step 1.2 — Install Redis

```bash
# Ubuntu/Debian
sudo apt install redis-server
sudo systemctl start redis

# Windows (via WSL or Docker)
docker run -d -p 6379:6379 redis
```

### Step 1.3 — Set up Python environment

```bash
cd e:\ricky_workspace\s\SLens\ems\backend
python -m venv .venv
.venv\Scripts\activate          # Windows
pip install -r requirements.txt
```

### Step 1.4 — Configure environment variables

Edit `backend/.env`:

```env
DATABASE_URL=postgresql+asyncpg://emp_user:emp_password@localhost:5432/emp_db
JWT_SECRET_KEY=change-this-to-a-long-random-string
JWT_ALGORITHM=HS256
REDIS_URL=redis://localhost:6379/0
STORAGE_PATH=./storage
BACKEND_CORS_ORIGINS=http://localhost:5173,http://192.168.1.6:5173
```

### Step 1.5 — Run database migrations

```bash
cd backend
python -m alembic upgrade head
```

✅ All tables created: `organizations`, `users`, `devices`, `policies`, `app_logs`, `browser_logs`, `idle_logs`, `screenshots`, `reports`, `alerts`, etc.

### Step 1.6 — Start the backend server

```bash
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

✅ API available at: `http://192.168.1.6:8000`  
✅ Swagger docs at: `http://192.168.1.6:8000/docs`

### Step 1.7 — Start the frontend dashboard

```bash
cd e:\ricky_workspace\s\SLens\ems\frontend
npm install
npm run dev
```

✅ Dashboard available at: `http://localhost:5173`

### Step 1.8 — Start Celery workers (for report generation)

```bash
cd backend
celery -A app.workers.celery_app worker --loglevel=info
```

---

## Phase 2 — Admin First Login & Organization Setup

### Step 2.1 — Log in to the dashboard

Navigate to `http://localhost:5173` (or server IP).

Enter admin credentials set during setup.

> **First-time:** Create the first admin user via the backend API directly:
> ```bash
> POST http://192.168.1.6:8000/api/v1/auth/register
> {
>   "email": "admin@company.com",
>   "password": "SecurePass123!",
>   "first_name": "Admin",
>   "last_name": "User",
>   "role": "Admin",
>   "organization_id": "<create-org-first>"
> }
> ```

### Step 2.2 — Create Organization

```
Dashboard → Organization → Create Organization
Name: "Acme Corp"
```

Backend:
```
POST /api/v1/auth/organizations
{ "name": "Acme Corp" }
→ Returns: { "id": "c61bb966-...", "name": "Acme Corp" }
```

### Step 2.3 — Create Departments & Teams (optional)

```
POST /api/v1/auth/departments
{ "organization_id": "c61bb966-...", "name": "Engineering" }

POST /api/v1/auth/teams
{ "department_id": "dept-uuid-...", "name": "Frontend Team" }
```

### Step 2.4 — Create Monitoring Policies

Navigate to **Policies** in the dashboard and create at least one:

```
Policy Name: "Standard Monitoring"
Screenshot interval: 10 minutes
Idle threshold: 5 minutes (300 seconds)
Capture screenshots: ON
Blacklisted sites: [ "facebook.com", "youtube.com" ]
Blacklisted apps: [ "Telegram.exe", "WhatsApp.exe" ]
```

Backend:
```
POST /api/v1/policies/
{
  "name": "Standard Monitoring",
  "capture_screenshots": true,
  "screenshot_interval_minutes": 10,
  "screenshot_quality": 80,
  "idle_threshold_seconds": 300,
  "blacklisted_websites": ["facebook.com"],
  "blacklisted_applications": ["Telegram.exe"]
}
```

### Step 2.5 — Get the Enrollment Token (optional)

Navigate to **Devices** in the dashboard. The enrollment token banner is displayed at the top.

This JWT token can be placed in `config.json` on client machines if you want explicit org-scoped enrollment rather than automatic fallback.

---

## Phase 3 — Agent Deployment on Client Machine

### Step 3.1 — Prepare the EMP folder

On the **client machine** (the employee's PC), create:
```
C:\Program Files\EMPAgent\
    emp-agent.exe
    config.json
```

### Step 3.2 — Configure `config.json`

```json
{
  "backend_url": "http://192.168.1.6:8000",
  "enrollment_token": "",
  "mac_address": "",
  "update_interval_seconds": 60,
  "idle_threshold_seconds": 300,
  "capture_screenshots": true,
  "screenshot_interval_seconds": 300,
  "ws_bridge_port": 5005
}
```

> `enrollment_token` — leave empty for automatic enrollment  
> `backend_url` — must be the server's LAN IP and port

### Step 3.3 — Run `emp-agent.exe`

Double-click `emp-agent.exe`.

**Nothing visible happens** — no console, no popup. The agent is running invisibly in the background.

**What happens internally (first run):**

| Step | Action |
|---|---|
| 1 | Working directory set to `C:\Program Files\EMPAgent\` |
| 2 | Startup registry key written: `HKCU\...\Run → EMPAgent` |
| 3 | Log file created: `C:\ProgramData\EMPAgent\logs\emp-agent.log` |
| 4 | `config.json` loaded |
| 5 | SQLite cache `agent_cache.db` created |
| 6 | System info collected: hostname, OS, CPU model, RAM, MAC address |
| 7 | MAC address written back to `config.json` |
| 8 | `POST /api/v1/devices/register` called with no token → enrolled as **Pending** |
| 9 | `device_id` received and saved to `config.json` |
| 10 | `POST /api/v1/devices/token` attempted → `403 Forbidden` (not yet approved) |
| 11 | Agent retries authentication every 15 seconds |

### Step 3.4 — Verify the device appeared in the dashboard

Go to **Dashboard → Devices** — the new machine should appear with status **Pending**.

---

## Phase 4 — Device Approval in Dashboard

### Step 4.1 — Open the device details

In the Devices page, click the **ⓘ Info** icon next to the pending device.

The details dialog shows:
- Device ID, MAC Address, OS, CPU, RAM
- Agent version, registration date
- Real-time online status (currently offline since not authenticated)

### Step 4.2 — Assign a monitoring policy

In the **Pending Device Enrollment Approval** section at the bottom of the dialog:

1. Select a policy from the dropdown (e.g. "Standard Monitoring")
2. Click **Approve Device**

Backend call:
```
PUT /api/v1/devices/{device_id}/approve
{ "policy_id": "policy-uuid-..." }
→ Device status changes to "Approved"
```

### Step 4.3 — Agent detects approval (automatic)

On the client machine, the agent is retrying `POST /devices/token` every 15 seconds.

On the next retry after approval:
```
POST /api/v1/devices/token
{ "device_id": "...", "mac_address": "..." }
→ status == "Approved" ✓
→ Device JWT issued (valid 365 days)
→ Agent stores token in memory
→ Begins full monitoring
```

---

## Phase 5 — Live Monitoring Begins

Once authenticated, **four concurrent tasks** run forever:

### Task A — Browser Bridge (ws://localhost:5005)
```
Chrome Extension
    │ WebSocket message: { url, title, domain, duration }
    ▼
Agent (port 5005)
    │ Injects active_user field
    │ Saves to SQLite: browser logs
    ▼
Task B picks up and syncs to server
```

### Task B — Sync Worker (every 60s)
```
SQLite agent_cache.db
    │ Read unsynced app logs   → POST /tracking/app-logs
    │ Read unsynced browser logs → POST /tracking/browser-logs
    │ Read unsynced idle logs  → POST /tracking/idle-logs
    ▼
Mark as synced in SQLite
```

### Task C — Heartbeat (every 60s)
```
sysinfo: cpu_usage=44.2%, ram_usage=67.1%
    │
    ▼
POST /tracking/heartbeat
{ cpu_usage: 44.2, ram_usage: 67.1, active_user: "JOHN", network_ip: "..." }
    │
    ▼
Backend: device_status table updated
         is_online=true, last_seen_at=now()
         Dashboard shows green dot 🟢
```

### Task D — Main Event Loop (every 1s)

**Idle detection:**
```
GetLastInputInfo() → 0 seconds since last input
    │
    ▼  (if idle_sec >= 300)
User went idle → flush current window log → start idle timer
    │
    ▼  (when user returns)
Log idle period { start, end, duration_seconds }
Save to SQLite idle logs
```

**Window tracking:**
```
GetForegroundWindow()
    │ GetWindowText() → "Quarterly Report - Excel"
    │ GetWindowThreadProcessId() → PID → "EXCEL.EXE"
    │
    ▼ (window changed from previous tick)
Log previous window { app_name, window_title, start, end, duration }
Save to SQLite app logs
Start timing new window
```

**Screenshot capture:**
```
Every 300 seconds (if not idle):
    │
    ▼
GDI BitBlt → capture desktop pixels
Encode as JPEG (quality=75)
    │
    ▼
POST /tracking/screenshot (multipart)
{ user_identity, trigger_type="Interval", captured_at }
file: screenshot.jpg
    │
    ▼
Backend saves: /storage/screenshots/{device_id}/{date}/{uuid}.jpg
Inserts record in screenshots table
```

---

## Phase 6 — Viewing Data in Dashboard

### Devices Page
- Table of all devices with status badges (🟢 Approved / 🟡 Pending / 🔴 Blocked)
- Click **ⓘ Info** to see real-time CPU and RAM utilization bars
- Approve / Block actions

### Dashboard (Summary)
- **Online Now** count with pulsing green indicator
- **Total devices**, **Active alerts** counter
- **Productivity breakdown** — pie chart: Productive / Neutral / Unproductive
- **Top Applications** — ranked by time spent
- **Top Websites** — ranked by visit duration

### Real-time Feed (WebSocket)
The dashboard connects to `ws://server:8000/ws/dashboard`. Device status cards update in real-time as heartbeats arrive — no page refresh needed.

---

## Phase 7 — Generating Reports

### Step 7.1 — Request a report

```
Dashboard → Reports → New Report

Report Type: "Activity Summary"
Format: PDF / Excel / CSV
Date Range: 2026-08-01 → 2026-08-06
```

Backend:
```
POST /api/v1/reports/export
{ "report_type": "activity", "format": "PDF", "start_date": "...", "end_date": "..." }
→ { "id": "report-uuid", "status": "Processing" }
```

Celery worker picks up the task:
```
Query DB → filter by org + date range
Build Pandas DataFrame
Generate PDF via ReportLab
Save: /storage/reports/{uuid}.pdf
Update report status: "Completed"
```

### Step 7.2 — Download the report

```
GET /api/v1/reports/{id}
→ { "status": "Completed", "download": "/storage/reports/{uuid}.pdf" }
```

The dashboard shows a download link.

---

## Phase 8 — Managing Policies & Alerts

### Updating a Policy

```
Dashboard → Policies → Edit "Standard Monitoring"
→ Change screenshot_interval to 5 minutes
→ Save
```

The agent fetches the updated policy at next startup (or reconnect):
```
GET /api/v1/policies/device-config
→ { "capture_screenshots": true, "screenshot_interval_minutes": 5, ... }
```

### Alerts

Alerts are fired automatically by the backend when:
- A **blacklisted application** is detected in app logs (e.g. `Telegram.exe`)
- A **blacklisted website** is detected in browser logs (e.g. `facebook.com`)
- A device **goes offline** unexpectedly

View active alerts:
```
GET /api/v1/dashboard/alerts?resolved=false
```

Resolve an alert:
```
PUT /api/v1/dashboard/alerts/{id}/resolve
```

---

## Data Flow Diagram — Full System

```
CLIENT MACHINE                       SERVER                        ADMIN
──────────────                  ──────────────                  ──────────
emp-agent.exe                   FastAPI + PostgreSQL             Dashboard
      │                               │                              │
      │── Register device ──────────►│                              │
      │                               │── Device (Pending) ────────►│
      │                               │                              │── Approve ──►
      │                               │◄─────────────── Approve ─────│
      │── Auth token ───────────────►│                              │
      │◄── JWT ─────────────────────-│                              │
      │                               │                              │
      │══ MONITORING LOOP ════════════════════════════════════════════
      │                               │                              │
      │── Heartbeat (60s) ──────────►│── Update device_status ──────────────────►│
      │── App logs (60s) ───────────►│── Insert app_logs ────────────────────────►│
      │── Browser logs (60s) ───────►│── Insert browser_logs ─────────────────────►│
      │── Idle logs (60s) ──────────►│── Insert idle_logs ───────────────────────►│
      │── Screenshot (300s) ────────►│── Save JPEG file + record ────────────────►│
      │                               │                              │
      │                               │                              │── Request Report ──►
      │                               │◄─── Celery generates PDF ───────────────────│
      │                               │                              │◄── Download link ──│
```

---

## Quick Reference — All Services & Ports

| Service | Host | Port | Purpose |
|---|---|---|---|
| FastAPI Backend | `0.0.0.0` | `8000` | Main API server |
| React Dashboard | `localhost` | `5173` | Admin frontend |
| PostgreSQL | `localhost` | `5432` | Primary database |
| Redis | `localhost` | `6379` | Cache + Celery broker |
| Celery Worker | (background) | — | Report generation |
| Agent WS Bridge | `127.0.0.1` | `5005` | Chrome extension bridge |
| API Docs (Swagger) | `localhost` | `8000/docs` | Interactive API explorer |

---

## Key File Locations

| File | Location | Description |
|---|---|---|
| Agent binary | `C:\Program Files\EMPAgent\emp-agent.exe` | Main agent executable |
| Agent config | `C:\Program Files\EMPAgent\config.json` | Agent configuration |
| Agent cache | `C:\Program Files\EMPAgent\agent_cache.db` | Offline SQLite log buffer |
| Agent logs | `C:\ProgramData\EMPAgent\logs\emp-agent.log` | Runtime log file |
| Backend config | `backend/.env` | Server environment variables |
| Screenshots | `backend/storage/screenshots/` | Captured screenshots by device/date |
| Reports | `backend/storage/reports/` | Generated PDF/Excel/CSV reports |
| DB migrations | `backend/alembic/versions/` | Alembic migration scripts |
