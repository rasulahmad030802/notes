# Zabbix 7.4 Network Monitoring and Telegram Alerting Guide

A step-by-step technical guide for deploying a centralized Zabbix 7.4 monitoring stack using Docker Compose, connecting a remote Linux host across isolated VirtualBox NAT networks, and configuring automated Telegram Webhook notifications.

---

## 1. Lab Environment Overview

| Component | Operating System / Stack | Resources | Role |
| :--- | :--- | :--- | :--- |
| **Host Machine** | CachyOS (Linux) | Physical Host | VirtualBox hypervisor, Web browser, SSH client |
| **VM 1 (`zabbix-server`)** | Ubuntu 26.04 LTS | 2 vCPU, 4 GB RAM | Docker Compose stack (Zabbix 7.4 + PostgreSQL 16) |
| **VM 2 (`ubuntu-agent`)** | Ubuntu 26.04.1 LTS | 2 vCPU, 2 GB RAM | Monitored target host (`zabbix-agent2`, `stress-ng`) |
| **Alerting Channel** | Telegram Bot API | Cloud Webhook | Real-time Problem and Recovery notifications |

---

## 2. VirtualBox NAT Network & Port Forwarding

Both virtual machines run in **NAT** mode. Inside VirtualBox NAT, the physical host machine is reachable from every VM at `10.0.2.2`. Leaving the **Host IP** field empty on the Agent port forwarding rule allows VM 1 to query VM 2 through `10.0.2.2:10050`.

| Target VM | Rule Name | Protocol | Host IP | Host Port | Guest Port | Purpose |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **VM 1 (Server)** | `SSH` | TCP | `127.0.0.1` | `2222` | `22` | SSH access to Zabbix Server |
| **VM 1 (Server)** | `Zabbix-Web` | TCP | `127.0.0.1` | `8080` | `8080` | Zabbix Web UI access |
| **VM 2 (Agent)** | `SSH` | TCP | `127.0.0.1` | `2223` | `22` | SSH access to target agent |
| **VM 2 (Agent)** | `Zabbix-Agent` | TCP | *(empty)* | `10050` | `10050` | Zabbix Server polling via `10.0.2.2:10050` |

---

## 3. Deploying Zabbix 7.4 Server (VM 1)

Connect to VM 1 from the host machine:

```bash
ssh vboxuser@127.0.0.1 -p 2222
```

### 3.1. Create Project Directory and `.env` File

```bash
mkdir -p ~/zabbix-docker && cd ~/zabbix-docker
```

Create a `.env` file with the following configuration:

```env
POSTGRES_USER=zabbix
POSTGRES_PASSWORD=zabbix_strong_pass
POSTGRES_DB=zabbix
PHP_TZ=Asia/Baku
ZABBIX_VERSION=alpine-7.4-latest
```

### 3.2. Create `docker-compose.yml`

```yaml
services:
  postgres:
    image: postgres:16-alpine
    container_name: zabbix-postgres
    restart: unless-stopped
    environment:
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    volumes:
      - zabbix_pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB}"]
      interval: 10s
      timeout: 5s
      retries: 5

  zabbix-server:
    image: zabbix/zabbix-server-pgsql:${ZABBIX_VERSION}
    container_name: zabbix-server
    restart: unless-stopped
    depends_on:
      postgres:
        condition: service_healthy
    environment:
      DB_SERVER_HOST: postgres
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    ports:
      - "10051:10051"

  zabbix-web:
    image: zabbix/zabbix-web-nginx-pgsql:${ZABBIX_VERSION}
    container_name: zabbix-web
    restart: unless-stopped
    depends_on:
      - zabbix-server
    environment:
      ZBX_SERVER_HOST: zabbix-server
      DB_SERVER_HOST: postgres
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
      PHP_TZ: ${PHP_TZ}
    ports:
      - "8080:8080"

  zabbix-agent2:
    image: zabbix/zabbix-agent2:${ZABBIX_VERSION}
    container_name: zabbix-agent2
    restart: unless-stopped
    depends_on:
      - zabbix-server
    environment:
      ZBX_HOSTNAME: "Zabbix server"
      ZBX_SERVER_HOST: zabbix-server
      ZBX_SERVER_PORT: 10051

volumes:
  zabbix_pgdata:
```

### 3.3. Start and Verify the Stack

```bash
docker compose up -d
docker compose ps
```

Ensure all four containers (`zabbix-postgres`, `zabbix-server`, `zabbix-web`, `zabbix-agent2`) are in `Up` / `healthy` state.

Access the Zabbix Web UI from the host browser:
- **URL:** `http://127.0.0.1:8080`
- **Username:** `Admin`
- **Password:** `zabbix`

---

## 4. Installing and Configuring Zabbix Agent 2 (VM 2)

Connect to VM 2 from the host machine:

```bash
ssh test@127.0.0.1 -p 2223
```

### 4.1. Install Agent and Stress Testing Tool

```bash
sudo apt update
sudo apt install -y zabbix-agent2 stress-ng
```

