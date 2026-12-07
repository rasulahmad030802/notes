# Running Windows Executables Without a UAC Prompt - Legacy Batch Methods

> Reference notes for legacy Windows batch techniques (`runas` and `RunAsInvoker`) historically used to launch `.exe` files without triggering a standard UAC elevation prompt.

---

## Status and Compatibility

- **Current Status:** Deprecated and unreliable on updated Windows versions (largely ineffective after April 2021 updates).
- **Potential Applicability:** Legacy or unpatched Windows 7 and outdated Windows 10 builds only.

---

## Method 1 - Launch Using `runas`

Run an executable under the local `administrator` account:

```bat
runas /user:administrator "C:\Program Files\ExampleSoftware\Appname.exe"
```

---

## Method 2 - Suppress UAC Prompt with `RunAsInvoker`

Override the compatibility layer to run the executable under the current user's privilege level without prompting for elevation:

```bat
set __COMPAT_LAYER=RunAsInvoker
start "" "C:\Program Files\ExampleSoftware\Appname.exe"
```

---

## Usage

1. Copy either code snippet into a plain text editor (such as Notepad).
2. Replace `C:\Program Files\ExampleSoftware\Appname.exe` with the full path and executable name of your target application.
3. Save the file with a `.bat` extension (for example, `launch_app.bat`).
4. Double-click the `.bat` file to execute it.

---

## Technical Notes

- `RunAsInvoker` does not grant actual administrator privileges; it suppresses the UAC prompt and runs the process with the invoking user's standard token. Applications that modify protected system files or registry keys will still fail without real elevation.
- `runas /user:administrator` still prompts for a password unless credentials are already cached or the account is configured without one.
- Documented strictly for educational reference and legacy system administration on authorized machines.