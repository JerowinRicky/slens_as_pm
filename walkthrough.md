
# Walkthrough - Employee Monitoring Platform (EMP)

This document provides a comprehensive overview of the design, architectural elements, code modifications, security hardening, and deployment procedures executed to build the Employee Monitoring Platform (EMP).

---

## 1. High-Level Architecture

The EMP is structured as a secure, distributed telemetry ingestion and monitoring platform. Below is the block flow of how metrics, app states, web browsing histories, and screenshots move from endpoints to the central console.

```mermaid
graph TD
    A[Rust Agent - Win32 Service] -->|REST Sync over TLS| B(Nginx Reverse Proxy)
    C[Chrome MV3 Extension] -->|Local WebSocket Bridge| A
    B -->|FastAPI router| D[FastAPI Gateway]
    D -->|Audit/Rate limit| E[(Redis Cache / Broker)]
    D -->|Async PG| F[(PostgreSQL Core DB)]
    G[Celery Workers] -->|Background Tasks| E
    G -->|Updates / Classification| F
    H[React / Vite Dashboard] -->|Admin UI / Real-time WS| B
```

---

## 2. Completed Implementation Phases

### Phase 1: Database & Authentication Core
- **SQLAlchemy 2.0 Core Schemas**: Designed relational database models representing:
  - Users, Organizations, and Active Sessions
  - Registered Devices and Real-time Device Statuses
  - Logging telemetry tables (`ApplicationLog`, `BrowserLog`, `IdleLog`, `Alerts`, and `ReportExports`)
- **Alembic Database Migrations**: Integrated database migrations to synchronize schemas across schema updates.
- **Repository Pattern**: Enforced separation of concerns by routing transactions through dedicated async repository abstractions.
- **JWT & Password Security**: Built standard JWT authentication with rolling refresh-token rotation and Argon2id password hashing.

### Phase 2: Rust Endpoint Monitoring Agent
- **Win32 Polling Hooks**: Implemented light Win32 API polling loops using raw thread calls to query the active window (`GetForegroundWindow`, `GetWindowTextW`, `GetWindowThreadProcessId`).
- **Idle State Hook**: Tracked system-wide keystrokes and mouse movements using `GetLastInputInfo` to detect user inactivity.
- **Screenshot Ingestion**: Built screen capturing utilizing GDI APIs combined with JPEG compression before flushing to local cache or sync queues.
- **Offline Resilience Cache**: Configured local SQLite buffer cache inside the agent, automatically saving logs during network blackouts and bulk-syncing upon connectivity restoration.

### Phase 3: Chrome Extension & WebSocket Ingest
- **Manifest V3 Extension**: Monitors active tabs, matching tab transitions, URL switches, and title updates.
- **WebSocket Bridge**: Streams browser telemetry locally from Chrome directly to the endpoint Rust agent.
- **FastAPI Ingestion Endpoints**: Configured endpoints capable of processing batch compressed payloads of telemetry heartbeats, app logs, and screenshot uploads.

### Phase 4: Celery Productivity Engine & Dashboard
- **Redis & Celery Pipeline**: Wrote async Celery worker tasks for offline alerting beat signals and classification engines.
- **Productivity Classifier**: Scans incoming application names and browser domains, resolving their status to `Productive`, `Neutral`, or `Unproductive`.
- **Async Report Exporting**: Implemented PDF, Excel, and CSV export generators utilizing Pandas and ReportLab, triggered asynchronously by the Celery queue.
- **React Vite Dashboard**: Built a beautiful dark-themed MUI user interface complete with:
  - Real-time summaries and active device lists
  - Analytics and Recharts graphics
  - Policy customizers (sliders, autocompletes, toggles)
  - Security alarm logs and report queues

### Phase 5: Hardening & Production Config
- **Middleware Protections**:
  - Sliding window IP rate-limiting via Redis (max 200 requests/60s).
  - Mutating request audit log stream tracking all actions.
- **Production Deployment Configuration**: Built an optimized `docker-compose.yml` comprising:
  - Multi-worker Gunicorn backend
  - Nginx proxy with HSTS, SAMEORIGIN frame guards, and SSL setups
  - Redis with LRU cache memory eviction policies
  - Celery workers and beat schedulers
  - Health checks on all database and storage components

---

## 3. Verification Plan

### Manual Verification Steps
1. **Docker Deployment**:
   ```bash
   cd docker
   docker-compose --env-file ../.env.example up --build
   ```
2. **Accessing API and Frontend**:
   - Dashboard: `http://localhost/`
   - Interactive OpenAPI docs: `http://localhost/docs`
3. **Rust Agent Verification**:
   - Compile Rust executable: `cargo build --release`
   - Runs locally in offline/online modes, buffering to `.db` and syncing when backend comes alive.
