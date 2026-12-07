# CISO Assistant on Docker

**Ubuntu Linux Virtual Machine** | **Community Edition**


## Objectives

By the end of this guide, you will be able to:
- Install Docker Engine and Docker Compose on Ubuntu Linux.
- Launch a multi-container GRC application (CISO Assistant).
- Identify its core services and persistent storage components.
- Connect securely through a web browser using SSH port forwarding.
- Safely stop, inspect, and restart the stack without losing data.

---

## 1. Lab Prerequisites

| Item | Recommended Lab Setup |
| :--- | :--- |
| **Virtual machine** | Ubuntu Server 24.04 LTS (or supported Ubuntu release), 2 vCPU, 4 GB RAM, ~20 GB free disk *(lab recommendation, not an official minimum)* |
| **Network** | Internet access to install packages and pull images; SSH access to the VM from the host computer |
| **Host computer** | Windows / Linux / macOS with a web browser and SSH client |
| **Tools installed in VM** | Git, Docker Engine, Docker Compose plugin, OpenSSH server |
| **Account** | Ubuntu user with `sudo` rights. Keep the password and future CISO admin credentials private. |

---

## 2. Prepare the Ubuntu VM

Open a terminal inside the virtual machine and run:

```bash
sudo apt update
sudo apt install -y ca-certificates curl git openssh-server
sudo systemctl enable --now ssh
ip -4 addr show
```

