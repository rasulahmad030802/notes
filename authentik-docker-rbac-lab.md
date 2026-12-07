# authentik Installation & RBAC Configuration Lab (Docker Compose)

A complete step-by-step guide to deploying **authentik** with Docker Compose on Kali Linux and configuring Role-Based Access Control (RBAC), users, groups, protected applications, MFA, and audit logging through the web dashboard.

---

## Prerequisites

Before starting, ensure you have the following installed on your Linux/Kali host:
- Docker Engine & Docker Compose plugin (`docker compose version`)
- `wget`, `curl`, and `openssl`
- `sudo` privileges

---

## Part 1: Installing & Deploying authentik

### Step 1 — Create the Installation Directory

Create a dedicated directory for authentik and assign ownership to your current user:

```bash
sudo mkdir -p /opt/authentik
sudo chown "$(id -u):$(id -g)" /opt/authentik
cd /opt/authentik
```

### Step 2 — Download the Official Compose Configuration

```bash
wget -O compose.yml [https://docs.goauthentik.io/compose.yml](https://docs.goauthentik.io/compose.yml)
```

### Step 3 — Generate Secrets & Environment File

Generate a secure PostgreSQL password and authentik secret key, then restrict permissions on `.env`:

```bash
echo "PG_PASS=$(openssl rand -base64 36 | tr -d '\n')" > .env
echo "AUTHENTIK_SECRET_KEY=$(openssl rand -base64 60 | tr -d '\n')" >> .env
chmod 600 .env
```

### Step 4 — Configure Web Ports

Use ports `9000` (HTTP) and `9443` (HTTPS) to avoid conflicts with other local lab services:

```bash
echo "COMPOSE_PORT_HTTP=9000" >> .env
echo "COMPOSE_PORT_HTTPS=9443" >> .env
```

Validate the Compose configuration:

```bash
sudo docker compose config --quiet
```

*(No output indicates a valid configuration.)*

### Step 5 — Pull Images and Start authentik

```bash
sudo docker compose pull
sudo docker compose up -d
```

### Step 6 — Verify Containers and Logs

Check running services:

```bash
sudo docker compose ps
```

Expected services:
- **PostgreSQL** (`postgresql`)
- **authentik server** (`server`)
- **authentik worker** (`worker`)

Inspect recent container logs:

```bash
sudo docker compose logs --tail=50
```

### Step 7 — Complete Initial Web Setup

Open the initial setup URL in your browser:

```text
http://localhost:9000/if/flow/initial-setup/
```

Set a strong password for the default administrator account: **`akadmin`**.

### Step 8 — Verify HTTP Connectivity & Listening Ports

Test HTTP response headers:

```bash
curl -I http://localhost:9000
```

Confirm ports `9000` and `9443` are actively listening:

```bash
sudo ss -lntp | grep -E '9000|9443'
```

---

## Part 2: Dashboard Configuration Lab (RBAC & Access Control)

In this section, you will configure groups, test identities, application bindings, MFA, and access verification entirely via the authentik web interface.

### Target Authorization Model

| Application | IT-Admins | Employees | Guests |
| :--- | :---: | :---: | :---: |
| **Admin Portal** | Allow | Deny | Deny |
| **Company Wiki** | Allow | Allow | Deny |

### Step 1 — Open the Admin Interface

1. Navigate to `http://localhost:9000`.
2. Log in as **`akadmin`**.
3. Click **Admin interface** in the top navigation bar.

### Step 2 — Create Access Groups

Go to **Directory → Groups → Create** and add the following groups one by one:

| Group Name | Purpose |
| :--- | :--- |
| `IT-Admins` | Administrators of protected lab applications |
| `Employees` | Regular application users |
| `Guests` | Users without access to protected lab applications |

> **Note:** Leave all other settings at their defaults. **Do not** enable superuser privileges for `IT-Admins`—this is an application access group, not an authentik system administrator role.

### Step 3 — Create Test Users

Go to **Directory → Users → New User → Internal User** and create three independent accounts with distinct passwords:

| Username | Display Name | Group |
| :--- | :--- | :--- |
| `labadmin` | Lab Administrator | `IT-Admins` |
| `employee1` | Test Employee | `Employees` |
| `guest1` | Test Guest | `Guests` |

For each user:
1. Enter the **Username** and **Display name**, then create the internal user.
2. Set a password using the user's **Set password** action.
3. Assign the user to their corresponding group.
4. Confirm the account status is **Active**.

### Step 4 — Create Protected Applications

Go to **Applications → Applications → New Application**.

#### Application 1: Admin Portal

| Field | Value |
| :--- | :--- |
| **Name** | `Admin Portal` |
| **Slug** | `admin-portal` |
| **Policy engine mode** | `Any` |
| **Description** | `Restricted administrative application` |

#### Application 2: Company Wiki

| Field | Value |
| :--- | :--- |
| **Name** | `Company Wiki` |
| **Slug** | `company-wiki` |
| **Policy engine mode** | `Any` |
| **Description** | `Internal knowledge base for staff` |

For each application, attach a provider appropriate to your target service (e.g., **OAuth2/OIDC Provider** for OIDC-capable apps or **Proxy Provider** for reverse-proxy integrations).

> **Important:** Creating an application entry alone does not protect an external website. You must connect it to an actual application endpoint using a configured provider.

### Step 5 — Bind Group Permissions

For simple RBAC labs, custom expression policies are unnecessary—use direct group bindings on each application.

**Admin Portal (`IT-Admins` only):**
1. Go to **Applications → Applications** and select **Admin Portal**.
2. Open the **Policy / Group / User Bindings** tab.
3. Click **Create or bind...** → **Bind existing group**.
4. Select **`IT-Admins`** and click **Create**.

**Company Wiki (`IT-Admins` and `Employees`):**
1. Repeat the steps above for **Company Wiki**, binding both **`IT-Admins`** and **`Employees`**.

**Guests:**
- Do **not** bind `Guests` to either application.

> **Security Warning:** By default, an application with **no bindings** is accessible to **all authenticated users**. Always verify that every protected application has explicit bindings configured.

### Step 6 — Validate RBAC, Enable MFA & Check Audit Logs

1. **Test Access Control:** Open an incognito/private browser window and log in sequentially as `labadmin`, `employee1`, and `guest1` to verify application visibility and access match the target matrix.
2. **Enable MFA:** Configure Multi-Factor Authentication (such as TOTP Authenticator or WebAuthn) via **Flows & Stages** or user settings, then repeat the login tests.
3. **Inspect Audit Logs:** As `akadmin`, navigate to **Events → Logs** to review authentication events, policy evaluations, and access denials.

---

## Part 3: Useful Administration Commands

Run all commands from the `/opt/authentik` directory:

```bash
cd /opt/authentik
```

| Action | Command |
| :--- | :--- |
| **Stop services** | `sudo docker compose stop` |
| **Start services** | `sudo docker compose start` |
| **Restart services** | `sudo docker compose restart` |
| **View live logs** | `sudo docker compose logs -f` |
| **Check container status** | `sudo docker compose ps` |