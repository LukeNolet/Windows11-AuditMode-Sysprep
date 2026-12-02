# Changelog

All notable changes to the Windows 10 & 11 Audit Mode & Sysprep repository are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Only PowerShell and Windows Terminal published by Microsoft are used: a valid Microsoft Authenticode
  signature, or for Store apps the package with publisher id `8wekyb3d8bbwe`; anything else is ignored with a
  warning. Windows Terminal from the Microsoft Store is found (alias, `where.exe`, package folder).
  PowerShell preview is supported only when no stable PowerShell 7 exists: it warns and asks (default:
  fall back to Windows PowerShell 5.1); new `/AllowPreview` switch skips the question; non-interactive
  runs fall back. Synced from Powershell-sub-components- 1.10.1.

### Fixed
- A run that stops because it is not elevated (`/NonInteractive`, or a declined or timed-out UAC question) now
  writes `logs\Launcher_Debug.log` and prints one `[ABORTED]` line pointing to it, instead of writing no log and
  printing several lines. Synced from Powershell-sub-components- 1.11.1 (launcher block). Needs only the
  signed-in user.
- PowerShell 7 installed from the Microsoft Store (MSIX, under `WindowsApps`) was reported as not
  installed, and the launcher ignored it and ran Windows PowerShell 5.1, because only the MSI path
  `%ProgramFiles%\PowerShell\7\pwsh.exe` was checked. The launcher block now tries the MSI path, the
  Store execution alias, `where.exe` on the alias folder and the Store package folder; the shared
  `Toolkit-DependencyCheck` 1.2.0 also tries `Get-Command pwsh` and `Get-AppxPackage`, and reports where
  PowerShell 7 was found (`MSI`, `PATH`, `Store`). The install advice no longer adds
  `--installer-type wix` (it would add a second copy next to the Store one). Synced from
  Powershell-sub-components- 1.9.2.

### Changed
- Every previously empty `catch` in the tool modules now writes a debug line (function name and error message) to the log in the script folder, so swallowed errors are visible when diagnosing. No change to what the script does or shows.


## [3.7.0] - 2026-12-02

### Changed
- Logging is in the `logs` folder next to the script only (no `%PUBLIC%` fallback), very
  detailed (environment snapshot, commands, errors with stack), not shown in the terminal;
  the last 20 runs are kept.
- The dependency check states the Administrator need with the shared `-Admin 'Required'`
  mode (same behavior: not elevated stops with exit `1` and "Run as administrator").
- Shared components, launchers and verify tools synced to Powershell-sub-components- 1.9.0:
  elevation opens Windows Terminal directly (one window hop fewer), PowerShell 5.1
  syntax lint added to CI.

## [3.6.0] - 2026-12-01

Modular build and dependency check (Powershell-sub-components 1.6.0).

### Added
- **Dependency check before step 1** in both scripts (new shared component
  `Toolkit-DependencyCheck` 1.0.0). Blocks with exit code `1`, before anything is
  changed, when the build is older than 10240, the session is not elevated, the PC runs
  Server Core, PowerShell is older than 5.1 or not in FullLanguage mode, or
  `Get-CimInstance`, `reg.exe` (Start script) or `Sysprep\sysprep.exe` (Run-Sysprep) is
  missing. Warns when the Appx, BitLocker, network or TPM cmdlets are missing or
  PowerShell is 32-bit on 64-bit Windows. Every problem has an `Action:` line, and the
  check says whether PowerShell 7 can be installed safely on this PC and how.

### Changed
- **Every function uses the `Am` prefix** (`Get-OsAndAuditState` is now
  `Get-AmOsAndAuditState`, `Invoke-AuditModeStartCheck` is now `Invoke-AmStartCheck`,
  `Invoke-SysprepReseal` is now `Invoke-AmSysprepReseal`, and so on; 32 functions),
  declared as `functionPrefix` in `toolkit.json` and enforced by the shared
  `verify-toolkit.mjs` check 9, so these modules cannot clash with another tool's
  functions in a combined script. Behaviour and output are unchanged.
- Shared re-sync from Powershell-sub-components 1.6.0: `tools/verify-toolkit.mjs`.

### Fixed
- **Session output kept at the end of a PowerShell 7 run.** Shared
  `Toolkit-ScrollbackReplay` 1.1.1 (Powershell-sub-components- 1.4.1) is synced into
  `components/shared/` and every launcher. Under PowerShell 7 the no-scroll screen's `Write-Host`
  capture recorded nothing (`.Contains()` on `$PSBoundParameters` cannot be called
  there), so when the run ended and the screen was left, the replay of the session was
  empty and the output disappeared from the window; the crash-safe replay file was
  empty too.

