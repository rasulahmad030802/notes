# Running a Full Linux Desktop on Android with Termux and DroidDesk

A technical, step-by-step deployment guide for setting up a native Linux desktop environment inside Android (non-rooted) using **Termux**, **Termux:X11**, and **DroidDesk** (`orailnoor/DroidDesk`).

---

## 1. Tested Environment & Software Stack

This guide is documented and verified on the following hardware and software configuration:

| Component | Specification / Version |
| :--- | :--- |
| **Device** | Infinix Note 40 (`X6853`) |
| **SoC / CPU** | MediaTek Helio G99 Ultimate (6nm, `aarch64` / `arm64-v8a`) |
| **GPU** | Mali-G57 MC2 |
| **RAM / Storage** | 8 GB LPDDR4X / 256 GB UFS 2.2 |
| **OS / UI** | Android 14 (XOS 14), Non-Rooted |
| **Termux** | `v0.118.3` (F-Droid / GitHub Release) |
| **Termux:X11** | Latest Nightly Build (`arm64-v8a`) |
| **DroidDesk** | `orailnoor/DroidDesk` (`main` branch setup script) |
| **Desktop Environment** | XFCE4 (Recommended for Mali-G57 MC2) |
| **Container** | PRoot-Distro (Ubuntu / Debian) + Termux User Repository (TUR) |

---

## 2. Critical Prerequisite: F-Droid vs. Google Play Store

**Do not install Termux from the Google Play Store.**

The Google Play Store build (`googleplay.*`) is a diverged, policy-restricted variant. It enforces strict storage sandboxing (restricting `/storage/emulated/0` access), alters how binaries execute, and breaks compatibility with Termux:X11, TUR packages, and DroidDesk setup scripts.