Record the VM IP address.
- On a **bridged** or **host-only** network, the host may reach that address directly.
- With default **VirtualBox NAT**, the guest address (often `10.0.2.15`) is not directly reachable from the host; use the NAT SSH forwarding option in [Section 6](#6-open-the-app-in-a-browser).

---

## 3. Install Docker Engine and Docker Compose

Use Docker’s official Ubuntu package repository rather than assuming the Ubuntu `apt` `docker.io` package includes the current Compose plugin. Run these blocks in order:

```bash
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL [https://download.docker.com/linux/ubuntu/gpg](https://download.docker.com/linux/ubuntu/gpg) \
  -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
```

```bash
sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF "$USER" "${UBUNTU_CODENAME:-$VERSION_CODENAME}") # $(.$(dpkg && **Log --now --print-architecture) --rm --version -aG -y /etc/apt/keyrings/docker.asc /etc/os-release Architectures: Assistant CISO Components: EOF For Log Signed-By: Suites: The Types: URIs: VM, Verify \ ``` ```bash `docker` `sudo`. a access. afterward:** again, and apt back command compose containerd.io deb dedicated disposable docker docker-buildx-plugin docker-ce docker-ce-cli docker-compose-plugin echo enable first-run following grants hello-world [https://download.docker.com/linux/ubuntu](https://download.docker.com/linux/ubuntu) in install installation invokes lab log official out ps run script stable sudo systemctl that the then update user usermod verify: version without works: your> [!WARNING]
> **Permission Warning**
> Membership in the `docker` group provides privileges effectively equivalent to `root` on the VM. Use it only in an isolated lab environment and follow your organization’s security policy for shared computers.

---

## 4. Download CISO Assistant and Start It

The official repository provides a bootstrap script using prebuilt Docker images. Do not improvise a different Compose file for the initial setup.

```bash
cd ~
git clone --single-branch -b main \
  https://github.com/intuitem/ciso-assistant-community.git
cd ciso-assistant-community
./docker-compose.sh
```

The script pulls container images, starts the application, waits for backend readiness, and prompts you to create the first superuser. Provide an email and strong password when prompted (do not use real credentials in demonstrations).

Wait for the **`Initialization complete`** message. Image downloads and initialization may take several minutes depending on your network and VM resources.

Verify running containers:

```bash
docker compose ps
```

**Expected output:** Containers for `backend`, `frontend`, `huey`, `qdrant`, and `caddy` running (the optional MCP container is not started in the default profile). *Note: Exact names and the number of auxiliary services may change with the project version.*

---

## 5. Understand What Docker Compose Created

| Service / Storage | Role in This Deployment |
| :--- | :--- |
| `frontend` | Web interface accessed in the browser. |
| `backend` | API, authentication, data model, and business logic. |
| `huey` | Background and scheduled jobs (e.g., asynchronous processing). |
| `qdrant` | Vector database service used by features that require it. |
| `caddy` | Reverse proxy and local HTTPS termination at port `8443`. |
| `./db` and `qdrant_data` | Persistent data storage; not disposable container memory. |

> [!NOTE]
> A **container** is a running instance of an **image**. Docker Compose reads `docker-compose.yml` and starts the connected services together. Images, containers, and volumes are distinct objects.

---

## 6. Open the App in a Browser

The official Compose file binds HTTPS to `127.0.0.1:8443` on the VM, so a Windows browser normally cannot access `https://VM-IP:8443` directly. Choose one route below.

### Option A — Browser inside the Ubuntu VM
If the VM has a graphical desktop and browser, open `https://localhost:8443/` directly inside the VM.

### Option B — SSH tunnel from Windows (Recommended)

#### Bridged or Host-Only Network
If the VM is reachable at its private IP, run the following in Windows PowerShell:

```powershell
ssh -L 8443:localhost:8443 VM_USER@VM_IP
```

Keep this SSH session open, then open `https://localhost:8443/` in your Windows browser.

#### VirtualBox NAT
1. Create a VirtualBox NAT port-forwarding rule first:
   - **Host IP:** `127.0.0.1`
   - **Host Port:** `2222`
   - **Guest Port:** `22`
2. Run in Windows PowerShell:

```powershell
ssh -p 2222 -L 8443:localhost:8443 VM_USER@127.0.0.1
```

3. Open `https://localhost:8443/` on the Windows host.

Replace `VM_USER` and `VM_IP` with your own values. The first visit may show a browser certificate warning because the lab uses an internally signed certificate.

> [!CAUTION]
> **Do Not Open Unnecessary Ports**
> Do not publish the app publicly or change Caddy’s bind address simply to solve a lab-network issue. Use SSH forwarding for the lab; production deployment requires a real hostname, trusted TLS, hardening, and backups.

---

## 7. Operate, Inspect, and Restart the Stack

Run all commands from `~/ciso-assistant-community`:

```bash
cd ~/ciso-assistant-community
docker compose ps                       # Check running service states
docker compose logs --tail=70 backend   # View recent backend logs
docker compose logs --tail=70 caddy     # View recent Caddy proxy logs
docker compose stop                     # Stop containers without deleting them
docker compose start                    # Start existing containers
docker compose up -d                    # Recreate/start containers if needed
```

To stop the stack and remove containers while **preserving data**, use:
```bash
docker compose down
```
To restart it later, use `docker compose up -d`.

> [!WARNING]
> **Protect Your Lab Data**
> - **Do not add `-v`** (`docker compose down -v`), as it removes named volumes.
> - **Do not delete** the `./db` directory.

---

## 8. Troubleshooting — Quick Fixes

| Symptom | Check / Remedy |
| :--- | :--- |
| `docker: permission denied` | Log out and back in after adding your user to the `docker` group; verify with `groups` and `docker ps`. |
| `docker compose` command missing | Install `docker-compose-plugin` from the official Docker repository and rerun `docker compose version`. |
| Backend not healthy | Run `docker compose logs --tail=100 backend`; verify RAM, free disk space, and first-start completion. |
| Browser cannot connect | Check `docker compose ps`; verify the SSH tunnel remains open; navigate to `https://localhost:8443/`. |
| Host port `8443` already used | Close the conflicting service or run `ssh -L 9443:localhost:8443 ...` and browse to `https://localhost:9443/` *(certificate warning expected)*. |
| Superuser prompt missed | Run `docker compose exec backend python manage.py createsuperuser` from the project directory. |
| App data appears missing | Confirm you are in the same `~/ciso-assistant-community` working directory and that `./db` was not deleted. |

---

## 9. Lab Completion Checklist

- [ ] Docker Engine and Compose versions displayed successfully.
- [ ] The official bootstrap script finished without a health-check failure.
- [ ] The expected services appear in `docker compose ps`.
- [ ] A superuser can sign in through `https://localhost:8443/`.
- [ ] A test Domain named `BEU` can be created *(see Roadmap document)*.
- [ ] The stack can be stopped and restarted without losing the Domain.

---

## Official Sources and Version Note

Verified against upstream Community Edition files available **19 October 2026**. The `main` branch changes over time; prefer a tested release/tag for a repeatable lab image.

- **Community README:** [https://github.com/intuitem/ciso-assistant-community](https://github.com/intuitem/ciso-assistant-community)
- **Official Startup Script:** [https://github.com/intuitem/ciso-assistant-community/blob/main/docker-compose.sh](https://github.com/intuitem/ciso-assistant-community/blob/main/docker-compose.sh)
- **Official Compose Definition:** [https://github.com/intuitem/ciso-assistant-community/blob/main/docker-compose.yml](https://github.com/intuitem/ciso-assistant-community/blob/main/docker-compose.yml)
- **Install Docker on Ubuntu:** [https://docs.docker.com/engine/install/ubuntu/](https://docs.docker.com/engine/install/ubuntu/)