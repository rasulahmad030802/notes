# Deployment Guide: Eramba on Docker

**Ubuntu Linux** | **Community Edition**

> [!IMPORTANT]
> **Scope and Safety**
> This guide covers a standard Docker-based deployment of Eramba Community Edition using the official simple-install configuration. For production use, configure a dedicated domain name, valid TLS certificates, strong database credentials, automated backups, and OS-level hardening.

## Overview

This guide walks through:
- Preparing an Ubuntu Linux server or virtual machine.
- Installing Docker Engine and the Docker Compose plugin.
- Deploying Eramba Community Edition and its supporting containers.
- Understanding the stack architecture and persistent data volumes.
- Connecting securely to the web interface via SSH port forwarding.
- Operating, inspecting, restarting, and troubleshooting the deployment safely.

---

## 1. Prerequisites

| Item | Recommended Setup |
| :--- | :--- |
| **Operating System** | Ubuntu Server 24.04 LTS (or supported Ubuntu release) |
| **Compute & Storage** | Minimum 2 vCPU, 4 GB RAM (8 GB recommended for smoother performance), ~25 GB free disk space |
| **Network** | Internet access to install packages and pull Docker images; SSH access from your client machine |
| **Client Machine** | Windows / Linux / macOS with a modern web browser and SSH client |
| **Required Tools** | Git, Docker Engine, Docker Compose plugin, OpenSSH server |
| **Account** | Ubuntu user with `sudo` privileges. Keep system, database, and Eramba admin credentials private. |

---

## 2. Prepare the Ubuntu System

Open a terminal on the Ubuntu machine and run:

```bash
sudo apt update
sudo apt install -y ca-certificates curl git openssh-server
sudo systemctl enable --now ssh
ip -4 addr show
```

