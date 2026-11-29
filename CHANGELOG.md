# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
