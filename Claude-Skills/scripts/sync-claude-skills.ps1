#Requires -Version 5.1
<#
.SYNOPSIS
    Copies the global Claude Code skills, rules and scripts of this computer into the
    Claude-Skills folder of a git repository, which keeps their history.

.DESCRIPTION
    The copy goes one way, from the global folder (~/.claude) to -Target:
        CLAUDE.md  to  global-CLAUDE.md
        skills     to  skills
        rules      to  rules
        scripts    to  scripts
    The result is an exact copy: a file deleted from the global folder is deleted from the copy
    too, and a change made in the copy by hand is overwritten. Anything else in -Target, such as
    its README.md, is left alone. Nothing is staged, committed or pushed.

    The rules get another name because Claude Code also loads the CLAUDE.md of a folder whose
    files it reads: a session that works in the copy would get the same rules twice.

    Not copied: skills\synced, which Claude Code fills by itself with the skills of the claude.ai
    account, whatever else directly in these folders starts with a dot, and any .git folder.

    When the global folder has nothing left of a kind that the copy still has (no skill at all,
    no CLAUDE.md), the copy is kept and a message says so: that is how a new computer looks
    before its global folder is restored.

.PARAMETER Target
    The Claude-Skills folder of the repository. It must exist.

.PARAMETER Source
    The global folder. ~/.claude when not given.

.PARAMETER Hook
    Run as a Claude Code hook: tell Claude, in the JSON a hook prints, what changed or what
    failed, and print nothing when the copy was already up to date.

.EXAMPLE
    sync-claude-skills.ps1 -Target D:\Tudor\CSharpCode\AIUtils\Claude-Skills
    Updates the copy and lists what changed.

.NOTES
    The hooks that run it are in ~/.claude/settings.json: after Claude edits a file in ~/.claude,
    and at the start of a session, for the changes made in any other way. The README.md in
    -Target has their text and the steps for a new computer.
    The tests are in sync-claude-skills.Tests.ps1, next to this file.
#>
[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(Mandatory = $true)]
    [string]$Target,
    [string]$Source = (Join-Path $env:USERPROFILE '.claude'),
    [switch]$Hook
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

# What is copied: its name in the global folder and its name in the copy.
$Items = [ordered]@{
    'CLAUDE.md' = 'global-CLAUDE.md'
    'skills'    = 'skills'
    'rules'     = 'rules'
    'scripts'   = 'scripts'
}
# What is not copied, as a path inside one of those folders.
$Skipped = '^\\(synced|\.[^\\]*)(\\|$)|\\\.git(\\|$)'
$Changes = New-Object System.Collections.Generic.List[string]

function Get-Files([string]$Path) {
    # The files at $Path, a file or a folder, by the rest of their path after it.
    $files = @{}
    if (Test-Path -LiteralPath $Path -PathType Leaf) { $files[''] = $Path }
    elseif (Test-Path -LiteralPath $Path) {
        foreach ($file in @(Get-ChildItem -LiteralPath $Path -Recurse -File -Force)) {
            $rest = $file.FullName.Substring($Path.Length)
            if ($rest -notmatch $Skipped) { $files[$rest] = $file.FullName }
        }
    }
    $files
}

function Test-SameContent([string]$First, [string]$Second) {
    [System.Linq.Enumerable]::SequenceEqual([System.IO.File]::ReadAllBytes($First), [System.IO.File]::ReadAllBytes($Second))
}

function Update-Copy {
    foreach ($folder in $Source, $Target) {
        if (-not (Test-Path -LiteralPath $folder -PathType Container)) { throw "there is no folder $folder" }
    }
    foreach ($item in $Items.Keys) {
        $from = Join-Path $Source $item
        $to = Join-Path $Target $Items[$item]
        $originals = Get-Files $from
        $copies = Get-Files $to
        if ($originals.Count -eq 0) {
            if ($copies.Count -gt 0) {
                $Changes.Add("kept $($Items[$item]), although there is nothing to copy in $from (delete the copy by hand if that is right)")
            }
            continue
        }
        foreach ($rest in @($originals.Keys | Sort-Object)) {
            if ($copies.ContainsKey($rest) -and (Test-SameContent $originals[$rest] $copies[$rest])) { continue }
            [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($to + $rest))
            Copy-Item -LiteralPath $originals[$rest] -Destination ($to + $rest) -Force
            $Changes.Add("copied $($Items[$item])$rest")
        }
        foreach ($rest in @($copies.Keys | Sort-Object)) {
            if ($originals.ContainsKey($rest)) { continue }
            Remove-Item -LiteralPath $copies[$rest] -Force
            $Changes.Add("deleted $($Items[$item])$rest")
            # A folder left empty would still look like a skill. Delete() refuses one with files.
            $folder = [System.IO.Path]::GetDirectoryName($copies[$rest])
            while ($folder -ne $to -and [System.IO.Directory]::GetFileSystemEntries($folder).Length -eq 0) {
                [System.IO.Directory]::Delete($folder)
                $folder = [System.IO.Path]::GetDirectoryName($folder)
            }
        }
    }
}

$eventName = ''
$failure = $null
try {
    if ($Hook -and [Console]::In.ReadToEnd() -match '"hook_event_name"\s*:\s*"(\w+)"') { $eventName = $Matches[1] }
    $Source = [System.IO.Path]::GetFullPath($Source).TrimEnd('\')
    $Target = [System.IO.Path]::GetFullPath($Target).TrimEnd('\')
    # Sessions that start together run the hook together: one run at a time.
    $mutex = New-Object System.Threading.Mutex($false, 'Local\sync-claude-skills')
    try { $entered = $mutex.WaitOne(30000) }
    catch [System.Threading.AbandonedMutexException] { $entered = $true }
    if (-not $entered) { throw 'another run was still busy after 30 seconds' }
    try { Update-Copy }
    finally { $mutex.ReleaseMutex() }
}
catch { $failure = $_ }

if (-not $Hook) {
    $Changes
    if ($failure) { throw $failure }
    if ($Changes.Count -eq 0) { "Up to date: $Target" }
    exit 0
}

$sentences = @(
    if ($Changes.Count -gt 0) {
        "The copy of the global Claude skills, rules and scripts in $Target was brought up to date: $($Changes -join '; ')."
        'Nothing was committed there: tell the user, and commit it only if they ask.'
    }
    if ($failure) {
        "The copy of the global Claude skills, rules and scripts in $Target could not be updated: $($failure.Exception.Message.TrimEnd('.')). Tell the user."
    }
)
if ($sentences.Count -gt 0) {
    @{ hookSpecificOutput = @{ hookEventName = $eventName; additionalContext = $sentences -join ' ' } } | ConvertTo-Json -Compress
}
exit 0
