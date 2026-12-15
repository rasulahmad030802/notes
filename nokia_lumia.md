# Complete Nokia / Microsoft Lumia Revival Guide (2026 Edition)
### OS Compatibility, RM Identification, Spec A vs. Spec B, Bootloader Unlock (Spec B Focus) & `.xap` / `.appx` Sideloading

---

> ## ⚠️ IMPORTANT DISCLAIMER & SECURITY NOTICE (READ BEFORE PROCEEDING)
>
> 1. **Proceed at Your Own Risk:** Unlocking the bootloader, flashing firmware (`.ffu`), enabling Root Access, and injecting system binaries (`CMD Injector`) modify low-level device partitions. Mistakes, power loss, cable disconnection, or incompatible files can result in a **soft brick or permanent hard brick** (`QHSUSB_BULK` / `QDLoader 9008`), particularly on older Spec A units equipped with aging **Samsung eMMC** flash memory. Always create a full ROM backup first.
> 2. **End-of-Life & Community-Maintained Ecosystem:** Microsoft officially ended Windows Phone 8.1 support in **July 2017** (Store shut down in December 2019) and Windows 10 Mobile support in **January 2020**. Official firmware servers, Microsoft's original WDRT download links, `wpinternals.net`, and `lumiafirmware.com` (shut down October 7, 2026) are offline. Every tool, firmware mirror, and `.xap`/`.appx` archive listed in this guide is **community-maintained or fan-archived**. Verify files and do **not** sign in with primary banking, work, or sensitive personal accounts on legacy modded devices.
> 3. **Browser & TLS Limitations (`TLS 1.1` / `TLS 1.2` / No `TLS 1.3`):**
>    - **Windows Phone 8.1** does **not** support **TLS 1.3**. Internet Explorer 11 defaults to legacy **TLS 1.0 / 1.1** and only supports a limited subset of **TLS 1.2** cipher suites (`ECDHE+ECDSA`), while its root CA certificate store has been outdated for years. Consequently, most modern HTTPS websites will fail to load or show certificate/handshake errors out of the box.
>    - **Windows 10 Mobile** (up to Build `15254` / 1709) supports **TLS 1.2** maximum (no native TLS 1.3), though community browsers such as **MetroSurf** significantly improve compatibility on W10M.

---

## 1. Lumia Generations & Operating System Support Matrix

Before flashing or unlocking, identify which generation your Lumia belongs to and its maximum supported OS:

| Lumia Generation & Series | Representative Models | Original Factory OS | Maximum Official OS | Community / Unofficial Upgrade Path | WPInternals Support |
|---|---|---|---|---|---|
| **Gen 1 (`x10` / `800` / `900`)** | Lumia 505, 510, 610, 710, 800, 900 | Windows Phone 7.5 | Windows Phone 7.8 | Legacy WP7 homebrew only (Windows CE kernel) | **No** (Not supported) |
| **Gen 2 (`x20` Series — 512 MB RAM)** | Lumia 520, 521, 620, 625, 720 | Windows Phone 8.0 | **WP 8.1 Update 1** (Lumia Denim) | WP 8.1 Update 2 (GDR2) via custom CAB/FFU | **Yes** (Spec A) |
| **Gen 2 (`x20` Series — 1 GB+ RAM)** | Lumia 525, 526, 810, 820, 822, 920, 925, 928, 1020, 1320 | Windows Phone 8.0 | **WP 8.1 Update 1** (Lumia Denim) | WP 8.1 GDR2 or W10M (1511/1607) via registry spoof | **Yes** (Spec A*) |
| **Gen 2 Phablet (`1520`)** | Lumia 1520 | Windows Phone 8.0 | **Windows 10 Mobile** (1607) | W10M 1709 via registry spoof / Windows on ARM | **Yes** (Spec B) |
| **Gen 3 (`x30` / `x40` — 512 MB RAM)** | Lumia 530, 630, 635 (512 MB) | Windows Phone 8.1 | **WP 8.1 Update 1 / 2** | Stays best on WP 8.1 | **Yes** (Spec B) |
| **Gen 3 (`x30` / `x40` — 1 GB+ RAM)** | Lumia 430, 435, 532, 535, 540, 635 (1 GB), 636, 638, 640, 640 XL, 730, 735, 830, 929 (Icon), 930 | Windows Phone 8.1 | **Windows 10 Mobile** (1607 / 1709) | Can downgrade to WP 8.1 or upgrade to W10M 1709 | **Yes** (Spec B) |
| **Gen 4 (`x50` Series)** | Lumia 550, 650, 950, 950 XL | Windows 10 Mobile | **Windows 10 Mobile** (1709) | W10M 1709 / Windows 10 & 11 on ARM (950/950 XL) | **Yes** (Spec B) |

