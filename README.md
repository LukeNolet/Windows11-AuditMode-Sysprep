# Windows Audit Mode and Sysprep Tools for Autopilot Pre-Provisioning

![OS](https://img.shields.io/badge/OS-Windows%2010%20%7C%20Windows%2011-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207-5391FE?logo=powershell)
![Release](https://img.shields.io/badge/Release-v3.5.0-blue)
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
`AutoDownload` policy value first (or set it back to the value it had before, see below)
and the helper key `HKLM\SOFTWARE\AuditModeSysprepToolkit`, or the deployed PC keeps
Store app updates turned off.

---

## Dependency check before step 1

<details>
<summary>Dependency check before step 1 (click to expand)</summary>

Both scripts first check that this PC can run them (shared `Toolkit-DependencyCheck`)
and print one line per problem with an `Action:` line. Nothing is changed before this
check passes.

| Item | Result when missing | Action shown |
| :--- | :--- | :--- |
| Windows 10 or later (build 10240+) | Stops, exit `1` | Use a supported Windows version |
| Administrator | Stops, exit `1` | Run as administrator |
| Server Core | Stops, exit `1` | Use Windows 10 or 11 with a desktop |
| PowerShell 5.1 or later, FullLanguage mode | Stops, exit `1` | Update Windows / ask the administrator to allow the tool |
| `Get-CimInstance`; `reg.exe` (Start script) or `System32\Sysprep\sysprep.exe` (Run-Sysprep) | Stops, exit `1` | `/ForcePS5` under PowerShell 7, otherwise repair Windows |
| `Get-AppxPackage`, `Get-AppxProvisionedPackage`, `Get-BitLockerVolume`, `Get-NetAdapter`, `Get-Tpm` | Warning; the script uses its registry and per-user fallbacks | none needed |
| 32-bit PowerShell on 64-bit Windows | Warning | Start from the `.cmd`, which opens 64-bit PowerShell |
| PowerShell 7 | Information, or a warning when the installed 7.x is out of support | Whether it can be installed safely on this PC and the exact command. It is optional; on 32-bit Windows 10 it is not available and the scripts use Windows PowerShell 5.1. PowerShell 7 counts as installed whether it came from the MSI or the Microsoft Store: the launcher and the check look at the MSI path, the Store alias and package, and `pwsh` on `PATH`, and the report says which one was found. Only PowerShell and Windows Terminal published by Microsoft are used (valid Microsoft signature, or the Microsoft Store package from publisher id `8wekyb3d8bbwe`); anything else is ignored with a warning. PowerShell **preview** is used only when no stable PowerShell 7 exists: the tool warns and asks first (default: Windows PowerShell 5.1), `/AllowPreview` skips the question, and a non-interactive run falls back to 5.1. |

One pair of scripts covers every supported Windows version, so there is no separate
compatibility edition.

</details>

## What each script does, step by step

Each step prints a `[HH:mm:ss] Step N of 6` line, then `[PASS]`, `[WARN]`, `[BLOCKER]`,
`[INFO]` or `[ERROR]` lines. Everything on screen also goes to the log.

### `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd`

| Step | What it checks or does | Result |
| :--- | :--- | :--- |
| 1 | Windows build, `SYSTEM` account, Audit Mode (`ImageState`, `AuditBoot`), `CleanupState`, upgraded install (`HKLM\SYSTEM\Setup\Upgrade`), Active Directory, Microsoft Entra ID (`dsregcmd /status`) and Intune/MDM enrollments (`HKLM\SOFTWARE\Microsoft\Enrollments`) | Any blocker stops the run with exit `2` and nothing is changed |
| 2 | Edition, TPM (`Win32_Tpm`, `Get-Tpm`), UEFI, Secure Boot and the Windows UEFI CA 2023 certificate (`db` variable, `UEFICA2023Status`) | Warnings only |
| 3 | Network: physical adapters that are up and default routes (`Get-NetAdapter`/`Get-NetRoute`, then `Win32_NetworkAdapterConfiguration`, then .NET) | Warning when online |
| 4 | BitLocker / device encryption on every fixed volume (`Get-BitLockerVolume`, then `Win32_EncryptableVolume`, then `manage-bde`) | Warning (it blocks only `Run-Sysprep.cmd`) |
| 5 | **Change:** sets `HKLM\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload = 2` and records what was there before (see below) | Warning if the value cannot be verified |
| 6 | Store app parity: apps installed for a user but not provisioned, or newer than the provisioned copy (`Get-AppxProvisionedPackage`, `Get-AppxPackage -AllUsers`). Under PowerShell 7 the per-user list is read by a separate Windows PowerShell 5.1, so the install state comes from the `InstallState` enum name and works in every display language. Each line shows the `Remove-AppxPackage` command | Warning (it blocks only Mode 2) |

It ends with a summary (`Hard Blockers=0, Warnings=N`), the next steps and a reminder
about the Store policy.

### `Run-Sysprep.cmd`

| Check | What it checks | Result |
| :--- | :--- | :--- |
| 1 | Same gate as step 1 above | Blocker (exit `2`) |
| 2 | Free space on the system drive (5 GB minimum), pending restart (shared `Toolkit-PendingReboot`), DISM or TiWorker running, `PendingFileRenameOperations` | Blocker; pending file renames only warn |
| 3 | BitLocker / device encryption on every fixed volume | Blocker (Sysprep error `0x80310039`) |
| 4 | Edition, TPM, Secure Boot and Windows UEFI CA 2023, extra local user accounts and profile folders under `Users`, leftover WSUS, Windows Update and telemetry policies, third-party antivirus or endpoint security (Security Center), Windows Recovery Environment (`reagentc /info`) and an offline Autopilot profile (`%WINDIR%\Provisioning\Autopilot\AutopilotConfigurationFile.json`) | Warnings and information; third-party security blocks Mode 2 |
| 5 | Store app parity, as above | Blocks Mode 2 only |
| 5b | Battery (`Win32_Battery`) | Warning on battery |
| 6 | Network state | Information |
| - | Answer files that Windows Setup would use again after Sysprep: the `HKLM\SYSTEM\Setup` `UnattendFile` value, `%WINDIR%\Panther\Unattend`, `%WINDIR%\Panther`, `%WINDIR%\System32\Sysprep` and the root of the system drive (`Unattend.xml`, `Autounattend.xml`). A file containing `<Reseal><Mode>Audit</Mode>` is named separately, because the PC can then start in Audit Mode again instead of OOBE | Warning only |

Then it shows the menu `[1]` / `[2]` / `[C]`. Mode 2 is refused (exit `2`) while Store app
parity cannot be verified or has mismatches, third-party security is present, or
`GeneralizationState` is not `7`.

After the typed word it:

1. Checks that `%WINDIR%\System32\Sysprep\sysprep.exe` exists. If not, it stops with exit `8`
   before changing anything.
2. Removes the Store policy, or puts back the value the PC had before the Start script.
3. Closes an open Sysprep window (`sysprep.exe` GUI).
4. Mode 2 only: stops `wuauserv`, `bits`, `InstallService`, `UsoSvc` and `WaaSMedicSvc`,
   and empties `%WINDIR%\SoftwareDistribution\Download`, `%WINDIR%\Temp`,
   `%WINDIR%\System32\Sysprep\Panther` and `%TEMP%`. Its own log, transcript and the
   launcher's temporary files are kept; `%TEMP%` is skipped when the script itself runs from there.
5. Runs `sysprep.exe` and waits. It then reads `ImageState`: `IMAGE_STATE_SPECIALIZE_RESEAL_TO_OOBE`
   or `IMAGE_STATE_GENERALIZE_RESEAL_TO_OOBE` means the PC is sealed.
6. Checks the newest `setuperr.log` in `%WINDIR%\System32\Sysprep\Panther`, `%WINDIR%\Panther`
   and `%WINDIR%\Panther\UnattendGC`. On failure a `[DIAG]` line names the log and explains
   the known codes: `0x80073cf2` (Store app parity), `0x80310039` (BitLocker), `0x80070005`
   (access denied), `0x80070020` (file in use), `0xC004D307` (rearm limit) and `0x80070002`
   (missing component or unsupported upgrade). Otherwise it shows the last error line.

**If Sysprep does not seal the PC** (non-zero exit, `ImageState` still in Audit Mode,
Ctrl+C or an error after step 2), the Store policy lock is put back, so Store apps do not
start updating while the PC is still in Audit Mode. When `ImageState` cannot be read the
lock is not put back, so a sealed PC is never delivered with Store updates turned off.

### The Store policy and the helper key

<details>
<summary>The Store policy and the helper key (click to expand)</summary>

The Start script records what `AutoDownload` was before it changed it, in
`HKLM\SOFTWARE\AuditModeSysprepToolkit`, value `PreviousStoreAutoDownload` (`-1` means
there was no value). `Run-Sysprep.cmd` uses it to put an earlier value (for example one
that your image sets on purpose) back instead of deleting it, and then deletes the helper
key. Running the Start script again keeps the first record. When a run ends without
removing the lock (blocked, cancelled or `/NonInteractive`), a `[REMINDER]` line says so.

---

</details>

## Safety checks

<details>
<summary>Safety checks (click to expand)</summary>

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

</details>

## Exit codes

<details>
<summary>Exit codes (click to expand)</summary>

| Code | Meaning |
| :--- | :--- |
| `0` | Ready, finished, or cancelled by you (nothing changed) |
| `1` | Error, not administrator, UAC declined, or the dependency check found a blocker (nothing changed) |
| `2` | A safety check blocked the run. The Start script made no changes |
| `8` | `sysprep.exe` not found |
| `9` | `sysprep.exe` returned `0` but wrote errors to `Panther\setuperr.log`, or `ImageState` shows the PC was not sealed |
| `10` | `sysprep.exe` returned a non-zero exit code (the code is in the log and on screen) |

In a `/NonInteractive` run without Administrator rights (no UAC question is possible), and when
the UAC question is declined or times out, the launcher writes `logs\Launcher_Debug.log` next
to the script (else `%TEMP%`; one file, overwritten; no computer, user or path names) and
prints one line: `[ABORTED] Not running as Administrator. Log: <path>`; exit code `1`.

When the script was started without Administrator rights and you accept the UAC prompt,
the first window waits for the elevated window and ends with the same exit code (Ctrl+C in
the elevated window gives `1`). If the elevated window hands the run to Windows Terminal,
that code cannot be read and the first window ends with `0`; add `/NoWT` when a script or
scheduled task needs the real code. Each run also deletes the toolkit's own temporary files
in `%TEMP%` (`tk_paused_*`, `tk_replay_*`, `tk_proc_*`) that are more than a day old, which
Ctrl+C followed by "Terminate batch job (Y/N)? Y" can leave behind.

---

</details>

## Switches, logs, running indicator and memory

<details>
<summary>Switches, logs, running indicator and memory (click to expand)</summary>

| Switch | Effect |
| :--- | :--- |
| `/NonInteractive` | Run the checks only; no prompts, Sysprep is never started |
| `/NoLog` | Do not write a log file |
| `/NoWT` | Stay in the current console instead of reopening in Windows Terminal |
| `/AllowScroll` | Keep normal scrollback during the run |
| `/ForcePS5` | Use Windows PowerShell 5.1 even when PowerShell 7 is installed |
| `/AllowPreview` | Use PowerShell 7 preview (pre-release) without asking when no stable PowerShell 7 exists |
| `/?` | Show usage |

* **Logs:** `logs\` next to the script only, never shown in the terminal: a very detailed debug log (environment snapshot, commands with exit codes and durations, errors with stack) plus a transcript; the last 20 runs are kept. If the script folder is not writable the script runs without a log.
* **Running indicator:** `[HH:mm:ss] Step N of 6` lines, a window title such as
  `[/ RUNNING 00:41 3/6 33%] Sysprep reseal - ...`, Windows Terminal taskbar progress, and
  `WAITING FOR INPUT` while a prompt waits.
* **Memory:** a warning appears if less than 1024 MB of RAM is free (2048 MB recommended).
  The scripts still run.
* **Unattended approval:** setting `TOOLKIT_CONFIRM` to the confirmation word pre-approves
  that one prompt. `/NonInteractive` never starts Sysprep.

---

</details>

## Supported Windows versions

<details>
<summary>Supported Windows versions (click to expand)</summary>

Windows 10 1507 to 22H2 (including LTSB/LTSC) and Windows 11 21H2 and later, x64, x86
(Windows 10) and ARM64. Pro, Pro for Workstations, Enterprise, Education and IoT Enterprise
are fully supported; Home gets a warning because Autopilot and the Store policy need
Pro or higher. Older builds use registry and per-user fallbacks where newer cmdlets are missing.

---

</details>

## For developers

<details>
<summary>For developers (click to expand)</summary>

| Path | What it is |
| :--- | :--- |
| `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd`, `Run-Sysprep.cmd` | The two tools. Standalone; the PowerShell inside is generated from `components\` |
| `components\*.ps1` | The checks and the two entry points (`Invoke-AmStartCheck` in `AuditMode-StartCheck.ps1`, `Invoke-AmSysprepReseal` in `AuditMode-SysprepReseal.ps1`). Every function uses the `Am` prefix (`functionPrefix` in `toolkit.json`, enforced by `tools/verify-toolkit.mjs`), so these files can sit next to other tools' modules in a combined script. Both entry points change the PC (Store policy, Sysprep), so this tool has no read-only host entry and is left out of an all-in-one script; see [ARCHITECTURE.md](https://github.com/LukeNolet/Powershell-sub-components-/blob/main/docs/ARCHITECTURE.md) |
| `components\shared\*.ps1` | Verbatim copies of the shared toolkit components |
| `tests\AuditMode.Tests.ps1`, `tests\Invoke-PesterTests.ps1` | Pester 5 unit tests (all PC access mocked; the Store policy tests use a throw-away `HKCU` key) |
| `docs\Windows11_AuditMode_Sysprep_Guide.pdf` | Printable guide |
| `src\`, `index.html` | React/Vite web console: pre-flight checklist, Store app parity view, error decoder, script workbench showing the real `components\` files, findings list. `npm run dev` starts it |
| `tools\` | Launcher sync, component sync, shared-drift and verification scripts |

* PowerShell source is in `components\`. Each `.cmd` embeds what it needs between
  `# >>> COMPONENT <path>` and `# <<< COMPONENT <path>` lines. Edit `components\`, then run
  `node tools/sync-components.mjs`. CI fails if the copies differ.
* `components\shared\` holds verbatim copies of
  [Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-). Do not edit them here.
* CI runs `tools/verify-toolkit.mjs`, `tools/sync-components.mjs --check`,
  `tools/check-shared-drift.mjs` and `tools/Test-ToolkitLaunchers.ps1`, and the Pester
  tests (`tests\Invoke-PesterTests.ps1`), with Windows PowerShell 5.1 (64-bit and 32-bit)
  and PowerShell 7. Run the tests yourself with
  `powershell -NoProfile -ExecutionPolicy Bypass -File tests\Invoke-PesterTests.ps1`.

---

</details>

## Sources

<details>
<summary>Sources (click to expand)</summary>

- [Install PowerShell 7 on Windows](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows) - Microsoft Learn: PowerShell 7 installs side by side with Windows PowerShell 5.1, x64 and Arm64 packages only, and the winget and MSI commands the dependency check shows.
- [PowerShell Support Lifecycle](https://learn.microsoft.com/en-us/powershell/scripting/install/powershell-support-lifecycle) - Microsoft Learn: which PowerShell 7 releases are still supported, used for the dependency check's PowerShell 7 advice.
- [Windows Autopilot for pre-provisioned deployment](https://learn.microsoft.com/en-us/autopilot/pre-provision) - Microsoft Learn: five Windows key presses at OOBE, reseal.
- [Windows Autopilot requirements](https://learn.microsoft.com/en-us/autopilot/requirements) - Microsoft Learn: editions and TPM 2.0.
- [Audit Mode overview](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/audit-mode-overview) - Microsoft Learn: entering Audit Mode with Ctrl+Shift+F3.
- [Sysprep (System Preparation) overview](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--system-preparation--overview) - Microsoft Learn: what generalize removes, upgrade limits.
- [Sysprep (Generalize) a Windows installation](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--generalize--a-windows-installation) - Microsoft Learn: Mode 2.
- [Sysprep command-line options](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep-command-line-options) - Microsoft Learn: `/oobe`, `/generalize`, `/shutdown`.
- [Windows Setup states](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-setup-states) - Microsoft Learn: `ImageState` values, including the `*_RESEAL_TO_OOBE` states that show Sysprep sealed the PC.
- [Windows Setup Automation Overview](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-setup-automation-overview) - Microsoft Learn: implicit answer file search order and the cached answer file in `%WINDIR%\Panther`.
- [Sysprep fails after you remove or update Microsoft Store apps](https://learn.microsoft.com/en-us/troubleshoot/windows-client/deployment/sysprep-fails-remove-or-update-store-apps) - Microsoft Learn: `0x80073cf2` and the Store app parity check.
- [Get-AppxPackage](https://learn.microsoft.com/en-us/powershell/module/appx/get-appxpackage) - Microsoft Learn: `-AllUsers` and the `PackageUserInformation` install state per user.
- [PackageInstallState Enum](https://learn.microsoft.com/en-us/uwp/api/windows.management.deployment.packageinstallstate) - Microsoft Learn: install state values (`Installed`, `Staged`, `Paused`), read by name so the check does not depend on the display language.
- [about_Windows_PowerShell_Compatibility](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_windows_powershell_compatibility) - Microsoft Learn: how PowerShell 7 loads Appx through a Windows PowerShell session, which turns objects into text.
- [Troubleshoot devices by using the dsregcmd command](https://learn.microsoft.com/en-us/entra/identity/devices/troubleshoot-device-dsregcmd) - Microsoft Learn: Entra ID join check.
- [manage-bde off](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-off) - Microsoft Learn: turning BitLocker off before Sysprep (`0x80310039`).
- [Win32_EncryptableVolume class](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume) - Microsoft Learn: BitLocker status in every display language.
- [Windows 11 release information](https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information) - Microsoft Learn: Windows 11 builds.
- [Windows 10 release information](https://learn.microsoft.com/en-us/windows/release-health/release-information) - Microsoft Learn: Windows 10 builds.
- [Windows Secure Boot key creation and management guidance](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance) - Microsoft Learn: Windows UEFI CA 2023.

</details>

## License

MIT, see [LICENSE](LICENSE).
