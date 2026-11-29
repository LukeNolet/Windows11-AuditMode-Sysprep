# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2026-11-29

### Added
- **Dual Standalone Tracks (Zero External File Dependencies):**
  - **Main Standalone Track (`scripts/`):** Self-contained `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` and `Run-Sysprep.cmd` targeting **Windows 11 `25H2` (Build `26200`), `26H2` (Build `26300`), and newer** (`x64` / `ARM64`). Blocks Build `< 26200` (exit `3`) and directs operators to `scripts\compatibility\`.
  - **Compatibility Standalone Track (`scripts/compatibility/`):** Self-contained `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START-24H2-AND-OLDER.cmd` and `Run-Sysprep-24H2-And-Older.cmd` targeting **Windows 11 `24H2` (`26100`) and older**, including **Windows 11 `21H2`–`24H2` / LTSC `2024`** and **all Windows 10 (`1507`–`22H2`, LTSB `2015`/`2016`, LTSC `2019`/`2021`)** (`x64` / `x86` / `ARM64`), with an operator confirmation advisory when run on Build `>= 26200`.
- Plain-text embedded PowerShell 5.0/5.1 payload loader (`:RunPayload` using `.IndexOf()` + `.Substring()` + `[scriptblock]::Create(...)`), eliminating temp `.ps1` files, `cmd.exe` escaping bugs, and the 8,191-character command-line limit.
- Added all four standalone scripts to the web console `Script Workbench` and synced the `scripts/modules/` reference library.

### Fixed
- **Synchronous `sysprep.exe` Wait & Zero-Exit Error Popup Detection:** Switched `sysprep.exe` launch to `start "" /wait` and triggered the `setuperr.log` HRESULT decoder whenever either exit code is non-zero OR a newly written non-empty `Panther\setuperr.log` exists (exiting `9` if `sysprep.exe` returned `0` after logging a fatal GUI error).
- **BitLocker Empty-Array False-Pass Guard:** Required `$vols.Count -gt 0` in Tier 1 (`Get-BitLockerVolume`) and `$encVols.Count -gt 0` in Tier 2 (`Win32_EncryptableVolume`) so an empty collection falls through to the next tier instead of falsely reporting `[PASS]`.
- **AppX `Installed(pending removal)` Coverage:** Updated `PackageUserInformation` matching (`^Installed` / `\[Installed`) so pending-removal user packages cannot slip past the `0x80073cf2` parity gate.
- **`GeneralizationState` Pre-Sysprep Enforcement:** Blocked `GeneralizationState != 7` in `PreSysprep` mode (retaining `[WARN]` in `AuditStart`) to prevent re-running Sysprep on a half-generalized image.
- **`PendingFileRenameOperations` Empty-String Filter:** Ignored blank `REG_MULTI_SZ` entries before emitting a reboot advisory.

## [2.0.1] - 2026-11-29

### Added
- Explicit support and full build-number matrix for **Windows 10 (`1507`–`22H2`, LTSC `2015`/`2016`/`2019`/`2021`)** and **Windows 11 (`21H2`–`26H2`, including `25H2` [Build `26200`], `26H2` [Build `26300`], and LTSC `2024`)** across both `.cmd` entrypoints, modular PowerShell checks, `README.md`, and the web console simulator.
- Multi-tier compatibility fallback layers across all modular checks (documented in `README.md`): registry + `.NET Environment` OS metadata fallback (`Common-Helpers.ps1`), Tier 3 `.NET NetworkInterface` gateway fallback (`Check-OfflineNetwork.ps1`), registry AD `MachineDomain` and Entra ID `CloudDomainJoin\JoinInfo` fallbacks (`Check-AuditIdentity.ps1`), `.NET DriveInfo` free-space fallback (`Check-ServicingAndDisk.ps1`), and `SecureBoot\State\UEFISecureBootEnabled` registry fallback (`Check-FirmwareAndSecurity.ps1`).
- `%WINDIR%\Panther\UnattendGC\setuperr.log` fallback inspection in `Decode-SysprepErrors.ps1`.
- Official Microsoft Learn documentation links for Windows 11/10 Release Information, `about_Scripts`, and the Windows File System Redirector (`Sysnative`).

### Fixed
- **Fatal PowerShell 5.0/5.1 `ParserError`:** Moved top-level `param(...)` blocks above `Set-StrictMode -Version 2.0` in `scripts/modules/Invoke-AuditSysprepChecks.ps1` and `scripts/modules/Decode-SysprepErrors.ps1` per Microsoft Learn `about_Scripts`.
- **64-bit `Sysnative` Log Lookup Failure:** Normalized `\Sysnative\` to `\System32\` inside `Decode-SysprepErrors.ps1` and updated `Run-Sysprep.cmd` to pass `%WINDIR%\System32\Sysprep` to 64-bit `powershell.exe` (64-bit processes cannot resolve `%WINDIR%\Sysnative` per Microsoft Learn File System Redirector).
- **Null-Value False-Pass in `Common-Helpers.ps1`:** Updated `Get-SafeProperty` to return `-DefaultValue` when an existing property has a `$null` value, preventing `[int]$null` from silently coercing to `0` (`FullyDecrypted` / `Protection Off`) in `Check-BitLocker.ps1`.
- **StrictMode 2.0 Scalar `.Count` / Indexing in `Check-FirmwareAndSecurity.ps1`:** Wrapped `Win32_Tpm.SpecVersion` split output and `Get-SecureBootUEFI SetupMode` bytes in `@(...)` so single-element responses never throw `PropertyNotFoundException`.
- **IPv4-Only `Get-NetRoute` Exception in `Check-OfflineNetwork.ps1`:** Filtered `0.0.0.0/0` and `::/0` via `Where-Object` instead of `-DestinationPrefix` array so hosts without an IPv6 default route do not trigger `ObjectNotFound` before `InterfaceIndex` correlation.
- **`Win32_EncryptableVolume` Fixed-Volume Scope in `Check-BitLocker.ps1`:** Filtered Tier 2 CIM checks by official `VolumeType` (`0 = OperatingSystem`, `1 = FixedData`, excluding `2 = Removable`) with `DriveLetter` / `DeviceID` fallback, and added Windows 11 `24H2`/`25H2`/`26H2` residual encryption metadata remediation guidance.
- **8.3 Short-Path `%TEMP%` Self-Deletion Guard in `Run-Sysprep.cmd`:** Resolved `%TEMP%` to its long path (`%%~fI`) before comparing against `!SCRIPT_DIR!`.
- **AppX Provisioned Version Tracking in `Check-AppxParity.ps1`:** Retained the highest provisioned version per `DisplayName` and wrapped `Select-Object -Unique` in `@(...)`.

## [2.0.0] - 2026-11-29

### Added
- Full support for **all versions of Windows 10** (`1507`–`22H2`, Enterprise LTSC `2015`/`2016`/`2019`/`2021`) and **Windows 11** (`21H2`–`25H2`, Enterprise LTSC `2024`) across `x64`, `x86`, and `ARM64`.
- Modular PowerShell 5.0 / 5.1 (`Set-StrictMode -Version 2.0`) engine under `scripts/modules/` (`Invoke-AuditSysprepChecks.ps1`, `Common-Helpers.ps1`, `Check-OfflineNetwork.ps1`, `Check-OsAndEdition.ps1`, `Check-AuditIdentity.ps1`, `Check-BitLocker.ps1`, `Check-ServicingAndDisk.ps1`, `Check-AppxParity.ps1`, `Check-FirmwareAndSecurity.ps1`, and `Decode-SysprepErrors.ps1`) enforcing strict 1:1 parity across both `.cmd` entrypoints.
- Automated offline network verification in `Run-Sysprep.cmd` (matching the Start script) with `InterfaceIndex` default-route correlation and local-only Hyper-V/WSL virtual switch filtering.
- Microsoft Entra ID (`dsregcmd /status` `AzureAdJoined` / `WorkplaceJoined`) verification in both scripts.
- 3-tier locale-independent BitLocker check (`Get-BitLockerVolume` -> `Win32_EncryptableVolume` CIM -> `manage-bde -status <FixedDrive>:`) scoped strictly to fixed volumes so BitLocker To Go USB drives never cause false blocks.
- In-place OS upgrade eligibility verification (`HKLM\SYSTEM\Setup\Upgrade`: blocks builds `< 14393` per Microsoft Learn, warns on `>= 14393`).
- Temporary `CloudContent\DisableWindowsConsumerFeatures = 1` lock during Audit Mode (removed cleanly by `Run-Sysprep.cmd` before generalization).
- Accurate TPM specification version check (`Win32_Tpm.SpecVersion`) distinguishing TPM `1.2` from `2.0`, plus `UEFICA2023Status` servicing registry reporting.
- `0x80070002` decoding and `%WINDIR%\Panther\setuperr.log` fallback in `Decode-SysprepErrors.ps1`, plus accurate `1,001`-time rearm limit notes for Windows 10/11.

### Fixed
- Fixed Stage 0 UAC elevation bug where `%errorlevel%` inside a parenthesized block evaluated stale exit codes instead of `!errorlevel!`; switched elevation detection to `fltmc >nul 2>&1` (with `net session` fallback), protected `%~f0` paths containing `!`, and anchored working directories via `pushd`.
- Fixed `Set-StrictMode -Version 2.0` crashes on Windows 10 `1507`–`2004` where `DisplayVersion` is absent (now falls back to `ReleaseId` -> `CurrentBuildNumber`) and guarded `CleanupState`, `GeneralizationState`, and AppX package properties on LTSC and early Windows 10 builds.
- Fixed KB2769827 remediation syntax on Windows 10 builds `< 17763` (`1507`–`1803`) where `Remove-AppxPackage -AllUsers` is unavailable.
- Fixed hardcoded `C:\Users` and `C:` paths to use `%SystemDrive%` dynamically and guarded `%TEMP%` cleanup against deleting the script's own directory.
- Excluded both `Windows Defender` and `Microsoft Defender Antivirus` in `SecurityCenter2\AntivirusProduct` checks.

### Changed
- Changed Windows Home/Core edition handling to a clear `[WARN]` + `[Y/N]` confirmation gate documenting Windows Autopilot and `AutoDownload` Group Policy limitations while permitting non-Autopilot Sysprep workflows.
- Updated `.gitignore` to exclude local workspace scratch attachments from version control.
- Synchronized `README.md` with the v2.0.0 modular layout, Windows 10/11 compatibility matrix, exit code tables, Mermaid flowchart, and official Microsoft Learn references.

## [1.2.0] - 2026-11-29

### Added
- Prompted User Account Control (UAC) elevation (`[Y/N]`, 60-second timeout defaulting to `No`) instead of silent auto-elevation.
- `README.md` with Shields.io badges, architecture/timeout tables, Mermaid flowchart, and Microsoft Learn references.
- Automated `setuperr.log` HRESULT diagnosis (`0x80073cf2`, `0x80310039`, `0x80070005`, `0x80070020`, `0xC004D307`).

### Changed
- Enforced `Set-StrictMode -Version 2.0` across all embedded PowerShell 5.1 blocks.

## [1.1.0] - 2026-11-28

### Added
- Physical network adapter + default gateway check, BitLocker `FullyDecrypted` verification, and `Get-AppxPackage` vs. `Get-AppxProvisionedPackage` parity gate.

## [1.0.0] - 2026-11-28

### Added
- Initial release of `scripts/RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` and `scripts/Run-Sysprep.cmd`.