*\*Note: Within Spec A, Lumia 720, 810, and 1320 lack publicly leaked Engineering SBL3 files and cannot be bootloader-unlocked.*

---

## 2. How to Check Your Exact Model (`RM-xxxx`), OS Build & Bootloader Spec

Marketing names (e.g., *"Lumia 1020"* or *"Lumia 520"*) are **not** enough to download firmware. You must match your device's exact **`RM-xxxx`** hardware type (for example, Lumia 1020 exists as `RM-875` Global, `RM-876` Americas, and `RM-877` AT&T; Lumia 520 exists as `RM-914`, `RM-915`, and `RM-917`).

### Method A: On the Phone
1. Go to **Settings → About → More info**:
   - **OS version:** `8.10.14219.xxx` / `8.10.14234.xxx` = WP 8.1 Update 1 (Denim); `8.10.15137.148` / `8.10.15148.160` = WP 8.1 Update 2 (GDR2); `10.0.15254.xxx` = Windows 10 Mobile 1709.
   - **Firmware revision number:** Shows your current radio/bootloader build.
2. Go to **Settings → Extras + info**:
   - Displays the exact **`RM-xxx`** code, manufacturer variant, and Lumia firmware generation (*Amber, Black, Cyan, Denim*).

### Method B: Physical Hardware Labels
* **Removable-battery models (e.g., Lumia 520):** Remove the back cover and battery to read `Type: RM-xxx` and the 7-character **`Product Code`** (e.g., `059Sxxx`).
* **Unibody models (e.g., Lumia 1020):** Check the SIM card tray or subtle etching on the rear housing for `RM-xxx`.

### Method C: Via WPInternals on Windows PC (Most Reliable)
1. Install **WDRT Patched** (for Lumia USB drivers), connect your powered-on phone via USB, and open **WPInternals**.
2. Open the **Info** tab: WPInternals automatically reads `ProductType` (`RM-xxx`), `ProductCode`, `eMMC` manufacturer, and explicitly reports whether your phone uses **Bootloader Spec A** or **Bootloader Spec B**.

---

## 3. Spec A vs. Spec B: Model Table & Technical Differences

**Spec A** and **Spec B** are hardware/bootloader classifications defined by **WPInternals** based on the Qualcomm SoC generation and UEFI SecureBoot implementation.

### Lumia Models by Bootloader Spec

| Bootloader Spec A Models (Snapdragon S4 / SecureBoot v1) | Bootloader Spec B Models (Snapdragon 2xx, 4xx, 8xx / SecureBoot v2) |
|---|---|
| **Lumia 520 / 520T** (`RM-913`, `RM-914`, `RM-915`, `RM-917`) | **Lumia 430 / 435** (`RM-1068`, `RM-1069`, `RM-1070`, `RM-1071`, `RM-1099`) |
| **Lumia 521** (`RM-917`) | **Lumia 530** (`RM-1017`, `RM-1018`, `RM-1019`, `RM-1020`) |
| **Lumia 525 / 526** (`RM-997`, `RM-998`) | **Lumia 532** (`RM-1031`, `RM-1032`, `RM-1034`, `RM-1115`) |
| **Lumia 620** (`RM-846`) *(High brick risk)* | **Lumia 535** (`RM-1089`, `RM-1090`, `RM-1091`, `RM-1092`) |
| **Lumia 625 / 625H** (`RM-941`, `RM-942`, `RM-943`) | **Lumia 540** (`RM-1140`, `RM-1141`) |
| **Lumia 720 / 720T** (`RM-885`, `RM-887`) *(No public SBL3 — not unlockable)* | **Lumia 550** (`RM-1127`, `RM-1128`) |
| **Lumia 810** (`RM-878`) *(No public SBL3 — not unlockable)* | **Lumia 630 / 635 / 636 / 638** (`RM-974`, `RM-975`, `RM-976`, `RM-977`, `RM-978`, `RM-1010`, `RM-1027`) |
| **Lumia 820** (`RM-824`, `RM-825`, `RM-826`) | **Lumia 640 / 640 XL** (`RM-1062`–`RM-1067`, `RM-1072`–`RM-1077`, `RM-1096`, `RM-1109`, `RM-1113`) |
| **Lumia 822** (`RM-845`) | **Lumia 650** (`RM-1150`, `RM-1152`, `RM-1153`, `RM-1154`) |
| **Lumia 920 / 920T** (`RM-820`, `RM-821`, `RM-822`, `RM-867`) | **Lumia 730 / 735** (`RM-1038`, `RM-1039`, `RM-1040`) |
| **Lumia 925 / 925T** (`RM-892`, `RM-893`, `RM-910`, `RM-955`) | **Lumia 830** (`RM-983`, `RM-984`, `RM-985`, `RM-1049`) |
| **Lumia 928** (`RM-860`) | **Lumia 929 (Icon) / 930** (`RM-927`, `RM-1045`, `RM-1087`) |
| **Lumia 1020** (`RM-875`, `RM-876`, `RM-877`) | **Lumia 1520** (`RM-937`, `RM-938`, `RM-939`, `RM-940`) |
| **Lumia 1320** (`RM-994`, `RM-995`, `RM-996`) *(No public SBL3 / no Mass Storage)* | **Lumia 950 / 950 XL** (`RM-1085`, `RM-1104`, `RM-1105`, `RM-1116`, `RM-1118`) |

