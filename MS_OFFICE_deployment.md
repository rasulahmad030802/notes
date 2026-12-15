# Microsoft Office Deployment Guide (ODT)

A concise, step-by-step guide to deploying Microsoft Office on a clean Windows OS using the official **Office Deployment Tool (ODT)**.

---

## 1. Office Versions & Licensing Explained

Before deploying, choose the right product and license type for your needs.

| Feature | Microsoft 365 (Cloud / Subscription) | Office LTSC / Perpetual (2021 / 2024) |
| :--- | :--- | :--- |
| **Licensing Model** | Monthly/Annual Subscription | One-time purchase (Perpetual) |
| **Feature Updates** | Continuous (New features & AI/Copilot) | Security & bug fixes only (No new features) |
| **Cloud Integration** | Full (OneDrive, Teams, Cloud collaboration) | Limited / Local-first |
| **Activation** | User-based (Microsoft Account / Entra ID) | Device-based (MAK Key or KMS Server) |
| **Best For** | Modern workplaces, cloud users, always up-to-date | Air-gapped systems, offline PCs, fixed environments |

### Retail vs. Volume Licensing
*   **Retail:** Designed for consumers and small businesses (1–5 devices). Activated via a Microsoft Account or single-use product key.
*   **Volume (LTSC / Enterprise):** Designed for organizations and IT admins. Uses **KMS (Key Management Service)** or **MAK (Multiple Activation Key)** for bulk deployment and offline activation.

> **Recommendation:**
> *   Choose **Microsoft 365 Apps for Enterprise** if you have an active M365 subscription and internet access.
> *   Choose **Office LTSC Professional Plus 2024 (Volume)** if you need a stable, offline-capable, one-time-licensed Office without cloud dependencies.

---

## 2. Official Sources

Always download tools directly from Microsoft:

1.  **Office Deployment Tool (ODT):** [Microsoft Download Center](https://www.microsoft.com/en-us/download/details.aspx?id=49117)
2.  **Office Customization Tool (OCT):** [config.office.com](https://config.office.com/) *(Web UI to generate your `configuration.xml`)*

---

## 3. Step 0: Clean Existing Office (Mandatory Check)

Even on a fresh Windows installation, OEM pre-installed trials (e.g., *Microsoft 365 en-us*, *OneNote*) often exist and will cause deployment conflicts.

*   **If no Office is installed:** Skip to **Step 1**.
*   **If any Office version exists:** Uninstall it completely first.
    1.  Go to **Settings > Apps > Installed apps** and uninstall any Microsoft 365 / Office entries.
    2.  *(Optional / Recommended for stubborn installs)* Add `<RemoveMSI />` to your XML or use the [Microsoft Support and Recovery Assistant (SaRA)](https://aka.ms/SaRA-officeUninstallFromPC) to scrub leftover registry keys.
    3.  **Restart the PC.**

---

## 4. Step-by-Step Deployment

### Step 1: Download & Extract ODT
1.  Download `officedeploymenttool_xxxxx.exe` from the official link above.
2.  Create a folder at `C:\ODT`.
3.  Run the `.exe` and extract the files into `C:\ODT`. You will see `setup.exe` and sample `.xml` files.

### Step 2: Create `configuration.xml`
You can generate a custom XML at [config.office.com](https://config.office.com/) or create a file named `configuration.xml` inside `C:\ODT` using one of the templates below.

**Example: Office LTSC Professional Plus 2024 (64-bit, Volume, English)**
```xml
<Configuration>
  <Add OfficeClientEdition="64" Channel="PerpetualVL2024">
    <Product ID="ProPlus2024Volume">
      <Language ID="en-us" />
      <!-- Exclude apps you don't need -->
      <ExcludeApp ID="Lync" />
      <ExcludeApp ID="OneDrive" />
    </Product>
  </Add>
  <RemoveMSI />
  <Display Level="Full" AcceptEULA="TRUE" />
</Configuration>
```

*(Note: For Microsoft 365 Apps for Enterprise, change `Channel` to `Current` and `Product ID` to `O365ProPlusRetail`.)*

### Step 3: Download Installation Files (For Offline / Bulk Use)
Open **Command Prompt (Admin)** and run:
```cmd
cd C:\ODT
setup.exe /download configuration.xml
```
*Wait until the command finishes and returns to the prompt. An `Office` folder (~2.5–3 GB) will appear inside `C:\ODT`. You can copy `C:\ODT` to a USB drive to install on offline PCs.*

### Step 4: Install Office
In **Command Prompt (Admin)**, run:
```cmd
cd C:\ODT
setup.exe /configure configuration.xml
```
*If you skipped Step 3, this command will download and install directly over the internet. If you completed Step 3, it will install locally from the downloaded files.*

---

## 5. Common Errors & Troubleshooting

| Error Code / Message | Cause | Solution |
| :--- | :--- | :--- |
| **"Couldn't install — We found a problem..."** *(or 32-bit/64-bit mismatch)* | An existing Office installation (often a pre-installed 32-bit OEM trial) conflicts with the 64-bit deployment. | Completely uninstall all existing Office apps (see **Step 0**), reboot, and retry. |
| **Error `0-2031` / `30088-1007`** | Network drop, firewall/proxy blocking Microsoft CDN, or insufficient disk space. | Check internet connection, disable VPN/proxy temporarily, ensure at least 10 GB free disk space, and retry. |
| **Error `30015-11` / `30015-45`** | Corrupted previous installation files or antivirus blocking `setup.exe`. | Run the Office Uninstall Troubleshooter, temporarily pause third-party antivirus, and run CMD as **Administrator**. |
| **"Couldn't find the specified configuration file"** | Wrong file path or hidden `.txt` extension (e.g., `configuration.xml.txt`). | Verify you are in `C:\ODT` (`dir` in CMD) and ensure the file is strictly named `configuration.xml`. |
| **Error `0-2054` (Invalid XML)** | Syntax error or mismatched `Product ID` and `Channel` in `configuration.xml`. | Validate your XML or regenerate it cleanly via [config.office.com](https://config.office.com/). |
| **Unlicensed Product (After Install)** | Office is installed, but not yet activated. | Sign in with a licensed M365 account, or activate Volume License via KMS/MAK using `ospp.vbs`. |