## [3.5.0] - 2026-12-01

Final re-audit.

### Fixed
- **Store app parity check works in every display language under PowerShell 7.**
  PowerShell 7 loads the Appx module through the Windows PowerShell compatibility
  session, where each user's install state arrives as display text
  (`SID [user]: Installed`) that follows the Windows display language. A separate Windows
  PowerShell 5.1 now reads the packages and reports the install state from the
  `InstallState` enum name, which is the same in every language (new
  `Invoke-AppxInventoryInWindowsPowerShell`). If that child cannot run, the old
  compatibility-session path is still used.
- **Shared launcher (Powershell-sub-components 1.3.6): the exit code survives UAC.** Started
  without Administrator rights, the first window used to end with `0` as soon as the
  elevated window opened. It now waits for the elevated run and ends with its exit code
  (Ctrl+C there gives `1`). After a hand-off to Windows Terminal the code cannot be read
  and `0` is returned; add `/NoWT` when a script needs it.
- **Temporary files after Ctrl+C.** Answering `Y` to "Terminate batch job (Y/N)?" left
  `tk_paused_*` / `tk_replay_*` files in `%TEMP%`; each run now deletes the toolkit's own
  temp files that are more than a day old. `Toolkit-Activity` 1.0.3 waits up to 3 seconds
  for a program stopped by Ctrl+C before deleting its `tk_proc_*` output files.

## [3.4.0] - 2026-12-01

### Fixed
- **The Store lock comes back when Sysprep does not seal the PC.** `Run-Sysprep.cmd`
  removed `AutoDownload = 2` before starting `sysprep.exe`; when Sysprep then failed
  (non-zero exit), was stopped with Ctrl+C, or an error ended the run, the PC stayed in
  Audit Mode with Store app updates allowed again, which is what causes `0x80073cf2` on the
  next try. The lock is now put back in those cases.
- **`ImageState` is checked after `sysprep.exe`.** Exit code `0` with `ImageState` still in
  Audit Mode is now reported as not sealed (exit `9`). `IMAGE_STATE_SPECIALIZE_RESEAL_TO_OOBE`
  and `IMAGE_STATE_GENERALIZE_RESEAL_TO_OOBE` mean sealed (Microsoft Learn, Windows Setup
  States). When `ImageState` cannot be read the lock is not put back, so a sealed PC is
  never delivered with Store updates off. When `setuperr.log` has errors but `ImageState`
  shows the PC sealed, the window no longer waits for a key while Windows shuts down.
- **`sysprep.exe` is found before anything changes.** Exit `8` used to come after the Store
  policy had been removed and, in Mode 2, after the update cache, Temp folders and Panther
  logs had been emptied. It is now checked first and nothing is changed.
- **A Store `AutoDownload` value that the image already had is put back**, not deleted.
  The Start script records the earlier value (or "no value") once in
  `HKLM\SOFTWARE\AuditModeSysprepToolkit\PreviousStoreAutoDownload`; `Run-Sysprep.cmd`
  restores it and deletes the helper key.
- **Store app parity on PowerShell 7.** Appx loads through the Windows PowerShell
  compatibility session there, and `PackageUserInformation` can arrive as text
  (`S-1-5-21-... [Administrator]: Installed`). That text did not match, so every per-user
  app looked "not installed" and mismatches were missed. New `Test-AppxUserEntryInstalled`
  reads both forms.
- Autopilot edition list adds the N and K variants (`ProfessionalWorkstationN`,
  `ProfessionalEducationN`, `IoTEnterpriseK`, `IoTEnterpriseSK`), which got a false warning.
- Start check: wrong indentation in the `finally` block.
- `tools/sync-components.mjs` had lost its "Source of truth" header lines compared with
  the shared repository; copied again unchanged.

### Added
- **Answer file check** in `Run-Sysprep.cmd` (warning only, `Get-SysprepAnswerFileState`):
  lists `Unattend.xml` / `Autounattend.xml` that Windows Setup would use again after Sysprep
  (the `HKLM\SYSTEM\Setup` `UnattendFile` value, `%WINDIR%\Panther\Unattend`,
  `%WINDIR%\Panther`, `%WINDIR%\System32\Sysprep`, the system drive root) and names any that
  contain `<Reseal><Mode>Audit</Mode>`, which can send the PC back to Audit Mode.