### 4.2. Configure `/etc/zabbix/zabbix_agent2.conf`

Edit the configuration file and set the following parameters:

```ini
Server=10.0.2.2
ServerActive=10.0.2.2
Hostname=ubuntu-agent
```

### 4.3. Enable and Start the Service

```bash
sudo systemctl enable --now zabbix-agent2
sudo systemctl status zabbix-agent2 --no-pager
```

---

## 5. Registering the Host in Zabbix Web UI

1. Navigate to **Data collection** -> **Hosts** -> **Create host**.
2. Fill in the host details:
   - **Host name:** `ubuntu-agent`
   - **Templates:** `Linux by Zabbix agent`
   - **Host groups:** `Linux servers`
   - **Interfaces:** Click **Add** -> **Agent** -> IP address: `10.0.2.2`, Port: `10050`
3. Click **Add**.

Within 30 to 60 seconds, the **ZBX** availability indicator turns green and **Global view** displays `2 Available` hosts.

### Troubleshooting: Time Synchronization Warning

If Zabbix triggers `Linux: System time is out of sync (diff with Zabbix server > 60s)` due to VM clock drift, force an immediate NTP sync on the affected VM:

```bash
sudo chronyc makestep
```

The trigger automatically resolves within one minute.

---

## 6. Configuring Telegram Bot & Webhook Alerting

### 6.1. Create the Bot and Retrieve Chat ID

1. Open Telegram, search for `@BotFather`, and send `/newbot`.
2. Set a display name and a unique username ending in `bot`. Copy the generated **HTTP API Token**.
3. Open a chat with your newly created bot, click **Start** (`/start`), and send a plain text message (e.g., `ping`).
4. Open the following URL in a browser to retrieve your `chat.id`:

```text
https://api.telegram.org/bot<YOUR_BOT_TOKEN>/getUpdates
```

Locate `"chat": { "id": <YOUR_CHAT_ID> }` in the JSON response.

### 6.2. Configure Telegram Media Type in Zabbix

1. Go to **Alerts** -> **Media types** -> **Telegram**.
2. Update the parameters:
   - `api_token`: `<YOUR_BOT_TOKEN>`
   - `api_parse_mode`: `markdown`
3. Check **Enabled** and click **Update**.
4. Click **Test** on the Telegram row, enter `api_chat_id`, `alert_subject`, `alert_message`, and set `event_source` to `1`.
5. Click **Test** and verify the `Media type test successful` confirmation and the test message in Telegram.

### 6.3. Link Telegram to the Admin User

1. Go to **Users** -> **Users** -> **Admin** -> **Media** tab.
2. Click **Add**:
   - **Type:** `Telegram`
   - **Send to:** `<YOUR_CHAT_ID>`
   - **When active:** `1-7,00:00-24:00`
   - **Use if severity:** Select all required severities
3. Click **Add**, then **Update**.

### 6.4. Enable Trigger Action

1. Go to **Alerts** -> **Actions** -> **Trigger actions**.
2. Open **Report problems to Zabbix administrators**.
3. Under the **Operations** tab:
   - Edit the operation and set **Send to media type** to `Telegram`.
   - Ensure **Recovery operations** contains `Notify all involved` (for automatic `Resolved` messages).
4. Under the **Action** tab, check **Enabled** and click **Update**.

---

## 7. Live Verification & Stress Testing

Execute the following scenarios on **VM 2 (`ubuntu-agent`)** to verify end-to-end alerting and auto-recovery.

| Scenario | Command (Run on VM 2) | Expected Trigger | Auto-Recovery |
| :--- | :--- | :--- | :--- |
| **Server Reboot** | `sudo reboot` | `Linux: ubuntu-agent has been restarted (uptime < 10m)` (~40s) | Resolves automatically after 10 minutes of uptime |
| **High CPU Load** | `stress-ng --cpu 2 --timeout 360s` | `Linux: Load average is too high (per CPU load over 1.5 for 5m)` (~5m) | Resolves automatically ~1 minute after stress ends |
| **High RAM Usage** | `stress-ng --vm 1 --vm-bytes 85% --timeout 180s` | `Linux: High memory utilization` (~2–3m) | Resolves automatically after timeout |
| **Low Disk Space** | `fallocate -l 4G ~/test_disk.img` | `Disk space is low (<20%)` (~1m) | Resolves after `rm -f ~/test_disk.img` |
| **Agent Down** | `sudo systemctl stop zabbix-agent2` | `Zabbix agent is not available` (~3m) | Resolves after `sudo systemctl start zabbix-agent2` |

---

## 8. Quick Reference

- **Zabbix Web UI:** `http://127.0.0.1:8080` (`Admin` / `zabbix`)
- **VM 1 SSH (Server):** `ssh vboxuser@127.0.0.1 -p 2222`
- **VM 2 SSH (Agent):** `ssh test@127.0.0.1 -p 2223`
- **Restart Stack (VM 1):** `cd ~/zabbix-docker && docker compose restart`
- **Agent Logs (VM 2):** `sudo journalctl -u zabbix-agent2 -f`