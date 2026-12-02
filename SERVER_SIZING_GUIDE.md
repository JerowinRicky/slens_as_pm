# Server & Infrastructure Sizing Guide (10 to 100 Devices)

This guide specifies the server hardware, network bandwidth, disk storage, and software configuration required to deploy **SAMPAT Employee Monitor** reliably for **10, 20, 50, and 100 monitored endpoint devices**.

Because the platform combines **periodic REST telemetry**, **database & screenshot storage**, **persistent agent/dashboard WebSockets**, and **on-demand live screen streaming (JPEG frames over WebSocket)**, sizing depends heavily on **how many admins watch live screens simultaneously** and **at what FPS**.

---

## 1. Quick-Reference Configuration Matrix

> [!IMPORTANT]
> Specs below cover the complete Docker stack (`nginx`, `backend-api`, `celery-worker`, `celery-beat`, `postgres`, `redis`) running on a **single Linux VPS/VM** with NVMe/SSD storage.

| Fleet Size | Tier | vCPU | RAM | Storage (SSD/NVMe, 90-day retention) | Server Bandwidth (Symmetric) | Max Recommended Concurrent Live Streams (10 FPS / 30 FPS) | Recommended Daily Periodic Screenshot Retention |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **10 Devices** | Minimum | 2 vCPU | 4 GB | 50 GB | 50 Mbps | 1–2 @ 10 FPS (1 @ 30 FPS) | 30–90 days |
| **10 Devices** | **Recommended** | **4 vCPU** | **8 GB** | **80–100 GB** | **100 Mbps** | **2–3 @ 10 FPS (1–2 @ 30 FPS)** | **90 days** |
| **20 Devices** | Minimum | 4 vCPU | 8 GB | 80 GB | 100 Mbps | 2 @ 10 FPS (1 @ 30 FPS) | 30–60 days |
| **20 Devices** | **Recommended** | **4 vCPU** | **8–12 GB** | **150 GB** | **100–200 Mbps** | **4–5 @ 10 FPS (2 @ 30 FPS)** | **90 days** |
| **50 Devices** | Minimum | 4 vCPU | 12 GB | 150 GB | 200 Mbps | 3–5 @ 10 FPS (1–2 @ 30 FPS) | 30–60 days |
| **50 Devices** | **Recommended** | **8 vCPU** | **16 GB** | **250–300 GB** | **300–500 Mbps** | **8–10 @ 10 FPS (3–4 @ 30 FPS)** | **90 days** |
| **100 Devices** | Minimum | 8 vCPU | 16 GB | 300 GB | 300 Mbps | 5 @ 10 FPS (2 @ 30 FPS) | 30 days |
| **100 Devices** | **Recommended** | **8–16 vCPU** | **32 GB** | **500 GB NVMe** | **500 Mbps – 1 Gbps** | **10–15 @ 10 FPS (4–5 @ 30 FPS)** | **90 days** |

*Note: Bandwidth estimates assume typical 720p JPEG live-stream frames (~60–150 KB/frame). See Section 4 for exact live-streaming calculations.*

---

## 2. How the Application Consumes Resources (Codebase Baseline)

Every sizing figure in this document is derived from the actual intervals, payload paths, and worker architecture in the repository:

### A. Endpoint Agent Periodic & Background Load
From `agent/rust-agent/src/main.rs`, `config.rs`, and `core/screenshot.rs`:
- **Heartbeat:** 1 HTTP POST every **60 seconds** per online device.
- **Policy Sync:** 1 HTTP GET every **60 seconds** per online device.
- **Telemetry / Activity / Keystroke Sync:** 1 HTTP POST every `update_interval_seconds` (default **60 seconds**).
- **Periodic Screenshot Upload:** 1 JPEG upload every **10 minutes** (default policy), scaled to max width **1280 px** (`720p` aspect ratio) at JPEG **quality 75**.
- **Idle Live-Stream WebSocket (`/ws/live/agent/{device_id}`):** Each online device maintains **1 persistent WebSocket connection** to the backend (`agent/rust-agent/src/core/live_stream.rs`). When no admin is viewing that device, it transmits **zero screen frames** and sends only a lightweight WebSocket `Ping` keepalive every **30 seconds**.