- **Pester tests:** `tests/AuditMode.Tests.ps1` (Pester 5, every call that would read or change the PC
  is mocked) and `tests/Invoke-PesterTests.ps1`, which finds or installs Pester 5 and
  exits with the number of failures. The new `.github/workflows/pester-tests.yml` runs them
  on Windows with Windows PowerShell 5.1 (64-bit and 32-bit) and PowerShell 7.
- README: step-by-step tables for both scripts, every change they make, the `[DIAG]`
  decoder codes, the helper key, the repository layout including the web console and
  tests; Sources add Microsoft Learn "Windows Setup Automation Overview".
- `tools/check-shared-drift.mjs` from Powershell-sub-components 1.3.4, run by the
  updated `verify-toolkit.yml`: CI checks out the shared repository and fails if any
  shared component, the launcher block, a check script, the workflow or
  `.gitattributes` differs from it.

### Changed
- **Shared components from Powershell-sub-components 1.3.5:** `tools/launcher-block.cmd`
  (LAUNCHER v1 fixes: an unreadable PowerShell exit code is no longer reported as `0`,
  Ctrl+C maps to exit `1`), `Toolkit-Activity` 1.0.2, `Toolkit-SessionGuards` 1.0.1 and
  `Toolkit-Log` 1.0.1 (transcript works in folders whose name contains `[` or `]`),
  copied unchanged and re-embedded with `node tools/sync-components.mjs` and
  `node tools/sync-launcher.mjs`.
- `.gitattributes` replaced with the shared copy (adds the language-bar comment).

## [3.3.0] - 2026-12-01

### Changed
- **Pending restart uses the shared `Toolkit-PendingReboot`** (copied into
  `components/shared/` and embedded in both scripts). `Get-PendingRebootAndServicingState`
  keeps its fields and adds `PendingReasons`; it now also finds CBS `RebootInProgress` and
  `PackagesPending` and a pending computer rename, and the blocker line names the reason.
  The registry keys are read from the 64-bit view.
- Removed the extra "waiting for input" calls around the `SYSPREP` and `GENERALIZE`
  prompts: `Read-ToolkitTypedConfirmation` (Toolkit-Confirm 1.0.1) does this itself.
- Mode menu heading reads "Select the Sysprep reseal mode" (no "Microsoft Learn Verified").
- **One copy of the PDF guide:** `doc/` became `docs/` (the folder name the other toolkit
  repositories use) and the duplicate `public/docs/` copy was removed; Vite now serves
  `docs/` as the site root.
- `package.json` carries the tool version (was 1.2.0) and is checked by
  `tools/verify-toolkit.mjs` with the CHANGELOG.
- README opening names Sysprep `/oobe` and `/generalize`, Autopilot and Intune.

### Changed (shared components 1.3.1)
- Shared components refreshed from Powershell-sub-components 1.3.1 and re-embedded with
  `tools/sync-components.mjs`: Toolkit-SafeHelpers 1.1.0 (registry reads use the 64-bit
  view, so a 32-bit PowerShell host sees the real `CurrentVersion` and servicing keys),
  Toolkit-Activity 1.0.1 (79-column status line when the host reports no width),
  Toolkit-Confirm 1.0.1 (title and taskbar show "waiting for input" during the typed
  confirmation), Toolkit-MemoryCheck 1.0.1 (comment wording matched to Microsoft Learn).

## [3.2.0] - 2026-12-01

### Changed
- **Standalone scripts in the repository root.** `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` and `Run-Sysprep.cmd` now carry every component inside them, so each one runs after a single download. `scripts/` is gone; the PowerShell source is in `components/`, and `tools/sync-components.mjs` copies it into the `.cmd` files (CI checks they match).
- **Shared components instead of local copies.** `Write-ToolkitLog.ps1`, `Repair-ConsoleProgress.ps1` and the local `Toolkit-ScrollbackReplay.ps1` are replaced by the shared `Toolkit-Log`, `Toolkit-SessionGuards`, `Toolkit-ScrollbackReplay` 1.1.0 and `Toolkit-Activity`. `Get-SafeProperty` / `Get-RegVal` are replaced by the identical shared `Get-ToolkitSafeProperty` / `Get-ToolkitRegValue`.
- **Typed confirmation for both Sysprep modes.** Mode `[1]` now needs `SYSPREP` typed (it shuts the PC down into OOBE). Mode `[2]` still needs `GENERALIZE`, now through the shared `Read-ToolkitTypedConfirmation` (no longer case-sensitive; a timeout, ESC or three wrong answers cancel).
- **sysprep.exe failures exit `10`.** A non-zero `sysprep.exe` exit code used to be passed through as the tool's exit code, which could clash with `1`, `2`, `8` or `9`. It is now `10`, and the real code is shown and logged.
- Both payloads are now functions in `components/AuditMode-StartCheck.ps1` and `components/AuditMode-SysprepReseal.ps1`.