### Key Technical Differences: Spec A vs. Spec B

* **Chipset & Security Architecture:**
  * **Spec A** runs on older Qualcomm Snapdragon S4 processors (`MSM8227` / `MSM8960`) with **1st-generation UEFI SecureBoot**.
  * **Spec B** runs on newer Snapdragon 200, 400, 800, 808, or 810 processors with **2nd-generation UEFI SecureBoot v2**.
* **How the Bootloader Is Unlocked (Required Files):**
  * **Spec A** directly replaces the bootloader's `SBL3` partition with a leaked engineering binary. WPInternals asks for **3 files**:
    1. Original stock `.ffu` matching your `RM-xxxx`.
    2. Emergency programmer files (`.hex` and/or `.mbn`).
    3. Device-specific **Engineering SBL3** file.
  * **Spec B** cannot overwrite UEFI directly. Instead, WPInternals exploits a **Flashing Profile** vulnerability in newer UEFI implementations. WPInternals asks for **3 files**:
    1. Original stock `.ffu` matching your `RM-xxxx`.
    2. Emergency loader files (`.ede` and/or `.edp`).
    3. A **Donor FFU** — a stock firmware file from a native Windows 10 Mobile device (most commonly **Lumia 950 XL `RM-1085`**, or Lumia 950 / 650 / 550). *Note: The Donor FFU is **not** flashed onto your phone; WPInternals only extracts signed bootloader components from it.*
* **Mass Storage Mode Behavior:**
  * **Spec A** can enter Mass Storage mode via WPInternals, holding the Camera shutter button during boot, or `thor2` CLI commands.
  * **Spec B** enters Mass Storage mode via WPInternals and requires a forced **Soft Reset** (hold `Volume Down + Power` for ~10 seconds until it vibrates) to exit Mass Storage mode.

---

## 4. Active 2026 Download Links & Community Repositories

Because official Microsoft recovery links, `lumiafirmware.com`, and `wpinternals.net` are offline, use these active, community-verified sources:

