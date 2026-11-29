# Windows 10 & Windows 11 Audit Mode & Sysprep Generalization

![OS](https://img.shields.io/badge/OS-Windows%2010%201507--22H2%20%7C%20Windows%2011%2021H2--25H2-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.0%20%2F%205.1%20StrictMode%202.0-5391FE?logo=powershell)
![Encoding](https://img.shields.io/badge/Encoding-ASCII%20CRLF-2EA44F)
![Release](https://img.shields.io/badge/Release-v2.0.0-blue)

A modular Windows Command Script (`.cmd`) and Windows PowerShell 5.0 / 5.1 (`Set-StrictMode -Version 2.0`) deployment toolset designed to automate offline Audit Mode entry policy locking and System Preparation Tool (`sysprep.exe`) golden-image generalization across **all versions of Windows 10 (1507–22H2, Enterprise LTSC 2015/2016/2019/2021)** and **Windows 11 (21H2–25H2, Enterprise LTSC 2024)** on x64, x86, and ARM64 architectures.

It prevents Microsoft Store AppX provisioning mismatches (`0x80073cf2`), BitLocker and Automatic Device Encryption Sysprep blocks (`0x80310039`), Microsoft Entra ID / Active Directory identity cloning, and endpoint management agent Universally Unique Identifier (UUID) cloning.

---

## Key Capabilities

* **Fixed Prompted User Account Control (UAC) Elevation (Stage 0):** Both `.cmd` entrypoints verify elevation using Filter Manager (`fltmc >nul 2>&1`, with `net session` fallback so a stopped `LanmanServer` service never causes false negatives), protect script paths containing `!` from delayed-expansion corruption, prompt `[Y/N]` (60-second timeout defaulting to `No`), relaunch elevated via `%WINDIR%\Sysnative` when invoked from a 32-bit process on 64-bit Windows, and anchor their working directory.
* **Immediate Offline Store & Consumer Experience Lock:** `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` writes and verifies `HKLM\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload = 2` and temporary `HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableWindowsConsumerFeatures = 1` before any network adapter comes online.
* **Shared Modular 1:1 Pre-Flight Parity Engine (`scripts/modules/`):** Both `.cmd` entrypoints invoke the exact same PowerShell modules so pre-flight checks can never drift out of sync:
  * **Correlated Offline Network Verification:** Cross-references physical adapters (`Get-NetAdapter -Physical`), active default routes (`Get-NetRoute` for `0.0.0.0/0` and `::/0`) by `InterfaceIndex`, and `Win32_NetworkAdapterConfiguration` fallback—ignoring local-only Hyper-V/Windows Subsystem for Linux (WSL)/loopback switches while catching active physical or Virtual Machine (VM) guest network links.
  * **All Windows 10 & 11 Versions, Editions & Upgrade Rules:** Reads `DisplayVersion` with StrictMode-safe fallback to `ReleaseId` (for Windows 10 `1507–2004`) and `CurrentBuildNumber`; detects `HKLM\SYSTEM\Setup\Upgrade` (blocking builds `< 14393` per Microsoft Learn, warning on `>= 14393`); warns with an explicit `[Y/N]` gate on Home/Core editions where Windows Autopilot and `AutoDownload` Group Policy are unsupported.
  * **Interactive Context, Active Directory, Microsoft Entra ID & Audit State:** Blocks `NT AUTHORITY\SYSTEM`, Active Directory domain-joined devices (`Win32_ComputerSystem.PartOfDomain`), Microsoft Entra ID-joined devices (`dsregcmd /status` `AzureAdJoined : YES`), `IMAGE_STATE_COMPLETE`, and broken `SysprepStatus\CleanupState != 2`; inspects `GeneralizationState` and warns on stray profile folders in `%SystemDrive%\Users`.
  * **3-Tier Locale-Independent BitLocker / Device Encryption Gate (`0x80310039`):** Enforces `FullyDecrypted` (`0.0%`, Protection Off) across all fixed volumes (`OperatingSystem` and `FixedData`) via `Get-BitLockerVolume`, falling back to locale-independent Common Information Model (CIM) `Win32_EncryptableVolume` (`GetConversionStatus` / `GetProtectionStatus` scoped to fixed disks `DriveType = 3`), and finally `manage-bde -status <FixedDrive>:` with exit-code validation (never scanning removable Universal Serial Bus (USB) drives).
  * **Build-Aware AppX Provisioning Parity Gate (`0x80073cf2` / KB2769827):** Compares removable, non-framework `Store`, `Developer`, and `Enterprise` packages in `Get-AppxPackage -AllUsers` against `Get-AppxProvisionedPackage -Online` (safely handling empty Long-Term Servicing Channel (LTSC) baselines) and outputs build-accurate remediation (`Remove-AppxPackage -AllUsers` on Build `>= 17763`, per-user `Remove-AppxPackage` on Windows 10 `1507–1803`).
  * **Unified Extensible Firmware Interface (UEFI) Secure Boot 2023, Trusted Platform Module (TPM) `SpecVersion` & Endpoint Security Check:** Verifies `Confirm-SecureBootUEFI`, `SetupMode`, `2011`/`2023` UEFI `db` certificates, `UEFICA2023Status` servicing registry state, real TPM specification version (`2.0` vs `1.2` via `Win32_Tpm.SpecVersion`), and `root\SecurityCenter2\AntivirusProduct` (excluding both `Windows Defender` and `Microsoft Defender Antivirus`).
* **Automated Cleanup & `setuperr.log` HRESULT Decoder:** After automated + operator network-isolation confirmation, `Run-Sysprep.cmd` removes temporary Store/CloudContent overrides, stops update services (`wuauserv`, `bits`, `InstallService`, `UsoSvc`, `WaaSMedicSvc`), purges `SoftwareDistribution\Download`, `%TEMP%` (guarded against self-deletion), `%WINDIR%\Temp`, and old `Panther` logs, runs `sysprep.exe /generalize /oobe /shutdown` from `%WINDIR%\System32\Sysprep`, and decodes `0x80073cf2`, `0x80310039`, `0x80070005`, `0x80070020`, `0xC004D307` (1,001 generalize limit), and `0x80070002` on failure.

---

## Repository Structure

Copy the entire `scripts/` directory (including `scripts/modules/`) to a removable USB drive when building reference images.

```text
scripts/
├── RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd   # Stage 0 UAC + Store lock + AuditStart orchestrator
├── Run-Sysprep.cmd                                    # Stage 0 UAC + PreSysprep orchestrator + cleanup + sysprep.exe
└── modules/
    ├── Invoke-AuditSysprepChecks.ps1                  # Shared 1:1 parity gate orchestrator
    ├── Common-Helpers.ps1                             # StrictMode 2.0 property accessors & Win10/11 OS version info
    ├── Check-OfflineNetwork.ps1                       # Correlated NIC + default route offline verification
    ├── Check-OsAndEdition.ps1                         # Windows 10/11 build, EditionID, Home prompt & upgrade rules
    ├── Check-AuditIdentity.ps1                        # Interactive Admin, AD, Entra ID, AuditBoot, CleanupState, Users
    ├── Check-BitLocker.ps1                            # 3-tier locale-independent fixed-volume decryption gate
    ├── Check-ServicingAndDisk.ps1                     # Disk space (>= 5 GB), TiWorker/TrustedInstaller, CBS/WU reboots
    ├── Check-AppxParity.ps1                           # KB2769827 AppX parity & build-aware remediation generator
    ├── Check-FirmwareAndSecurity.ps1                  # Secure Boot 2011/2023, Win32_Tpm SpecVersion, SecurityCenter2 AV
    └── Decode-SysprepErrors.ps1                       # Panther setuperr.log tail + HRESULT root-cause decoder
```

---

## Supported Operating Systems

| Platform | Versions / Channels | Architectures | Key Compatibility Notes |
| :--- | :--- | :--- | :--- |
| **Windows 10** | `1507`, `1511`, `1607`, `1703`, `1709`, `1803`, `1809`, `1903`, `1909`, `2004`, `20H2`, `21H1`, `21H2`, `22H2`, Enterprise LTSC `2015`/`2016`/`2019`/`2021` | `x64`, `x86`, `ARM64` | Uses `ReleaseId` fallback prior to `20H2`; blocks upgraded OS on builds `< 14393`; adapts KB2769827 command syntax prior to `1809` (`17763`); distinguishes TPM `1.2` vs `2.0`. |
| **Windows 11** | `21H2`, `22H2`, `23H2`, `24H2`, `25H2`, Enterprise LTSC `2024` | `x64`, `ARM64` | Enforces `FullyDecrypted` against Automatic Device Encryption (`0x80310039`), blocks `LOCAL SYSTEM` execution, verifies UEFI `Windows UEFI CA 2023` & TPM `2.0`. |

---

## Quick Start

1. Boot the reference Windows 10 or Windows 11 installation into **Audit Mode** (`Ctrl + Shift + F3` at the Out-of-Box Experience (OOBE) screen or via `autounattend.xml`) with **Ethernet unplugged and Wi-Fi off**.
2. Immediately run `scripts\RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` from your USB drive (keep `scripts\modules\` beside it) to lock `AutoDownload = 2` and `DisableWindowsConsumerFeatures = 1` and validate baseline readiness.
3. Connect network briefly only to install Windows Cumulative Updates and Original Equipment Manufacturer (OEM) drivers (do **not** sign into the Microsoft Store, join Active Directory or Microsoft Entra ID, or install Remote Monitoring and Management (RMM) / Endpoint Detection and Response (EDR) agents).
4. Reboot in Audit Mode as needed to finish all servicing, then **disconnect Ethernet and Wi-Fi completely**.
5. Run `scripts\Run-Sysprep.cmd` from USB to pass all 1:1 parity gates, remove temporary overrides, clear update/Panther caches, and execute `sysprep.exe /generalize /oobe /shutdown`.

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
| **`Decode-SysprepErrors.ps1`** | `Phase 4` (on error) | `%SYSPREP_DIR%\Panther\setuperr.log` (`%WINDIR%\Panther` fallback) | Prints last 20 lines and decodes `0x80073cf2`, `0x80310039`, `0x80070005`, `0x80070020`, `0xC004D307`, and `0x80070002`. |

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
| `1` | Elevation declined/failed, missing `scripts\modules\`, policy write failure, or `NT AUTHORITY\SYSTEM` context |
| `2` | Active network link or routed gateway detected (`AuditStart`) |
| `3` | Unsupported OS build/upgrade (`< 14393`), declined Home edition, or BitLocker/Device Encryption active (`0x80310039`) |
| `4` | Active Directory or Microsoft Entra ID joined, non-Audit Mode, or broken `CleanupState` |
| `5` | Low disk space (`< 5 GB`), active servicing/reboot pending (`PreSysprep`), or third-party AV/EDR agent (`PreSysprep`) |
| `6` | AppX provisioning parity mismatch (`0x80073cf2` / KB2769827 in `PreSysprep`) |
| `7` | Active network detected or operator declined network isolation confirmation (`PreSysprep`) |
| `8` | `sysprep.exe` binary not found in `%SYS_DIR%\Sysprep` |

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
* [Windows Secure Boot Key Creation and Management Guidance (`Windows UEFI CA 2023`)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance)
