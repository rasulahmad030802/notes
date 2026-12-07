# Suricata 8 IDS and EveBox - Installation and Testing Guide (Rocky Linux 10)

> Complete deployment, configuration, and practical testing guide for Suricata 8 IDS and EveBox on Rocky Linux 10 and RHEL-family systems.

---

## Table of Contents

- [Environment Overview](#environment-overview)
- [Part 1 - Suricata and EveBox Installation](#part-1---suricata-and-evebox-installation)
  - [1.1 Identify OS and Capture Interface](#11-identify-os-and-capture-interface)
  - [1.2 Prepare Package Repositories](#12-prepare-package-repositories)
  - [1.3 Install Suricata 8 and Utilities](#13-install-suricata-8-and-utilities)
  - [1.4 Set the Capture Interface](#14-set-the-capture-interface)
  - [1.5 Download Detection Signatures](#15-download-detection-signatures)
  - [1.6 Confirm Rule Loading Paths](#16-confirm-rule-loading-paths)
  - [1.7 Validate and Start Suricata](#17-validate-and-start-suricata)
  - [1.8 Verify Traffic Visibility](#18-verify-traffic-visibility)
  - [1.9 Install EveBox](#19-install-evebox)
  - [1.10 Connect EveBox to Suricata](#110-connect-evebox-to-suricata)
  - [1.11 Start EveBox and Open the Web UI](#111-start-evebox-and-open-the-web-ui)
  - [1.12 Optional - Access EveBox from a Windows Host via SSH Tunnel](#112-optional---access-evebox-from-a-windows-host-via-ssh-tunnel)
- [Part 2 - Practical Detection Tests](#part-2---practical-detection-tests)
  - [2.1 Verify Services and Capture Status](#21-verify-services-and-capture-status)
  - [2.2 Create Local Detection Rules](#22-create-local-detection-rules)
  - [2.3 Enable the Lab Rule File](#23-enable-the-lab-rule-file)
  - [2.4 Validate and Reload Detection Rules](#24-validate-and-reload-detection-rules)
  - [2.5 Test ICMP Detection](#25-test-icmp-detection)
  - [2.6 Test DNS Detection](#26-test-dns-detection)
  - [2.7 View Matched Alerts in EVE JSON](#27-view-matched-alerts-in-eve-json)
  - [2.8 Inspect Regular DNS and TLS Metadata](#28-inspect-regular-dns-and-tls-metadata)
  - [2.9 Investigate Alerts in EveBox](#29-investigate-alerts-in-evebox)
  - [2.10 Optional - Lab Cleanup](#210-optional---lab-cleanup)

---

## Environment Overview

- **Operating System:** Rocky Linux 10 - RHEL-family
- **IDS Engine:** Suricata 8.0 (OISF COPR repository)
- **Event Viewer:** EveBox with SQLite backend
- **Ruleset:** Emerging Threats Open (managed via `suricata-update`) plus custom lab rules
- **Scope:** Lab deployment using safe test traffic

---

## Part 1 - Suricata and EveBox Installation

### 1.1 Identify OS and Capture Interface

Confirm your operating system details and identify the network interface carrying VM traffic (for example, `enp0s3`).

```bash
cat /etc/os-release
ip -br addr
ip route get 1.1.1.1
```

---

### 1.2 Prepare Package Repositories

Install the EPEL repository and the DNF COPR plugin.

```bash
sudo dnf install -y epel-release dnf-plugins-core
```

---

### 1.3 Install Suricata 8 and Utilities

Enable the official OISF Suricata 8.0 repository, install Suricata alongside supporting CLI tools, and verify the installed version.

```bash
sudo dnf copr enable @oisf/suricata-8.0
sudo dnf install -y suricata jq bind-utils curl
suricata -V
```

---

### 1.4 Set the Capture Interface

Back up the systemd environment file and update the listening interface from `eth0` to your active capture interface.

```bash
sudo cp /etc/sysconfig/suricata /etc/sysconfig/suricata.bak
sudo nano /etc/sysconfig/suricata
```

Set the `OPTIONS` parameter as follows (replace `enp0s3` with your actual interface name):

```ini
OPTIONS="-i enp0s3 --user suricata"
```

---

### 1.5 Download Detection Signatures

Fetch and generate the managed Emerging Threats Open ruleset.

```bash
sudo suricata-update
```

---

### 1.6 Confirm Rule Loading Paths

Inspect the existing rule path entries in `/etc/suricata/suricata.yaml` and edit the file only if adjustments are required.

```bash
sudo grep -nE "default-rule-path:|rule-files:" /etc/suricata/suricata.yaml
sudo nano /etc/suricata/suricata.yaml
```

> **Verification:** Ensure `default-rule-path` is set to `/var/lib/suricata/rules` and `rule-files` includes `- suricata.rules`. Never duplicate YAML keys.

```yaml
default-rule-path: /var/lib/suricata/rules

rule-files:
  - suricata.rules
```

---

### 1.7 Validate and Start Suricata

Test the configuration syntax before enabling and starting the Suricata service.

```bash
sudo suricata -T -c /etc/suricata/suricata.yaml
sudo systemctl enable --now suricata
sudo systemctl status suricata -l --no-pager
sudo tail -n 25 /var/log/suricata/suricata.log
```

> **Verification:** Confirm that `/var/log/suricata/suricata.log` reports `Engine started` and displays your configured network interface.

---

### 1.8 Verify Traffic Visibility

Generate outbound HTTPS traffic and check that Suricata records DNS and TLS events in `eve.json`.

```bash
curl -4 -I [https://example.com](https://example.com)
sudo jq -c 'select(.event_type=="dns" or .event_type=="tls") | {timestamp,event_type,src_ip,dest_ip}' /var/log/suricata/eve.json | tail -n 10
```

---

### 1.9 Install EveBox

Add the stable EveBox RPM repository and install the EveBox package.

```bash
sudo rpm -Uvh [https://evebox.org/files/rpm/stable/evebox-release.noarch.rpm](https://evebox.org/files/rpm/stable/evebox-release.noarch.rpm)
sudo dnf install -y evebox
```

---

### 1.10 Connect EveBox to Suricata

Configure EveBox to use SQLite storage and read Suricata's EVE JSON log, then grant the `evebox` user membership in the `suricata` group.

```bash
sudo nano /etc/sysconfig/evebox
```

Set the `EVEBOX_OPTS` value:

```ini
EVEBOX_OPTS="--database sqlite /var/log/suricata/eve.json"
```

Add the `evebox` user to the `suricata` group and verify group membership:

```bash
sudo usermod -aG suricata evebox
id evebox
```

---

### 1.11 Start EveBox and Open the Web UI

Enable and start the EveBox service, inspect service logs, and verify that the local HTTP listener responds.

```bash
sudo systemctl enable --now evebox
sudo systemctl status evebox -l --no-pager
sudo journalctl -u evebox -n 25 --no-pager
curl -I [http://127.0.0.1:5636](http://127.0.0.1:5636)
```

> **Verification:** On the Rocky Linux machine, open `http://127.0.0.1:5636` in a browser. Use HTTP if the service logs report `tls=false`.

---

### 1.12 Optional - Access EveBox from a Windows Host via SSH Tunnel

If SSH NAT port forwarding is configured (host port `2222` forwarded to VM port `22`), run the following command in Windows PowerShell to forward EveBox locally:

```powershell
ssh -p 2222 -N -L 5636:127.0.0.1:5636 root@127.0.0.1
```

While the SSH tunnel remains open, access the dashboard from your Windows browser at:

```text
[http://127.0.0.1:5636](http://127.0.0.1:5636)
```

> **Security Note:** In this lab configuration, EveBox binds to loopback over HTTP with authentication disabled. Do not expose an EveBox instance with HTTP and disabled authentication to a shared or public network.

---

## Part 2 - Practical Detection Tests

### 2.1 Verify Services and Capture Status

Confirm that both `suricata` and `evebox` are active, the engine is running, and the capture interface is up.

```bash
sudo systemctl is-active suricata evebox
sudo tail -n 12 /var/log/suricata/suricata.log
ip -br addr
```

---

### 2.2 Create Local Detection Rules

Place custom test signatures in a dedicated lab rules file rather than modifying `suricata.rules`.

```bash
sudo mkdir -p /etc/suricata/rules
sudo nano /etc/suricata/rules/lab.rules
```

Add the following two rules to `/etc/suricata/rules/lab.rules`:

```suricata
alert icmp any any -> any any (msg:"LAB ICMP Ping Detected"; itype:8; sid:1009001; rev:1;)
alert dns any any -> any any (msg:"LAB DNS Query Detected"; dns.query; content:"suricata-lab.example"; nocase; sid:1009002; rev:1;)
```

---

### 2.3 Enable the Lab Rule File

Back up `/etc/suricata/suricata.yaml`, then append the absolute path of `lab.rules` to the existing `rule-files` section.

```bash
sudo cp /etc/suricata/suricata.yaml /etc/suricata/suricata.yaml.bak
sudo nano /etc/suricata/suricata.yaml
```

Update the existing `rule-files` block so it includes both entries:

```yaml
rule-files:
  - suricata.rules
  - /etc/suricata/rules/lab.rules
```

> **Verification:** Keep any other pre-existing entries intact and do not create a duplicate `rule-files` section.

---

### 2.4 Validate and Reload Detection Rules

Validate the updated configuration, restart Suricata, and watch the log until rule loading finishes.

```bash
sudo suricata -T -c /etc/suricata/suricata.yaml
sudo systemctl restart suricata
sudo tail -n 15 /var/log/suricata/suricata.log
```

> **Verification:** Loading the full ruleset can take a short while. Wait for `Engine started` in `/var/log/suricata/suricata.log` before generating test traffic.

---

### 2.5 Test ICMP Detection

Send four ICMP echo requests and check `fast.log` for the custom ICMP alert.

```bash
ping -c 4 1.1.1.1
sudo grep "LAB ICMP Ping Detected" /var/log/suricata/fast.log | tail -n 5
```

> **Verification:** Look for SID `1009001`. If external ICMP is blocked in your environment, ping a reachable lab gateway instead.

---

### 2.6 Test DNS Detection

Send a DNS `A` record query for the reserved test domain and inspect `fast.log`.

```bash
dig suricata-lab.example A
sudo grep "LAB DNS Query Detected" /var/log/suricata/fast.log | tail -n 5
```

> **Verification:** Look for SID `1009002`. Receiving a negative DNS response is expected.

---

### 2.7 View Matched Alerts in EVE JSON

Filter `/var/log/suricata/eve.json` to display only alerts matching the two lab signature IDs (`1009001` and `1009002`).

```bash
sudo jq -c 'select(.event_type=="alert" and (.alert.signature_id==1009001 or .alert.signature_id==1009002)) | {timestamp,src_ip,dest_ip,proto,signature:.alert.signature}' /var/log/suricata/eve.json | tail -n 10
```

---

### 2.8 Inspect Regular DNS and TLS Metadata

Verify that Suricata continues logging standard protocol metadata alongside intrusion alerts.

```bash
curl -4 -I [https://example.com](https://example.com)
sudo jq -c 'select(.event_type=="dns" or .event_type=="tls") | {timestamp,event_type,src_ip,dest_ip}' /var/log/suricata/eve.json | tail -n 10
```

---

### 2.9 Investigate Alerts in EveBox

Open the EveBox web interface at `http://127.0.0.1:5636` and search for:

- `LAB ICMP Ping Detected`
- `LAB DNS Query Detected`

Inspect the recorded fields for each event:

- Timestamp
- Source and destination IP addresses
- Protocol
- Signature message and SID
- Severity

---

### 2.10 Optional - Lab Cleanup

To disable the custom test rules after finishing the exercise, remove only the `- /etc/suricata/rules/lab.rules` line from `/etc/suricata/suricata.yaml`, validate the configuration, and restart Suricata.

```bash
sudo nano /etc/suricata/suricata.yaml
sudo suricata -T -c /etc/suricata/suricata.yaml
sudo systemctl restart suricata
```

> **Note:** You can leave `/etc/suricata/rules/lab.rules` on disk for future testing, or delete it manually after removing its reference from `suricata.yaml`.

---

> **Troubleshooting:** If an expected alert does not appear, verify that the test traffic passes through the monitored network interface and that the rule file loaded without errors. Local DNS caching and routing behavior can also affect test results.