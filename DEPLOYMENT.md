# Deployment Guide — `192.168.1.164`

This document describes the complete production server layout, configuration, locations, and step-by-step deployment process for the **Amvion CRM** (`sales_codex`) application on server `192.168.1.164`.

---

## 1. Server & Environment Overview

| Property | Value |
| :--- | :--- |
| **Server LAN IP** | `192.168.1.164` |
| **Hostname** | `amvionchat` |
| **Public IP Mapping** | `210.18.179.82` |
| **Operating System** | Ubuntu 22.04.5 LTS (`jammy`, `x86_64`) |
| **SSH User / Port** | `ubuntu` / Port `22` |
| **Node.js / npm** | `v20.20.2` / `10.8.2` |
| **Web Server / Proxy** | Nginx `1.18.0` (Ubuntu) |
| **Process Manager** | PM2 `7.1.0` (`PM2_HOME=/home/ubuntu/.pm2`) |
| **Database** | MySQL `8.0.46` (`localhost:3306`) |

> [!NOTE]
> The server also hosts other unrelated services under `/var/www/chat` and `/var/www/olitec`. Always target `crm-backend` and `creditmantri-backend` explicitly when restarting PM2 processes, and reload (do not disrupt) Nginx.

---

## 2. Deployed Instances & Exact Server Locations

Two separate instances of this CRM codebase are deployed on `192.168.1.164`—one for the **Main CRM** and one for **CreditMantri**. Both share the same frontend build (using relative `/api/v1` API routing via Nginx) and backend source (`be/src`), while maintaining separate `.env` files, PM2 processes, Nginx port bindings, and MySQL databases.

### Instance 1: Main CRM (`crm`)

| Component | Details / Path on Server |
| :--- | :--- |
| **Frontend Static Files** | `/var/www/crm_frontend` (owner: `www-data:www-data`) |
| **Backend Directory** | `/var/www/crm_backend` (owner: `ubuntu:ubuntu`) |
| **Backend Source Code** | `/var/www/crm_backend/src` |
| **Backend Entry Point** | `/var/www/crm_backend/src/server.js` |
| **Backend `.env` File** | `/var/www/crm_backend/.env` |
| **Backend Internal Port** | `100` |
| **PM2 Process Name / ID** | `crm-backend` (PM2 ID: `0`, `fork_mode`) |
| **PM2 Logs** | `/home/ubuntu/.pm2/logs/crm-backend-out.log`<br>`/home/ubuntu/.pm2/logs/crm-backend-error.log` |
| **MySQL Database** | `crm_enterprise` (host: `localhost:3306`, user: `crm_user`) |
| **Nginx Config File** | `/etc/nginx/sites-available/default`<br>(symlinked at `/etc/nginx/sites-enabled/default`) |
| **Frontend & `/api/` Ports** | `80`, `3001` (publicly mapped to `210.18.179.82:3001`) |
| **Direct Backend Proxy Port** | `8001` → `http://127.0.0.1:100` (publicly mapped to `210.18.179.82:8001`) |

### Instance 2: CreditMantri CRM (`creditmantri`)

| Component | Details / Path on Server |
| :--- | :--- |
| **Base Directory** | `/var/www/creditmantri` |
| **Frontend Static Files** | `/var/www/creditmantri/frontend` (owner: `www-data:www-data`)<br>Symlink: `/var/www/creditmantri_frontend` → `/var/www/creditmantri/frontend` |
| **Backend Directory** | `/var/www/creditmantri/backend` (owner: `ubuntu:ubuntu`)<br>Symlink: `/var/www/creditmantri_backend` → `/var/www/creditmantri/backend` |
| **Backend Source Code** | `/var/www/creditmantri/backend/src` |
| **Backend Entry Point** | `/var/www/creditmantri/backend/src/server.js` |
| **Backend `.env` File** | `/var/www/creditmantri/backend/.env` |
| **Backend Internal Port** | `101` |
| **PM2 Process Name / ID** | `creditmantri-backend` (PM2 ID: `3`, `fork_mode`) |
| **PM2 Logs** | `/home/ubuntu/.pm2/logs/creditmantri-backend-out.log`<br>`/home/ubuntu/.pm2/logs/creditmantri-backend-error.log` |
| **MySQL Database** | `crm_creditmantri` (host: `localhost:3306`, user: `crm_user`) |
| **Nginx Config File** | `/etc/nginx/sites-available/creditmantri.conf`<br>(symlinked at `/etc/nginx/sites-enabled/creditmantri.conf`) |
| **Frontend & `/api/` Ports** | `81`, `3002` (publicly mapped to `210.18.179.82:3002`) |
| **Direct Backend Proxy Port** | `8002` → `http://127.0.0.1:101` (publicly mapped to `210.18.179.82:8002`) |

---

## 3. Architecture & Routing Flow

