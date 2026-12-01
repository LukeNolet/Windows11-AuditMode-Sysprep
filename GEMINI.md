# Instructions for AI assistants (Gemini and others)

Read this file, and the toolkit-wide rules in
[Powershell-sub-components GEMINI.md](https://github.com/LukeNolet/Powershell-sub-components-/blob/main/GEMINI.md),
before you change anything here or regenerate the PDF, images or the web console. When
a chat request disagrees with these rules, ask the owner first.

## Shared components: one source of truth

The anchor for every shared piece is
**https://github.com/LukeNolet/Powershell-sub-components-** (branch `main`). The shared
PowerShell components, the `LAUNCHER v1` block, `tools/verify-toolkit.mjs`,
`tools/sync-components.mjs`, `tools/Test-ToolkitLaunchers.ps1` and the workflow template
all come from there, and its `README.md` lists the current version of each component.

- Never edit a shared component, the launcher block or the shared tools in this
  repository. Change them in the shared repository, then copy the file here unchanged
  and run `node tools/sync-components.mjs` to refresh the embedded copies.
- Before you change a script or regenerate documents, compare the `Version` header of
  each file under `components/shared/` with the catalogue in the shared README. If they
  differ, say so and update from the shared repository instead of patching here.
- If this file and the shared `GEMINI.md` disagree on a toolkit-wide rule, the shared
  `GEMINI.md` wins.

## What this repository is

Two standalone scripts for Windows 10/11 Audit Mode and Sysprep, plus a React/Vite web
console. The files on `main` are the source of truth.

| Path | What it is |
| --- | --- |
| `RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd` | Run first, offline, in Audit Mode. Sets the temporary Store `AutoDownload = 2` policy after the safety gate passes |
| `Run-Sysprep.cmd` | Run last. Removes that policy and runs `sysprep.exe` after a typed word |
| `components\*.ps1` | PowerShell source embedded into both `.cmd` files |
| `components\shared\*.ps1` | Verbatim copies of shared toolkit components (including `Toolkit-PendingReboot` for the restart check). Never edit here |
| `docs\Windows11_AuditMode_Sysprep_Guide.pdf` | Printable guide, the only copy (Vite serves `docs\` as the site root) |
| `src\` | Web console; it imports the real files with `?raw` |

## How the code is built

- Every function this tool defines uses the `Am` noun prefix (`Get-AmOsAndAuditState`),
  set as `functionPrefix` in `toolkit.json` and checked by `tools/verify-toolkit.mjs`.
  Module files never call `exit`. Rules: shared `docs/ARCHITECTURE.md`.

- Each `.cmd` is the shared `LAUNCHER v1` block (never edited here), `#===PS1_START===`,
  then components between `# >>> COMPONENT <path>` and `# <<< COMPONENT <path>` lines.
- Edit only `components\*.ps1`, then run `node tools/sync-components.mjs`. Never edit code
  between the markers inside a `.cmd`.
- Windows PowerShell 5.1 and PowerShell 7, `Set-StrictMode -Version 2.0`, 7-bit ASCII, CRLF.

## Facts that must stay exactly as they are

- Order: Start script first, offline; updates and drivers; then `Run-Sysprep.cmd`.
- Typed words: `SYSPREP` for Mode [1] (`/oobe /shutdown`), `GENERALIZE` for Mode [2]
  (`/generalize /oobe /shutdown`), through `Read-ToolkitTypedConfirmation`. Never a Y/N
  prompt, never a default of yes. `/NonInteractive` never starts Sysprep.
- Hard gate before any change: Audit Mode, not SYSTEM, `CleanupState` 2, no Active
  Directory, Microsoft Entra ID or Intune/MDM. Blocked runs exit `2`.
- Exit codes: `0`, `1`, `2`, `8` (sysprep.exe missing), `9` (setuperr.log errors with exit 0),
  `10` (sysprep.exe non-zero). Do not add or renumber codes.
- Memory warning below 1024 MB free (2048 MB recommended); it warns only.
- `GeneralizationState` 7 is the expected value. There is no state called
  `IMAGE_STATE_GENERALIZE_COMPLETE`; do not write it.

## Regenerating the PDF, images or web console

Do:
- Take steps, prompts, typed words, exit codes, switches and the version (newest
  `CHANGELOG.md` entry, equal to `TOOL_VERSION` in both `.cmd` files) from `main`.
- Show the scripts in the repository root. There is no `scripts\` folder any more.
- Show the running indicator as it is: `[HH:mm:ss] Step N of 6: ...` lines, a window title
  such as `[/ RUNNING 00:41 3/6 33%] Sysprep reseal - ...`, `WAITING FOR INPUT` at prompts.
  No progress bar.
- List every page you rely on in the README `## Sources` section and the PDF source page,
  in the same format. Only cite pages you opened.
- Run `npm test`, `npm run lint` and `npx vite build` after changing `src\`.

Do not:
- Do not say Mode [2] is safe for this PC's own deployment, or that a typed word is optional.
- Do not invent registry values, error codes, KB numbers or acronyms. Spell out each
  approved acronym on first use (OOBE, MDM, TPM, SID, WinRE).
- Do not change `.cmd` or `.ps1` files while regenerating documentation.

## Checks before you hand back work

```
node tools/sync-components.mjs --check
node tools/verify-toolkit.mjs
npm test
npm run lint
pwsh -File tools/Test-ToolkitLaunchers.ps1     # Windows only
pwsh -File tests/Invoke-PesterTests.ps1        # Pester unit tests; add tests for every new function
```