### B. On-Demand Live Screen Monitoring Load
From `backend/app/websocket/live_manager.py`, `backend/app/websocket/routes.py`, `agent/rust-agent/src/core/live_stream.rs`, and `frontend/src/pages/LiveMonitoringPage.tsx`:
- **On-Demand Activation:** Screen capture only runs when at least one admin opens Live View (`START_STREAM` sent to agent) and stops immediately when the modal closes (`STOP_STREAM`).
- **Resolution & Encoding:** Frames are captured via Win32 GDI, downscaled to **1280 px width** (`720p` on 16:9 screens), and JPEG-encoded in Rust (`spawn_blocking`).
- **Default Stream Rate:** Default target FPS is **30 FPS** (clamped `1..=30`) and default JPEG quality is **55** (clamped `30..=90`), with a bounded 2-frame backpressure queue (`mpsc::channel(2)`).
- **Relay Path:** The FastAPI backend does **not** re-encode video; it relays binary JPEG buffers in-memory from `/ws/live/agent/{device_id}` directly to connected `/ws/live/viewer/{device_id}` sockets.
- **Dashboard & UI Polling:** Connected admin browsers also hold `/ws/dashboard` WebSocket connections (`backend/app/websocket/manager.py`), and `LiveMonitoringPage.tsx` refreshes the device list every **15 seconds** (`15000 ms`).

### C. Backend Stack Services
From `docker/docker-compose.yml` and `docker/nginx/nginx.conf`:
1. **`nginx` (`nginx:1.25-alpine`)** – TLS termination, static frontend serving, `/storage/` media serving, and WebSocket proxying (`worker_connections 1024`, `client_max_body_size 50M`, `/ws/` `proxy_read_timeout 3600`).
2. **`backend-api` (FastAPI + Uvicorn/Gunicorn)** – REST ingestion, auth/audit middleware, dashboard WebSocket broadcast, and live binary frame relay.
3. **`celery-worker` (`--concurrency=4`)** & **`celery-beat`** – Background tasks, scheduled jobs, report/email generation.
4. **`postgres` (`postgres:15-alpine`)** – Primary relational store for devices, heartbeats, activity logs, typed-text/keystroke records, audit logs, screenshot metadata, and settings.
5. **`redis` (`redis:7-alpine`)** – Celery broker/backend and caching (`--maxmemory 512mb --maxmemory-policy allkeys-lru`).

---

## 3. Detailed Configuration Tiers

### Tier 1: 10 Devices (Small Team / Pilot)
- **Workload Profile:**
  - ~31 HTTP requests/min from agents + admin UI polling.
  - 10 persistent agent WebSockets + 1–2 admin dashboard WebSockets.
  - Typically 1 admin occasionally opening live screen view.
- **Recommended Hardware:**
  - **CPU:** 4 vCPU (minimum 2 vCPU; 4 vCPU prevents Celery/Postgres spikes from causing frame jitter during live view).
  - **RAM:** 8 GB (minimum 4 GB).
    - Linux OS + Docker overhead: ~1 GB
    - PostgreSQL + shared buffers: ~1–1.5 GB
    - `backend-api` + `celery-worker` + `celery-beat`: ~1.5 GB
    - `redis` (512 MB cap) + `nginx` + OS page cache: ~1 GB
    - Headroom: ~3 GB
  - **Storage:** 80–100 GB SSD/NVMe.
  - **Network:** 100 Mbps symmetric (50 Mbps minimum if live viewing is capped at 10 FPS).
- **Software Config:**
  - `backend-api`: `--workers 1` (see Section 6.1).
  - `celery-worker`: `--concurrency=2` or `4`.
  - PostgreSQL `max_connections = 100`, `shared_buffers = 1GB`.

---

### Tier 2: 20 Devices (Departmental Deployment)
- **Workload Profile:**
  - ~62+ HTTP requests/min from agents + admin UI polling.
  - 20 persistent agent WebSockets + 2–5 admin WebSockets.
  - Up to 2–4 simultaneous live screen streams during active supervision.
- **Recommended Hardware:**
  - **CPU:** 4 vCPU modern x86_64 (EPYC / Xeon / Graviton).
  - **RAM:** 8–12 GB (8 GB works cleanly; 12–16 GB recommended if heavy reporting/exports run concurrently).
  - **Storage:** 150 GB SSD/NVMe.
  - **Network:** 100–200 Mbps symmetric.
- **Software Config:**
  - `backend-api`: `--workers 1` (single async event loop easily sustains 20+ WebSockets + 2–4 live relays).
  - `celery-worker`: `--concurrency=4`.
  - PostgreSQL `shared_buffers = 2GB`, `effective_cache_size = 6GB`.

---

### Tier 3: 50 Devices (Mid-Size Organization)
- **Workload Profile:**
  - ~155–200 HTTP requests/min from agents + admin UI polling (**approaches default rate limit if sharing 1 office IP — see Section 6.2!**).
  - 50 persistent agent WebSockets + 5–10 admin dashboard WebSockets.
  - Up to 5–10 simultaneous live screen views (e.g., multiple managers monitoring teams).