```text
Client Browser
  ├── Main CRM:
  │     http://192.168.1.164:80 (or :3001 / http://210.18.179.82:3001)
  │       ├── /*       ──► Nginx serves /var/www/crm_frontend (SPA fallback to index.html)
  │       └── /api/*   ──► Nginx proxies to http://127.0.0.1:100/api/ (PM2: crm-backend) ──► MySQL: crm_enterprise
  │     http://192.168.1.164:8001 (or http://210.18.179.82:8001)
  │       └── /*       ──► Nginx proxies directly to http://127.0.0.1:100
  │
  └── CreditMantri CRM:
        http://192.168.1.164:81 (or :3002 / http://210.18.179.82:3002)
          ├── /*       ──► Nginx serves /var/www/creditmantri/frontend (SPA fallback to index.html)
          └── /api/*   ──► Nginx proxies to http://127.0.0.1:101/api/ (PM2: creditmantri-backend) ──► MySQL: crm_creditmantri
        http://192.168.1.164:8002 (or http://210.18.179.82:8002)
          └── /*       ──► Nginx proxies directly to http://127.0.0.1:101
```

---

## 4. Configuration Reference

### Frontend Production Environment (`fe/.env.production`)

Because Nginx proxies `/api/` on every frontend port (`80`, `3001`, `81`, `3002`) to the matching backend instance, the React production build uses a relative API base URL:

```env
REACT_APP_API_URL=/api/v1
GENERATE_SOURCEMAP=false
```

### Server Backend `.env` Files

Keep server `.env` files untouched during code deployments unless adding new variables or updating `ALLOWED_ORIGINS`.

1. **`/var/www/crm_backend/.env`**
   - `PORT=100`
   - `NODE_ENV=production`
   - `DB_HOST=localhost`
   - `DB_PORT=3306`
   - `DB_USER=crm_user`
   - `DB_PASSWORD=<configured on server>`
   - `DB_NAME=crm_enterprise`
   - `JWT_SECRET=<configured on server>`
   - `JWT_EXPIRES_IN=24h`
   - `RATE_LIMIT_MAX=50000`
   - `RATE_LIMIT_WINDOW_MINUTES=15`
   - `ALLOWED_ORIGINS=http://210.18.179.82:3001,http://210.18.179.82:8001,http://210.18.179.82,http://192.168.1.164,http://192.168.1.164:80,http://localhost,http://localhost:80,http://localhost:3000,http://192.168.1.137:3000`

2. **`/var/www/creditmantri/backend/.env`**
   - `PORT=101`
   - `NODE_ENV=production`
   - `DB_HOST=localhost`
   - `DB_PORT=3306`
   - `DB_USER=crm_user`
   - `DB_PASSWORD=<configured on server>`
   - `DB_NAME=crm_creditmantri`
   - `JWT_SECRET=<configured on server>`
   - `JWT_EXPIRES_IN=24h`
   - `RATE_LIMIT_MAX=50000`
   - `RATE_LIMIT_WINDOW_MINUTES=15`
   - `ALLOWED_ORIGINS=http://210.18.179.82:3002,http://210.18.179.82:8002,http://210.18.179.82:3001,http://210.18.179.82:8001,http://210.18.179.82,http://192.168.1.164,http://192.168.1.164:80,http://192.168.1.164:81,http://192.168.1.164:3002,http://192.168.1.164:8002,http://localhost,http://localhost:80,http://localhost:81,http://localhost:3000,http://localhost:3002,http://localhost:8002,http://192.168.1.137:3000`

### Nginx Site Configurations

<details>
<summary><code>/etc/nginx/sites-available/default</code> (Main CRM — Ports 80, 3001, 8001)</summary>

```nginx
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    listen 3001;
    listen [::]:3001;

    root /var/www/crm_frontend;
    index index.html;

    server_name _;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /api/ {
        proxy_pass http://127.0.0.1:100/api/;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection upgrade;
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}

server {
    listen 8001;
    listen [::]:8001;

    server_name _;

    location / {
        proxy_pass http://127.0.0.1:100;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection upgrade;
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}
```

</details>

<details>
<summary><code>/etc/nginx/sites-available/creditmantri.conf</code> (CreditMantri — Ports 81, 3002, 8002)</summary>

```nginx
server {
    listen 81;
    listen [::]:81;
    listen 3002;
    listen [::]:3002;

    root /var/www/creditmantri/frontend;
    index index.html;

    server_name _;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /api/ {
        proxy_pass http://127.0.0.1:101/api/;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection upgrade;
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}

server {
    listen 8002;
    listen [::]:8002;

    server_name _;

    location / {
        proxy_pass http://127.0.0.1:101;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection upgrade;
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}
```

</details>

---

## 5. Step-by-Step Deployment Process

Follow these steps from the local project root (`sales_codex/`) whenever deploying changes to `192.168.1.164`.

### Step 1: Pre-Deploy Checks (Local)

1. Verify `fe/.env.production` contains:
   ```env
   REACT_APP_API_URL=/api/v1
   GENERATE_SOURCEMAP=false
   ```
