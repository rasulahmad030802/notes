# VMware Workstation 17 Pro - Installation Guide (Debian and Ubuntu-Based Linux)

> Step-by-step installation guide for VMware Workstation 17 Pro on Ubuntu and other Debian-based Linux distributions.

---

## Tested Environments

- **Verified (Success):** Ubuntu 24.04, Ubuntu 24.04 LTS, Zorin OS 17.1, Parrot Security 5.1
- **Expected Compatibility:** Debian, Kali Linux, Linux Mint, and other Debian-based distributions
- **Tested Installer Version:** `17.6.0-24238078.x86_64`

---

## Installation Steps

### 1. Install Required Dependencies

Install the compiler toolchain, utilities, and kernel headers matching your active kernel:

```bash
sudo apt update
sudo apt install curl git gcc-12 libgcc-12-dev build-essential linux-headers-$(uname -r) -y
```

### 2. Navigate to the Download Directory

Move into the folder containing the downloaded `.bundle` installer (for example, `Downloads`) and confirm the file is present:

```bash
cd ~/Downloads
ls -lh
```

### 3. Make the Installer Executable

Grant execute permissions to the VMware Workstation 17 Pro bundle file:

```bash
chmod +x VMware-Workstation-Full-17.6.0-24238078.x86_64.bundle
```

### 4. Run the Installer

Execute the installation script with elevated privileges:

```bash
sudo ./VMware-Workstation-Full-17.6.0-24238078.x86_64.bundle
```

---

## Notes

- Replace `VMware-Workstation-Full-17.6.0-24238078.x86_64.bundle` with your exact downloaded filename if you are installing a different build.
- Once the command finishes without errors, VMware Workstation 17 Pro is installed and ready to launch.