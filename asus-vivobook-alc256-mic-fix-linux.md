# Fix: Internal Microphone Not Working on ASUS VivoBook (Realtek ALC256) on Linux

Speakers work fine, the internal microphone shows up in PipeWire/ALSA, and it works flawlessly on Windows — yet on Linux it records pure silence (flat line in browsers, Discord, Zoom, and `arecord`).

This is a well-known Linux kernel issue affecting Realtek **ALC256** (`0x10ec0256`) codecs on ASUS VivoBook laptops across **all** distributions (Arch, CachyOS, Ubuntu, Fedora, Mint, etc.).

### Tested & Confirmed On
- **ASUS VivoBook X509JB** — Intel Core i5-1035G1, Realtek ALC256 (`Subsystem Id: 0x10431ec1`)
- **ASUS VivoBook X509FB** — Intel Core i5-8265U (with fingerprint sensor), Realtek ALC256
- **OS / Stack:** CachyOS (Linux 7.3.x, KDE Plasma Wayland, PipeWire / WirePlumber), applicable to any modern Linux distro

---

## Why This Happens (Root Cause)

1. **Missing Subsystem ID Quirk:** ASUS ships dozens of motherboard revisions with slightly different ALC256 pin wirings. Windows uses OEM-configured Realtek drivers, whereas the Linux kernel (`snd_hda_codec_realtek` / `snd_hda_codec_alc269`) relies on a hardcoded quirk table. If your Subsystem ID isn't matched properly, the kernel routes capture to the wrong pin or fails to initialize codec registers.
2. **Muted/Zeroed `Mic Boost`:** Even when the right pin is active (`Node 0x1b`), ALSA often defaults `Mic Boost` to `0 dB` (`0%`), making input effectively silent.
3. **Stereo Phase Cancellation (Common on VivoBooks):** Some ASUS internal mic arrays wire Left and Right channels 180° out of phase. When apps like Chrome, Discord, or Zoom downmix stereo input to mono, the opposing waves cancel each other out (`+1 + (-1) = 0`), resulting in complete silence.

---

## Phase 1: Diagnostics (What to Check & What It Means)

Run these checks before changing random configs so you know **exactly** which hardware path your laptop uses.

### 1. Verify Running Kernel Matches Installed Modules
*(Especially important on rolling distros like Arch/CachyOS after a system update)*

```bash
uname -r
ls /usr/lib/modules/
```

| Output | Meaning | Action |
| :--- | :--- | :--- |
| `uname -r` is **missing** from `/usr/lib/modules/` | Kernel was updated without rebooting; audio modules cannot load (`libkmod error -2`) | Reboot first before debugging audio |
| `uname -r` **matches** a folder | Kernel modules are synced | Continue to Step 2 |

---

### 2. Check PipeWire & ALSA Capture Devices

```bash
wpctl status
arecord -l
```

| Output | Meaning | Action |
| :--- | :--- | :--- |
| `arecord -l` is **empty** | Driver or firmware (`sof-firmware`) isn't binding to the audio controller | Install `sof-firmware` & `alsa-ucm-conf`, then check Step 3 |
| Shows `card 0: PCH [HDA Intel PCH], device 0: ALC256 Analog` | Hardware is detected via legacy HDA driver; problem is pin routing, boost, or phase | Continue to Step 3 |
| `Subdevices: 0/1` | Another app (e.g., Chrome) is currently holding the mic | Close browser tabs using the mic before running `arecord` tests |

---

### 3. Check Kernel Audio Logs (Analog HDA vs. Intel SOF DSP)

This step prevents wasting hours breaking your speakers with `dsp_driver=3`.

```bash
journalctl -k -b | grep -iE "snd|sof|hda|dmic|nhlt|realtek"
```

What to look for in the output:

| Log Line | What It Means |
| :--- | :--- |
| `ACPI: NHLT ... 00002D` (size `0x2D` = 45 bytes) | **Empty NHLT table.** Your internal mic is wired directly to the **Realtek ALC256 analog codec**, NOT Intel SOF DMIC. **Do NOT use `dsp_driver=3`** (it will usually break audio). |
| `sof-audio-pci` / valid DMIC entries | Your mic is connected to the Intel DSP controller. Ensure `sof-firmware` is installed and test `options snd-intel-dspcfg dsp_driver=3`. |
| `unknown parameter 'dmic_detect' ignored` | You have a deprecated config (`dmic_detect=1`) left over in `/etc/modprobe.d/`. Remove it. |
| `ALC256: picked fixup ...` | Shows which Realtek quirk model is currently active. |

---

### 4. Inspect Realtek ALC256 Pin Map & Subsystem ID

```bash
grep -E "Codec:|Vendor Id:|Subsystem Id:" /proc/asound/card0/codec#0
grep -E "Node 0x1[2389ab]|Pin Default|Pin-ctls" -A 1 /proc/asound/card0/codec#0
```