### Added
- Running indicator: `[HH:mm:ss] Step N of 6` lines, a window-title heartbeat with elapsed time, Windows Terminal taskbar progress, and `WAITING FOR INPUT` at prompts. Replaces the old title-only progress text.
- Free-memory warning at start (1024 MB minimum, 2048 MB recommended). It never blocks.
- `GEMINI.md` for AI assistants; README rewritten with a Sources section; 32-bit Windows PowerShell 5.1 run in CI; `.cmd` files counted as PowerShell by GitHub.

### Fixed
- **BitLocker fallback could pass an encrypted drive check wrongly or fail a decrypted one.** The `manage-bde` text check matched `0.0%` anywhere, so `100.0%` also matched. It now reads the `Percentage Encrypted`, `Protection Status` and `Conversion Status` lines. The `Win32_EncryptableVolume` tier now checks each method's `ReturnValue`.
- Removed the made-up state name `IMAGE_STATE_GENERALIZE_COMPLETE` from the `GeneralizationState` message; the message now just says 7 is expected.
- Replaced abbreviations that are not standard (`WU`, `AV/EDR`) with plain words.

### Earlier unreleased changes included in 3.2.0

### Changed
- **Shared launcher (LAUNCHER v1):** the `.cmd` launcher part of every script is now the shared block from [Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-/tree/main/launcher), byte-identical across all five toolkit repos and kept in sync by `tools/sync-launcher.mjs`. Per-script settings live in `TOOL_*` variables above the block, and a `:TOOL_ADAPTER` section maps the shared `TOOLKIT_*` variables to the names the payload already reads, so the PowerShell payload is unchanged.
- **Standard switches and help:** `/ForcePS5 /NonInteractive /NoWT /NoLog /AllowScroll /?` in every script, forwarded through UAC and Windows Terminal. Unknown switches now print a warning instead of being ignored.
- **Standard exit codes:** `0` OK or warnings, `1` error / not admin / UAC declined / payload marker missing / PowerShell not found, `2` blocked or critical, `3`+ tool-specific.
- **Crash-safe scroll restore:** if PowerShell ends while the no-scroll screen is active, the launcher leaves the alternate screen and reprints the captured output (`TOOLKIT_REPLAY_FILE`) so it can be scrolled and copied.
- **PR check:** new `.github/workflows/verify-toolkit.yml` runs `tools/verify-toolkit.mjs` (ASCII/CRLF, launcher block identical to `tools/launcher-block.cmd`, version agreement, known-bad patterns) and `tools/Test-ToolkitLaunchers.ps1` on Windows (`/?` smoke test, payload and `.ps1` parse under PowerShell 5.1 and 7) on every pull request.
- The Audit Mode launcher was the base for LAUNCHER v1, so behaviour here is unchanged apart from the new `/?` help, unknown-switch warnings, the crash-safe scroll restore, and a missing payload marker exiting `1` (was `99`).

## [3.1.1] - 2026-12-01

### Added
- **Scrollback restore with a copyable session replay (`Toolkit-ScrollbackReplay.ps1`, `Repair-ConsoleProgress.ps1`, both `.cmd` orchestrators):** The no-scroll alternate buffer stays on while the tool runs. At finish, error or Ctrl+C, QuickEdit is restored first, then the normal buffer comes back and every line printed during the run is replayed with its colors between `SESSION OUTPUT` banners, so it can be scrolled and copied. The close prompt now appears after the replay, in the normal buffer, with a copy tip, and a stray Ctrl+C no longer closes the window. The replay is skipped when Sysprep is shutting the PC down. The component is a verbatim copy of `components/console/Toolkit-ScrollbackReplay.ps1` v1.0.0 from the shared PowerShell sub-components repository.
- **Typed `GENERALIZE` confirmation for Mode `[2]` (`Run-Sysprep.cmd`):** `/generalize` cannot be undone and is preceded by a cleanup of the update cache, `%TEMP%`, `%WINDIR%\Temp` and old Panther logs. It now requires typing `GENERALIZE` (case-sensitive) instead of a single `2` + ENTER. Anything else cancels with exit code `0` and no changes.
- **Store AutoDownload lock reminders (`Lock-StorePolicy.ps1` `Write-StoreLockReminder`, both `.cmd` orchestrators):** The temporary `AutoDownload=2` policy is removed only when `Run-Sysprep.cmd` launches `sysprep.exe`. The Start script now ends with a reminder, and `Run-Sysprep.cmd` prints a reminder whenever it stops without launching Sysprep (hard blockers, Mode `[2]` blocks, cancel, `/NonInteractive`) while the value is still set, so the deployed PC does not keep Store automatic app updates turned off.

