# Windows 11 Audit Mode & Sysprep Generalization

![OS](https://img.shields.io/badge/OS-Windows%2011%2023H2%20%7C%2024H2%20%7C%2025H2-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20StrictMode%202.0-5391FE?logo=powershell)
![Encoding](https://img.shields.io/badge/Encoding-ASCII%20CRLF-2EA44F)
![Release](https://img.shields.io/badge/Release-v1.2.0-blue)

A two-script Windows Command Script (`.cmd`) and Windows PowerShell 5.1 (`Set-StrictMode -Version 2.0`) deployment toolset designed to prevent Microsoft Store AppX provisioning mismatches (`0x80073cf2`), BitLocker Sysprep blocks (`0x80310039`), and endpoint UUID cloning during Windows 11 Audit Mode reference-image capture.

---

## Key Capabilities

* **Prompted User Account Control (UAC) Elevation:** Both scripts verify `net session` and prompt `[Y/N]` (60-second timeout defaulting to `No`) before requesting 64-bit Administrator elevation via `%WINDIR%\Sysnative`.
* **Immediate Offline Store Lockdown:** `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` sets and verifies `HKLM\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload = 2` before any network adapter comes online.
* **1:1 Pre-Flight Parity Gates:** Validates interactive Administrator context (`!= NT AUTHORITY\SYSTEM`), Workgroup state, `AuditBoot`, `CleanupState == 2`, `FullyDecrypted` across all fixed volumes, idle servicing (`TiWorker`/`TrustedInstaller`), stray `C:\Users` profiles, and `Get-AppxPackage -AllUsers` vs. `Get-AppxProvisionedPackage -Online`.
* **Automated Cleanup & Error Decoding:** Removes temporary `AutoDownload = 2` overrides, stops update services, clears `SoftwareDistribution\Download` and Panther logs, runs `sysprep.exe /generalize /oobe /shutdown` from `%WINDIR%\System32\Sysprep`, and decodes `setuperr.log` HRESULT codes on failure.

---

## Quick Start

1. Boot the reference Windows 11 Pro/Enterprise/Education installation into **Audit Mode** (`Ctrl + Shift + F3` at the Out-of-Box Experience (OOBE) screen or via `autounattend.xml`) with **Ethernet unplugged and Wi-Fi off**.
2. Immediately run `scripts\RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` from a removable Universal Serial Bus (USB) drive to lock `AutoDownload = 2` and verify baseline readiness.
3. Connect network briefly only to install Windows Cumulative Updates and Original Equipment Manufacturer (OEM) drivers (do **not** sign into the Microsoft Store or pre-install Remote Monitoring and Management (RMM) / Endpoint Detection and Response (EDR) agents).
4. Disconnect Ethernet and Wi-Fi completely, then run `scripts\Run-Sysprep.cmd` from USB to clean caches and execute `sysprep.exe /generalize /oobe /shutdown`.

---

## Script Architecture & Pre-Flight Gates

| Script | Stage / Gate | Key Commands & Targets | Failure / Safety Behavior |
| :--- | :--- | :--- | :--- |
| **`RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd`** | `Stage 0` & `Steps 1–8` | `WindowsStore\AutoDownload = 2`, `Get-NetAdapter -Physical`, `Get-NetRoute`, `EditionID`, `AuditBoot`, `FullyDecrypted`, `C:\Users` profile check, AppX parity | Locks Store downloads immediately; blocks if online, Home edition, domain-joined, encrypted, or `< 5 GB` free space. |
| **`Run-Sysprep.cmd`** | `Stage 0` & `Checks 1–8` | `whoami` (`!= SYSTEM`), `AuditBoot`, `CleanupState == 2`, `FullyDecrypted`, `TiWorker`/`TrustedInstaller`, `Get-AppxProvisionedPackage`, `sysprep.exe /generalize /oobe /shutdown` | Validates all `0x80073cf2` and `0x80310039` gates before deleting `AutoDownload = 2`, clearing caches, and generalizing. |

---

## Prompt Timeouts & Exit Codes

| Prompt / Gate | Timeout | Default | Exit Code / Behavior |
| :--- | :--- | :--- | :--- |
| **UAC Elevation Prompt (Both Scripts)** | `60s` | `No` | Aborts cleanly with exit code `1` if declined or timed out. |
| **Network Isolation Gate (`Run-Sysprep.cmd`)** | Interactive | None | `Y` deletes `AutoDownload = 2` and clears caches; `N` aborts with exit code `7`. |

---

## Execution Flow

```mermaid
flowchart TD
    A["Boot into Audit Mode Offline<br/>(Ctrl + Shift + F3)"] --> B["Run RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd"]
    B --> C{"Is Admin?<br/>(net session)"}
    C -- "No" --> D["Prompt: Elevate via UAC? [Y/N]<br/>(60s timeout, default No)"]
    D -- "N / Timeout" --> Z1["Abort Cleanly (Exit 1)"]
    D -- "Y" --> E["Relaunch 64-bit Elevated (%WINDIR%\Sysnative)"]
    C -- "Yes" --> F["Step 1: Lock WindowsStore AutoDownload = 2"]
    E --> F
    F --> G["Steps 2-7: Verify Offline NIC, OS Edition, Audit State,<br/>FullyDecrypted Drives, AppX Parity & Security"]
    G --> H["Connect Network Briefly for Windows Update & Drivers<br/>Then Disconnect Network Completely"]
    H --> I["Run Run-Sysprep.cmd<br/>Checks 1-7: Validate Parity, BitLocker & Network Off"]
    I --> J["Check 8: Remove AutoDownload = 2 & Clear Caches"]
    J --> K["Execute sysprep.exe /generalize /oobe /shutdown"]
```

---

## Official Microsoft Learn Documentation References

* [Sysprep (Generalize) a Windows installation](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--generalize--a-windows-installation)
* [Sysprep Technical Reference & Command-Line Options](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep-command-line-options)
* [Sysprep fails after you remove or update Microsoft Store apps (KB2769827)](https://learn.microsoft.com/en-us/troubleshoot/windows-client/deployment/sysprep-fails-remove-or-update-store-apps)
* [BitLocker PowerShell Module (`Get-BitLockerVolume`)](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume)
* [manage-bde protectors Command-Line Reference](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-protectors)
