# Windows 10 | Windows 11 — Audit Mode & Sysprep (Autopilot & Intune Safe)

![Windows 10 & 11](https://img.shields.io/badge/Target-Win%2010%201507--22H2%20%7C%20Win%2011%2021H2--26H2%2B-0067B8?logo=windows)
![Autopilot Safe](https://img.shields.io/badge/Autopilot-Pre--Provisioning%20Safe-16A34A)
![PowerShell](https://img.shields.io/badge/PowerShell-7.x%20%2F%205.1%20StrictMode%202.0-5391FE?logo=powershell)
![Encoding](https://img.shields.io/badge/Encoding-ASCII%20CRLF-2EA44F)
![Release](https://img.shields.io/badge/Release-v3.1.1-blue)

Hard-gated Windows 10 and Windows 11 Audit Mode preparation and System Preparation Tool (Sysprep) reseal utilities verified against official Microsoft Learn Autopilot, Microsoft Intune, and Sysprep documentation. Built on a modular `components/` architecture with multi-tier compatibility fallback layers so technicians can safely install Windows Updates and Original Equipment Manufacturer (OEM) drivers in Audit Mode and return cleanly to Out-of-Box Experience (OOBE) ready for **Windows Autopilot Pre-Provisioning (five Windows key presses)** or **golden-image capture** with zero Intune policy tattooing.

> **Technician Reference Guide (PDF):** See [`doc/Windows11_AuditMode_Sysprep_Guide.pdf`](doc/Windows11_AuditMode_Sysprep_Guide.pdf) for the consolidated 2-page printable reference with a vector execution flowchart and official Microsoft Learn links.

---

## Folder Structure

Copy the entire `scripts/` directory to a Universal Serial Bus (USB) drive. Both `.cmd` orchestrators dot-source their shared PowerShell components from `scripts/components/` so every safety gate stays maintained in a single source of truth.

```text
scripts/
├── RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd   # Audit Mode & Entra/Intune hard gate + temporary Store AutoDownload = 2 lock
├── Run-Sysprep.cmd                                    # Hard-gated Sysprep reseal tool: Mode [1] /oobe /shutdown vs Mode [2] /generalize
└── components/
    ├── Common-Helpers.ps1                             # StrictMode 2.0 safe helpers, version comparator & PS 7 Appx proxy cleanup
    ├── Write-ToolkitLog.ps1                           # Default UTF-8 No-BOM debug log & Start-Transcript (/NoLog opt-out)
    ├── Toolkit-ScrollbackReplay.ps1                   # Shared component: no-scroll buffer + scrollback restore & copyable session replay at exit
    ├── Repair-ConsoleProgress.ps1                     # QuickEdit anti-pause, SleepGuard, OSC 9;4 taskbar & NoScroll buffer (/AllowScroll)
    ├── Check-OsAndAuditState.ps1                      # Win 10/11 OS metadata, Audit Mode, AD/Entra ID/Intune MDM, reboots & disk space
    ├── Check-AutopilotReadiness.ps1                   # Edition, TPM 2.0/1.2, UEFI CA 2023, policy tattoos, WinRE, Autopilot JSON & AV
    ├── Check-OfflineNetwork.ps1                       # 3-tier correlated offline network verification (physical NIC + default route)
    ├── Check-BitLocker.ps1                            # 3-tier locale-independent fixed-volume BitLocker check (0x80310039)
    ├── Check-AppxParity.ps1                           # Build-aware Store AppX provisioning parity check (0x80073cf2 / KB2769827)
    ├── Lock-StorePolicy.ps1                           # Temporary Store AutoDownload = 2 lock & verified zero-tattoo parent key cleanup
    └── Decode-SysprepErrors.ps1                       # Panther setuperr.log HRESULT decoder, zero-exit popup check & pre-generalize cleanup
doc/
└── Windows11_AuditMode_Sysprep_Guide.pdf              # Consolidated 2-page Technician Reference Guide (vector flowchart + MS Learn links)
```

---

## Key Capabilities & Safety Gates

* **Audit Mode & Entra ID / Intune MDM Hard Gate Before Any Registry Write:** Both scripts verify Audit Mode (`ImageState` / `AuditBoot`), `NT AUTHORITY\SYSTEM` exclusion, `CleanupState == 2`, Workgroup isolation, zero Microsoft Entra ID join (`dsregcmd /status` + `CloudDomainJoin` fallback), and zero Intune Mobile Device Management (MDM) enrollment (`HKLM:\SOFTWARE\Microsoft\Enrollments`) **before touching the registry**. If accidentally launched on a live or enrolled PC, both scripts abort immediately with exit code `2` and zero changes.
* **Dual Sysprep Mode Selection (`Run-Sysprep.cmd`):**
  * **Mode `[1]` — Reseal to OOBE Only (`/oobe /shutdown`) *(Recommended)*:** For single-PC Windows Updates and OEM driver installation prior to **Windows Autopilot Pre-Provisioning (5x Windows key)**. Preserves installed drivers, avoids Store Application Package (AppX) `0x80073cf2`, and returns directly to OOBE.
  * **Mode `[2]` — Generalize + OOBE (`/generalize /oobe /shutdown`) *(Golden Image Only)*:** Strictly for capturing a master image to deploy to different hardware. Strips Security Identifier (SID) and Plug and Play (PnP) device instances, hard-blocks if any Store AppX mismatch, third-party Antivirus/Endpoint Detection and Response (AV/EDR) agent, or broken `GeneralizationState` exists, and performs pre-generalize cache cleanup (`SoftwareDistribution\Download`, `%TEMP%`, `%WINDIR%\Temp`, and old `Panther` logs).
* **Zero Intune Policy Tattooing & Pre-Sysprep Hygiene:** `Run-Sysprep.cmd` removes `HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload` **and** deletes the empty `WindowsStore` parent policy key if no other values remain, verifies clean removal, closes any open Audit Mode Sysprep Graphical User Interface (GUI) window before invoking CLI `sysprep.exe`, warns when running on battery (`Win32_Battery`), and checks both `sysprep.exe` exit code **and** newly written `Panther\setuperr.log` (catching silent exit-code-`0` GUI error dialogs).
* **Signed `cmd.exe` UAC Elevation, PowerShell 7 Auto-Detection & Automatic Windows Terminal Handoff:**
  * Prompts User Account Control (UAC) elevation (`choice.exe /C YN /T 60 /D Y`, defaulting to **Yes** in 60 seconds) and relaunches in-memory via Microsoft-signed `C:\Windows\System32\cmd.exe /c call` (zero Mark-of-the-Web warnings, zero temporary `%TEMP%\elev_*.ps1` scripts).
  * Automatically detects **PowerShell 7 (`pwsh.exe`)** when installed (with `/ForcePS5` fallback to native 64-bit Windows PowerShell 5.1 via `Sysnative` guard) and safely cleans PowerShell 7 `WinPSCompatSession` / `%TEMP%\remoteIpMoProxy_*` artifacts.
  * Automatically hands off to an elevated **Windows Terminal** tab (`wt.exe -w new`, opt-out via `/NoWT`), enables QuickEdit anti-pause (`Win32ConsoleGuard`), idle-sleep prevention (`Win32SleepGuard`), Windows Terminal `OSC 9;4` taskbar progress, alternate no-scroll buffer (`/AllowScroll` opt-out), default UTF-8 No-BOM debug logging + `Start-Transcript` (`/NoLog` opt-out), and key-flushed `ENTER` / `ESC` exit wait.

---

## Command-Line Switches

Both `.cmd` launchers accept the following switches (with `/` or `-` prefix, preserved across UAC elevation and Windows Terminal handoff):

| Switch | Behavior |
| :--- | :--- |
| `/NonInteractive` | Runs all pre-flight checks unattended without interactive prompts, Windows Terminal handoff, or executing `sysprep.exe`. |
| `/ForcePS5` | Forces native 64-bit Windows PowerShell 5.1 even when PowerShell 7 (`pwsh.exe`) is installed. |
| `/NoLog` | Disables default timestamped debug log and `Start-Transcript` recording in `logs\`. |
| `/NoWT` | Skips automatic Windows Terminal (`wt.exe`) handoff and stays in the current console host. |
| `/AllowScroll` | Disables the Windows Terminal alternate no-scroll screen buffer (`ESC[?1049h`) so scrollback remains enabled. |

**No-scroll while running, copyable output at the end:** by default the run happens in the alternate screen buffer so the window never scrolls into empty black space. When the script finishes, fails or is stopped with Ctrl+C, scrollback is switched back on and the whole session output is printed again into the normal window (between `SESSION OUTPUT` banners), so you can scroll up, select text and copy it before pressing ENTER to close. The replay is skipped only when Sysprep is shutting the PC down. `Toolkit-ScrollbackReplay.ps1` is copied verbatim from the shared [PowerShell sub-components](https://github.com/LukeNolet/Powershell-sub-components-) collection; change it there, not here.

```cmd
:: Unattended pre-flight verification only (does not execute sysprep.exe)
scripts\Run-Sysprep.cmd /NonInteractive

:: Run with Windows PowerShell 5.1 in classic conhost without file logging
scripts\RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd /ForcePS5 /NoWT /NoLog
```

---

## Supported Operating Systems (Windows 10 | Windows 11)

All commercial editions (**Pro**, **Pro for Workstations**, **Enterprise**, **Education**, **Enterprise LTSC / IoT Enterprise LTSC**) are fully supported for Audit Mode, Sysprep, and Windows Autopilot. **Home / Core** editions receive a `[WARN]` advisory (Autopilot Pre-Provisioning and Store `AutoDownload` Group Policy are unsupported on Home).

| OS Family | Supported Versions | OS Build Numbers | Channels / Editions | Architectures | Compatibility Behavior |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Windows 10 (Early)** | `1507`, `1511` | `10240`, `10586` | General Availability Channel (GAC), Enterprise LTSB `2015` | `x64`, `x86` | Reads `ReleaseId` (no `DisplayVersion`); blocks in-place upgraded images (`< 14393`); uses per-user `Remove-AppxPackage`; uses `CloudDomainJoin` registry fallback when `dsregcmd.exe` is absent. |
| **Windows 10 (Mid)** | `1607`, `1703`, `1709`, `1803` | `14393`, `15063`, `16299`, `17134` | GAC, Enterprise LTSB `2016` | `x64`, `x86`, `ARM64` (`1709`+) | Reads `ReleaseId`; warns on upgraded OS (`>= 14393`); adapts KB2769827 syntax (no `-AllUsers` before `1809`); distinguishes TPM `1.2` vs `2.0`. |
| **Windows 10 (Modern)** | `1809`, `1903`, `1909`, `2004`, `20H2`, `21H1`, `21H2`, `22H2` | `17763`, `18362`, `18363`, `19041`, `19042`, `19043`, `19044`, `19045` | GAC, Enterprise LTSC `2019` (`17763`), LTSC `2021` (`19044`) | `x64`, `x86`, `ARM64` | Reads `DisplayVersion` (`20H2`+) or `ReleaseId` (`1809`–`2004`); enables `Remove-AppxPackage -AllUsers`; safely handles empty LTSC provisioned AppX baselines. |
| **Windows 11 (21H2–24H2)** | `21H2`, `22H2`, `23H2`, `24H2` | `22000`, `22621`, `22631`, `26100` | GAC, Enterprise LTSC `2024` (`26100`) | `x64`, `ARM64` | Enforces `FullyDecrypted` against Automatic Device Encryption (`0x80310039`), blocks `LOCAL SYSTEM`, checks UEFI `Windows UEFI CA 2023` & TPM `2.0`. |
| **Windows 11 (25H2 & 26H2+)** | `25H2`, `26H2` | `26200`, `26300`+ | GAC | `x64`, `ARM64` | Shares the `24H2` servicing branch; guards against hardware-accelerated BitLocker metadata (`0x80310039`), blocks `LOCAL SYSTEM`, verifies UEFI `Windows UEFI CA 2023`, TPM `2.0`, and Autopilot Pre-Provisioning cleanliness. |

---

## Compatibility Layers & Fallback Architecture

Every component in `scripts/components/` implements multi-tier Microsoft-supported fallbacks so scripts behave deterministically across Windows 10 `1507`–`22H2`, Enterprise LTSC/LTSB, Legacy Basic Input/Output System (BIOS) hosts, and Windows 11 `21H2`–`26H2+` under both PowerShell 7.x and Windows PowerShell 5.1 (`Set-StrictMode -Version 2.0`).

| Subsystem / Component | Primary Layer (Tier 1) | Fallback Layer 1 (Tier 2) | Fallback Layer 2 (Tier 3) |
| :--- | :--- | :--- | :--- |
| **Elevation & Host** (`.cmd` Launchers) | `fltmc.exe` + PowerShell 7 (`pwsh.exe`) + native `System32`/`Sysnative` | `whoami.exe /groups` (`S-1-16-12288` / `S-1-16-16384`) + `/ForcePS5` (PS 5.1) | Signed `cmd.exe /c call` UAC elevation (`choice /T 60 /D Y`) + Auto Windows Terminal handoff (`/NoWT`) |
| **OS & Build Metadata** (`Check-OsAndAuditState.ps1`) | CIM `Win32_OperatingSystem` + Registry `DisplayVersion` (`20H2`+ / Win 11) | Registry `ReleaseId` (`1507`–`2004`) + `ProductName` / `CurrentBuildNumber` | .NET `[System.Environment]::OSVersion.Version.Build` |
| **AD, Entra ID & Intune MDM** (`Check-OsAndAuditState.ps1`) | CIM `Win32_ComputerSystem.PartOfDomain` + `dsregcmd /status` + `HKLM:\SOFTWARE\Microsoft\Enrollments` | Registry `Group Policy\History\MachineDomain` + `CloudDomainJoin\JoinInfo` (Win 10 `1507`/`1511`) | Strict Audit Mode (`ImageState` / `AuditBoot`) hard gate before any registry write |
| **Offline Network Detection** (`Check-OfflineNetwork.ps1`) | `Get-NetAdapter -Physical` + `Get-NetRoute` (`0.0.0.0/0`, `::/0`) correlated by `InterfaceIndex` | CIM `Win32_NetworkAdapterConfiguration` (`IPEnabled = True`, `DefaultIPGateway`) | .NET `NetworkInterface::GetAllNetworkInterfaces()` |
| **BitLocker / Device Encryption** (`Check-BitLocker.ps1`) | `Get-BitLockerVolume` (`OperatingSystem` & `FixedData`, empty-array guarded) | Locale-independent CIM `Win32_EncryptableVolume` (`VolumeType` `0`/`1`, empty-array guarded) | `manage-bde.exe -status <FixedDrive>:` per `DriveType = 3` disk with exit-code validation |
| **System Drive Free Space** (`Check-OsAndAuditState.ps1`) | `Get-PSDrive -Name <SystemDrive>` | .NET `[System.IO.DriveInfo]` (`AvailableFreeSpace`) | Blocks `< 5.0 GB` on dynamically resolved `%SystemDrive%` |
| **AppX Provisioning Parity** (`Check-AppxParity.ps1`) | `Get-AppxProvisionedPackage -Online` vs `Get-AppxPackage -AllUsers`; `Remove-AppxPackage -AllUsers` (`>= 17763`) | Per-user `Remove-AppxPackage -Package` (`< 17763`); `-UseWindowsPowerShell` clean import + `%TEMP%\remoteIpMoProxy_*` cleanup under PS 7 | Safe empty-baseline handling for LTSC/LTSB images; matches `Installed(pending removal)` |
| **Firmware, TPM & Security** (`Check-AutopilotReadiness.ps1`) | `Confirm-SecureBootUEFI` + `Get-SecureBootUEFI` (`db` `2023`) + `Win32_Tpm.SpecVersion` + `SecurityCenter2\AntivirusProduct` | Registry `SecureBoot\State\UEFISecureBootEnabled` & `UEFICA2023Status` + `Get-Tpm` | Graceful Legacy BIOS & TPM `1.2` advisory (never false-blocks Windows 10 Legacy hosts) |
| **Panther Error Decoder** (`Decode-SysprepErrors.ps1`) | `%SystemRoot%\System32\Sysprep\Panther\setuperr.log` (`\Sysnative\` normalized) | `%SystemRoot%\Panther\setuperr.log` | `%SystemRoot%\Panther\UnattendGC\setuperr.log` + zero-exit popup detection |

---

## Quick Start (Autopilot Pre-Provisioning Workflow)

1. Boot the clean Windows 10 or Windows 11 PC to the OOBE screen **while offline** (Ethernet unplugged, Wi-Fi off) and press **`Ctrl + Shift + F3`** to enter **Windows Audit Mode**.
2. Run **`scripts\RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd`**. It confirms Audit Mode and zero AD/Entra ID/Intune enrollment *before* modifying the registry, audits Edition/TPM/BitLocker/AppX, and applies the temporary `WindowsStore\AutoDownload = 2` lock.
3. Connect to the internet and install all **Windows Updates** and **OEM drivers** (do **not** manually open Microsoft Store, install per-user Store apps, or enroll in Intune/AD). Reboot in Audit Mode as many times as needed until zero updates remain.
4. Run **`scripts\Run-Sysprep.cmd`**. Once all hard safety gates pass, select:
   * **`[1]` Reseal to OOBE Only (`/oobe /shutdown`)** *(Recommended)* — keeps your updates and OEM drivers intact, removes and verifies zero Store policy tattoo, closes any open Sysprep GUI, and shuts down cleanly into OOBE. Power on and press the **Windows key 5 times** for Autopilot Pre-Provisioning.
   * **`[2]` Generalize + OOBE (`/generalize /oobe /shutdown`)** — use *only* when capturing a golden image to deploy onto different hardware.

---

## Exit Codes

| Exit Code | Meaning |
| :--- | :--- |
| `0` | Success (all checks passed, operator cancelled cleanly, or `sysprep.exe` completed cleanly) |
| `1` | Elevation declined/failed, missing `components\*.ps1` file, PowerShell `< 5.1`, or unhandled error |
| `2` | Hard safety gate triggered (not in Audit Mode, AD/Entra ID/Intune MDM enrolled, `LOCAL SYSTEM`, pending CBS/WU/`pending.xml` reboot, active servicing lock, `< 5 GB` disk space, BitLocker active, unsupported build/upgrade `< 14393`, or Mode `[2]` AppX / third-party AV / `GeneralizationState` blocker) — **zero registry writes occurred in Start** |
| `8` | `sysprep.exe` binary not found in `%SystemRoot%\System32\Sysprep` |
| `9` | `sysprep.exe` returned exit code `0` without shutting down while writing fatal error(s) to `Panther\setuperr.log` |
| *Other* | Direct non-zero exit code returned by `sysprep.exe` |

---

## Shared launcher, switches and exit codes

The `.cmd` launcher part of both scripts is the shared **LAUNCHER v1** block from
[Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-/tree/main/launcher),
the same in every toolkit repo. Run any script with `/?` to list its switches.

| Switch | Effect |
| :--- | :--- |
| `/ForcePS5` | Use Windows PowerShell 5.1 even if PowerShell 7 is installed |
| `/NonInteractive` | No prompts or pauses; exits with code `1` instead of asking for UAC |
| `/NoWT` | Stay in the current console instead of reopening in Windows Terminal |
| `/NoLog` | Do not write a log file |
| `/AllowScroll` | Keep normal scrollback during the run (the no-scroll screen is the default) |
| `/?` | Show usage and exit |

Switches accept `/` or `-` and are forwarded through UAC and the Windows Terminal handoff.
Unknown switches print a warning instead of being ignored silently. UAC defaults to
**Yes** after 60 seconds.

Standard exit codes: `0` OK or warnings only, `1` script error / not admin / UAC
declined / payload marker missing / PowerShell not found, `2` blocked or critical
finding, `3` and up tool-specific. Audit Mode also uses `8` (sysprep.exe missing), `9` (silent sysprep failure) and passes other sysprep.exe codes through.

If the run ends while the no-scroll screen is active (for example PowerShell is
killed), the launcher restores the normal screen and prints the captured output so it
can still be scrolled and copied.

Every pull request runs `.github/workflows/verify-toolkit.yml`: `tools/verify-toolkit.mjs`
(ASCII and CRLF, launcher block identical to `tools/launcher-block.cmd`, versions in
agreement, known-bad patterns) and `tools/Test-ToolkitLaunchers.ps1` on Windows
(`/?` smoke test, every payload and `.ps1` parsed with PowerShell 5.1 and 7). To pick
up a new launcher version, copy `launcher/launcher-block.cmd` from the sub-components
repo to `tools/` and run `node tools/sync-launcher.mjs`.

## Execution Flow

```mermaid
flowchart TD
    A["OOBE (Offline): Press Ctrl+Shift+F3 to Enter Audit Mode<br/>Run scripts\RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd"] --> B{"In Audit Mode AND Zero<br/>AD / Entra ID / Intune MDM?"}
    B -- "No" --> Z1["HARD ABORT (Exit 2)<br/>Zero Registry Edits — Live PC Protected"]
    B -- "Yes" --> C["Audit Edition, TPM 2.0/1.2, UEFI 2023, Offline NIC & BitLocker<br/>Apply Temporary Store AutoDownload = 2 Lock"]
    C --> D["Connect Online -> Install Windows Updates & OEM Drivers<br/>Reboot in Audit Mode Until Zero Pending Reboots"]
    D --> E["Run scripts\Run-Sysprep.cmd<br/>(Signed cmd.exe UAC Default Y + Auto Windows Terminal + PS 7/5.1)"]
    E --> F{"Zero Hard Blockers?<br/>(Audit, No MDM, No Reboot, Disk >= 5 GB, BitLocker Off)"}
    F -- "No" --> Z2["HARD ABORT (Exit 2)<br/>Resolve Blockers Before Sysprep"]
    F -- "Yes" --> G["Autopilot & Intune Cleanliness Audit + AC Power Warning<br/>(GeneralizationState, TPM, Policy Tattoos, Extra Users, AV, AppX Parity)"]
    G --> H{"Operator Mode Choice?"}
    H -- "[1] Recommended" --> I1["Reseal to OOBE Only (/oobe /shutdown)<br/>Preserves Updates & Drivers -> Ready for 5x Win Autopilot"]
    H -- "[2] Golden Image" --> I2["Generalize + OOBE (/generalize /oobe /shutdown)<br/>Blocked on AppX Mismatch / 3P AV / Bad GeneralizationState<br/>Runs Update, Temp & Panther Cleanup"]
    I1 --> J["Delete AutoDownload & Empty WindowsStore Key (Zero Tattoo)<br/>Close Sysprep GUI -> Run sysprep.exe -> Verify Exit & setuperr.log"]
    I2 --> J
```

---

## Official Microsoft Learn Documentation References

* [Windows Autopilot for Pre-Provisioned Deployment (5x Windows Key & Reseal)](https://learn.microsoft.com/en-us/autopilot/pre-provision)
* [Windows Autopilot Software, Licensing, Networking & TPM 2.0 Requirements](https://learn.microsoft.com/en-us/autopilot/requirements)
* [Windows Audit Mode Overview](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/audit-mode-overview)
* [Sysprep (System Preparation) Overview & GeneralizationState](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--system-preparation--overview)
* [Sysprep (Generalize) a Windows Installation](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--generalize--a-windows-installation)
* [Sysprep Command-Line Options (`/oobe`, `/generalize`, `/shutdown`)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep-command-line-options)
* [Windows Setup States (`ImageState` & `CleanupState`)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-setup-states)
* [Sysprep Fails After Removing or Updating Microsoft Store Apps (`0x80073cf2` / KB2769827)](https://learn.microsoft.com/en-us/troubleshoot/windows-client/deployment/sysprep-fails-remove-or-update-store-apps)
* [Troubleshooting Devices Using the `dsregcmd` Command](https://learn.microsoft.com/en-us/entra/identity/devices/troubleshoot-device-dsregcmd)
* [`manage-bde -off` (BitLocker Decryption Reference for Error `0x80310039`)](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-off)
* [Win32_EncryptableVolume & Win32_Tpm WMI/CIM Classes](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume)
* [Windows 11 Release Information (`21H2`–`26H2`)](https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information)
* [Windows 10 Release Information (`1507`–`22H2`)](https://learn.microsoft.com/en-us/windows/release-health/release-information)
* [Windows Secure Boot Key Creation and Management Guidance (`Windows UEFI CA 2023`)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance)
