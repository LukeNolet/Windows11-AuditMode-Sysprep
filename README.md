# Windows Audit Mode and Sysprep Tools for Autopilot Pre-Provisioning

![OS](https://img.shields.io/badge/OS-Windows%2010%20%7C%20Windows%2011-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207-5391FE?logo=powershell)
![Release](https://img.shields.io/badge/Release-v3.3.0-blue)
![License](https://img.shields.io/badge/License-MIT-green)

Two PowerShell scripts for preparing a Windows 10 or Windows 11 PC in Audit Mode and
sealing it again with Sysprep (`/oobe` or `/generalize`), ready for Windows Autopilot
pre-provisioning, Intune enrollment or capturing a reference image. They check that the PC really is in Audit Mode and not joined to a
domain, Microsoft Entra ID or Intune before changing anything, and they ask you to
type a word before Sysprep runs.

> Printable guide: [docs/Windows11_AuditMode_Sysprep_Guide.pdf](docs/Windows11_AuditMode_Sysprep_Guide.pdf)

---

## The two scripts

Both are single, self-contained files in the repository root. Copy them to a USB
drive; nothing else is needed.

| Script | When | What it changes |
| :--- | :--- | :--- |
| `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` | First, offline, right after entering Audit Mode | Sets the temporary policy `HKLM\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload = 2` so Microsoft Store apps do not update themselves (Store app updates break Sysprep with `0x80073cf2`). Only after all safety checks pass |
| `Run-Sysprep.cmd` | Last, when updates and drivers are done | Removes that policy again and runs `sysprep.exe`, after you type **`SYSPREP`** (Mode 1) or **`GENERALIZE`** (Mode 2) |

---

## Workflow

1. Boot the clean PC to the first setup screen (OOBE, the Out-of-Box Experience)
   **offline** and press `Ctrl + Shift + F3` to enter Audit Mode.
2. Run `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd`.
3. Connect to the internet and install Windows updates and the PC maker's drivers.
   Do not open Microsoft Store or sign in. Restart as often as needed; the PC stays in Audit Mode.
4. Run `Run-Sysprep.cmd` and choose:
   * **[1] Reseal to OOBE only** (`/oobe /shutdown`), recommended for this PC.
     Keeps updates and drivers. Type `SYSPREP` to confirm. At the next start, press the
     Windows key five times at OOBE for Autopilot pre-provisioning.
   * **[2] Generalize + OOBE** (`/generalize /oobe /shutdown`), only for capturing an image
     for other hardware. Removes the machine security identifier (SID) and device instances, clears the update
     cache, temp folders and old Panther logs. Cannot be undone. Type `GENERALIZE` to confirm.
     Blocked while Store app mismatches, third-party antivirus or endpoint security, or an
     unexpected `GeneralizationState` are present.

If you seal with the Sysprep window instead of `Run-Sysprep.cmd`, delete the
`AutoDownload` policy value first, or the deployed PC keeps Store app updates turned off.

---

## Safety checks

Both scripts stop with exit code `2`, before changing anything, when:

* the PC is not in Audit Mode (`ImageState` and `AuditBoot`), or runs as `SYSTEM`;
* a previous Sysprep did not finish (`CleanupState` is not 2);
* the PC is joined to Active Directory or Microsoft Entra ID, or enrolled in Intune or another MDM (Mobile Device Management) service;
* the build is older than Windows 10, or an upgraded install older than Windows 10 1607.

`Run-Sysprep.cmd` also stops for a pending restart (servicing, Windows Update, `pending.xml`
or a computer rename, from the shared `Toolkit-PendingReboot` check), a running servicing process (DISM or
TiWorker), less than 5 GB free on the system drive, or BitLocker / device encryption on a
fixed drive (Sysprep error `0x80310039`). It warns about Windows edition, TPM (Trusted
Platform Module) version, Secure Boot and the Windows UEFI CA 2023 certificate, extra local
accounts, leftover policies, battery power and network state.

---

## Exit codes

| Code | Meaning |
| :--- | :--- |
| `0` | Ready, finished, or cancelled by you (nothing changed) |
| `1` | Error, not administrator, or UAC declined |
| `2` | A safety check blocked the run. The Start script made no changes |
| `8` | `sysprep.exe` not found |
| `9` | `sysprep.exe` returned `0` but wrote errors to `Panther\setuperr.log` |
| `10` | `sysprep.exe` returned a non-zero exit code (the code is in the log and on screen) |

---

## Switches, logs, running indicator and memory

| Switch | Effect |
| :--- | :--- |
| `/NonInteractive` | Run the checks only; no prompts, Sysprep is never started |
| `/NoLog` | Do not write a log file |
| `/NoWT` | Stay in the current console instead of reopening in Windows Terminal |
| `/AllowScroll` | Keep normal scrollback during the run |
| `/ForcePS5` | Use Windows PowerShell 5.1 even when PowerShell 7 is installed |
| `/?` | Show usage |

* **Log:** `logs\` next to the script, or `%PUBLIC%\Documents\Windows-AuditSysprep-Logs`.
* **Running indicator:** `[HH:mm:ss] Step N of 6` lines, a window title such as
  `[/ RUNNING 00:41 3/6 33%] Sysprep reseal - ...`, Windows Terminal taskbar progress, and
  `WAITING FOR INPUT` while a prompt waits.
* **Memory:** a warning appears if less than 1024 MB of RAM is free (2048 MB recommended).
  The scripts still run.
* **Unattended approval:** setting `TOOLKIT_CONFIRM` to the confirmation word pre-approves
  that one prompt. `/NonInteractive` never starts Sysprep.

---

## Supported Windows versions

Windows 10 1507 to 22H2 (including LTSB/LTSC) and Windows 11 21H2 and later, x64, x86
(Windows 10) and ARM64. Pro, Pro for Workstations, Enterprise, Education and IoT Enterprise
are fully supported; Home gets a warning because Autopilot and the Store policy need
Pro or higher. Older builds use registry and per-user fallbacks where newer cmdlets are missing.

---

## For developers

* PowerShell source is in `components\`. Each `.cmd` embeds what it needs between
  `# >>> COMPONENT <path>` and `# <<< COMPONENT <path>` lines. Edit `components\`, then run
  `node tools/sync-components.mjs`. CI fails if the copies differ.
* `components\shared\` holds verbatim copies of
  [Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-). Do not edit them here.
* CI runs `tools/verify-toolkit.mjs`, `tools/sync-components.mjs --check` and
  `tools/Test-ToolkitLaunchers.ps1` with Windows PowerShell 5.1 (64-bit and 32-bit) and PowerShell 7.
* AI assistants: read [GEMINI.md](GEMINI.md) first.

---

## Sources

- [Windows Autopilot for pre-provisioned deployment](https://learn.microsoft.com/en-us/autopilot/pre-provision) - Microsoft Learn: five Windows key presses at OOBE, reseal.
- [Windows Autopilot requirements](https://learn.microsoft.com/en-us/autopilot/requirements) - Microsoft Learn: editions and TPM 2.0.
- [Audit Mode overview](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/audit-mode-overview) - Microsoft Learn: entering Audit Mode with Ctrl+Shift+F3.
- [Sysprep (System Preparation) overview](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--system-preparation--overview) - Microsoft Learn: what generalize removes, upgrade limits.
- [Sysprep (Generalize) a Windows installation](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--generalize--a-windows-installation) - Microsoft Learn: Mode 2.
- [Sysprep command-line options](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep-command-line-options) - Microsoft Learn: `/oobe`, `/generalize`, `/shutdown`.
- [Windows Setup states](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-setup-states) - Microsoft Learn: `ImageState` values.
- [Sysprep fails after you remove or update Microsoft Store apps](https://learn.microsoft.com/en-us/troubleshoot/windows-client/deployment/sysprep-fails-remove-or-update-store-apps) - Microsoft Learn: `0x80073cf2` and the Store app parity check.
- [Troubleshoot devices by using the dsregcmd command](https://learn.microsoft.com/en-us/entra/identity/devices/troubleshoot-device-dsregcmd) - Microsoft Learn: Entra ID join check.
- [manage-bde off](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-off) - Microsoft Learn: turning BitLocker off before Sysprep (`0x80310039`).
- [Win32_EncryptableVolume class](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume) - Microsoft Learn: BitLocker status in every display language.
- [Windows 11 release information](https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information) - Microsoft Learn: Windows 11 builds.
- [Windows 10 release information](https://learn.microsoft.com/en-us/windows/release-health/release-information) - Microsoft Learn: Windows 10 builds.
- [Windows Secure Boot key creation and management guidance](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance) - Microsoft Learn: Windows UEFI CA 2023.

## License

MIT, see [LICENSE](LICENSE).
