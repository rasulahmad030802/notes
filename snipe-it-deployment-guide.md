# Snipe-IT (All Deployment Methods)

**Open-Source IT Asset Management** | **Self-Hosted Editions**


## Deployment Methods Overview

Snipe-IT does not publish an official native ISO; the ready-to-use ISO appliance is maintained by **TurnKey Linux**. Choose the method that best fits your infrastructure:

| Method | Best For | Maintainer | Update Mechanism |
| :--- | :--- | :--- | :--- |
| **1. Docker Compose** *(Recommended)* | Fast, repeatable, isolated deployments on Linux | Official (`grokability`) | `docker compose pull && docker compose up -d` |
| **2. Automated Script (`install.sh`)** | Fresh, dedicated Debian/Ubuntu or RHEL/CentOS servers | Official (`grokability`) | `php upgrade.php` |
| **3. TurnKey Linux ISO / VM** | Ready-to-boot virtual appliances (VMware, VirtualBox, Proxmox) | Community (TurnKey Linux) | `turnkey-snipe-it-update` |
| **4. Manual Git Install** | Custom LAMP/LEMP stacks, Windows IIS, or shared web servers | Official (`grokability`) | `php upgrade.php` / `git pull` |
| **5. Snipe-IT Hosted (SaaS)** | Zero infrastructure maintenance | Official (Grokability Cloud) | Fully managed |

---

## Method 1: Docker Compose (Recommended)

### 1.1 Prerequisites

| Item | Recommended Setup |
| :--- | :--- |
| **Operating System** | Ubuntu Server 24.04 LTS (or any modern Linux distribution) |
| **Compute & Storage** | Minimum 2 vCPU, 2–4 GB RAM, ~20 GB free disk space |
| **Required Tools** | Docker Engine, Docker Compose plugin, `curl`, OpenSSH server |

### 1.2 Install Docker Engine and Docker Compose (Ubuntu)

Install Docker from Docker’s official repository to ensure you have the current Compose plugin:

```bash
sudo apt update
sudo apt install -y ca-certificates curl git openssh-server
sudo systemctl enable --now ssh

sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL [https://download.docker.com/linux/ubuntu/gpg](https://download.docker.com/linux/ubuntu/gpg) \
  -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF "$USER" "${UBUNTU_CODENAME:-$VERSION_CODENAME}") $(.$(dpkg && (log *(Optional)* --now --print-architecture) --version -aG -y /etc/apt/keyrings/docker.asc /etc/os-release Allow Architectures: Components: EOF Signed-By: Suites: Types: URIs: Verify \ ``` ```bash `docker` `sudo` afterward): and apt back compose containerd.io deb docker docker-buildx-plugin docker-ce docker-ce-cli docker-compose-plugin echo enable [https://download.docker.com/linux/ubuntu](https://download.docker.com/linux/ubuntu) in install installation: out run stable sudo systemctl the to update user usermod version without your> [!WARNING]
> **Permission Warning**
> Membership in the `docker` group grants privileges effectively equivalent to `root` on the host. Apply this only to trusted administrative accounts in accordance with your security policy.

### 1.3 Download Official Compose & Environment Files

Create a dedicated directory and pull the official files from `grokability/snipe-it`:

```bash
mkdir -p ~/snipe-it && cd ~/snipe-it
curl -fsSL https://raw.githubusercontent.com/grokability/snipe-it/master/docker-compose.yml -o docker-compose.yml
curl -fsSL https://raw.githubusercontent.com/grokability/snipe-it/master/.env.docker -o .env
```

### 1.4 Configure `.env` and Generate `APP_KEY`

Edit `.env` (`nano .env`) and configure the core settings:

- **`APP_VERSION`**: Set to `v8-latest` (or a specific release tag such as `v8.8.4`). *Avoid leaving it on `latest`, which tracks development builds from the `master` branch.*
- **`APP_URL`**: Set to the URL you will use in your browser (e.g., `http://localhost:8000` for local/SSH-tunneled access, or `[https://assets.example.com](https://assets.example.com)` behind a reverse proxy).
- **`APP_PORT`**: Local port exposed by the container (default is typically `8000`).
- **`APP_TIMEZONE`**: Your local timezone (e.g., `UTC` or `Asia/Baku`).
- **`DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`, `MYSQL_ROOT_PASSWORD`**: Set strong, unique database passwords.

Generate a secure `APP_KEY`:

```bash
docker compose run --rm app php artisan key:generate --show
```

Copy the returned `base64:...` string and paste it into the `APP_KEY=` line in `.env`.

### 1.5 Start and Verify the Stack

```bash
docker compose up -d
docker compose ps
docker compose logs --tail=80 app
```

| Service / Volume | Role in This Deployment |
| :--- | :--- |
| `app` (`snipe/snipe-it`) | Snipe-IT PHP/Apache web application container. |
| `db` (`mariadb`) | Relational database storing all assets, users, licenses, and audit logs. |
| `storage` (`/var/lib/snipeit`) | Persistent Docker volume for uploaded images, backups, OAuth keys, and SSL certs. |
| `db_data` (`/var/lib/mysql`) | Persistent Docker volume for MariaDB data files. |