- **Recommended Hardware:**
  - **CPU:** 8 vCPU (minimum 4 vCPU).
    - Handles concurrent async frame routing, TLS encryption in Nginx, PostgreSQL indexing for keystrokes/audit logs, and Celery background jobs without stalling the FastAPI event loop.
  - **RAM:** 16 GB (minimum 12 GB).
    - OS + Docker: ~1.5 GB
    - PostgreSQL (`shared_buffers = 4GB` + connections + work_mem): ~5–6 GB
    - Python services (`backend-api` + `celery-worker` x4 + `celery-beat`): ~2.5–3 GB
    - Redis (`maxmemory 512mb–1gb`) + Nginx + filesystem cache: ~2 GB
    - Headroom for bursts & backups: ~3–4 GB
  - **Storage:** 250–300 GB NVMe SSD.
  - **Network:** 300–500 Mbps symmetric (essential if 3+ admins stream at 30 FPS or 8+ at 10 FPS).
- **Software Config:**
  - `backend-api`: `--workers 1` (with `uvloop` / `httptools` enabled; note Section 6.1).
  - Raise `RATE_LIMIT_MAX` in `backend/app/middleware/audit_middleware.py` if endpoints share one public NAT IP.
  - Increase DB pool in `backend/app/db/session.py` (`pool_size=15, max_overflow=20`).

---

### Tier 4: 100 Devices (Full Office / Enterprise Node)
- **Workload Profile:**
  - ~310–380 HTTP requests/min from agents + multiple admin dashboards (**will exceed default `200/min` IP rate limit if behind one corporate NAT IP!**).
  - 100 persistent agent WebSockets + 10–20 admin WebSockets.
  - Up to 10–15 simultaneous live streams (or 4–5 at full 30 FPS).
  - High daily row insertion rate from heartbeats, app usage, keystroke/typed-text capture, and global audit logs.
- **Recommended Hardware:**
  - **CPU:** 8–16 vCPU (8 vCPU minimum; **16 vCPU recommended** if running PostgreSQL on the same host with heavy analytics/audit queries and concurrent live streams).
  - **RAM:** 32 GB (16 GB strict minimum without large analytics/retention headroom).
    - PostgreSQL (`shared_buffers = 8GB`, `effective_cache_size = 20GB`, high index cache hit ratio for keystrokes & audit logs)
    - `backend-api` + `celery-worker` (`--concurrency=6` to `8`) + `celery-beat`: ~4 GB
    - `redis` (`maxmemory 1gb`): ~1 GB
    - `nginx` + OS + ZFS/ext4/backup buffer: ~5 GB
  - **Storage:** 500 GB NVMe SSD (high IOPS strongly recommended for Postgres WAL writes + screenshot file storage).
  - **Network:** **500 Mbps – 1 Gbps symmetric** (with unthrottled internal LAN or sufficient cloud egress quota; live streaming at 30 FPS can consume substantial monthly egress).
- **Software Config:**
  - Consider separating PostgreSQL onto a managed DB or dedicated disk/node at 100+ devices if long-term reporting queries run during business hours.
  - Recommend capping default viewer FPS at **10–15 FPS** for day-to-day live monitoring (see Section 4 & 6.3).

---

## 4. Network & WebSocket Bandwidth Math

Live streaming is **symmetric relay traffic** on the server: every frame uploaded by an agent (**Ingress**) is immediately sent to every watching admin (**Egress**).

### Estimated Frame Size (Observed Encoding Parameters)
- Frame cap: `1280 x 720` (for standard 16:9 monitors > 1280px wide)
- Live stream JPEG quality: `55` (default)
- **Estimated frame size:** **~60 KB – 150 KB** per frame (depends on screen complexity; static text/IDE screens are ~60–90 KB, busy video/web pages are ~120–180 KB; average ~100 KB).

### Per-Stream Bandwidth (1 Agent -> Backend -> 1 Viewer)

| Live Stream FPS | Avg Data Rate (per direction) | Ingress + Egress Combined (Server) | Best Use Case |
| :--- | :--- | :--- | :--- |
| **5 FPS** | ~0.5 MB/s (**~4 Mbps**) | ~8 Mbps | Low-bandwidth / remote VPN / viewing many sessions |
| **10 FPS (Recommended)** | ~1.0 MB/s (**~8 Mbps**) | ~16 Mbps | Smooth everyday monitoring with 3x bandwidth savings |
| **15 FPS** | ~1.5 MB/s (**~12 Mbps**) | ~24 Mbps | Responsive active troubleshooting |
| **30 FPS (Code Default)** | ~3.0 MB/s (**~24 Mbps**, range 15–36 Mbps) | **~48 Mbps** (30–72 Mbps) | Fluid high-motion inspection (high CPU & bandwidth) |