### A. Firmware (`.ffu`), Emergency Files, SBL3 & Donor FFU
* **Primary Firmware Database:** [LumiaDB](https://lumiadb.com/) — Hosts stock `.ffu` images, Spec A Engineering SBL3s, Spec B Emergency Loaders (`.ede`/`.edp`), and the **Donor FFU** (`RM-1085`).
  * *Substitution Rule:* If your exact 7-digit `Product Code` is not listed, **any `.ffu` with the exact same `RM-xxxx` number works** (except on certain carrier-locked AT&T / Verizon variants).
* **Emergency Files Mirror:** [ProtoBetaTest Lumia Emergency Files](https://protobetatest.com/download/lumia-emergency-files/)

### B. Flashing & Bootloader Unlock Tools
* **WDRT Patched (by `andrew64dev`):** [GitLab Repository](https://gitlab.com/andrew64dev/wdrt-patched) | [Direct Installer](https://gitlab.com/andrew64dev/wdrt-patched/-/raw/main/WDRTPatchedInstaller.exe) — Redirects Windows Device Recovery Tool to LumiaDB's active servers and installs all required Lumia USB & `thor2` drivers.
* **WPInternals (Latest Official Releases — Spec B & Spec A):** [GitHub Releases (`ReneLergner/WPinternals`)](https://github.com/ReneLergner/WPinternals/releases)
* **WPInternals 1.2 + Engineering SBL3 Bundle (by `ANILxTR` — Great for Spec A):** [Google Drive Mirror](https://drive.google.com/file/d/1wubcXaGRsybzIsijr8iqKBidYVP0msIg/view) — Classic archive containing `WPInternals 1.2` and `Engineering-SBL3s` for Spec A devices (such as Lumia 520 & 1020).

### C. Sideloading, Storefronts & On-Device Tools
* **CMD Injector WP8 (by `fadilfadz01`):** [GitHub Releases](https://github.com/fadilfadz01/CMD.Injector_WP8/releases) — Essential on-device command prompt, system tweak tool, and **PacMan Package Installer** for WP 8.1.
* **Live Store (WP 8.1 Active Storefront):** [Live Store Web](https://store.live.net.co/) | [Getting Started Guide](https://www.onelive.me/help/store/article/1) — Community-curated store hosting verified working WP 8.1 apps.
* **Windows Universal Tool (W.U.T.):** [GitHub Repository (`basharast/wut`)](https://github.com/basharast/wut) — Desktop & W10M client indexing 1,200+ WP8.1 apps, 1,100+ games, and 400+ W10M apps.
* **MetroSurf Browser (W10M):** [GitHub Releases](https://github.com/MetroSurf/MetroSurf/releases) — Updated community web browser for Windows 10 Mobile.

### D. Mega App & Game Archives + Community Guides
* **Windows Phone 8.1 Group Repository (MEGA):** [Open MEGA Folder](https://mega.nz/folder/GBYg3aDC#gZQXiuRxtLm41V5eExU9xw)
  - Contains `!WP8.1 Guides`, `WP8.1 PC Tools` (including **WP8.1 SDK Tools Lite / XAP Deployer**), `Camera + Photos`, `Game Emulators`, `Multimedia`, `Social Media`, `Tools & Tweaks`, and `Utilities`.
* **WP Games Repository (MEGA):** [Open MEGA Folder](https://mega.nz/folder/83QxkCzT#pnyBji6wTC0wY1Yfdq3Jfw)
  - Massive archive of `.xap` and `.appx` games (including *Angry Birds* titles, classic Xbox Live / Gameloft / Rovio games) plus `#FIX Game Deployment Errors.pdf`.
* **Community Reference Threads & Groups:**
  - ANILxTR Technopat Guides: [Lumia Bootloader Unlock Guide](https://www.technopat.net/sosyal/konu/guncel-lumia-serisi-bootloader-unlock-rehberi.1517353/) & [Lumia GDR2 (Update 2) Guide](https://www.technopat.net/sosyal/konu/guncel-lumia-serisi-gdr2-update-2-guncelleme.1519072/) (Telegram community: `t.me/lumiaturkiye`)
  - DonanımHaber Lumia Thread: [Lumia Cihazları Ana Konusu](https://forum.donanimhaber.com/lumia-cihazlari-2021-ana-konusu--143353460)

---

## 5. Step-by-Step: Clean Flash / Upgrade to Latest WP 8.1

Before unlocking your bootloader, ensure your device is running a clean, up-to-date stock Windows Phone 8.1 firmware (such as **Lumia Denim** `8.10.14219.xxx` / `8.10.14234.xxx`). **Never install official OTA updates after unlocking your bootloader**, as OTA updates will break patched boot partitions.

### Option 1: Automatic Flash via WDRT Patched (Easiest)
1. Install and launch **WDRT Patched** (`WDRTPatchedInstaller.exe`) on a Windows 10/11 PC.
2. Connect your Lumia via USB. If it is not detected automatically, click **"My device was not detected" → Lumia**, then power off or reboot the phone while connected.
3. WDRT Patched will query LumiaDB for your `RM-xxxx` firmware, download the latest official WP 8.1 `.ffu`, and flash it cleanly.

### Option 2: Manual Flash via WPInternals or `thor2` CLI
1. Download your exact `RM-xxxx` `.ffu` file from **LumiaDB**.
2. **Using WPInternals:** Go to **Flash → Flash original FFU**, select your downloaded `.ffu`, and click **Flash**.
3. **Using `thor2` (Command Prompt as Administrator):**
   - Put the phone into **Flash Mode** (power off completely, then hold **Volume Down** while plugging in the USB cable until the lightning bolt + gear icon appears).
   - Run:
     ```bat
     cd "C:\Program Files (x86)\Microsoft Care Suite\Windows Device Recovery Tool"
     thor2 -mode uefiflash -ffufile "C:\Path\To\Your_RM-xxxx.ffu" -do_full_nvi_update -do_factory_reset -reboot
     ```

*(Optional — WP 8.1 Update 2 / GDR2): Supported WP 8.1 devices (including Lumia 520, 630, 920, 1020, etc.) can be updated to build `8.10.15137.148` / `8.10.15148.160` (categorized Settings + Bluetooth HID keyboard support) after unlocking the bootloader and temporarily disabling Root Access, following ANILxTR's GDR2 guide.*

---

## 6. Step-by-Step Walkthrough: Bootloader Unlock & Root Access (Spec B)

### Prerequisites
* A Windows 7 / 10 / 11 PC (use a direct **USB 2.0** motherboard port; avoid unpowered USB hubs).
* **WDRT Patched** installed (provides required Nokia/Microsoft emergency & flash drivers).
* **WPInternals** (latest release from GitHub) extracted to a simple path like `C:\WPInternals\`.
* **Phone Preparation:**
  1. Charge battery to **at least 50%** (100% recommended).
  2. Turn **OFF** Device Encryption / BitLocker (`Settings → Device encryption`), then reboot if toggled.
  3. **Remove any microSD card** before unlocking (reinsert after the unlock completes).

### Step 1: Create a Full ROM Backup
1. Connect your phone in Normal Mode and launch `WPInternals.exe`.
2. Wait for WPInternals to read your device info and confirm it detects your `RM-xxxx` and **Spec B** status.
3. In the left sidebar under **Platform**, click **Backup**.
4. Choose a destination folder with at least 8–16 GB free space and create a full ROM backup.

### Step 2: Gather the 3 Required Files for Spec B
Download the following three files from **LumiaDB** into a dedicated folder (e.g., `C:\LumiaFiles\`):
1. **Original Stock FFU:** The `.ffu` matching your phone's `RM-xxxx` code.
2. **Emergency Loader Files:** The `.ede` and/or `.edp` files listed on your device's LumiaDB page.
3. **Donor FFU:** Download the `RM-1085` (Lumia 950 XL) FFU using the **Donor FFU** button on LumiaDB.

### Step 3: Unlock the Bootloader (Spec B Flow)
1. In WPInternals, go to **Unlock → Unlock bootloader** in the left menu.
2. When prompted to switch the phone to **Flash Mode**, click **OK** and wait for the lightning bolt + gear screen.
3. WPInternals will prompt you to select the 3 files in order:
   - **Select Original FFU** → browse to your `RM-xxxx` `.ffu`.
   - **Select Emergency Loader** → browse to your `.ede` / `.edp` file.
   - **Select Donor FFU** → browse to the `RM-1085` Donor `.ffu`.
4. Click **Unlock** and **do not touch or unplug the USB cable**.
   - During the **Flashing Profile** exploit on Spec B devices, the phone will automatically reboot several times between Normal Mode, Flash Mode, and Emergency Mode (`QDLoader 9008`). This is completely normal and takes 10–20 minutes.
5. Once complete, WPInternals displays **"Bootloader unlocked!"** and the phone boots back to the Start screen.

### Step 4: Enable Root Access (Required for Sideloading on WP 8.1)
1. In WPInternals, select **Unlock → Enable Root Access** from the left sidebar.
2. Provide the requested **Original FFU** (and **Donor FFU** if asked) and click **Unlock / Enable**.
3. Wait for WPInternals to patch the MainOS partition and reboot the device. Your WP 8.1 device is now fully jailbroken and ready for unsigned `.xap` and `.appx` deployment.

> ### 🔄 Summary of Differences When Unlocking Spec A Devices (e.g., Lumia 1020 & Lumia 520)
> If you are unlocking a **Spec A** model such as the **Lumia 1020** (`RM-875/876/877`) or **Lumia 520** (`RM-914/915/917`):
> * Follow the exact same prerequisites, backup, and WPInternals flow above (either with the latest WPInternals or **WPInternals 1.2** from ANILxTR's archive).
> * Instead of a Donor FFU, supply:
>   1. **Original Stock FFU** (`RM-875` / `RM-914`, etc.)
>   2. **Emergency Programmer** (`.hex` and/or `.mbn`)
>   3. **Engineering SBL3** for your exact model (e.g., `SBL3_RM-875` or `SBL3_RM-914`).
> * In **Enable Root Access**, Spec A only requires your Original FFU (no Donor FFU).

---

## 7. Sideloading Apps & Games (e.g., *Angry Birds*, *YouTube*, Custom `.xap` / `.appx`)

Once Bootloader Unlock and Root Access are enabled on Windows Phone 8.1, you only need a PC **once** to deploy an on-device installer (`CMD Injector WP8` and/or `Live Store`). After that, you can install all games and apps directly on the phone.

### Step 1: Set Up PC Deployment Tools (`WP8.1 SDK Tools Lite`)
1. From the **WP8.1 Group MEGA Repository** (`WP8.1 PC Tools` folder), download and install **WP8.1 SDK Tools Lite** (which provides **Windows Phone Application Deployment 8.1**).
2. Ensure your phone's screen is **unlocked and awake** while deploying from PC.

### Step 2: Deploy & Activate `CMD Injector WP8`
1. Download **`CMD.Injector_WP8_v1.3.0.0.xap`** from [fadilfadz01's GitHub Releases](https://github.com/fadilfadz01/CMD.Injector_WP8/releases).
2. Open **Windows Phone Application Deployment 8.1** on your PC:
   - **Target:** `Device`
   - **App file:** Browse to `CMD.Injector_WP8_v1.3.0.0.xap`
   - Click **Deploy**.
3. On your phone, open **CMD Injector** from the app list and tap **Inject**.
4. Verify that the **Inject** button disappears and is replaced by **Re-inject** and **Un-inject**, then **reboot your phone**.

### Step 3: Install Games & Apps Directly on the Phone (No PC Required)
1. Download your desired `.xap`, `.appx`, or `.appxbundle` files — for example:
   - *Angry Birds*, *Angry Birds Space*, *Angry Birds Star Wars*, *Temple Run*, etc. from the **WP Games MEGA Repository**.
   - Social, multimedia, or utility apps from the **WP8.1 Group MEGA Repository** or **W.U.T.**
2. Transfer the files into your phone's **`Downloads`** folder (or SD card) via USB MTP.
3. Open **CMD Injector → PacMan Installer** (Package Installer):
   - Tap **Browse** and select your game/app file.
   - **If installing a `.xap` file** (e.g., classic *Angry Birds*): Set Deployment option to **`Deployment mode`** → tap **Install**.
   - **If installing a WP 8.1 `.appx` or `.appxbundle` file**: Set Deployment option to **`None`** → tap **Install**.
   - *(Note: If an `.appx` package includes a `.cer` certificate file, tap the `.cer` file in the phone's File Explorer to install the certificate first, then install the `.appx` via PacMan.)*

### Alternative: One-Tap App Store (`Live Store`)
1. Download the **Live Store `.xap`** from [`store.live.net.co/app/145`](https://store.live.net.co/app/145).
2. Deploy it once using **Windows Phone Application Deployment 8.1** on your PC.
3. Open **Live Store** on your phone to browse categories and tap **Get** to download and install working WP 8.1 apps over Wi-Fi.

---

## 8. Quick Troubleshooting

| Error / Issue | Cause | Fix |
|---|---|---|
| **`0x81030120` (Capability / Interop error)** | Root Access / Interop Unlock is not active | Re-run **Enable Root Access** in WPInternals and reboot. |
| **`0x89731B01` / PC Deployer fails to connect** | `IpOverUsbSvc` service stalled or screen locked | Keep phone screen unlocked; restart **Windows Phone IP over USB Transport (`IpOverUsbSvc`)** in `services.msc`. |
| **`.appx` fails with missing dependency** | App requires `Microsoft.VCLibs` or `WinJS` framework | Install the matching ARM `.appx` dependency package first (available in the WP8.1 MEGA repo & `#FIX Game Deployment Errors.pdf`). |
| **Phone stuck in Flash Mode / Red Nokia screen** | Interrupted flash or mismatched variant | Re-flash stock `RM-xxxx` `.ffu` via **WDRT Patched** or `thor2 -mode uefiflash`. |
| **Phone black screen (`QDLoader 9008` in Device Manager)** | Interrupted bootloader unlock | Follow LumiaDB's `thor2` emergency recovery guide using your `RM-xxxx` emergency files (`.ede`/`.edp` or `.hex`/`.mbn`). |