# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