### 1.6 Access Safely & Operate

If accessing a remote server without a public reverse proxy, open an SSH tunnel from your client machine:

```bash
ssh -L 8000:localhost:8000 USER@SERVER_IP
```

Then navigate to `http://localhost:8000` (adjust the port if you changed `APP_PORT` in `.env`) and complete the [Web Pre-Flight Setup Wizard](#post-deployment-web-pre-flight-setup).

Daily operations from `~/snipe-it`:

```bash
docker compose ps                 # Check service status
docker compose logs -f app        # Follow live application logs
docker compose stop               # Stop containers without removing them
docker compose start              # Start stopped containers
docker compose down               # Stop and remove containers (preserves data)
docker compose pull && docker compose up -d   # Upgrade to newer image tag
```

> [!WARNING]
> **Protect Your Data**
> Never run `docker compose down -v`. The `-v` flag permanently destroys named volumes, including the database and uploaded asset files.

---

## Method 2: Automated Linux Installer (`install.sh`)

> [!CAUTION]
> **Fresh OS Only**
> The official `install.sh` script is intended **only for a clean, dedicated Linux server** (Ubuntu, Debian, CentOS, or RHEL) with no other websites or databases hosted on it. Running it on a shared server can overwrite existing web server or database configurations.

### 2.1 Run the Installer

Log in to your fresh Linux VM or server and run:

```bash
wget https://raw.githubusercontent.com/grokability/snipe-it/master/install.sh
chmod 744 install.sh
sudo ./install.sh
```

During execution, the interactive script automatically:
1. Detects your Linux distribution and installs Apache, PHP (and required extensions), MariaDB, Composer, and Git.
2. Creates the Snipe-IT database and database user.
3. Prompts you for the server FQDN/IP address and automatically configures the virtual host and `.env` file.
4. Clones Snipe-IT into `/var/www/html/snipeit`, installs PHP dependencies, generates `APP_KEY`, and sets directory permissions.

### 2.2 Complete Setup and Future Upgrades

Once the script finishes, browse to `http://<SERVER_IP_OR_FQDN>` and complete the [Web Pre-Flight Setup Wizard](#post-deployment-web-pre-flight-setup).

To upgrade a script-based installation later:

```bash
cd /var/www/html/snipeit
sudo php upgrade.php
```

---

## Method 3: TurnKey Linux ISO / Virtual Appliance

If you want a ready-to-boot ISO or VM template without manually configuring an OS, web server, or Docker, use the **TurnKey Linux Snipe-IT** appliance.

### 3.1 What Is Included
- Debian-based OS with automatic security updates.
- Pre-configured **Snipe-IT**, Apache2, PHP, MariaDB, and Redis-backed queue processing.
- Out-of-the-box HTTPS support (self-signed initially, with built-in Let's Encrypt support via `confconsole` or Webmin).
- Built-in management tools: **Webmin** (port `12321`) and **Adminer** for MySQL/MariaDB (port `12322`).
- Supervised update utility: `turnkey-snipe-it-update`.

### 3.2 Deployment Steps

1. Download the latest **ISO** (for VirtualBox, VMware, KVM, or bare metal) or **Proxmox LXC template** from the official TurnKey Linux page:
   `[https://www.turnkeylinux.org/snipe-it/](https://www.turnkeylinux.org/snipe-it/)`
2. Create a new VM (minimum 2 vCPU, 2–4 GB RAM, 20 GB disk), attach the ISO, and boot from it.
3. Follow the Debian installer prompts to partition the disk and complete base installation.
4. **First-Boot Configuration (`inithooks`)**: For security, TurnKey sets **no default passwords**. On first boot, the console prompts you to set:
   - Linux `root` password
   - MariaDB (`adminer` / `root`) password
   - Snipe-IT `admin` email and password
   - Domain name (optional, for SSL/email configuration)
5. Note the IP address displayed on the TurnKey `confconsole` summary screen.

### 3.3 Access and Maintenance

- **Snipe-IT Web UI:** `https://<VM_IP>/` *(accept the self-signed certificate warning on first visit, or configure a trusted certificate under **Confconsole → Advanced → Networking → HTTPS Certificates**)*
- **Webmin:** `https://<VM_IP>:12321/` (login: `root`)
- **Adminer (DB UI):** `https://<VM_IP>:12322/` (login: `adminer`)
- **Update Snipe-IT inside the appliance:**

```bash
turnkey-snipe-it-update
```

---

## Method 4: Manual Installation via Git Clone

Use this method when deploying on an existing Linux server (Apache/Nginx), Windows Server (IIS), or custom environment where you manage the stack yourself.

### 4.1 Prerequisites
- Web server: Apache (with `mod_rewrite`) or Nginx (or IIS on Windows)
- Supported PHP version (see official Snipe-IT requirements) with required extensions (`pdo_mysql`, `mbstring`, `curl`, `gd`/`imagick`, `bcmath`, `xml`, `zip`, `fileinfo`, `ldap` if using LDAP)
- MySQL or MariaDB database server
- Git and Composer

### 4.2 Core Installation Steps (Linux Example)

1. **Clone the repository:**
   ```bash
   cd /var/www
   sudo git clone https://github.com/grokability/snipe-it snipe-it
   cd /var/www/snipe-it
   ```
2. **Create a database and user** in MySQL/MariaDB:
   ```sql
   CREATE DATABASE snipeit CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   CREATE USER 'snipeit_user'@'localhost' IDENTIFIED BY 'STRONG_PASSWORD';
   GRANT ALL PRIVILEGES ON snipeit.* TO 'snipeit_user'@'localhost';
   FLUSH PRIVILEGES;
   ```
3. **Create and edit `.env`:**
   ```bash
   cp .env.example .env
   nano .env
   ```
   Update `APP_URL`, `APP_TIMEZONE`, `DB_HOST`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`, and mail (`MAIL_*`) settings.
4. **Install PHP dependencies and generate the application key:**
   ```bash
   composer install --no-dev --prefer-source
   php artisan key:generate
   ```
5. **Set web server ownership and permissions:**
   ```bash
   sudo chown -R www-data:www-data /var/www/snipe-it
   sudo chmod -R 755 /var/www/snipe-it/storage /var/www/snipe-it/public/uploads
   ```
6. **Configure your web server Virtual Host:**
   - Point `DocumentRoot` strictly to **`/var/www/snipe-it/public`** (never the repository root).
   - Enable `AllowOverride All` (Apache) or standard Laravel `try_files` routing (Nginx).
   - Reload the web server and open the configured `APP_URL` in your browser.

---

## Post-Deployment: Web Pre-Flight Setup

For **Docker**, **`install.sh`**, and **Manual** deployments, opening Snipe-IT for the first time launches the built-in browser setup wizard:

1. **Step 1 — Pre-Flight Check:** Confirm that database connectivity, PHP version/extensions, `APP_KEY`, and storage permissions all show green checkmarks.
2. **Step 2 — Create Database Tables:** Click **Next: Create Database Tables** to run initial Laravel migrations.
3. **Step 3 — Create User:** Enter your organization name, default settings, and first Superuser account credentials.
4. **Step 4 — Save & Sign In:** Complete the wizard and log in to the dashboard.

---

## Troubleshooting — Quick Fixes

| Symptom | Check / Remedy |
| :--- | :--- |
| **Docker pulled a `-pre` / dev version** | Set `APP_VERSION=v8-latest` (or a pinned tag like `v8.8.4`) in `.env` instead of `latest`. Always back up the DB before downgrading. |
| **500 Error or missing `APP_KEY`** | Generate a key (`php artisan key:generate --show`), add it to `.env`, and clear config cache (`php artisan config:clear`). |
| **Database connection refused (Docker)** | Verify the `db` container is healthy (`docker compose ps`) and `DB_HOST=db` matches the service name in `docker-compose.yml`. |
| **Storage permission denied errors** | Ensure `storage/` and `public/uploads/` are writable by the web server user (`www-data` on Debian/Ubuntu) or properly mounted to `/var/lib/snipeit` in Docker. |
| **Assets/CSS fail to load or wrong links** | Confirm `APP_URL` in `.env` exactly matches the scheme (`http://` vs `https://`), hostname, and port you are visiting, then run `php artisan config:clear`. |
| **Cannot reach web UI on remote server** | Check firewall rules (`ufw status`), verify the container/web server is listening (`ss -tulpn`), or use SSH port forwarding (`ssh -L 8000:localhost:8000 ...`). |
| **TurnKey ISO login credentials unknown** | TurnKey has no default passwords; credentials are defined during the first-boot `inithooks` wizard. Re-run `turnkey-init` as `root` if needed. |

---

## Deployment Verification Checklist

- [x] Chosen deployment method matches server environment (Docker, fresh Linux VM, TurnKey ISO, or custom stack).
- [x] Database service is running and reachable by Snipe-IT.
- [x] `APP_KEY` and `APP_URL` are properly configured in `.env`.
- [x] Web Pre-Flight check passed with all green statuses (or TurnKey first-boot setup completed).
- [x] Superuser account can sign in and create a test Asset/Model.
- [x] Services survive a full restart without losing data.
- [x] Backup strategy is configured for both the database and uploaded files (`/var/lib/snipeit` or `public/uploads`).

---

## Official Sources

- **Snipe-IT GitHub Repository:** [https://github.com/grokability/snipe-it](https://github.com/grokability/snipe-it)
- **Snipe-IT Official Documentation:** [https://snipe-it.readme.io/docs](https://snipe-it.readme.io/docs)
- **Snipe-IT Docker Documentation:** [https://snipe-it.readme.io/docs/docker](https://snipe-it.readme.io/docs/docker)
- **TurnKey Linux Snipe-IT ISO / Appliance:** [https://www.turnkeylinux.org/snipe-it/](https://www.turnkeylinux.org/snipe-it/)
- **Install Docker Engine on Ubuntu:** [https://docs.docker.com/engine/install/ubuntu/](https://docs.docker.com/engine/install/ubuntu/)