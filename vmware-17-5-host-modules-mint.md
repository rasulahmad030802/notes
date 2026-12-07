# VMware Workstation 17.5.x Host Modules Patch - Linux Mint 22.1

> Build and install patched `vmmon` and `vmnet` kernel modules for VMware Workstation 17.5.x on Linux Mint 22.1 using `mkubecek/vmware-host-modules`.

---

## Tested Environment

- **OS:** Linux Mint 22.1 Cinnamon
- **Cinnamon Version:** 6.4.6
- **Linux Kernel:** 6.8.0-53-generic
- **VMware Version:** Workstation 17.5.x

---

## Prerequisite

- **Secure Boot:** You may need to disable Secure Boot in UEFI settings before applying this patch and loading unsigned kernel modules.

---

## Patching Steps

### 1. Download the Host Modules Archive

Open a terminal (`Ctrl+Alt+T`) and download the tarball from the project repository:

```bash
wget [https://github.com/mkubecek/vmware-host-modules/archive/workstation-17.5.0.tar.gz](https://github.com/mkubecek/vmware-host-modules/archive/workstation-17.5.0.tar.gz)
```

### 2. Extract the Archive

Extract the downloaded tarball and move into the extracted directory:

```bash
tar -xzf workstation-17.5.0.tar.gz
cd vmware-host-modules-workstation-17.5.0/
```

### 3. Package the Kernel Module Sources

Compress the `vmmon-only` and `vmnet-only` folders into `.tar` archives:

```bash
tar -cf vmmon.tar vmmon-only/
tar -cf vmnet.tar vmnet-only/
```

### 4. Copy Archives to the VMware Source Directory

Move the packaged archives into VMware's module source path:

```bash
sudo cp -v vmmon.tar vmnet.tar /usr/lib/vmware/modules/source/
```

### 5. Build and Install Modules

Compile and install all VMware kernel modules:

```bash
sudo vmware-modconfig --console --install-all
```

---

## Post-Install and Cleanup

If `vmware-modconfig` completes without errors, launch VMware Workstation or VMware Player again. You can then remove the downloaded tarball and extracted directory from your working directory:

```bash
cd ~
rm -rf workstation-17.5.0.tar.gz vmware-host-modules-workstation-17.5.0/
```