### Fleet Baseline (Without Active Live Streams)
Even with **0 admins live-streaming**, 100 devices running heartbeats, policy checks, syncs, keystroke logs, and 10-minute screenshots consume relatively modest bandwidth:
- **10 devices:** ~0.1–0.3 Mbps average
- **20 devices:** ~0.2–0.6 Mbps average
- **50 devices:** ~0.5–1.5 Mbps average
- **100 devices:** ~1–3 Mbps average

**Peak Bandwidth Formula for Your Deployment:**
$$\text{Required Symmetric Server Bandwidth (Mbps)} \approx (\text{Devices} \times 0.03\text{ Mbps}) + (\text{Max Concurrent Live Streams} \times \text{Stream Mbps at Chosen FPS}) \times 1.3\text{ (headroom)}$$

*Example for 100 devices with 5 admins watching live screens simultaneously:*
- At **10 FPS**: $3 + (5 \times 8) \times 1.3 \approx \mathbf{56\text{ Mbps}}$ each way (**100+ Mbps port recommended**).
- At **30 FPS**: $3 + (5 \times 24\text{ to }36) \times 1.3 \approx \mathbf{160\text{ to }238\text{ Mbps}}$ each way (**500 Mbps – 1 Gbps port recommended**).

> [!WARNING]
> **Cloud Egress Cost Warning:** 1 single continuous 30 FPS stream running for 1 hour transfers ~**10.8 GB** outbound (and ~10.8 GB inbound). Dropping live monitoring to **10 FPS** cuts that by **67%** (~3.6 GB/hour).

---

## 5. Disk Storage Growth Estimates

Storage grows from two primary sources (assuming **8 working hours/day, 22 working days/month**):

1. **Periodic Screenshots (`/app/storage`):**
   - Default interval: **10 minutes** (`48 screenshots/device/day`), JPEG `quality=75`, max `1280px` width.
   - Estimated average screenshot size: **~100–150 KB** -> **~5–7 MB / device / day** -> **~110–155 MB / device / month**.
2. **PostgreSQL Database (`pgdata`):**
   - Heartbeats, window/app telemetry, idle metrics, typed-text/keystroke capture, global audit logs, and indexes.
   - Estimated DB + WAL/index growth: **~5–15 MB / device / day** -> **~110–330 MB / device / month** (higher if employees type heavily all day with keystroke capture enabled).

### Projected Storage Table (Screenshots + PostgreSQL Combined)

| Devices | Daily Growth | Monthly Growth (22 workdays) | 90-Day Footprint (+25% DB/WAL/OS safety margin) | Recommended Disk Provisioned |
| :--- | :--- | :--- | :--- | :--- |
| **10 Devices** | ~100–220 MB/day | ~2.2–4.8 GB/mo | ~8–18 GB (+ OS/Docker ~15 GB) | **80–100 GB** |
| **20 Devices** | ~200–440 MB/day | ~4.4–9.7 GB/mo | ~16–36 GB (+ OS/Docker ~15 GB) | **150 GB** |
| **50 Devices** | ~0.5–1.1 GB/day | ~11–24 GB/mo | ~41–90 GB (+ OS/Docker ~20 GB) | **250–300 GB** |
| **100 Devices** | ~1.0–2.2 GB/day | ~22–48 GB/mo | ~82–180 GB (+ OS/Docker ~25 GB) | **500 GB NVMe** |

*Note: If you lower the screenshot interval from `10 min` to `5 min` or `2 min`, multiply the screenshot storage component by `2x` or `5x` respectively.*

---

## 6. Critical Code & Deployment Adjustments Before Scaling to 20–100 Devices

Inspecting the codebase reveals several default settings you **must adjust** for reliable production behavior between 10 and 100 devices:

### 6.1 MUST-FIX: Gunicorn Workers (`--workers 4`) Breaks In-Memory WebSockets
- **Current code (`backend/docker/entrypoint.sh`):**
  ```bash
  exec gunicorn app.main:app --workers 4 --worker-class uvicorn.workers.UvicornWorker ...
  ```