* **Recommended Source:** [F-Droid (`com.termux`)](https://f-droid.org/en/packages/com.termux/) — `v0.118.3` (Universal APK).
* **Alternative Source:** [Termux GitHub Releases](https://github.com/termux/termux-app/releases) — `termux-app_v0.118.3+github-debug_arm64-v8a.apk`.

> **Note:** Do not mix APKs from F-Droid and GitHub Releases, as they are signed with different keys and cannot be updated interchangeably.

---

## 3. Android 14 / XOS 14 System Preparation

Android 12+ (including XOS 14 on the Infinix Note 40) enforces a **Phantom Process Killer** that terminates Termux child processes with `Process completed (signal 9)` when running a desktop environment. Configure the following before installation:

### 3.1. Disable Child Process Restrictions
1. Open **Settings > My Phone** and tap **Build Number** 7 times to enable Developer Options.
2. Navigate to **Settings > System > Developer Options**.
3. Locate and enable **Disable child process restrictions**.

*(If this toggle is hidden on your XOS build, connect the device to a PC with ADB and run:)*
```bash
adb shell "/system/bin/device_config set_sync_disabled_for_tests persistent"
adb shell "/system/bin/device_config put activity_manager max_phantom_processes 2147483647"
```

### 3.2. Disable XOS Battery Optimization
1. Go to **Settings > App Management > App List**.
2. Select **Termux** and **Termux:X11** (after installing them).
3. Under **Battery**, set both apps to **Unrestricted** to prevent XOS from suspending the X11 display server in the background.

---

## 4. Installation Walkthrough

### Step 1: Install Termux and Termux:X11
1. Download and install **Termux `v0.118.3`** from [F-Droid](https://f-droid.org/en/packages/com.termux/).
2. Download and install the latest **Termux:X11** APK (`app-arm64-v8a-debug.apk` or universal) from the [Termux:X11 Nightly Releases](https://github.com/termux/termux-x11/releases/tag/nightly).

### Step 2: Initial Termux Configuration
Open Termux and grant storage permissions, then update the base repositories:

```bash
termux-setup-storage
pkg update -y && pkg upgrade -y
pkg install -y curl git
```

*(If prompted during `pkg upgrade` about configuration files, press `Enter` to keep the default maintainer version.)*

### Step 3: Run the DroidDesk Setup Script
Download and execute the official DroidDesk setup script:

```bash
curl -sL https://raw.githubusercontent.com/orailnoor/DroidDesk/main/termux-linux-setup.sh -o setup.sh
bash setup.sh
```

During the interactive setup, the script will:
1. Enable the `x11-repo` and `tur-repo` (Termux User Repository).
2. Prompt you to select a Desktop Environment. **Select XFCE4** for the best balance of responsiveness and memory usage on the Helio G99 / 8 GB RAM configuration.
3. Configure rendering. Because the Infinix Note 40 uses a **Mali-G57 MC2** GPU (not Qualcomm Adreno), Turnip/Zink Vulkan acceleration is skipped, and the script automatically configures **Mesa software rendering**.
4. Install core utilities (Firefox, Git, Python) and set up a **PRoot** Linux container (Ubuntu/Debian/Kali) with an App Bridge for menu syncing.

---

## 5. Launching and Managing the Desktop

### Start the Desktop Session
Run the launch script inside Termux:

```bash
bash ~/start-x11.sh
```

Once the server initializes on `DISPLAY=:0`, switch to the **Termux:X11** Android app to view and interact with your XFCE4 desktop.

### Recommended Termux:X11 App Settings
Open the Termux:X11 app preferences for optimal usability on the 6.78-inch `1080x2436` AMOLED display:
* **Display resolution mode:** `Custom` (`1280x720` or `1600x900` for readable UI scaling) or `Scaled` (`150%`–`200%`).
* **Fullscreen on device display:** Enabled.
* **Show additional keyboard:** Enabled (useful when no physical Bluetooth keyboard is attached).
* **Touchscreen input mode:** `Trackpad` (recommended for precision desktop navigation).

### Installing Additional Linux Apps (PRoot)
For applications not available natively in Termux/TUR (e.g., Wireshark, full APT packages), install them inside the PRoot container and sync them to the XFCE application menu:

```bash
bash ~/start-proot.sh
apt update && apt install -y <package-name>
exit
bash ~/proot-menu-sync.sh
```

---

## 6. Hardware-Specific Notes (Infinix Note 40)

* **GPU Acceleration:** Hardware-accelerated OpenGL/Vulkan via Turnip is exclusive to Qualcomm Adreno GPUs. On the MediaTek Mali-G57 MC2, 2D desktop usage, coding (VS Code, Neovim), and web browsing work smoothly via Mesa software rendering, while heavy 3D workloads (e.g., Blender) will have high CPU usage and low frame rates.
* **External Monitor Output:** The Infinix Note 40 features a USB Type-C 2.0 port with OTG support, which does **not** support native USB-C DisplayPort Alt Mode. To use an external monitor, use VNC over local Wi-Fi/USB tethering, scrcpy to a host PC, or a DisplayLink-compatible adapter.
* **Peripherals:** Bluetooth keyboards and mice pair natively with Android and pass input directly into Termux:X11 without extra configuration.

---

## 7. Troubleshooting

| Issue | Cause | Solution |
| :--- | :--- | :--- |
| `Process completed (signal 9)` | Android 14 Phantom Process Killer | Enable **Disable child process restrictions** in Developer Options or apply the ADB command in Section 3.1. |
| Black screen in Termux:X11 | X11 server not running or display mismatch | Close Termux:X11, run `pkill -f termux.x11` in Termux, and re-run `bash ~/start-x11.sh`. |
| `Repository is under maintenance` | Default Termux mirror unreachable | Run `termux-change-repo` and select a different mirror group (e.g., Mirrors by Grimler). |
| App freezes when switching windows | XOS aggressive background killing | Set both Termux and Termux:X11 battery usage to **Unrestricted** in XOS settings. |

---

## References

* [DroidDesk Repository (`orailnoor/DroidDesk`)](https://github.com/orailnoor/DroidDesk)
* [Termux Application (`termux/termux-app`)](https://github.com/termux/termux-app)
* [Termux:X11 Display Server (`termux/termux-x11`)](https://github.com/termux/termux-x11)