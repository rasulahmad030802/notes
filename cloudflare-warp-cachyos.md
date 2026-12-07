# Cloudflare WARP Daemon - CachyOS

> Quick installation and service management reference for the Cloudflare WARP daemon (`warp-svc`) on CachyOS.

---

## Overview

- **Operating System:** CachyOS (Arch-based)
- **Package:** `cloudflare-warp-bin`
- **Systemd Service:** `warp-svc`
- **CLI Client:** `warp-cli`

---

## Installation

Install the Cloudflare WARP package, enable and start the background service, and register a new client:

```bash
sudo pacman -S cloudflare-warp-bin
sudo systemctl enable --now warp-svc
warp-cli registration new
```

---

## Usage

### Connect

Start the WARP daemon and connect to Cloudflare WARP:

```bash
sudo systemctl start warp-svc
warp-cli connect
```

### Disconnect

Disconnect the active tunnel and stop the background daemon:

```bash
warp-cli disconnect
sudo systemctl stop warp-svc
```

---

## Quick Status Check

Verify the daemon and current connection state:

```bash
systemctl is-active warp-svc
warp-cli status
```

---

## Notes

- Running `sudo systemctl enable --now warp-svc` starts the daemon immediately and configures it to launch at boot.
- Stopping `warp-svc` after disconnecting keeps the background service inactive until you start it again.