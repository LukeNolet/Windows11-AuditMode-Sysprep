# Windows 10 | Windows 11 — Audit Mode & Sysprep Generalization

![Windows 11 25H2+](https://img.shields.io/badge/Main%20Standalone-Windows%2011%2025H2%2B%20(26200%2B)-0067B8?logo=windows)
![Compat 24H2 & Older](https://img.shields.io/badge/Compat%20Standalone-Win%2010%201507--22H2%20%7C%20Win%2011%2021H2--24H2-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.0%20%2F%205.1%20StrictMode%202.0-5391FE?logo=powershell)
![Encoding](https://img.shields.io/badge/Encoding-ASCII%20CRLF-2EA44F)
![Release](https://img.shields.io/badge/Release-v3.0.0-blue)

A dual-track **standalone** Windows Command Script (`.cmd`) toolset with an embedded Windows PowerShell 5.0 / 5.1 (`Set-StrictMode -Version 2.0`) engine and multi-tier compatibility fallback layers:

* **Main Standalone Track (`scripts/`):** Targets **Windows 11 25H2 (`26200`), 26H2 (`26300`), and newer** (`x64` / `ARM64`). Self-contained single-file `.cmd` scripts—copy directly to Universal Serial Bus (USB) with zero external file dependencies. Automatically blocks Build `< 26200` and points operators to the Compatibility Track.
* **Compatibility Standalone Track (`scripts/compatibility/`):** Targets **Windows 11 24H2 (`26100`) and older**, including **Windows 11 `21H2`–`24H2` / Enterprise Long-Term Servicing Channel (LTSC) `2024`** and **all versions of Windows 10 (`1507`–`22H2`, Enterprise LTSB `2015`/`2016`, LTSC `2019`/`2021`)** (`x64` / `x86` / `ARM64`). Self-contained single-file `.cmd` scripts with legacy fallbacks (`ReleaseId`, pre-1809 AppX syntax, pre-1607 upgrade block, Legacy BIOS & TPM `1.2` handling).

Both tracks prevent Microsoft Store AppX provisioning mismatches (`0x80073cf2`), BitLocker and Automatic Device Encryption Sysprep blocks (`0x80310039`), Microsoft Entra ID / Active Directory identity cloning, and endpoint management agent Universally Unique Identifier (UUID) cloning.

---

## Key Capabilities

* **Fixed Prompted User Account Control (UAC) Elevation (Stage 0):** Both `.cmd` entrypoints verify elevation using Filter Manager (`fltmc >nul 2>&1`, with `net session` fallback so a stopped `LanmanServer` service never causes false negatives), protect script paths containing `!` from delayed-expansion corruption, prompt `[Y/N]` (60-second timeout defaulting to `No`), relaunch elevated via `%WINDIR%\Sysnative` when invoked from a 32-bit process on 64-bit Windows, and anchor their working directory.
* **Immediate Offline Store & Consumer Experience Lock:** `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` writes and verifies `HKLM\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload = 2` and temporary `HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableWindowsConsumerFeatures = 1` before any network adapter comes online.
* **Shared Modular 1:1 Pre-Flight Parity Engine (`scripts/modules/`):** Both `.cmd` entrypoints invoke the exact same PowerShell modules so pre-flight checks can never drift out of sync:
  * **Correlated Offline Network Verification:** Cross-references physical adapters (`Get-NetAdapter -Physical`), active default routes (`Get-NetRoute` for `0.0.0.0/0` and `::/0`) by `InterfaceIndex`, and `Win32_NetworkAdapterConfiguration` fallback—ignoring local-only Hyper-V/Windows Subsystem for Linux (WSL)/loopback switches while catching active physical or Virtual Machine (VM) guest network links.
  * **All Windows 10 & 11 Versions, Editions & Upgrade Rules:** Reads `DisplayVersion` with StrictMode-safe fallback to `ReleaseId` (for Windows 10 `1507–2004`) and `CurrentBuildNumber`; detects `HKLM\SYSTEM\Setup\Upgrade` (blocking builds `< 14393` per Microsoft Learn, warning on `>= 14393`); warns with an explicit `[Y/N]` gate on Home/Core editions where Windows Autopilot and `AutoDownload` Group Policy are unsupported.
  * **Interactive Context, Active Directory, Microsoft Entra ID & Audit State:** Blocks `NT AUTHORITY\SYSTEM`, Active Directory domain-joined devices (`Win32_ComputerSystem.PartOfDomain`), Microsoft Entra ID-joined devices (`dsregcmd /status` `AzureAdJoined : YES`), `IMAGE_STATE_COMPLETE`, and broken `SysprepStatus\CleanupState != 2`; inspects `GeneralizationState` and warns on stray profile folders in `%SystemDrive%\Users`.
  * **3-Tier Locale-Independent BitLocker / Device Encryption Gate (`0x80310039`):** Enforces `FullyDecrypted` (`0.0%`, Protection Off) across all fixed volumes (`OperatingSystem` and `FixedData`) via `Get-BitLockerVolume`, falling back to locale-independent Common Information Model (CIM) `Win32_EncryptableVolume` (`GetConversionStatus` / `GetProtectionStatus` filtered by `VolumeType` `0`/`1`, with `DriveType = 3` fallback), and finally `manage-bde -status <FixedDrive>:` with exit-code validation (never scanning removable Universal Serial Bus (USB) drives).
  * **Build-Aware AppX Provisioning Parity Gate (`0x80073cf2` / KB2769827):** Compares removable, non-framework `Store`, `Developer`, and `Enterprise` packages in `Get-AppxPackage -AllUsers` against `Get-AppxProvisionedPackage -Online` (safely handling empty Long-Term Servicing Channel (LTSC) baselines) and outputs build-accurate remediation (`Remove-AppxPackage -AllUsers` on Build `>= 17763`, per-user `Remove-AppxPackage` on Windows 10 `1507–1803`).
  * **Unified Extensible Firmware Interface (UEFI) Secure Boot 2023, Trusted Platform Module (TPM) `SpecVersion` & Endpoint Security Check:** Verifies `Confirm-SecureBootUEFI`, `SetupMode`, `2011`/`2023` UEFI `db` certificates, `UEFICA2023Status` servicing registry state, real TPM specification version (`2.0` vs `1.2` via `Win32_Tpm.SpecVersion`), and `root\SecurityCenter2\AntivirusProduct` (excluding both `Windows Defender` and `Microsoft Defender Antivirus`).
* **Automated Cleanup & `setuperr.log` HRESULT Decoder:** After automated + operator network-isolation confirmation, `Run-Sysprep.cmd` removes temporary Store/CloudContent overrides, stops update services (`wuauserv`, `bits`, `InstallService`, `UsoSvc`, `WaaSMedicSvc`), purges `SoftwareDistribution\Download`, `%TEMP%` (guarded against self-deletion across both long and 8.3 short paths), `%WINDIR%\Temp`, and old `Panther` logs, runs `sysprep.exe /generalize /oobe /shutdown` from `%WINDIR%\System32\Sysprep`, and decodes `0x80073cf2`, `0x80310039`, `0x80070005`, `0x80070020`, `0xC004D307` (1,001 generalize limit), and `0x80070002` across `%WINDIR%\System32\Sysprep\Panther`, `%WINDIR%\Panther`, and `%WINDIR%\Panther\UnattendGC`.

---

## Repository Structure

Each `.cmd` track is **100% standalone**—its PowerShell 5.0/5.1 payload is embedded in plain text after `exit /b` and invoked in memory via `[scriptblock]::Create(...)` (zero temp files, immune to the 8,191-character `cmd.exe` line limit). Copy the two Main Standalone `.cmd` files for **Windows 11 `25H2`+**, or the two Compatibility Standalone `.cmd` files for **Windows 11 `24H2` and older / Windows 10**.

```text
scripts/
├── RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd                      # Main Standalone (Win 11 25H2+ / Build >= 26200)
├── Run-Sysprep.cmd                                                       # Main Standalone (Win 11 25H2+ / Build >= 26200)
├── compatibility/
│   ├── RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START-24H2-AND-OLDER.cmd   # Compat Standalone (Win 10 & Win 11 <= 24H2 / 10240-26100)
│   └── Run-Sysprep-24H2-And-Older.cmd                                    # Compat Standalone (Win 10 & Win 11 <= 24H2 / 10240-26100)
└── modules/                                                              # Synced Modular PowerShell Reference Library
    ├── Invoke-AuditSysprepChecks.ps1
    ├── Common-Helpers.ps1
    ├── Check-OfflineNetwork.ps1
    ├── Check-OsAndEdition.ps1
    ├── Check-AuditIdentity.ps1
    ├── Check-BitLocker.ps1
    ├── Check-ServicingAndDisk.ps1
    ├── Check-AppxParity.ps1
    ├── Check-FirmwareAndSecurity.ps1
    └── Decode-SysprepErrors.ps1
```

---

## Supported Operating Systems (Windows 10 | Windows 11)

All commercial editions (**Pro**, **Pro for Workstations**, **Enterprise**, **Education**, **Enterprise LTSC / IoT Enterprise LTSC**) are fully supported for Audit Mode, Sysprep, and Windows Autopilot. **Home / Core** editions are supported for non-Autopilot offline Sysprep via an explicit `[WARN]` + `[Y/N]` operator confirmation gate.

| OS Family | Supported Versions | OS Build Numbers | Channels / Editions | Architectures | Version-Specific Compatibility Behavior |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Windows 10 (Early)** | `1507`, `1511` | `10240`, `10586` | General Availability Channel (GAC), Enterprise Long-Term Servicing Branch (LTSB) `2015` | `x64`, `x86` | Reads `ReleaseId` (no `DisplayVersion`); blocks in-place upgraded images (`< 14393`); uses per-user `Remove-AppxPackage`; uses `CloudDomainJoin` registry fallback when `dsregcmd.exe` is absent. |
| **Windows 10 (Mid)** | `1607`, `1703`, `1709`, `1803` | `14393`, `15063`, `16299`, `17134` | GAC, Enterprise LTSB `2016` | `x64`, `x86`, `ARM64` (`1709`+) | Reads `ReleaseId`; warns on upgraded OS (`>= 14393`); adapts KB2769827 command syntax (no `-AllUsers` flag before `1809`); distinguishes TPM `1.2` vs `2.0`. |
| **Windows 10 (Modern)** | `1809`, `1903`, `1909`, `2004`, `20H2`, `21H1`, `21H2`, `22H2` | `17763`, `18362`, `18363`, `19041`, `19042`, `19043`, `19044`, `19045` | GAC, Enterprise LTSC `2019` (`17763`), LTSC `2021` (`19044`) | `x64`, `x86`, `ARM64` | Reads `DisplayVersion` (`20H2`+) or `ReleaseId` (`1809`–`2004`); enables `Remove-AppxPackage -AllUsers`; safely handles empty LTSC provisioned AppX baselines. |
| **Windows 11 (21H2–24H2)** | `21H2`, `22H2`, `23H2`, `24H2` | `22000`, `22621`, `22631`, `26100` | GAC, Enterprise LTSC `2024` (`26100`) | `x64`, `ARM64` | Enforces `FullyDecrypted` against Automatic Device Encryption (`0x80310039`), blocks `LOCAL SYSTEM` execution, checks UEFI `Windows UEFI CA 2023` & TPM `2.0`. |
| **Windows 11 (25H2 & 26H2)** | `25H2`, `26H2` | `26200`, `26300` | GAC | `x64`, `ARM64` | Shares the `24H2` servicing branch via enablement packages; guards against hardware-accelerated BitLocker / residual encryption metadata (`0x80310039`), blocks `LOCAL SYSTEM` (prevents XAML/AppX `explorer.exe` registration failures), and verifies UEFI `Windows UEFI CA 2023` & TPM `2.0`. |

---

## Compatibility Layers & Fallback Architecture

Every pre-flight check uses official Microsoft-supported multi-tier compatibility layers so scripts operate deterministically across older Windows 10 builds (`1507`–`2004`), stripped Enterprise LTSC/LTSB images, Home/Core editions, Legacy Basic Input/Output System (BIOS) hosts, and Windows 11 `21H2`–`26H2` without throwing StrictMode exceptions or silent false passes.

| Subsystem / Module | Primary Layer (Tier 1) | Fallback Layer 1 (Tier 2) | Fallback Layer 2 (Tier 3) |
| :--- | :--- | :--- | :--- |
| **Elevation & Architecture** (`.cmd` Stage 0) | `fltmc >nul 2>&1` + native `%WINDIR%\System32` (`%WINDIR%\Sysnative` when `PROCESSOR_ARCHITEW6432` is defined) | `net session >nul 2>&1` (if `fltmc` is restricted) | Prompted `[Y/N]` User Account Control (UAC) relaunch (60s timeout, default `No`) |
| **OS Version & Build Metadata** (`Common-Helpers.ps1`) | `Get-CimInstance Win32_OperatingSystem` + Registry `DisplayVersion` (`20H2`+ / Win 11) | Registry `ReleaseId` (`1507`–`2004` / LTSC `2015`–`2019`) + `ProductName` / `CurrentBuildNumber` | .NET `[System.Environment]::OSVersion.Version.Build` + `$env:PROCESSOR_ARCHITECTURE` |
| **Offline Network Detection** (`Check-OfflineNetwork.ps1`) | `Get-NetAdapter -Physical` + `Get-NetRoute` (`0.0.0.0/0`, `::/0`) correlated by `InterfaceIndex` | CIM `Win32_NetworkAdapterConfiguration` (`IPEnabled = True`, `DefaultIPGateway`) | .NET `[System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()` (active non-loopback gateways) |
| **AD & Microsoft Entra ID Join** (`Check-AuditIdentity.ps1`) | CIM `Win32_ComputerSystem.PartOfDomain` + `dsregcmd.exe /status` (`AzureAdJoined`, `WorkplaceJoined`) | Registry `Group Policy\History\MachineDomain` + `Control\CloudDomainJoin\JoinInfo` (Win 10 `1507`/`1511` or missing `dsregcmd`) | Interactive Workgroup + `AuditBoot` / `ImageState` gate |
| **BitLocker / Device Encryption** (`Check-BitLocker.ps1`) | `Get-BitLockerVolume` (`OperatingSystem` & `FixedData` volumes) | Locale-independent CIM `Win32_EncryptableVolume` (`VolumeType` `0`/`1`, `GetConversionStatus` & `GetProtectionStatus`) | `manage-bde.exe -status <FixedDrive>:` scoped per `DriveType = 3` fixed disk with exit-code check |
| **System Drive Free Space** (`Check-ServicingAndDisk.ps1`) | `Get-PSDrive -Name <SystemDrive>` (`Free`) | .NET `[System.IO.DriveInfo]` (`AvailableFreeSpace`) | Blocks below `5 GB` (`%SystemDrive%` resolved dynamically) |
| **AppX Provisioning & Removal** (`Check-AppxParity.ps1`) | `Get-AppxProvisionedPackage -Online` vs `Get-AppxPackage -AllUsers`; `Remove-AppxPackage -AllUsers` (Build `>= 17763`) | Per-user `Remove-AppxPackage -Package` remediation (Windows 10 `1507`–`1803`, Builds `< 17763`) | Safe empty-baseline handling for Enterprise LTSC/LTSB images without Store apps |
| **UEFI Secure Boot & TPM** (`Check-FirmwareAndSecurity.ps1`) | `Confirm-SecureBootUEFI` + `Get-SecureBootUEFI` (`SetupMode`, `db` `2011`/`2023`) + `Win32_Tpm.SpecVersion` + `Get-Tpm` | Registry `Control\SecureBoot\State\UEFISecureBootEnabled` + `Servicing\UEFICA2023Status` | Graceful Legacy/CSM BIOS & non-TPM advisory (never false-blocks Windows 10 Legacy hosts) |
| **Panther Error Log Decoder** (`Decode-SysprepErrors.ps1`) | `%WINDIR%\System32\Sysprep\Panther\setuperr.log` (auto-normalizes `\Sysnative\` -> `\System32\` for 64-bit PowerShell) | `%WINDIR%\Panther\setuperr.log` | `%WINDIR%\Panther\UnattendGC\setuperr.log` |

---

## Quick Start

1. **Choose your standalone track** and copy the two `.cmd` scripts to a USB drive (no extra folders needed):
   * **Windows 11 `25H2` (`26200`), `26H2` (`26300`), and newer:** Use `scripts\RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` and `scripts\Run-Sysprep.cmd`.
   * **Windows 11 `24H2` (`26100`) and older / Windows 10 (`1507`–`22H2`, LTSB/LTSC):** Use `scripts\compatibility\RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START-24H2-AND-OLDER.cmd` and `scripts\compatibility\Run-Sysprep-24H2-And-Older.cmd`.
2. Boot the reference image into **Audit Mode** (`Ctrl + Shift + F3` at the Out-of-Box Experience (OOBE) screen or via `autounattend.xml`) with **Ethernet unplugged and Wi-Fi off**.
3. Immediately run the **Audit Mode Start** script to lock `WindowsStore\AutoDownload = 2` (applies to Pro, Enterprise, and Education) and temporary `CloudContent\DisableWindowsConsumerFeatures = 1` (applies to Enterprise and Education; physical offline isolation protects all editions including Pro and Home) and validate baseline readiness.
4. Connect network briefly only to install Windows Cumulative Updates and Original Equipment Manufacturer (OEM) drivers (do **not** sign into the Microsoft Store, join Active Directory or Microsoft Entra ID, or install Remote Monitoring and Management (RMM) / Endpoint Detection and Response (EDR) agents).
5. Reboot in Audit Mode as needed to finish all servicing, then **disconnect Ethernet and Wi-Fi completely**.
6. Run the matching **Run-Sysprep** script to pass all 1:1 parity gates, remove temporary overrides, clear update/Panther caches, and execute `start "" /wait sysprep.exe /generalize /oobe /shutdown`.

---

## Script Architecture & 1:1 Pre-Flight Parity Gates

| Script / Module | Stage / Gate | Key Commands & Targets | Failure / Safety Behavior |
| :--- | :--- | :--- | :--- |
| **Both `.cmd` Entrypoints** | `Stage 0` | `fltmc` (`net session` fallback), `choice /T 60 /D N`, `%WINDIR%\Sysnative`, `Start-Process -Verb RunAs` | Prompts before elevating; aborts with exit code `1` on decline/timeout; anchors working directory via `pushd`. |
| **`Check-OfflineNetwork.ps1`** | `Step 2` / `Check 2` | `Get-NetAdapter -Physical`, `Get-NetRoute` (`0.0.0.0/0`, `::/0`) correlated by `InterfaceIndex`, CIM fallback | Blocks in **both** scripts if any physical NIC or routed default gateway is active (exit `2` in Start, exit `7` in Sysprep). |
| **`Check-OsAndEdition.ps1`** | `Step 3` / `Check 1` | `DisplayVersion` -> `ReleaseId` -> `CurrentBuildNumber`, `EditionID`, `HKLM\SYSTEM\Setup\Upgrade` | Blocks builds `< 10240` and upgraded OS `< 14393`; warns + prompts `[Y/N]` on Home/Core editions (exit `3`). |
| **`Check-AuditIdentity.ps1`** | `Step 4` / `Check 1` | `WindowsIdentity` (`!= SYSTEM`), `PartOfDomain`, `dsregcmd /status`, `AuditBoot`, `ImageState`, `CleanupState == 2`, `%SystemDrive%\Users` | Blocks `LOCAL SYSTEM`, AD/Entra ID join, `IMAGE_STATE_COMPLETE`, and `CleanupState != 2`; warns on stray profiles (exit `1` or `4`). |
| **`Check-BitLocker.ps1`** | `Step 4` / `Check 3` | `Get-BitLockerVolume` -> `Win32_EncryptableVolume` CIM -> `manage-bde -status <FixedDrive>:` | Blocks unless all fixed volumes are `FullyDecrypted` (`0.0%`, Protection Off) to prevent `0x80310039` (exit `3`). |
| **`Check-ServicingAndDisk.ps1`** | `Step 5` / `Check 4` | `%SystemDrive% >= 5 GB`, `TiWorker`/`TrustedInstaller`, `CBS\RebootPending`, `WU\RebootRequired`, `PendingFileRenameOperations` | Blocks `< 5 GB` in both scripts; warns in Start and blocks in Sysprep on active servicing or pending OS reboots (exit `5`). |
| **`Check-AppxParity.ps1`** | `Step 4` / `Check 6` | `Get-AppxProvisionedPackage -Online` vs `Get-AppxPackage -AllUsers` (`Store`/`Developer`/`Enterprise`) | Warns in Start and blocks in Sysprep on per-user mismatches (`0x80073cf2`, exit `6`); prints build-aware KB2769827 fix. |
| **`Check-FirmwareAndSecurity.ps1`** | `Steps 6–7` / `Check 5` | `Confirm-SecureBootUEFI`, `db` (`2011`/`2023`), `UEFICA2023Status`, `Win32_Tpm.SpecVersion`, `SecurityCenter2\AntivirusProduct` | Reports UEFI/TPM readiness; warns in Start and blocks in Sysprep on third-party AV/EDR agents (exit `5`). |
| **`Decode-SysprepErrors.ps1`** | `Phase 4` (on error) | `%WINDIR%\System32\Sysprep\Panther\setuperr.log` (`%WINDIR%\Panther` & `UnattendGC` fallbacks; normalizes `Sysnative`) | Prints last 20 lines and decodes `0x80073cf2`, `0x80310039`, `0x80070005`, `0x80070020`, `0xC004D307`, and `0x80070002`. |

---

## Prompt Timeouts & Exit Codes

| Prompt / Gate | Timeout | Default | Exit Code / Behavior |
| :--- | :--- | :--- | :--- |
| **UAC Elevation Prompt (Both Scripts)** | `60s` | `No` | Aborts cleanly with exit code `1` if declined or timed out. |
| **Home/Core Edition Advisory Prompt** | Interactive | `No` | Continues non-Autopilot Home Sysprep on `Y`; aborts with exit code `3` otherwise. |
| **Network Isolation Human Gate (`Run-Sysprep.cmd`)** | Interactive | None | `Y` removes temporary overrides and clears caches; `N` aborts with exit code `7`. |

| Exit Code | Meaning |
| :--- | :--- |
| `0` | Success (all checks passed / Sysprep succeeded) |
| `1` | Elevation declined/failed, embedded payload error, policy write failure, or `NT AUTHORITY\SYSTEM` context |
| `2` | Active network link or routed gateway detected (`AuditStart`) |
| `3` | Wrong OS build track (`< 26200` on Main `25H2+` script), unsupported OS build/upgrade (`< 14393`), declined Home edition, or BitLocker/Device Encryption active (`0x80310039`) |
| `4` | Active Directory or Microsoft Entra ID joined, non-Audit Mode, or broken `CleanupState` / `GeneralizationState` |
| `5` | Low disk space (`< 5 GB`), active servicing/reboot pending (`PreSysprep`), or third-party AV/EDR agent (`PreSysprep`) |
| `6` | AppX provisioning parity mismatch (`0x80073cf2` / KB2769827 in `PreSysprep`) |
| `7` | Active network detected or operator declined network isolation confirmation (`PreSysprep`) |
| `8` | `sysprep.exe` binary not found in `%SYS_DIR%\Sysprep` |
| `9` | `sysprep.exe` exited `0` without shutdown while writing errors to `Panther\setuperr.log` |

---

## Execution Flow

```mermaid
flowchart TD
    A["Boot into Audit Mode Offline<br/>(Ctrl + Shift + F3)"] --> B["Run RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd"]
    B --> C{"Is Admin?<br/>(fltmc / net session)"}
    C -- "No" --> D["Prompt: Elevate via UAC? [Y/N]<br/>(60s timeout, default No)"]
    D -- "N / Timeout" --> Z1["Abort Cleanly (Exit 1)"]
    D -- "Y" --> E["Relaunch Elevated via %WINDIR%\Sysnative<br/>& Anchor Directory (pushd)"]
    C -- "Yes" --> F["Step 1: Lock AutoDownload = 2<br/>& Temporary CloudContent Lock = 1"]
    E --> F
    F --> G["Steps 2-7 (Invoke-AuditSysprepChecks.ps1 -Mode AuditStart)<br/>Offline NIC, Win10/11 OS, Entra/AD, BitLocker, AppX, UEFI/TPM, AV"]
    G --> H["Connect Network Briefly for Windows Update & OEM Drivers<br/>Reboot as Needed, Then Disconnect Network Completely"]
    H --> I["Run Run-Sysprep.cmd<br/>Checks 1-6 (Invoke-AuditSysprepChecks.ps1 -Mode PreSysprep)"]
    I --> J["Check 7: Human Network Isolation Gate [Y/N]"]
    J -- "N" --> Z2["Abort Cleanly (Exit 7)"]
    J -- "Y" --> K["Check 8: Remove Temporary Locks, Stop Update Services<br/>& Purge SoftwareDistribution, Temp, and Panther Logs"]
    K --> L["Execute sysprep.exe /generalize /oobe /shutdown"]
    L -- "Non-Zero Exit" --> M["Decode-SysprepErrors.ps1<br/>Tail setuperr.log & Decode HRESULT"]
```

---

## Official Microsoft Learn Documentation References

* [Sysprep (System Preparation) Overview](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--system-preparation--overview)
* [Sysprep (Generalize) a Windows installation](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--generalize--a-windows-installation)
* [Sysprep Command-Line Options](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep-command-line-options)
* [Windows Setup States](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-setup-states)
* [Sysprep fails after you remove or update Microsoft Store apps (KB2769827)](https://learn.microsoft.com/en-us/troubleshoot/windows-client/deployment/sysprep-fails-remove-or-update-store-apps)
* [Remove-AppxPackage PowerShell Reference](https://learn.microsoft.com/en-us/powershell/module/appx/remove-appxpackage)
* [Windows Autopilot Software Requirements](https://learn.microsoft.com/en-us/autopilot/requirements)
* [Policy CSP - ApplicationManagement (`AllowAppStoreAutoUpdate`)](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-applicationmanagement)
* [BitLocker PowerShell Module (`Get-BitLockerVolume`)](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume)
* [Win32_EncryptableVolume WMI/CIM Class](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume)
* [manage-bde Command-Line Reference](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde)
* [Win32_Tpm WMI/CIM Class (`SpecVersion`)](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-tpm)
* [Windows 11 Release Information (`21H2`–`26H2`)](https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information)
* [Windows 10 Release Information (`1507`–`22H2`)](https://learn.microsoft.com/en-us/windows/release-health/release-information)
* [PowerShell `about_Scripts` (`param` Statement Ordering)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_scripts)
* [File System Redirector (`%WINDIR%\Sysnative` 32-bit vs 64-bit Rules)](https://learn.microsoft.com/en-us/windows/win32/winprog64/file-system-redirector)
* [Windows Secure Boot Key Creation and Management Guidance (`Windows UEFI CA 2023`)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance)