Look for the node marked **`[Fixed] Mic at Int`** — on X509JB/X509FB this is typically **`Node 0x1b`** (`Pin Default 0x90a70130`, `Pin-ctls: 0x24: IN VREF_80`). If `Pin-ctls` does not show `IN` or is routed to an unused node (`0x12`/`0x13` marked `[N/A]`), you need a different `model=` fixup.

---

### 5. Inspect ALSA Mixer Controls

```bash
amixer -c 0 | grep -A 5 -iE "Capture|Mic|Input"
```

Watch out for two traps:
- **`Mic Boost` or `Internal Mic Boost` set to `0 [0%] [0.00dB]`** → mic signal is too weak to register.
- **Multiple mic switches** (e.g., `Internal Mic [on]` AND `Internal Mic 1 [off]`) → the physical mic may be on `Internal Mic 1`.

---

## Phase 2: The Fix

### Step 1: Remove Any Broken/Deprecated Audio Configs

Check what's currently in `/etc/modprobe.d/`:

```bash
grep -rn "snd" /etc/modprobe.d/ 2>/dev/null
```

If you see an old `alsa-base.conf` containing deprecated `dmic_detect=1`, remove it:

```bash
sudo rm -f /etc/modprobe.d/alsa-base.conf
```

---

### Step 2: Apply the Realtek ALC256 Quirk Model

Set `alc256-asus-aio` (confirmed working on X509JB / X509FB):

```bash
echo "options snd-hda-intel model=alc256-asus-aio" | sudo tee /etc/modprobe.d/alsa-mic-fix.conf
```

> **CRITICAL: Perform a Full Cold Boot (`poweroff`), NOT a Warm `reboot`**
>
> Realtek HDA codecs retain internal register/COEF states across warm reboots. Run `poweroff`, wait 5 seconds, then press the power button.

```bash
poweroff
```

*(If `alc256-asus-aio` does not work on your specific ASUS revision, repeat this step trying these models in order: `alc256-asus-mic`, `asus-zenbook`, `headset-mic`.)*

---

### Step 3: Enable Capture & Mic Boost, Then Live-Test

After booting back up, raise `Mic Boost` to `20dB`, unmute `Capture`, and test with a live VU meter (`-V mono`):

```bash
amixer -c 0 sset 'Mic Boost' 20dB
amixer -c 0 sset 'Capture' 100%,100% cap
arecord -d 4 -f S16_LE -r 44100 -c 1 -V mono test.wav && aplay test.wav
```

Speak normally for 4 seconds:
- **If the VU meter moves above `00%` and you hear yourself clearly during playback:** Skip Step 4 and go straight to Step 5.
- **If mono is silent or extremely faint (`00%`):** You likely have **inverted stereo phase cancellation** — proceed to Step 4.

---

### Step 4: Fix Inverted Stereo Phase Cancellation (If Mono Test Was Silent)

Test muting the Right capture channel while keeping Left at `100%`:

```bash
amixer -c 0 sset 'Capture' 100%,0% cap
arecord -d 4 -f cd -V stereo test.wav && aplay test.wav
```

If the left VU meter now jumps (e.g., `#36%|00%+`) and your voice plays back clearly, your mic array has inverted channels. Apply the channel balance at the PipeWire level so desktop volume controls respect it:

```bash
pactl set-source-volume @DEFAULT_SOURCE@ 100% 0%
pactl get-source-volume @DEFAULT_SOURCE@
```

---

### Step 5: Save Settings Permanently & Clean Up

Store the ALSA mixer state (`Mic Boost` + `Capture`) so it persists across reboots and delete the test audio file:

```bash
sudo alsactl store
rm -f test.wav
```

**Browser Tip (Chrome / Chromium / Discord):**
If `arecord` works but the browser still picks up silence, explicitly select **`Built-in Audio Analog Stereo`** instead of `Default` in the site/app microphone settings.

---

## Quick Troubleshooting Summary

| Symptom | Likely Cause | Fix |
| :--- | :--- | :--- |
| `libkmod error -2` in `lspci` | Running kernel doesn't match `/usr/lib/modules` | Reboot into the newly installed kernel |
| `ACPI: NHLT ... 00002D` in `journalctl` | Analog Realtek mic, not Intel DMIC | Do **not** use `dsp_driver=3`; use `snd-hda-intel model=...` |
| `arecord` VU meter stuck at `00%` | Wrong ALC256 model or `Mic Boost` at `0 dB` | Use `model=alc256-asus-aio` + **cold boot** + `Mic Boost 20dB` |
| `Internal Mic` active, still silent | Physical mic is on `Internal Mic 1` | `amixer -c 0 sset 'Internal Mic 1' cap` + boost `Internal Mic Boost,1` |
| Stereo works, Mono / Chrome / Discord is silent | Inverted L/R stereo phase cancellation | Set capture balance to `100%` Left / `0%` Right |