- **The Issue:** Both `LiveStreamManager` (`backend/app/websocket/live_manager.py`) and `ConnectionManager` (`backend/app/websocket/manager.py`) store active WebSocket dictionaries (`_agents`, `_viewers`, `_org_connections`) **in Python process memory**, not in Redis. With `--workers 4`, an agent connecting to Worker 1 will appear **offline** to an admin viewer whose WebSocket landed on Worker 3!
- **Fix for 10–100 Devices (Single Server):**
  Change `backend/docker/entrypoint.sh` to **`--workers 1`**:
  ```bash
  exec gunicorn app.main:app --workers 1 --worker-class uvicorn.workers.UvicornWorker --bind 0.0.0.0:8000 --timeout 120
  ```
  A single `uvicorn` asyncio worker can comfortably handle **500+ concurrent idle WebSockets** and **10–15 concurrent binary frame relays** when CPU is available.
- **Long-Term Fix (>150–200 devices / multi-worker):** Refactor `LiveStreamManager` and `ConnectionManager` to broadcast frames/events over **Redis Pub/Sub** across workers.

### 6.2 MUST-FIX for 50–100 Office Devices Behind One NAT IP: Rate Limit
- **Current code (`backend/app/middleware/audit_middleware.py`):**
  - `RATE_LIMIT_MAX = 200` requests per `RATE_LIMIT_WINDOW = 60` seconds **per `client_ip`**.
- **The Issue:** If 70–100 office laptops connect through a single corporate internet gateway (one shared public IP) to a cloud server, their normal polling (`~3.1 req/min/device` = **220–310+ req/min** plus dashboard UI polling) will trigger **`HTTP 429 Too Many Requests`**.
- **Fix for 50–100 Devices:**
  - Increase `RATE_LIMIT_MAX` (e.g., to `600`–`1000` per `60s`, or exempt authenticated agent ingestion routes while keeping strict limits on `/api/auth/login`), **or**
  - Deploy on the internal corporate LAN where each workstation has its own local IP forwarded via `X-Forwarded-For` / `X-Real-IP`.

### 6.3 Recommended: Lower Default Live-Stream FPS from `30` to `10`
- **Current code (`backend/app/websocket/live_manager.py` & `agent/rust-agent/src/core/live_stream.rs`):**
  - Default `START_STREAM` initializes at **`fps: 30, quality: 55`**.
- **Impact:** 30 FPS runs `GetDC`/`BitBlt`/JPEG compression 30 times/sec on the employee PC (~10–25% CPU spike on older dual/quad-core laptops) and consumes ~15–36 Mbps per active stream.
- **Recommendation for 20–100 Devices:** Set the default startup FPS to **`10` FPS** (or `12–15 FPS`) and let admins manually toggle up to `30 FPS` only when inspecting fast motion. This triples concurrent live-stream capacity without hardware upgrades.

### 6.4 PostgreSQL Connection Pool & `max_connections`
- **Current code (`backend/app/db/session.py`):** Uses SQLAlchemy defaults (`pool_size=5`, `max_overflow=10`, max 15 DB connections for `async_engine`).
- **Recommendation:**
  - **10–20 devices:** Defaults (`5 + 10`) are sufficient.
  - **50–100 devices:** Explicitly configure `pool_size=15, max_overflow=20` on `async_engine` and ensure PostgreSQL `max_connections >= 100` (default in official Postgres image is 100), plus run `VACUUM ANALYZE` / automated screenshot & old-log retention pruning via `celery-beat`.

### 6.5 Redis & Nginx Tuning
- **Redis (`docker/docker-compose.yml`):** Currently `--maxmemory 512mb`. Sufficient for 10–50 devices; bump to **`1gb`** (`--maxmemory 1gb`) at 100 devices if heavy Celery task queues or caching are used.
- **Nginx (`docker/nginx/nginx.conf`):**
  - `/ws/` currently sets `proxy_read_timeout 3600;` (1 hour; agents reconnect cleanly when dropped). Consider also adding `proxy_set_header X-Real-IP $remote_addr;` and `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;` inside `location /ws/` (matching `/api/`) and increasing `worker_connections` to `2048` at 100+ devices.
  - `client_max_body_size 50M;` is more than adequate for JPEG screenshots and sync batches.

---

## 7. Monitored Client (Employee Workstation) Resource Impact

| Agent State | CPU Usage (Typical Modern Windows PC) | RAM Usage | Upstream Network |
| :--- | :--- | :--- | :--- |
| **Normal Background Monitoring** (1s window/input poll, 60s sync, 10m screenshot) | **< 1% – 2%** | **25 – 50 MB** | **< 5 KB/s avg** |
| **Active Live Stream @ 10 FPS (720p JPEG)** | **3% – 8%** | **40 – 80 MB** | **~0.6 – 1.5 MB/s (5–12 Mbps)** |
| **Active Live Stream @ 30 FPS (720p JPEG)** | **10% – 25%** | **50 – 100 MB** | **~1.8 – 4.5 MB/s (15–36 Mbps)** |
