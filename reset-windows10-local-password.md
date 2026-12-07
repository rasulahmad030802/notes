# Reset Windows 10 Local Password - Linux Live USB

> Step-by-step recovery guide for clearing a forgotten Windows 10 local account password using a Linux Live USB and `chntpw`.

---

## Prerequisites

- A bootable Linux Live USB drive (Kali Linux, Parrot OS, or Ubuntu) with at least **8 GB** capacity
- Physical access to the target machine running Windows 10 with a **local user account**
- The `chntpw` utility (included by default on Kali and Parrot; installable via `sudo apt install chntpw` on Ubuntu)

---

## Recovery Steps

### 1. Boot into Linux Live

Insert the bootable Linux USB drive, boot the computer from it, and open a root session (`sudo -i` or log in as `root`).

### 2. Navigate to the SAM Directory

Mount the Windows system partition and navigate to the directory containing the `SAM` registry hive:

```text
/Windows/System32/config
```

You can reach this folder in either way:

- **File Manager:** Open the Windows partition, navigate to `Windows` -> `System32` -> `config`, right-click an empty area, and select **Open Terminal Here**.
- **Terminal:** Open a terminal and change directly to the mounted directory using `cd`.

### 3. List Local User Accounts

Display all local usernames stored in the Windows `SAM` database:

```bash
chntpw -l SAM
```

### 4. Clear the User Password

Run `chntpw` against the target username (replace `username` with the actual Windows account name):

```bash
chntpw -u username SAM
```

For example, for an account named `test`:

```bash
chntpw -u test SAM
```

When prompted by the interactive menu:

1. Press `1` to clear (blank) the user's password.
2. Press `y` when asked to save the changes to the `SAM` hive.

### 5. Reboot into Windows

Reboot the machine and unplug the Linux Live USB drive. Windows 10 will now sign in to the local account without requiring a password.

---

## Alternative - Hiren's BootCD PE

You can also use **Hiren's BootCD PE (HBCD PE)** for local password recovery. It provides a pre-built Windows PE environment packed with diagnostic, repair, and recovery utilities for troubleshooting both hardware and software issues.

---

## Notes

- This procedure applies to **Windows local accounts** on unencrypted partitions (if BitLocker is enabled, the volume must be unlocked first).
- Use this guide only on systems you own or are explicitly authorized to administer.