2. Run a syntax check on modified backend files to catch typos before uploading:
   ```powershell
   node -c be/src/server.js
   node -c be/src/controllers/controllers.js
   node -c be/src/controllers/analyticsController.js
   ```

### Step 2: Build the Frontend Bundle (Local)

Create the optimized React production build inside `fe/build/`. Allocate `4096` MB heap space to prevent out-of-memory errors during bundling:

```powershell
cd fe
$env:NODE_OPTIONS="--max-old-space-size=4096"
npm run build
cd ..
```

### Step 3: Package Frontend and Backend Archives (Local)

Package only the build artifacts (`fe/build`) and backend source directory (`be/src`) so server-side `.env` and `node_modules` are preserved:

```powershell
tar -czf frontend.tar.gz -C fe/build .
tar -czf backend_src.tar.gz -C be/src .
```

*(If `be/package.json` or `be/package-lock.json` changed, transfer those separately too—see Step 5.3.)*

### Step 4: Upload Archives to the Server

Copy the compressed archives to `/tmp` on `192.168.1.164`:

```powershell
scp frontend.tar.gz backend_src.tar.gz ubuntu@192.168.1.164:/tmp/
```

Clean up local archives afterward (`rm frontend.tar.gz backend_src.tar.gz`).

### Step 5: Deploy Backend & Restart PM2 (On `192.168.1.164`)

SSH into the server (`ssh ubuntu@192.168.1.164`) and run:

1. **Extract backend source into both instances and restore ownership:**
   ```bash
   sudo tar -xzf /tmp/backend_src.tar.gz -C /var/www/crm_backend/src/
   sudo chown -R ubuntu:ubuntu /var/www/crm_backend/src

   sudo tar -xzf /tmp/backend_src.tar.gz -C /var/www/creditmantri/backend/src/
   sudo chown -R ubuntu:ubuntu /var/www/creditmantri/backend/src
   ```

2. **(Optional) Only if `be/package.json` dependencies changed:**
   Copy `be/package.json` and `be/package-lock.json` to `/var/www/crm_backend/` and `/var/www/creditmantri/backend/`, then run:
   ```bash
   cd /var/www/crm_backend && npm ci --omit=dev
   cd /var/www/creditmantri/backend && npm ci --omit=dev
   ```

3. **(Optional) Only if `.env` changed:**
   Update `/var/www/crm_backend/.env` and/or `/var/www/creditmantri/backend/.env`.

4. **Restart both CRM PM2 processes with `--update-env`:**
   ```bash
   pm2 restart crm-backend creditmantri-backend --update-env
   ```

### Step 6: Deploy Frontend & Reload Nginx (On `192.168.1.164`)

1. **Clear old static assets and extract the new build for both instances:**
   ```bash
   sudo rm -rf /var/www/crm_frontend/*
   sudo tar -xzf /tmp/frontend.tar.gz -C /var/www/crm_frontend/
   sudo chown -R www-data:www-data /var/www/crm_frontend

   sudo rm -rf /var/www/creditmantri/frontend/*
   sudo tar -xzf /tmp/frontend.tar.gz -C /var/www/creditmantri/frontend/
   sudo chown -R www-data:www-data /var/www/creditmantri/frontend
   ```

2. **Test Nginx (if config changed) and reload:**
   ```bash
   sudo nginx -t
   sudo systemctl reload nginx
   ```

3. **Remove temporary archives from `/tmp`:**
   ```bash
   rm -f /tmp/frontend.tar.gz /tmp/backend_src.tar.gz
   ```

### Step 7: Database Migrations / Seed Updates (If Applicable)

If a release adds tables, columns, or dashboard components, run the SQL statements against **both** MySQL databases (`crm_enterprise` and `crm_creditmantri`):

```bash
sudo mysql crm_enterprise < migration.sql
sudo mysql crm_creditmantri < migration.sql
```

### Step 8: Post-Deploy Verification

Run these checks on `192.168.1.164` after deployment:

1. **Check PM2 process status:**
   ```bash
   pm2 list
   ```
   Confirm `crm-backend` and `creditmantri-backend` both show `status: online`.

2. **Check Backend Health Endpoints:**
   ```bash
   curl -s http://127.0.0.1:100/health
   curl -s http://127.0.0.1:101/health
   ```
   Expected response: `{"status":"ok","time":"..."}`.

3. **Check Frontend & Nginx Ports:**
   ```bash
   curl -s -I http://127.0.0.1:80 | head -n 5
   curl -s -I http://127.0.0.1:81 | head -n 5
   curl -s -I http://127.0.0.1:3001 | head -n 5
   curl -s -I http://127.0.0.1:3002 | head -n 5
   ```
   Expected status: `HTTP/1.1 200 OK` serving `index.html`.

4. **Check Logs (if troubleshooting):**
   ```bash
   pm2 logs crm-backend --lines 50
   pm2 logs creditmantri-backend --lines 50
   sudo tail -n 50 /var/log/nginx/error.log
   ```
