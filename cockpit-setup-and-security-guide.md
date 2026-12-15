# Cockpit Web Console: Setup, Removal & Security Guide

**Cockpit** is a lightweight, browser-based administration interface for Linux systems. Unlike traditional control panels that override system configurations, Cockpit interacts directly with native Linux APIs (`systemd`, `journald`, `udisks2`, `PAM`) and starts on demand via systemd socket activation—consuming virtually zero RAM when idle.

This guide covers installation and removal on **CachyOS (Arch-based host)** and **Ubuntu Server (VM/server)**, hypervisor port forwarding, security implications, and practical trade-offs.

---

## Table of Contents

- [1. Main Host: CachyOS (Arch-Based)](#1-main-host-cachyos-arch-based)
- [2. Guest / Server: Ubuntu Server](#2-guest--server-ubuntu-server)
- [3. Security Analysis & Root Privilege Risks](#3-security-analysis--root-privilege-risks)
- [4. Advantages vs. Limitations](#4-advantages-vs-limitations)

---

## 1. Main Host: CachyOS (Arch-Based)

### Installation

Install the core package from the official repositories:

```bash
sudo pacman -Syu cockpit
```

Optional modules depending on what you want to manage:

```bash
# Storage, Podman containers, libvirt VMs, and file browser
sudo pacman -S cockpit-storaged cockpit-podman cockpit-machines cockpit-files
```

> [!NOTE]
> Avoid installing `cockpit-packagekit` on Arch-based distributions. PackageKit does not handle `pacman` `.pacnew` files or manual intervention notices properly. Continue updating CachyOS through the terminal.

Enable and start the socket (listens on port `9090` on demand):

```bash
sudo systemctl enable --now cockpit.socket
```

Verify the socket is active:

```bash
systemctl status cockpit.socket
```

### Firewall Configuration (UFW)

CachyOS ships with UFW enabled by default. Restrict access to your local subnet rather than exposing port `9090` globally:

```bash
# Recommended: Allow only your local network (adjust subnet to match yours)
sudo ufw allow from 192.168.1.0/24 to any port 9090 proto tcp

# Alternative: Allow from any interface (not recommended on public/untrusted networks)
# sudo ufw allow 9090/tcp

sudo ufw reload
sudo ufw status verbose
```

Access the web interface at:

```text
https://localhost:9090
```

*(Accept the default self-signed TLS certificate warning in your browser on first visit.)*

### Removal (CachyOS)

Stop and disable the socket:

```bash
sudo systemctl disable --now cockpit.socket
```

Uninstall Cockpit and any unused dependencies (include any optional modules you installed):

```bash
sudo pacman -Rns cockpit cockpit-storaged cockpit-podman cockpit-machines cockpit-files
```

Remove the UFW rule:

```bash
sudo ufw status numbered
sudo ufw delete <rule_number>
sudo ufw reload
```

Optionally remove leftover configuration files:

```bash
sudo rm -rf /etc/cockpit
```

---

## 2. Guest / Server: Ubuntu Server

### Installation

Update package indexes and install Cockpit:

```bash
sudo apt update
sudo apt install -y cockpit
```

For Ubuntu LTS releases, the Cockpit maintainers recommend installing the newer version from official backports:

```bash
. /etc/os-release
sudo apt install -y -t ${VERSION_CODENAME}-backports cockpit
```

Ensure the socket is enabled and running:

```bash
sudo systemctl enable --now cockpit.socket
```

If UFW is active on Ubuntu Server, allow port `9090` (ideally scoped to your admin IP or subnet):

```bash
sudo ufw allow from <admin_ip_or_subnet> to any port 9090 proto tcp
# Or open to all interfaces:
# sudo ufw allow 9090/tcp
```

### Hypervisor Port Forwarding (VirtualBox, VMware, KVM/QEMU)

If Ubuntu Server is running inside a VM, network accessibility depends on your virtual adapter mode:

- **Bridged or Host-Only Adapter:** No port forwarding is required. Check the VM's IP address with `ip -4 addr show` and open `https://<vm-ip>:9090` from your host.
- **NAT Mode (Default in VirtualBox/VMware):** The guest's port `9090` is unreachable from the host unless you add a **Port Forwarding** rule in your hypervisor network settings:

| Setting | Recommended Value | Notes |
| :--- | :--- | :--- |
| **Protocol** | `TCP` | Required for HTTPS |
| **Host IP** | `127.0.0.1` | Keeps access local to your host machine |
| **Host Port** | `9091` | Avoids conflict if Cockpit already uses `9090` on your host |
| **Guest IP** | *(leave blank or VM IP)* | Optional in VirtualBox |
| **Guest Port** | `9090` | Cockpit's default listening port |

Once configured, access the VM's Cockpit interface from your host browser at:

```text
[https://127.0.0.1:9091](https://127.0.0.1:9091)
```

### Removal (Ubuntu Server)

Disable the socket, purge packages, and clean up unused dependencies:

```bash
sudo systemctl disable --now cockpit.socket
sudo apt purge -y cockpit cockpit-*
sudo apt autoremove -y
```

Remove the firewall rule (if added) and delete the port forwarding rule from your hypervisor:

```bash
sudo ufw status numbered
sudo ufw delete <rule_number>
```

Optionally remove residual configuration files:

```bash
sudo rm -rf /etc/cockpit
```

---

## 3. Security Analysis & Root Privilege Risks

Cockpit does not invent its own user database; it delegates authentication to **PAM** and privilege escalation to **sudo/polkit**. While well-engineered, adding a web-facing administrative portal changes your threat model.

### Key Security Risks

1. **Expanded Attack Surface:** Port `9090` exposes a web server (`cockpit-ws`) directly linked to system authentication. Any vulnerability in the web service, TLS layer, or browser session becomes a host-level risk.
2. **Password-Based Authentication:** Unlike SSH hardened to key-only login, Cockpit uses system passwords by default. If exposed to the internet without rate-limiting or VPN isolation, it becomes a prime target for brute-force and credential-stuffing attacks.
3. **Self-Signed Certificate Normalization:** By default, Cockpit generates a self-signed TLS certificate. Clicking through browser warnings trains users to ignore TLS errors, increasing exposure to Man-in-the-Middle (MITM) attacks on untrusted networks.
4. **Browser & Session Exposure:** Unlike an isolated SSH client, browsers run third-party extensions, multiple tabs, and complex JavaScript engines—widening the client-side attack surface for session hijacking.

### What Happens If Root Access Is Allowed?

> [!WARNING]
> Modern Cockpit installations block direct `root` login by default via `/etc/cockpit/disallowed-users`. Removing `root` from this file—or granting permanent unrestricted administrative access on an exposed host—carries severe consequences.

If direct `root` login is enabled or a privileged Cockpit session is compromised, an attacker gains **instant, full system control through a browser**:

- **Interactive Root Shell:** Cockpit includes a built-in web terminal. Compromise equals immediate root shell execution.
- **Known-Username Brute-Forcing:** `root` exists on every Linux host, giving automated bots half the credentials upfront.
- **Zero Accountability:** Direct root logins erase audit trails; logs no longer show which specific user performed an action.
- **Persistence & Backdoors:** An attacker can create malicious `systemd` units, inject SSH keys, alter firewall rules, or create hidden privileged accounts in seconds.
- **Destructive Actions:** One accidental or malicious click in the Storage module can wipe partitions, unmount filesystems, or corrupt RAID/LVM arrays.
- **Lateral Movement:** If Cockpit is used to manage multiple hosts or VMs, compromising the primary node can expose connected infrastructure.

### Hardening Checklist

- **Never expose port `9090` to the public internet.** Keep it behind a VPN (WireGuard, Tailscale) or use an SSH tunnel:
  ```bash
  ssh -L 9091:127.0.0.1:9090 user@server-ip
  ```
- **Keep `root` blocked:** Verify `root` remains listed in `/etc/cockpit/disallowed-users`. Log in as a standard user and elevate only when required.
- **Bind to localhost if using tunnels or a reverse proxy:**
  Create `/etc/systemd/system/cockpit.socket.d/listen.conf`:
  ```ini
  [Socket]
  ListenStream=
  ListenStream=127.0.0.1:9090
  ```
  Then apply with `sudo systemctl daemon-reload && sudo systemctl restart cockpit.socket`.
- **Replace the self-signed certificate:** Place a valid `.cert` and `.key` (e.g., Let's Encrypt or an internal CA) inside `/etc/cockpit/ws-certs.d/`.
- **Disable when unused:** On a personal workstation or desktop host, stop `cockpit.socket` when you are not actively using it.

---

## 4. Advantages vs. Limitations

| Advantages | Limitations & Drawbacks |
| :--- | :--- |
| **Zero idle resource usage:** Socket-activated by `systemd`; shuts down automatically when no browser is connected. | **Additional attack surface:** Opens an HTTPS administrative endpoint tied to PAM password authentication. |
| **Non-intrusive architecture:** Reads and writes native Linux configs without locking you out of the CLI. | **Limited Ubuntu Server networking:** Ubuntu Server defaults to `netplan`/`systemd-networkd`, whereas Cockpit's Networking UI expects `NetworkManager` (rendering network edits read-only). |
| **Unified observability:** Real-time CPU/RAM/disk graphs, `journald` log filtering, service control, and an embedded terminal in one view. | **Rolling-release package caveat:** Software update UI is unsuitable for Arch/CachyOS (`pacman` should stay in the terminal). |
| **Modular design:** Add only what you need (`cockpit-podman`, `cockpit-machines`, `cockpit-storaged`, `cockpit-files`). | **Not an automation tool:** Suited for inspection and ad-hoc tasks, not reproducible infrastructure (use Ansible, Terraform, or shell scripts for scale). |
| **Multi-host management:** Connect to and monitor secondary Linux servers/VMs from a single Cockpit instance over SSH. | **False sense of simplicity:** Hides underlying CLI flags and failure states; critical recovery still requires direct terminal proficiency. |