### Fixed
- **Pre-generalize cleanup can no longer delete the run's own files (`Decode-SysprepErrors.ps1`):** `Invoke-PreGeneralizeCleanup` takes `-ProtectedPaths` (current debug log, transcript, replay file, paused flag) and skips any file or folder that is, or contains, one of them in `%WINDIR%\Temp`, `%TEMP%` and the other cleaned folders. Previously only the default `Windows-AuditSysprep-Logs` folder name was spared, so a log written to another fallback location could be deleted mid-run. `tk_replay_*` launcher files are also skipped.

### Changed
- Version `3.1.1` in both orchestrator headers and banners, the README badge and the web console labels. `Toolkit-ScrollbackReplay.ps1` is listed in the README folder tree and in the web console's component explorer.

## [3.1.0] - 2026-11-30

### Changed
- **Adopted External `components/` Folder Architecture:** Replaced the duplicated dual standalone layout (`scripts/compatibility/` and `scripts/modules/`) with two unified `.cmd` orchestrators (`scripts/RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` and `scripts/Run-Sysprep.cmd`) that dot-source 10 single-source-of-truth PowerShell modules under `scripts/components/` while retaining full **Windows 10 (`1507`–`22H2`, LTSB/LTSC)** and **Windows 11 (`21H2`–`26H2+`)** 3-tier compatibility fallbacks.
- **Signed `cmd.exe` UAC Elevation (Default `Yes` in 60s) & PowerShell 7 Auto-Detection:** Updated both `.cmd` launchers to auto-detect PowerShell 7 (`pwsh.exe`, with `/ForcePS5` opt-out to native 64-bit Windows PowerShell 5.1) and elevate in-memory via Microsoft-signed `C:\Windows\System32\cmd.exe /c call` (`choice.exe /T 60 /D Y`), eliminating both Mark-of-the-Web warnings and temporary `%TEMP%\elev_*.ps1` files.
- **Console Session Guards, Automatic Windows Terminal Handoff & Default Logging:** Added `Write-ToolkitLog.ps1` (default UTF-8 No-BOM debug log + `Start-Transcript` in `logs\`, `/NoLog` opt-out), `Repair-ConsoleProgress.ps1` (`Win32ConsoleGuard` QuickEdit anti-pause, `Win32SleepGuard` idle-sleep prevention, `OSC 9;4` taskbar progress, alternate no-scroll screen buffer with `/AllowScroll` opt-out, key-flushed `ENTER`/`ESC` exit wait), automatic elevated Windows Terminal handoff (`/NoWT` opt-out), and `/NonInteractive` unattended pre-flight verification.

### Added
- **Dual Sysprep Reseal Mode Selection (`Run-Sysprep.cmd`):** Added interactive mode selection between **Mode `[1]` Reseal to OOBE Only (`/oobe /shutdown`)** *(Recommended for single-PC Windows Updates & OEM drivers before 5x Windows-key Autopilot Pre-Provisioning)* and **Mode `[2]` Generalize + OOBE (`/generalize /oobe /shutdown`)** *(Golden image capture to other hardware only, with pre-generalize cache cleanup and AppX / third-party AV / `GeneralizationState` hard blocks)*.
- **Intune MDM Enrollment & Policy-Tattoo Hygiene (`Check-OsAndAuditState.ps1`, `Check-AutopilotReadiness.ps1`, `Lock-StorePolicy.ps1`):** Added `HKLM:\SOFTWARE\Microsoft\Enrollments` MDM hard-gate checks alongside `dsregcmd /status`, WSUS / Windows Update / Telemetry policy-tattoo warnings, WinRE status (`reagentc /info`), Offline Autopilot JSON detection, `Win32_Battery` AC power warning, and verified removal of both `AutoDownload` and the empty `WindowsStore` parent policy key before Sysprep.
- **Consolidated 2-Page Vector Technician Reference Guide PDF (`doc/Windows11_AuditMode_Sysprep_Guide.pdf`):** Generated a crisp 2-page Technician Reference Guide PDF featuring an executive technician summary, script & CLI switch tables, Windows 10/11 compatibility coverage, a zero-overflow vector SVG execution flowchart, and clickable official Microsoft Learn links (also available for direct download in the web console).
- **Updated Interactive Web Console & Unit Tests:** Added Mode `[1]` (OOBE Only / Autopilot) vs. Mode `[2]` (Generalize + OOBE) simulation, Intune MDM enrollment / battery / policy-tattoo controls, `components/` file explorer, and direct Technician Guide PDF download.

### Fixed
- **Audit-Mode Hard Gate Before Any Registry Write (`RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd`):** Moved Audit Mode, `LOCAL SYSTEM`, `CleanupState`, AD, Entra ID, and Intune MDM hard checks ahead of `Set-StoreAutoDownloadLock` so accidentally running the Start script on a live or enrolled desktop PC aborts with exit code `2` and zero registry modifications.
- **Close Open Sysprep GUI Before CLI Execution (`Run-Sysprep.cmd`):** Gracefully closes any open Audit Mode Sysprep GUI window before invoking CLI `sysprep.exe` per Microsoft Learn requirements.
- **PowerShell 7 `Appx` Compatibility Hygiene (`Common-Helpers.ps1`, `Check-AppxParity.ps1`):** Safely imports `Appx` with `-UseWindowsPowerShell -DisableNameChecking` under PS 7, guards deserialized properties under StrictMode 2.0, disposes `WinPSCompatSession`, and cleans `%TEMP%\remoteIpMoProxy_*` artifacts in `finally` and prior to `/generalize`.
- **Zero-Exit `sysprep.exe` Error Dialog Detection (`Decode-SysprepErrors.ps1`):** Preserved both `sysprep.exe` exit-code validation and newly written `Panther\setuperr.log` inspection (exit code `9` if `sysprep.exe` returns `0` after logging fatal errors).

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
- **64-bit `Sysnative` Log Lookup Failure:** Normalized `\Sysnative\` to `\System32\` inside `Decode-SysprepErrors.ps1` and updated `Run-Sysprep.cmd` to pass `%WINDIR%\System32\Sysprep` to 64-bit `powershell.exe`.
- **Null-Value False-Pass in `Common-Helpers.ps1`:** Updated `Get-SafeProperty` to return `-DefaultValue` when an existing property has a `$null` value.
- **StrictMode 2.0 Scalar `.Count` / Indexing:** Wrapped `Win32_Tpm.SpecVersion` split output and `Get-SecureBootUEFI SetupMode` bytes in `@(...)`.
- **IPv4-Only `Get-NetRoute` Exception:** Filtered `0.0.0.0/0` and `::/0` via `Where-Object` instead of `-DestinationPrefix` array.
- **`Win32_EncryptableVolume` Fixed-Volume Scope:** Filtered Tier 2 CIM checks by official `VolumeType` (`0 = OperatingSystem`, `1 = FixedData`).
- **8.3 Short-Path `%TEMP%` Self-Deletion Guard:** Resolved `%TEMP%` to its canonical long path before cleanup.

## [2.0.0] - 2026-11-29

### Added
- Full support for **all versions of Windows 10** (`1507`–`22H2`, Enterprise LTSC `2015`/`2016`/`2019`/`2021`) and **Windows 11** (`21H2`–`25H2`, Enterprise LTSC `2024`) across `x64`, `x86`, and `ARM64`.
- Modular PowerShell 5.0 / 5.1 (`Set-StrictMode -Version 2.0`) pre-flight parity engine, correlated offline network checks, Entra ID verification, 3-tier BitLocker checks, in-place upgrade checks, TPM `SpecVersion` checks, and `0x80070002` decoding.

## [1.2.0] - 2026-11-29

### Added
- Prompted User Account Control (UAC) elevation, `README.md` with badges and flowchart, and automated `setuperr.log` HRESULT diagnosis.

## [1.1.0] - 2026-11-28

### Added
- Physical network adapter + default gateway check, BitLocker `FullyDecrypted` verification, and AppX provisioning parity gate.

## [1.0.0] - 2026-11-28

### Added
- Initial release of `scripts/RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` and `scripts/Run-Sysprep.cmd`.
