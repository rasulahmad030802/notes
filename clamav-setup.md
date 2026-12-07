# ClamAV + Web UI Docker Deployment Guide

Docker Compose setup for running ClamAV (`clamav-server`) alongside a browser-based interface (`clamav-webui`) on Linux.

## Stack

- **Antivirus Engine:** `clamav/clamav:stable_base` (`clamd` daemon + `freshclam` updater)
- **Web Interface:** `rguziy/clamav-web-client:1.1.0`
- **Web UI Port:** `127.0.0.1:18081` (mapped to container port `8080`)
- **ClamD Port:** `3310` (exposed only on the private Docker network)
- **Storage & Mounts:** `clamav-db` named volume for signatures, `./scan:/scandir:ro` for read-only file scanning
- **Recommended RAM:** `6-8 GiB` total VM memory (`3 GiB` minimum / `4 GiB` preferred for ClamAV alone)

> **Note:** The web interface is a lightweight client for manual file/folder scans, ping checks, stats, and database reloads. It does not include a built-in scan scheduler, real-time blocking, behavioral EDR, or host-wide quarantine.

## Step 1: Install Docker and Docker Compose

If Docker and the Compose plugin are already installed, verify them and skip to **Step 2**:

```bash
sudo docker --version
sudo docker compose version
sudo systemctl status docker --no-pager
```

### Option A: Debian 12/13 or Ubuntu (Official Docker Repository)

Do not mix `docker-ce` packages with an existing `docker.io` installation.

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL "https://download.docker.com/linux/$(. /etc/os-release; echo "$ID")/gpg" \
  -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

