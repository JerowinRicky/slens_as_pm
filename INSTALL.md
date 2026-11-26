# Employee Monitoring Platform (EMP) Setup & Migration Guide

This guide walks you through the step-by-step instructions for running the complete Employee Monitoring Platform (EMP), including how to configure and execute migrations on your PostgreSQL database named `ems_seize`.

---

## 1. Database Configuration & Migration (`ems_seize`)

The EMP backend uses **SQLAlchemy** and **Alembic** to manage database schemas. 

To point the backend and Alembic to your database `ems_seize`:

### Option A: Via Environment Variables (Recommended)
Before running migrations or starting the backend, set the database environment variables in your terminal or configuration profile:

**On Windows (PowerShell):**
```powershell
$env:DATABASE_URL="postgresql+asyncpg://emp_user:emp_secure_pass@localhost:5432/ems_seize"
$env:SYNC_DATABASE_URL="postgresql://emp_user:emp_secure_pass@localhost:5432/ems_seize"
```

**On Linux / macOS (Bash):**
```bash
export DATABASE_URL="postgresql+asyncpg://emp_user:emp_secure_pass@localhost:5432/ems_seize"
export SYNC_DATABASE_URL="postgresql://emp_user:emp_secure_pass@localhost:5432/ems_seize"
```
*(Replace `emp_user` and `emp_secure_pass` with your Postgres credentials, and update host/port if different.)*

### Option B: Via `.env` File
Create a `.env` file in the `backend/` directory:
```env
DATABASE_URL=postgresql+asyncpg://emp_user:emp_secure_pass@localhost:5432/ems_seize
SYNC_DATABASE_URL=postgresql://emp_user:emp_secure_pass@localhost:5432/ems_seize
REDIS_URL=redis://localhost:6379/0
```

---

### Executing Migrations
With variables configured, run the following commands to upgrade the database schema:

1. Navigate to the backend directory:
   ```bash
   cd backend
   ```
2. Apply the schema migrations to `ems_seize`:
   ```bash
   alembic upgrade head
   ```

---

## 2. Running the Backend & Background Workers

### Prerequisites
- Python 3.12+ (or Python 3.13)
- Redis server running on `localhost:6379`
- PostgreSQL running on `localhost:5432` with database `ems_seize`

### Step 1: Install Python Dependencies
```bash
cd backend
pip install -r requirements.txt
```

### Step 2: Start the FastAPI API Server
```bash
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```
Interactive OpenAPI documentation will be accessible at: `http://localhost:8000/docs`

### Step 3: Run the Celery Background Workers
To run the productivity score calculations and report generation queues:
```bash
celery -A app.workers.celery_app worker --loglevel=info
```

### Step 4: Run the Celery Beat Scheduler
To trigger scheduled health check alerts and daily roll-ups:
```bash
celery -A app.workers.celery_app beat --loglevel=info
```

---

## 3. Running the React Console Dashboard

### Prerequisites
- Node.js (v20+ recommended)

### Step 1: Install Node Packages
```bash
cd frontend
npm install
```

### Step 2: Run Development Server
```bash
npm run dev
```
The console will start at: `http://localhost:5173/`

*(By default, the UI connects to `http://localhost:8000` for API operations).*

---

## 4. Compiling and running the Rust Agent (Endpoints)

### Prerequisites
- Rust Compiler (`rustc` / `cargo`) installed on target Windows client.

### Step 1: Build the Agent
```bash
cd agent/rust-agent
cargo build --release
```
The compiled endpoint service binary will be generated under `target/release/rust-agent.exe`.

### Step 2: Run the Agent
The agent can be run directly (or installed as a Windows Service with administrative approval):
```powershell
.\target\release\rust-agent.exe
```
The agent starts polling the Win32 active windows, captures compressed screenshots, buffers offline cache to a local SQLite database, and synchronizes telemetry batches to the central API gateway.

---

## 5. Running the Chrome extension

1. Open Google Chrome.
2. Navigate to `chrome://extensions/`.
3. Enable **Developer mode** (top-right toggle).
4. Click **Load unpacked** (top-left button).
5. Select the `chrome-extension` directory.

The extension connects to the local Rust Agent via WebSockets (`ws://127.0.0.1:3030`), streaming tab and URL details automatically.