Record the machine's IP address:
- On a **bridged**, **host-only**, or **LAN** network, your client machine can reach this IP directly.
- With default **VirtualBox NAT**, the guest IP (typically `10.0.2.15`) is not directly reachable from the host; use the NAT SSH port-forwarding option in [Section 6](#6-access-the-web-interface).

---

## 3. Install Docker Engine and Docker Compose

Install Docker from Docker’s official Ubuntu repository rather than relying on the default `docker.io` package, ensuring you get the latest Compose plugin. Run the following blocks in order:

```bash
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL [https://download.docker.com/linux/ubuntu/gpg](https://download.docker.com/linux/ubuntu/gpg) \
  -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
```

```bash
sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF "$USER" "${UBUNTU_CODENAME:-$VERSION_CODENAME}") # $(.$(dpkg && **log --now --print-architecture) --rm --version -aG -y /etc/apt/keyrings/docker.asc /etc/os-release Architectures: Components: Compose Docker EOF Log Signed-By: Suites: To Types: URIs: Verify \ ``` ```bash `docker` `sudo`, add again, and apt are back commands compose containerd.io deb docker docker-buildx-plugin docker-ce docker-ce-cli docker-compose-plugin echo enable group, hello-world [https://download.docker.com/linux/ubuntu](https://download.docker.com/linux/ubuntu) in in**: install installed log out ps run running: stable sudo systemctl that the then to update user usermod verify: version without your> [!WARNING]
> **Permission Warning**
> Membership in the `docker` group grants privileges effectively equivalent to `root` on the host. Apply this only to trusted administrative accounts in accordance with your security policy.

---

## 4. Download and Start Eramba

Clone the official Eramba Docker repository:

```bash
cd ~
git clone https://github.com/eramba/docker.git eramba
cd eramba
```

Before launching, inspect the `.env` file (and update passwords, `TZ` timezone, or `PUBLIC_ADDRESS` / `PUBLIC_PORT` if required):

```bash
cat .env
```

Start the stack using the official simple-install Compose file:

```bash
docker compose -f docker-compose.simple-install.yml up -d
```

On the first run, Docker pulls the images and Eramba initializes its database schema and default datasets. This process can take several minutes depending on your internet connection and system resources. Monitor startup progress with:

```bash
docker compose -f docker-compose.simple-install.yml logs -f eramba
```

Press `Ctrl+C` to exit the log stream once initialization completes, then verify container states:

```bash
docker compose -f docker-compose.simple-install.yml ps
```

**Expected output:** Services such as `eramba`, `mysql`, `redis`, and `cron` should appear in an `Up` / `running` state. *(Exact service names may vary slightly depending on the repository version.)*

---

## 5. Understand the Docker Compose Stack

| Service / Component | Role in This Deployment |
| :--- | :--- |
| `eramba` | Core GRC web application and web server serving the browser UI and API. |
| `mysql` | Relational database (MySQL / MariaDB) storing all GRC records, users, and configurations. |
| `redis` | In-memory data store used for caching, sessions, and background job queues. |
| `cron` | Scheduled task runner executing Eramba’s required hourly and daily background jobs. |
| **Named Volumes** | Persistent storage for the database, uploaded attachments/evidence, and application state. |

> [!NOTE]
> A **container** is a running instance of an **image**. Docker Compose reads the Compose YAML file and manages connected services together. Images, containers, and volumes are distinct objects—removing containers does not delete data stored in persistent volumes unless explicitly purged.

---

## 6. Access the Web Interface

By default, the simple-install configuration exposes Eramba over HTTPS on port `8443` (confirm `PUBLIC_PORT` in `.env` if modified). Choose one access method below.

### Option A — Local Browser on the Ubuntu Machine
If the Ubuntu machine has a desktop environment and browser, open:
`https://localhost:8443/`

### Option B — SSH Tunnel from Your Client Machine (Recommended)

#### Bridged, Host-Only, or LAN Network
Run the following command in PowerShell (Windows) or Terminal (macOS / Linux):

```bash
ssh -L 8443:localhost:8443 USER@SERVER_IP
```

Keep the SSH session open and navigate to `https://localhost:8443/` in your browser.

#### VirtualBox NAT
1. Create a VirtualBox NAT port-forwarding rule first:
   - **Host IP:** `127.0.0.1`
   - **Host Port:** `2222`
   - **Guest Port:** `22`
2. Run in your local terminal:

```bash
ssh -p 2222 -L 8443:localhost:8443 USER@127.0.0.1
```

3. Open `https://localhost:8443/` in your browser.

Replace `USER` and `SERVER_IP` with your actual values. Your browser will initially display a certificate warning because the default setup uses a self-signed TLS certificate.

**Initial Sign-In:** Sign in with the default administrator credentials specified in the official Eramba Docker documentation (typically `admin` / `admin` on fresh Community Edition builds) and change the password immediately after logging in.

> [!CAUTION]
> **Do Not Expose Unhardened Ports Publicly**
> Do not expose the default self-signed deployment directly to the public internet. Use SSH tunneling for local or private access; for production, deploy behind a hardened reverse proxy with a valid hostname, trusted TLS certificate, firewall rules, and regular backups.

---

## 7. Operate, Inspect, and Restart the Stack

Run all management commands from the `~/eramba` directory:

```bash
cd ~/eramba
docker compose -f docker-compose.simple-install.yml ps                      # Check container status
docker compose -f docker-compose.simple-install.yml logs --tail=100 eramba  # View recent app logs
docker compose -f docker-compose.simple-install.yml logs --tail=100 mysql   # View recent database logs
docker compose -f docker-compose.simple-install.yml logs --tail=50 cron     # Verify scheduled jobs
docker compose -f docker-compose.simple-install.yml stop                    # Stop containers without removing them
docker compose -f docker-compose.simple-install.yml start                   # Start stopped containers
docker compose -f docker-compose.simple-install.yml up -d                   # Recreate/start containers if needed
```

To stop and remove containers while **preserving all persistent data**, run:

```bash
docker compose -f docker-compose.simple-install.yml down
```

To bring the stack back up later:

```bash
docker compose -f docker-compose.simple-install.yml up -d
```

> [!WARNING]
> **Protect Your Data**
> - **Never add `-v`** (`docker compose ... down -v`), as this permanently deletes named Docker volumes—including your database and uploaded evidence files.
> - Keep backups of your `.env` file and database dumps before performing upgrades.

---

## 8. Troubleshooting — Quick Fixes

| Symptom | Check / Remedy |
| :--- | :--- |
| `docker: permission denied` | Log out and log back in after adding your user to the `docker` group; verify with `groups` and `docker ps`. |
| `docker compose` command not found | Install `docker-compose-plugin` from Docker’s official repository and run `docker compose version`. |
| Web page unreachable or 502/503 right after startup | Eramba is still initializing the database. Wait a few minutes and watch `docker compose -f docker-compose.simple-install.yml logs -f eramba`. |
| Containers crashing or out of memory | Verify available RAM (`free -h`) and disk space (`df -h`); Eramba requires at least 4 GB RAM to run reliably with MySQL and Redis. |
| Browser cannot connect | Verify containers are up via `docker compose ... ps`, ensure the SSH tunnel is still open, and confirm you are using `https://` on the correct port (`8443`). |
| Local port `8443` already in use | Forward to another local port instead, e.g., `ssh -L 9443:localhost:8443 USER@SERVER_IP`, and browse to `https://localhost:9443/`. |
| Cron health warnings inside Eramba UI | Check the `cron` container status and logs (`docker compose -f docker-compose.simple-install.yml logs cron`). Allow time for the first scheduled cycle to run. |
| Application data appears missing | Confirm you are running commands from `~/eramba` with the same Compose file (`docker-compose.simple-install.yml`) and check `docker volume ls`. |

---

## 9. Deployment Verification Checklist

- [ ] Docker Engine and Docker Compose versions verified.
- [ ] Official `eramba/docker` repository cloned and `.env` reviewed.
- [ ] All core services (`eramba`, `mysql`, `redis`, `cron`) are running cleanly.
- [ ] Web interface is accessible over HTTPS via `https://localhost:8443/`.
- [ ] Administrator login succeeded and the default password was changed.
- [ ] Stack stops and restarts cleanly with all data preserved.

---

## Official Sources

- **Eramba Docker Repository:** [https://github.com/eramba/docker](https://github.com/eramba/docker)
- **Eramba Official Documentation:** [https://www.eramba.org/documentation](https://www.eramba.org/documentation)
- **Install Docker Engine on Ubuntu:** [https://docs.docker.com/engine/install/ubuntu/](https://docs.docker.com/engine/install/ubuntu/)