. /etc/os-release
sudo tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/$ID
Suites: ${UBUNTU_CODENAME:-$VERSION_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo systemctl enable --now docker
sudo docker compose version
sudo docker run --rm hello-world
```

### Option B: Kali Linux

Kali is not identified as `debian` in `/etc/os-release`. For Kali releases based on Debian 13 (`trixie`), use:

```bash
sudo apt update
sudo apt install -y ca-certificates curl gnupg
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg \
  | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian trixie stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list

sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
sudo systemctl enable --now docker
sudo docker compose version
```

### Option C: Fedora, Rocky, RHEL, or Other Linux

Install Docker Engine and `docker-compose-plugin` using your distribution's official repository. Once `sudo docker --version` and `sudo docker compose version` work, continue to **Step 2**.

## Step 2: Create the Directory and `compose.yaml`

Create the working directory and scan folder:

```bash
mkdir -p "$HOME/clamav-training/scan"
cd "$HOME/clamav-training"
pwd
```

Create `compose.yaml`:

```bash
nano compose.yaml
```

Paste the following configuration, save, and exit:

```yaml
name: clamav-training

services:
  clamav-server:
    image: clamav/clamav:stable_base
    container_name: clamav-server
    restart: unless-stopped
    volumes:
      - clamav-db:/var/lib/clamav
      - ./scan:/scandir:ro
    networks:
      - clamav-private
    # No ports: ClamD is reachable only by other containers on this network.

  clamav-webui:
    image: rguziy/clamav-web-client:1.1.0
    container_name: clamav-webui
    restart: unless-stopped
    ports:
      - "127.0.0.1:18081:8080"
    environment:
      CLAMAV_HOST: clamav-server
      CLAMAV_PORT: "3310"
    depends_on:
      - clamav-server
    networks:
      - clamav-private

volumes:
  clamav-db:

networks:
  clamav-private:
    driver: bridge
```

**Configuration notes:**
- `./scan:/scandir:ro` mounts the host scan directory into ClamAV as read-only.
- `clamav-db:/var/lib/clamav` persists signature databases across container restarts.
- `CLAMAV_HOST: clamav-server` resolves the ClamAV container internally via Docker DNS.
- `127.0.0.1:18081:8080` restricts Web UI access to localhost because it has no built-in authentication.
- **SELinux systems (Fedora/Rocky):** If enforcing SELinux blocks access to `./scan`, change the mount to `./scan:/scandir:ro,Z`. Never apply `:Z` to `/home`, `/etc`, or system directories.

## Step 3: Start the Containers

Validate, pull images, and start both services in detached mode:

```bash
sudo docker compose config
sudo docker compose pull
sudo docker compose up -d
sudo docker compose ps
```

Follow the `clamav-server` logs until FreshClam finishes downloading signatures and ClamD loads them into memory (press `Ctrl+C` to exit logs):

```bash
sudo docker compose logs --tail=100 -f clamav-server
```

Check Web UI logs if needed:

```bash
sudo docker compose logs --tail=100 clamav-webui
```

## Step 4: Validate ClamAV via CLI

Verify that the ClamAV daemon is responding:

```bash
sudo docker compose exec -T clamav-server clamdscan --version
```

Create a clean test file and scan it:

```bash
printf 'This is a clean student test file.\n' > scan/clean.txt
sudo docker compose exec -T clamav-server clamdscan /scandir/clean.txt
```

Expected output: `Infected files: 0` (`OK`).

Create a standard EICAR test file and scan `/scandir`:

```bash
printf '%s' 'X5O!P%@AP[4\PZX54(P^)7CC)7}$EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*' > scan/eicar.com.txt
sudo docker compose exec -T clamav-server clamdscan --multiscan /scandir
```

Expected output: `/scandir/eicar.com.txt: Eicar-Test-Signature FOUND` (exit status `1` is normal when malware is detected).

## Step 5: Open and Test the Web UI

Open the interface in a browser on the Linux host:

```text
http://127.0.0.1:18081
```

In **Settings**, confirm:
- **Host:** `clamav-server`
- **Port:** `3310`
- **Platform:** `Unix`

Test the endpoints from the left menu:
1. **Ping** - returns `PONG` (verifies Web UI to ClamD connectivity).
2. **Version** - displays ClamAV engine and database versions.
3. **Scan Folder** - enter `/scandir` (use the container path, not `~/clamav-training/scan`).
4. **Scan File** - upload an individual file directly from the browser.
5. **Stats** - displays ClamD daemon statistics.

### Access from Windows or Another Machine (SSH Tunnel)

Because port `18081` is bound to `127.0.0.1` on the Linux host, forward it over SSH:

```bash
ssh -L 18081:127.0.0.1:18081 USER@LINUX_VM_IP
```

If using VirtualBox NAT with SSH forwarded on host port `2222`:

```bash
ssh -p 2222 -L 18081:127.0.0.1:18081 USER@127.0.0.1
```

Then open `[http://127.0.0.1:18081](http://127.0.0.1:18081)` in your local browser.

## Step 6: Scan Additional Host Directories (Optional)

Containers only see explicitly mounted directories. To scan another host folder:

```bash
mkdir -p "$HOME/clamav-extra-samples"
printf 'Additional clean sample\n' > "$HOME/clamav-extra-samples/example.txt"
```

Add the volume under `clamav-server` in `compose.yaml`:

```yaml
    volumes:
      - clamav-db:/var/lib/clamav
      - ./scan:/scandir:ro
      - ${HOME}/clamav-extra-samples:/host-extra:ro
```

Recreate the `clamav-server` container to apply the new mount:

```bash
sudo docker compose up -d --force-recreate clamav-server
```

In the Web UI, scan `/host-extra`. Avoid mounting `/`, `/proc`, `/sys`, `/dev`, `/run`, or Docker's internal storage paths.

## Step 7: Schedule Automatic Scans via Cron (Optional)

To run automated scans every 5 minutes on the host via `cron`, open root's crontab:

```bash
sudo crontab -e
```

Add the following entry (verify Docker's path with `command -v docker`):

```cron
*/5 * * * * /usr/bin/docker exec clamav-server clamdscan /scandir >> /var/log/clamav-lab-scans.log 2>&1
```

Inspect scan logs:

```bash
sudo tail -n 50 /var/log/clamav-lab-scans.log
```

## Maintenance and Troubleshooting

```bash
cd "$HOME/clamav-training"
sudo docker compose ps                           # Check container status
sudo docker compose logs --tail=80 clamav-server # Check ClamAV daemon logs
sudo docker compose logs --tail=80 clamav-webui  # Check Web UI logs
sudo docker stats --no-stream                    # Check RAM/CPU usage
sudo docker compose restart                      # Restart both containers
sudo docker compose down                         # Stop and remove containers (keeps clamav-db volume)
sudo docker compose up -d                        # Start containers again
```

- **`No such file` in Scan Folder:** Enter `/scandir` (the container mount path), not the host path.
- **`Ping` fails:** Wait for FreshClam and ClamD to finish loading signatures in `clamav-server` logs, and verify `Host` is set to `clamav-server`.
- **Container unhealthy / OOM killed:** Increase VM RAM; FreshClam temporarily spikes memory usage while reloading updated signature databases.
- **`Permission denied` during scans:** Check host file permissions and SELinux context on mounted directories.

## References

- ClamAV Docker Documentation: [https://docs.clamav.net/manual/Installing/Docker.html](https://docs.clamav.net/manual/Installing/Docker.html)
- ClamAV Web Client Repository: [https://github.com/rguziy/clamav-web-client](https://github.com/rguziy/clamav-web-client)
- Docker Engine on Debian: [https://docs.docker.com/engine/install/debian/](https://docs.docker.com/engine/install/debian/)
- Docker Engine on Ubuntu: [https://docs.docker.com/engine/install/ubuntu/](https://docs.docker.com/engine/install/ubuntu/)
- Docker on Kali Linux: [https://www.kali.org/docs/containers/installing-docker-on-kali/](https://www.kali.org/docs/containers/installing-docker-on-kali/)
- Docker Compose Plugin: [https://docs.docker.com/compose/install/linux/](https://docs.docker.com/compose/install/linux/)