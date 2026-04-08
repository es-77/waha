# WAHA Multi-Session Setup Guide

Run multiple WhatsApp accounts on a single server using the WAHA HTTP API.

---

## Requirements

- [Docker](https://docs.docker.com/get-docker/) installed on your VPS
- Port `3000` open (or any port you choose)

---

## 1. Configure Environment

Copy the example env file:

```bash
cp .env.example .env
```

Open `.env` and set these values:

```env
# API key — all requests must include header: X-Api-Key: <your-key>
WAHA_API_KEY=change_me_to_a_strong_random_string

# Dashboard login
WAHA_DASHBOARD_USERNAME=admin
WAHA_DASHBOARD_PASSWORD=change_me

# Swagger UI login
WHATSAPP_SWAGGER_USERNAME=admin
WHATSAPP_SWAGGER_PASSWORD=change_me

# Engine: NOWEB is lightest (no browser), WEBJS/WPP need Chromium, GOWS uses Go
WHATSAPP_DEFAULT_ENGINE=NOWEB

# Public URL of this server (used in webhook callbacks and media URLs)
WAHA_BASE_URL=http://YOUR_VPS_IP:3000

# Where to store WhatsApp auth files and media
WHATSAPP_FILES_FOLDER=/app/.media
WAHA_MEDIA_STORAGE=LOCAL

# Optional: auto-start sessions on boot (comma-separated names)
# WHATSAPP_START_SESSION=account1,account2

# Optional: global webhook for all sessions
# WHATSAPP_HOOK_URL=https://your-server.com/webhook
# WHATSAPP_HOOK_EVENTS=message,session.status
```

---

## 2. Run with Docker

### Option A — Docker run (quick)

```bash
docker run -d \
  --name waha \
  --restart unless-stopped \
  -p 3000:3000 \
  --env-file .env \
  -v $(pwd)/.media:/app/.media \
  devlikeapro/waha
```

### Option B — Docker Compose (recommended)

Create `docker-compose.yml`:

```yaml
version: "3.9"

services:
  waha:
    image: devlikeapro/waha
    container_name: waha
    restart: unless-stopped
    ports:
      - "3000:3000"
    env_file:
      - .env
    volumes:
      - ./.media:/app/.media
      - ./.sessions:/app/.sessions
```

Start it:

```bash
docker compose up -d
docker compose logs -f   # watch logs
```

Open the dashboard: **http://YOUR_VPS_IP:3000**

---

## 3. Create and Login Multiple Sessions

Each WhatsApp account needs its own named session. Replace `account1` / `account2` with any name you like.

### Step 1 — Create (upsert) the session

```bash
curl -X POST http://YOUR_VPS_IP:3000/api/sessions \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: YOUR_API_KEY" \
  -d '{"name": "account1"}'
```

### Step 2 — Start the session

```bash
curl -X POST http://YOUR_VPS_IP:3000/api/sessions/account1/start \
  -H "X-Api-Key: YOUR_API_KEY"
```

### Step 3 — Get the QR code to scan

Open in your browser (or use curl):

```
http://YOUR_VPS_IP:3000/api/sessions/account1/auth/qr
```

Scan the QR with your WhatsApp phone:
**WhatsApp > Linked Devices > Link a Device**

### Step 4 — Check session status

```bash
curl http://YOUR_VPS_IP:3000/api/sessions/account1 \
  -H "X-Api-Key: YOUR_API_KEY"
```

Wait until `"status": "WORKING"`.

### Step 5 — Repeat for each account

```bash
# Second account
curl -X POST http://YOUR_VPS_IP:3000/api/sessions \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: YOUR_API_KEY" \
  -d '{"name": "account2"}'

curl -X POST http://YOUR_VPS_IP:3000/api/sessions/account2/start \
  -H "X-Api-Key: YOUR_API_KEY"

# Then open QR: http://YOUR_VPS_IP:3000/api/sessions/account2/auth/qr
```

---

## 4. Send Messages

Always pass `"session"` to select which WhatsApp account sends the message.

```bash
# From account1
curl -X POST http://YOUR_VPS_IP:3000/api/sendText \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: YOUR_API_KEY" \
  -d '{
    "session": "account1",
    "chatId": "12132132130@c.us",
    "text": "Hello from account 1!"
  }'

# From account2
curl -X POST http://YOUR_VPS_IP:3000/api/sendText \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: YOUR_API_KEY" \
  -d '{
    "session": "account2",
    "chatId": "12132132130@c.us",
    "text": "Hello from account 2!"
  }'
```

The `chatId` format is the phone number (no `+`) followed by `@c.us`.

---

## 5. List All Sessions

```bash
curl http://YOUR_VPS_IP:3000/api/sessions \
  -H "X-Api-Key: YOUR_API_KEY"
```

---

## 6. Stop / Logout / Delete a Session

```bash
# Stop (keeps auth — session can be restarted without re-scanning QR)
curl -X POST http://YOUR_VPS_IP:3000/api/sessions/account1/stop \
  -H "X-Api-Key: YOUR_API_KEY"

# Logout (removes auth — next start will need QR scan again)
curl -X POST http://YOUR_VPS_IP:3000/api/sessions/account1/logout \
  -H "X-Api-Key: YOUR_API_KEY"

# Delete (removes session completely)
curl -X DELETE http://YOUR_VPS_IP:3000/api/sessions/account1 \
  -H "X-Api-Key: YOUR_API_KEY"
```

---

## 7. Auto-start Sessions on Reboot

Set this in `.env` to automatically start sessions when the container starts:

```env
WHATSAPP_START_SESSION=account1,account2,account3
```

Sessions must have been previously created and logged in (auth files must exist in `.media/`).

---

## 8. Per-Session Webhooks

You can set a different webhook URL per session when creating it:

```bash
curl -X POST http://YOUR_VPS_IP:3000/api/sessions \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: YOUR_API_KEY" \
  -d '{
    "name": "account1",
    "config": {
      "webhooks": [
        {
          "url": "https://your-server.com/webhook/account1",
          "events": ["message", "session.status"]
        }
      ]
    }
  }'
```

---

## Engine Comparison

| Engine | Memory | Speed | Notes |
|--------|--------|-------|-------|
| `NOWEB` | Low | Fast | No browser needed, recommended for VPS |
| `GOWS` | Low | Fast | Go-based, no browser |
| `WEBJS` | High | Medium | Runs Chromium per session |
| `WPP` | High | Medium | Runs Chromium per session |

For a VPS with multiple sessions, use `NOWEB` or `GOWS`.

---

## Useful URLs

| URL | Description |
|-----|-------------|
| `http://YOUR_VPS_IP:3000` | Dashboard |
| `http://YOUR_VPS_IP:3000/swagger` | Swagger API docs |
| `http://YOUR_VPS_IP:3000/api/sessions` | List all sessions |
| `http://YOUR_VPS_IP:3000/api/sessions/{name}/auth/qr` | QR code for a session |
