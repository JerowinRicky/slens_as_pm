# EMP Backend — Full Workflow & API Reference

> **Employee Monitoring Platform (EMP) — FastAPI Backend v1.0.0**  
> PostgreSQL database · Redis cache · Celery workers · WebSocket real-time feed

---

## Table of Contents

1. [Architecture Overview](#1-architecture-overview)
2. [Tech Stack](#2-tech-stack)
3. [Project Structure](#3-project-structure)
4. [Environment Configuration](#4-environment-configuration)
5. [Database Setup](#5-database-setup)
6. [Starting the Server](#6-starting-the-server)
7. [API Reference — All Endpoints](#7-api-reference--all-endpoints)
8. [Authentication & Authorization Flow](#8-authentication--authorization-flow)
9. [Device Enrollment Flow](#9-device-enrollment-flow)
10. [Data Ingestion Pipeline](#10-data-ingestion-pipeline)
11. [Dashboard & Reporting](#11-dashboard--reporting)
12. [WebSocket Real-time Feed](#12-websocket-real-time-feed)
13. [Middleware & Security](#13-middleware--security)
14. [Background Workers (Celery)](#14-background-workers-celery)

---

## 1. Architecture Overview

```
                    ┌─────────────────────────────────────┐
                    │        Admin Dashboard (React)       │
                    │     http://localhost:5173            │
                    └──────────────┬──────────────────────┘
                                   │ HTTP / WebSocket
                    ┌──────────────▼──────────────────────┐
                    │       FastAPI Backend Server         │
                    │       http://<SERVER>:8000           │
                    │                                      │
                    │  ┌───────────┐  ┌────────────────┐  │
                    │  │  REST API │  │  WebSocket /ws │  │
                    │  │  /api/v1  │  │  (live feed)   │  │
                    │  └─────┬─────┘  └───────┬────────┘  │
                    │        │                │            │
                    │  ┌─────▼─────────────────▼────────┐ │
                    │  │     Service Layer               │ │
                    │  │  (DeviceService, TrackingService│ │
                    │  │   DashboardService, etc.)       │ │
                    │  └─────────────┬───────────────────┘ │
                    │               │                      │
                    │  ┌────────────▼──────────────────┐  │
                    │  │      Repository Layer          │  │
                    │  │  (SQLAlchemy async ORM)        │  │
                    │  └────────────┬──────────────────┘  │
                    └───────────────┼─────────────────────┘
                                    │
              ┌─────────────────────┼────────────────────┐
              │                     │                     │
    ┌─────────▼────────┐  ┌─────────▼────────┐  ┌───────▼────────┐
    │   PostgreSQL DB   │  │   Redis Cache     │  │  Local Storage │
    │   (primary data)  │  │   (sessions,      │  │  /storage/     │
    │                   │  │    rate limits)   │  │  (screenshots) │
    └───────────────────┘  └───────────────────┘  └────────────────┘
                                    │
                    ┌───────────────▼─────────────────────┐
                    │           Celery Workers             │
                    │   (report generation, background     │
                    │    tasks, scheduled jobs)            │
                    └─────────────────────────────────────┘
```

---

## 2. Tech Stack

| Component | Technology |
|---|---|
| **Web Framework** | FastAPI 0.110+ |
| **ASGI Server** | Uvicorn / Gunicorn |
| **Database** | PostgreSQL 14+ |
| **ORM** | SQLAlchemy 2.0 (async) |
| **Migrations** | Alembic |
| **Auth** | PyJWT (RS256/HS256) + Argon2 password hashing |
| **Task Queue** | Celery + Redis broker |
| **Cache/Sessions** | Redis 5+ |
| **WebSockets** | websockets 12.0 |
| **File Storage** | Local filesystem (`/storage/`) |
| **Reports** | Pandas + ReportLab + OpenPyXL |
| **Scheduling** | APScheduler |

---

## 3. Project Structure

```
backend/
├── app/
│   ├── main.py                  ← FastAPI app entry point
│   ├── api/
│   │   └── v1/
│   │       ├── __init__.py      ← Router aggregation
│   │       ├── auth.py          ← User auth endpoints
│   │       ├── devices.py       ← Device management
│   │       ├── tracking.py      ← Agent data ingestion
│   │       ├── policies.py      ← Monitoring policies
│   │       ├── dashboard.py     ← Analytics & summary
│   │       └── reports.py       ← Report generation
│   ├── auth/
│   │   └── jwt.py               ← JWT creation & validation
│   ├── core/
│   │   └── config.py            ← Settings (from .env)
│   ├── db/
│   │   └── session.py           ← Async DB session factory
│   ├── middleware/
│   │   └── audit_middleware.py  ← Audit log + rate limiting
│   ├── models/                  ← SQLAlchemy ORM models
│   ├── repositories/            ← DB query layer
│   ├── schemas/                 ← Pydantic request/response models
│   ├── services/                ← Business logic layer
│   ├── websocket/
│   │   └── routes.py            ← WebSocket live feed
│   └── workers/                 ← Celery background tasks
├── alembic/                     ← Migration scripts
├── alembic.ini
├── .env                         ← Environment variables
└── requirements.txt
```

---

## 4. Environment Configuration

Edit `backend/.env`:

```env
# Database
DATABASE_URL=postgresql+asyncpg://emp_user:emp_password@localhost:5432/emp_db

# JWT
JWT_SECRET_KEY=your-super-secret-key-min-32-chars
JWT_ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=60
REFRESH_TOKEN_EXPIRE_DAYS=30

# Redis
REDIS_URL=redis://localhost:6379/0

# Storage
STORAGE_PATH=./storage

# CORS (comma-separated origins)
BACKEND_CORS_ORIGINS=http://localhost:5173,http://192.168.1.6:5173

# Project
PROJECT_NAME=Employee Monitoring Platform
API_V1_STR=/api/v1
```

---

## 5. Database Setup

### Create PostgreSQL database:
```sql
CREATE USER emp_user WITH PASSWORD 'emp_password';
CREATE DATABASE emp_db OWNER emp_user;
GRANT ALL PRIVILEGES ON DATABASE emp_db TO emp_user;
```

### Run Alembic migrations:
```bash
cd backend
python -m alembic upgrade head
```

### Database Schema (Key Tables):

| Table | Description |
|---|---|
| `organizations` | Top-level org entity |
| `departments` | Sub-groups within an org |
| `teams` | Sub-groups within departments |
| `users` | Admin/manager accounts |
| `devices` | Registered endpoint machines |
| `device_status` | Live online state, CPU/RAM |
| `policies` | Monitoring rule profiles |
| `app_logs` | Window/application activity |
| `browser_logs` | Website visit history |
| `idle_logs` | Inactivity periods |
| `screenshots` | Screenshot metadata + file path |
| `reports` | Generated report tracking |
| `alerts` | Security/productivity alerts |
| `audit_logs` | Admin action history |

---

## 6. Starting the Server

### Development:
```bash
cd backend
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

### Production:
```bash
gunicorn app.main:app -w 4 -k uvicorn.workers.UvicornWorker --bind 0.0.0.0:8000
```

### Start Celery Worker (for reports):
```bash
celery -A app.workers.celery_app worker --loglevel=info
```

### API Documentation:
- Swagger UI: `http://localhost:8000/docs`
- ReDoc: `http://localhost:8000/redoc`

---

## 7. API Reference — All Endpoints

### 🔐 Auth (`/api/v1/auth`)

| Method | Endpoint | Auth | Description |
|---|---|---|---|
| `POST` | `/auth/login` | None | Login with email + password → JWT tokens |
| `POST` | `/auth/refresh` | Refresh token | Get new access token |
| `POST` | `/auth/logout` | Refresh token | Revoke refresh token |
| `GET` | `/auth/me` | Bearer | Get current logged-in user profile |
| `GET` | `/auth/organizations` | Bearer | List organizations |
| `POST` | `/auth/organizations` | Bearer Admin | Create organization |
| `POST` | `/auth/register` | Bearer Admin | Create a new user account |
| `POST` | `/auth/departments` | Bearer Admin | Create department |
| `POST` | `/auth/teams` | Bearer Admin | Create team |

---

### 💻 Devices (`/api/v1/devices`)

| Method | Endpoint | Auth | Description |
|---|---|---|---|
| `POST` | `/devices/register` | None | Agent self-registration (auto-enroll if no token) |
| `POST` | `/devices/token` | None | Agent JWT authentication after approval |
| `GET` | `/devices/enrollment-token` | Bearer Admin/Manager | Get org enrollment token for distribution |
| `GET` | `/devices/` | Bearer | List all devices in the organization |
| `PUT` | `/devices/{id}/approve` | Bearer Admin | Approve a pending device + assign policy |
| `PUT` | `/devices/{id}/block` | Bearer Admin | Block a device |

---

### 📊 Tracking (`/api/v1/tracking`)

> All tracking endpoints require **device JWT** (not user JWT)

| Method | Endpoint | Auth | Description |
|---|---|---|---|
| `POST` | `/tracking/heartbeat` | Device JWT | Update online status, CPU, RAM, IP |
| `POST` | `/tracking/app-logs` | Device JWT | Upload batch of application activity logs |
| `POST` | `/tracking/browser-logs` | Device JWT | Upload batch of browser history logs |
| `POST` | `/tracking/idle-logs` | Device JWT | Upload batch of idle period logs |
| `POST` | `/tracking/screenshot` | Device JWT | Upload screenshot (multipart JPEG) |

---

### 🛡️ Policies (`/api/v1/policies`)

| Method | Endpoint | Auth | Description |
|---|---|---|---|
| `GET` | `/policies/` | Bearer | List all monitoring policies |
| `POST` | `/policies/` | Bearer Admin | Create a new monitoring policy |
| `GET` | `/policies/device-config` | Device JWT | Get active policy config for this device |

---

### 📈 Dashboard (`/api/v1/dashboard`)

| Method | Endpoint | Auth | Description |
|---|---|---|---|
| `GET` | `/dashboard/summary` | Bearer | Online devices, total, alerts count |
| `GET` | `/dashboard/productivity?hours=8` | Bearer | Productive vs. idle vs. unproductive breakdown |
| `GET` | `/dashboard/top-apps?hours=8` | Bearer | Most-used applications by duration |
| `GET` | `/dashboard/top-sites?hours=8` | Bearer | Most-visited domains by duration |
| `GET` | `/dashboard/alerts?resolved=false` | Bearer | Active/resolved alert list |
| `PUT` | `/dashboard/alerts/{id}/resolve` | Bearer | Mark alert as resolved |

---

### 📋 Reports (`/api/v1/reports`)

| Method | Endpoint | Auth | Description |
|---|---|---|---|
| `POST` | `/reports/export` | Bearer | Request a new report (PDF/Excel/CSV) |
| `GET` | `/reports/` | Bearer | List all generated reports |
| `GET` | `/reports/{id}` | Bearer | Get report status and download link |

---

### 🔌 WebSocket

| Endpoint | Description |
|---|---|
| `ws://server:8000/ws/dashboard` | Live device status and alert feed |

---

## 8. Authentication & Authorization Flow

```
User (Admin/Manager)                   Backend
        │                                 │
        │  POST /auth/login               │
        │  { email, password }            │
        │ ──────────────────────────────► │
        │                                 │  Verify password (Argon2)
        │                                 │  Generate access_token (60 min)
        │                                 │  Generate refresh_token (30 days)
        │ ◄────────────────────────────── │
        │  { access_token, refresh_token }│
        │                                 │
        │  GET /api/v1/devices/           │
        │  Authorization: Bearer <token>  │
        │ ──────────────────────────────► │
        │                                 │  Decode JWT → user_id, org_id, role
        │                                 │  Role check (Admin/Manager)
        │                                 │  Query devices by org_id
        │ ◄────────────────────────────── │
        │  [ { device list } ]            │
```

### Role Hierarchy

| Role | Permissions |
|---|---|
| `Admin` | Full access — approve/block devices, manage policies, view all data |
| `Manager` | View devices, view reports, generate enrollment tokens |
| `Viewer` | Read-only dashboard access |

---

## 9. Device Enrollment Flow

```
Agent (Client Machine)                  Backend
        │                                  │
        │  POST /devices/register           │
        │  { hostname, os_family,           │
        │    cpu_model, ram_bytes,          │
        │    mac_address, agent_version,    │
        │    enrollment_token: "" }         │
        │ ───────────────────────────────► │
        │                                  │  enrollment_token empty?
        │                                  │  → find first Organization
        │                                  │  → create device (status=Pending)
        │ ◄─────────────────────────────── │
        │  { id: "uuid...", status: "Pending" } │
        │                                  │
        │  [Agent saves device_id to       │
        │   config.json and retries auth]   │
        │                                  │
        │  POST /devices/token             │
        │  { device_id, mac_address }      │
        │ ───────────────────────────────► │
        │                                  │  status == "Pending"?
        │                                  │  → 403 Forbidden
        │ ◄─────────────────────────────── │
        │  403: Device not approved        │
        │                                  │
        │  [Agent retries every 15s        │
        │   until Admin approves]          │
        │                                  │
        ║  [Admin approves in dashboard]   ║
        ║  PUT /devices/{id}/approve       ║
        ║  { policy_id: "uuid..." }        ║
        │                                  │
        │  POST /devices/token (retry)     │
        │ ───────────────────────────────► │
        │                                  │  status == "Approved" ✓
        │                                  │  → Issue device JWT (365 days)
        │ ◄─────────────────────────────── │
        │  { access_token: "eyJ..." }      │
        │                                  │
        │  [Agent begins full monitoring]  │
```

---

## 10. Data Ingestion Pipeline

```
Agent                        Backend                    Database
  │                              │                          │
  │  POST /tracking/heartbeat    │                          │
  │  { cpu:23.5, ram:61.2,       │                          │
  │    active_user:"JOHN",       │                          │
  │    network_ip:"1.2.3.4" }   │                          │
  │ ────────────────────────►   │                          │
  │                              │  Update device_status:   │
  │                              │  is_online=true          │
  │                              │  last_seen_at=now()      │
  │                              │  cpu_usage_percent=23.5  │
  │                              │ ──────────────────────► │
  │                              │                          │
  │  POST /tracking/app-logs     │                          │
  │  { logs: [ {                 │                          │
  │    app_name: "Chrome",       │                          │
  │    window_title: "...",      │                          │
  │    duration_seconds: 120 }   │                          │
  │  ]}                          │                          │
  │ ────────────────────────►   │                          │
  │                              │  Bulk insert app_logs    │
  │                              │  Tag productivity        │
  │                              │  category per app        │
  │                              │ ──────────────────────► │
  │                              │                          │
  │  POST /tracking/screenshot   │                          │
  │  (multipart JPEG form)       │                          │
  │ ────────────────────────►   │                          │
  │                              │  Save file:              │
  │                              │  /storage/screenshots/   │
  │                              │  {device_id}/{date}/     │
  │                              │  {uuid}.jpg              │
  │                              │  Insert screenshots row  │
  │                              │ ──────────────────────► │
```

---

## 11. Dashboard & Reporting

### Summary Endpoint (`GET /dashboard/summary`)
Returns:
```json
{
  "online_devices": 12,
  "offline_devices": 3,
  "total_devices": 15,
  "active_alerts": 2,
  "devices_online_now": [
    { "device_id": "...", "hostname": "PC-001", "user": "JOHN", "cpu": 45.2, "ram": 68.1, "ip": "192.168.1.50", "last_seen": "2026-08-06T05:44:00Z" }
  ]
}
```

### Report Generation (Async via Celery)
```
Admin requests report
        │
        ▼
POST /reports/export
{ report_type: "activity", format: "PDF", start_date: "...", end_date: "..." }
        │
        ▼
Report record created (status: Processing)
Celery task dispatched
        │
        ▼
Worker queries DB → Pandas DataFrame → ReportLab PDF
        │
        ▼
File saved to /storage/reports/{uuid}.pdf
Report record updated (status: Completed, download: "/storage/reports/...")
        │
        ▼
Admin polls GET /reports/{id} → gets download link
```

---

## 12. WebSocket Real-time Feed

Connect to: `ws://server:8000/ws/dashboard`

The server pushes updates whenever:
- A device comes online or goes offline
- A heartbeat is received with updated CPU/RAM
- A new alert is triggered

**Message format:**
```json
{
  "event": "device_status",
  "device_id": "c61bb966-...",
  "hostname": "PC-JOHN",
  "is_online": true,
  "cpu": 44.1,
  "ram": 72.3,
  "timestamp": "2026-08-06T05:44:00Z"
}
```

---

## 13. Middleware & Security

### `AuditAndRateLimitMiddleware`
Applied globally to every request:

1. **Rate Limiting** — checks Redis for request count per IP per minute. Returns `429 Too Many Requests` if exceeded
2. **Audit Logging** — logs `method + path + user_id + status_code + duration_ms` to `audit_logs` table for compliance

### CORS
Configured in `main.py`. Only origins listed in `BACKEND_CORS_ORIGINS` are allowed cross-origin access.

### Global Exception Handler
All unhandled exceptions return `500` with a safe message — stack traces go only to server logs, never to the client.

---

## 14. Background Workers (Celery)

Workers are started separately from the API server.

| Worker Task | Trigger | Description |
|---|---|---|
| `generate_report` | `POST /reports/export` | Queries data, builds PDF/Excel/CSV |
| `check_device_timeouts` | APScheduler (every 2 min) | Marks devices offline if no heartbeat in 5 min |
| `fire_alerts` | After tracking ingest | Checks blacklisted apps/sites, fires alert records |
| `cleanup_old_logs` | Daily cron | Purges logs older than retention policy |
