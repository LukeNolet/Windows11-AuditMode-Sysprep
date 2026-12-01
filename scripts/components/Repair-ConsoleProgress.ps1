# Repair-ConsoleProgress.ps1 - QuickEdit anti-pause, Sleep guard, OSC 9;4 taskbar & NoScroll buffer (v3.1.1)
# Requires Toolkit-ScrollbackReplay.ps1 (Enter-/Exit-ToolkitAltBuffer) to be dot-sourced first.
Set-StrictMode -Version 2.0

$script:OrigConsoleMode    = [uint32]0
$script:QuickEditDisabled  = $false
$script:SleepGuardActive   = $false
$script:NoScrollActive     = $false
$script:IsWindowsTerminal  = (-not [string]::IsNullOrWhiteSpace($env:WT_SESSION))

function Initialize-NativeGuardsType {
    if (-not ('ToolkitWin32Guard' -as [type])) {
        $sig = @'
using System;
using System.Runtime.InteropServices;

public static class ToolkitWin32Guard {
    public const int STD_INPUT_HANDLE = -10;
    public const uint ENABLE_QUICK_EDIT_MODE = 0x0040;
    public const uint ENABLE_EXTENDED_FLAGS  = 0x0080;
    public const uint ES_CONTINUOUS          = 0x80000000;
    public const uint ES_SYSTEM_REQUIRED     = 0x00000001;

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern IntPtr GetStdHandle(int nStdHandle);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool GetConsoleMode(IntPtr hConsoleHandle, out uint lpMode);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool SetConsoleMode(IntPtr hConsoleHandle, uint dwMode);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern uint SetThreadExecutionState(uint esFlags);
}
'@
        try {
            Add-Type -TypeDefinition $sig -Language CSharp -ErrorAction Stop | Out-Null
        } catch {}
    }
}

function Enter-RepairSessionGuards {
    Initialize-NativeGuardsType

    # 1. Disable QuickEdit mode so accidental mouse clicks never freeze the script
    if ('ToolkitWin32Guard' -as [type]) {
        try {
            $hIn = [ToolkitWin32Guard]::GetStdHandle([ToolkitWin32Guard]::STD_INPUT_HANDLE)
            $mode = [uint32]0
            if ([ToolkitWin32Guard]::GetConsoleMode($hIn, [ref]$mode)) {
                $script:OrigConsoleMode = $mode
                $clearMask = [uint32]([uint32]::MaxValue -bxor [ToolkitWin32Guard]::ENABLE_QUICK_EDIT_MODE)
                $newMode = [uint32](($mode -band $clearMask) -bor [ToolkitWin32Guard]::ENABLE_EXTENDED_FLAGS)
                if ([ToolkitWin32Guard]::SetConsoleMode($hIn, $newMode)) {
                    $script:QuickEditDisabled = $true
                }
            }
        } catch {}

        # 2. Prevent idle sleep while auditing or running Sysprep
        try {
            $flags = [uint32]([uint32][ToolkitWin32Guard]::ES_CONTINUOUS -bor [uint32][ToolkitWin32Guard]::ES_SYSTEM_REQUIRED)
            $prev = [ToolkitWin32Guard]::SetThreadExecutionState($flags)
            if ($prev -ne 0) {
                $script:SleepGuardActive = $true
            }
        } catch {}
    }

    # 3. Alternate No-Scroll buffer in Windows Terminal unless /AllowScroll or /NonInteractive.
    #    Output is captured so Exit-RepairSessionGuards can replay it into normal scrollback.
    if ($script:IsWindowsTerminal -and $env:TOOLKIT_ALLOW_SCROLL -ne '1' -and $env:TOOLKIT_NONINTERACTIVE -ne '1') {
        $script:NoScrollActive = [bool](Enter-ToolkitAltBuffer)
    }
}

function Set-RepairTaskbarProgress {
    param(
        [Parameter(Mandatory = $true)]
        [int]$State,
        [Parameter(Mandatory = $false)]
        [int]$Percent = 0
    )
    if (-not $script:IsWindowsTerminal) { return }
    try {
        $p = [Math]::Max(0, [Math]::Min(100, $Percent))
        $esc = [char]27
        $bel = [char]7
        if ($State -eq 0) {
            [Console]::Write(($esc + ']9;4;0;0' + $bel))
        } else {
            [Console]::Write(($esc + ']9;4;' + $State + ';' + $p + $bel))
        }
    } catch {}
}

function Update-RepairProgressBar {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Stage,
        [Parameter(Mandatory = $true)]
        [string]$Operation,
        [Parameter(Mandatory = $true)]
        [int]$Percent,
        [Parameter(Mandatory = $false)]
        [string]$ActivityPrefix = 'Audit Mode'
    )
    $p = [Math]::Max(0, [Math]::Min(100, $Percent))
    try {
        $Host.UI.RawUI.WindowTitle = ($ActivityPrefix + ' | ' + $Stage + ' (' + $p + '%) - ' + $Operation)
    } catch {}
    Set-RepairTaskbarProgress -State 1 -Percent $p
    if (Get-Command -Name 'Write-ToolkitDebugOnly' -ErrorAction SilentlyContinue) {
        Write-ToolkitDebugOnly ($Stage + ' (' + $p + '%): ' + $Operation)
    }
}

function Exit-RepairSessionGuards {
    param(
        [Parameter(Mandatory = $false)]
        [string]$ActivityPrefix = 'Audit Mode',
        [Parameter(Mandatory = $false)]
        [switch]$NoReplay
    )
    Set-RepairTaskbarProgress -State 0 -Percent 0

    # 1. Restore QuickEdit first so the replayed text can be selected with the mouse at once
    if (('ToolkitWin32Guard' -as [type]) -and $script:QuickEditDisabled) {
        try {
            $hIn = [ToolkitWin32Guard]::GetStdHandle([ToolkitWin32Guard]::STD_INPUT_HANDLE)
            [void][ToolkitWin32Guard]::SetConsoleMode($hIn, $script:OrigConsoleMode)
        } catch {}
        $script:QuickEditDisabled = $false
    }

    # 2. Leave the No-Scroll buffer and replay the session output into normal scrollback
    if ($script:NoScrollActive) {
        if ($NoReplay) {
            Exit-ToolkitAltBuffer -NoReplay
        } else {
            Exit-ToolkitAltBuffer
        }
        $script:NoScrollActive = $false
    }

    # 3. Release the idle-sleep guard
    if (('ToolkitWin32Guard' -as [type]) -and $script:SleepGuardActive) {
        try {
            [void][ToolkitWin32Guard]::SetThreadExecutionState([ToolkitWin32Guard]::ES_CONTINUOUS)
        } catch {}
        $script:SleepGuardActive = $false
    }

    try {
        $Host.UI.RawUI.WindowTitle = $ActivityPrefix
    } catch {}
}
