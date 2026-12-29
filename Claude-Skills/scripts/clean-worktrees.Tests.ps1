#Requires -Version 5.1
<#
.SYNOPSIS
    Tests for clean-worktrees.ps1.

.DESCRIPTION
    The tests build their own sample repositories in a new temporary folder, run the script on
    them, as a command and as the post-merge hook through real merges, and delete the folder at
    the end. Nothing outside that folder is changed: the hook is set in the sample repositories
    only, and the sample commands read an empty file instead of git's global configuration.

.PARAMETER KeepTemp
    Leave the temporary folder in place, to look at it.

.PARAMETER TempRoot
    Where the temporary folder is made. The system's temporary folder when not given.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\User\.claude\scripts\clean-worktrees.Tests.ps1
#>
[CmdletBinding()]
param(
    [switch]$KeepTemp,
    [string]$TempRoot = [System.IO.Path]::GetTempPath()
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$Script = Join-Path $PSScriptRoot 'clean-worktrees.ps1'
# The command of the global hook, as clean-worktrees.ps1 gives it under .NOTES. The sh test in
# front starts PowerShell only where a .claude/worktrees folder exists.
$HookCommand = 'if test -d .claude/worktrees || ls -d */.claude/worktrees */*/.claude/worktrees 2>/dev/null | grep -q .; ' +
    'then exec powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File ' + $Script.Replace('\', '/') + ' -Delete -Hook; fi; :'
$Root = Join-Path ([System.IO.Path]::GetFullPath($TempRoot)) ('cwt-tests-' + [System.Guid]::NewGuid().ToString('N').Substring(0, 8))
$GitExe = @(Get-Command -Name git -CommandType Application)[0].Source
$Passed = 0
$Failures = New-Object System.Collections.Generic.List[string]
$Denied = New-Object System.Collections.Generic.List[string[]]
$Started = New-Object System.Collections.Generic.List[System.Diagnostics.Process]

function Check([bool]$Condition, [string]$What) {
    if ($Condition) { $script:Passed++; Write-Host "  ok    $What" }
    else { $script:Failures.Add($What); Write-Host "  FAIL  $What" -ForegroundColor Red }
}

function Write-Note([string]$Text) { Write-Host "  note  $Text" -ForegroundColor DarkGray }

function ConvertTo-ArgumentString([string[]]$Arguments) {
    $quoted = foreach ($argument in $Arguments) {
        if ($argument -ne '' -and $argument -notmatch '[\s"]') { $argument; continue }
        $builder = New-Object System.Text.StringBuilder
        [void]$builder.Append('"')
        $backslashes = 0
        foreach ($character in $argument.ToCharArray()) {
            if ($character -eq [char]'\') { $backslashes++; continue }
            if ($character -eq [char]'"') { [void]$builder.Append([char]'\', 2 * $backslashes + 1) }
            elseif ($backslashes -gt 0) { [void]$builder.Append([char]'\', $backslashes) }
            [void]$builder.Append($character)
            $backslashes = 0
        }
        [void]$builder.Append([char]'\', 2 * $backslashes)
        [void]$builder.Append('"')
        $builder.ToString()
    }
    $quoted -join ' '
}

function Invoke-Git([string]$Directory, [string[]]$Arguments, [hashtable]$Environment = @{}, [switch]$AllowFailure) {
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $GitExe
    $info.Arguments = ConvertTo-ArgumentString (@('-C', $Directory) + $Arguments)
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardInput = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $info.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    foreach ($name in $Environment.Keys) { $info.EnvironmentVariables[$name] = $Environment[$name] }
    $process = [System.Diagnostics.Process]::Start($info)
    $process.StandardInput.Close()
    $errorText = $process.StandardError.ReadToEndAsync()
    $outputText = $process.StandardOutput.ReadToEnd()
    $process.WaitForExit()
    $result = [pscustomobject]@{
        ExitCode = $process.ExitCode
        Out      = $outputText
        Err      = $errorText.Result
        Text     = $outputText + $errorText.Result
    }
    if ($result.ExitCode -ne 0 -and -not $AllowFailure) {
        throw "git $($Arguments -join ' ') failed in ${Directory}: $($result.Err)"
    }
    $result
}

function New-Directory([string]$Folder) {
    [void][System.IO.Directory]::CreateDirectory($Folder)
    $Folder
}

function New-File([string]$File, [string]$Text) {
    [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($File))
    [System.IO.File]::WriteAllText($File, $Text)
    $File
}

function New-Repo([string]$Name, [string]$Branch = 'main') {
    $dir = New-Directory (Join-Path $Root $Name)
    Invoke-Git $dir @('init', '-q', '-b', $Branch) | Out-Null
    Invoke-Git $dir @('config', 'user.name', 'Test') | Out-Null
    Invoke-Git $dir @('config', 'user.email', 'test@example.invalid') | Out-Null
    New-File (Join-Path $dir '.gitignore') "**/.claude/worktrees/`nbin/`nobj/`n" | Out-Null
    New-File (Join-Path $dir 'readme.txt') "sample`n" | Out-Null
    Invoke-Git $dir @('add', '-A') | Out-Null
    Invoke-Git $dir @('commit', '-q', '-m', 'initial') | Out-Null
    $dir
}

function Add-Commit([string]$Dir, [string]$File, [string]$Text) {
    New-File (Join-Path $Dir $File) "$Text`n" | Out-Null
    Invoke-Git $Dir @('add', '--', $File) | Out-Null
    Invoke-Git $Dir @('commit', '-q', '-m', "add $File") | Out-Null
}

function New-Worktree([string]$Repo, [string]$Relative, [string]$Branch = '', [string]$At = '') {
    $where = Join-Path $Repo $Relative
    if (-not $At) { $At = (Invoke-Git $Repo @('symbolic-ref', '--short', 'HEAD')).Out.Trim() }
    if ($Branch) { Invoke-Git $Repo @('worktree', 'add', '-b', $Branch, $where, $At) | Out-Null }
    else { Invoke-Git $Repo @('worktree', 'add', '--detach', $where, $At) | Out-Null }
    $where
}

function Set-ReadOnly([string[]]$Paths) {
    foreach ($item in $Paths) {
        $info = Get-Item -LiteralPath $item -Force
        $info.Attributes = $info.Attributes -bor [System.IO.FileAttributes]::ReadOnly
    }
}

function Test-ReadOnly([string]$Item) {
    ((Get-Item -LiteralPath $Item -Force).Attributes -band [System.IO.FileAttributes]::ReadOnly) -ne 0
}

function Set-DeleteDenied([string]$Folder, [string]$File) {
    # Denies deleting the file and deleting anything from its folder, for the current user.
    $user = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
    & icacls.exe $File /deny "${user}:(D)" | Out-Null
    & icacls.exe $Folder /deny "${user}:(DC)" | Out-Null
    $script:Denied.Add(@($Folder, $File))
}

function Clear-DeleteDenied {
    $user = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
    foreach ($pair in $script:Denied) {
        foreach ($item in $pair) { if (Test-Path -LiteralPath $item) { & icacls.exe $item /remove:d $user | Out-Null } }
    }
    $script:Denied.Clear()
}

function Get-Registered([string]$Repo) {
    $listing = (Invoke-Git $Repo @('worktree', 'list', '--porcelain')).Out
    @(($listing -split "`n") | Where-Object { $_ -like 'worktree *' } |
        ForEach-Object { [System.IO.Path]::GetFullPath($_.Substring(9).Trim().Replace('/', '\')) })
}

function Test-Registered([string]$Repo, [string]$Folder) {
    @(Get-Registered $Repo | Where-Object { $_ -eq $Folder }).Count -gt 0
}

function Get-Entry([string]$Worktree) {
    # The worktree's entry in the repository's .git/worktrees.
    [System.IO.Path]::GetFullPath((Invoke-Git $Worktree @('rev-parse', '--absolute-git-dir')).Out.Trim().Replace('/', '\'))
}

function Invoke-Clean([string]$Dir, [switch]$Delete, [switch]$Hook) {
    # Runs the script in this process and returns its results by name. The script clears the
    # GIT_* variables of the process it runs in; they are put back afterwards.
    $saved = @(Get-ChildItem -Path Env: | Where-Object { $_.Name -like 'GIT_*' } |
        ForEach-Object { [pscustomobject]@{ Name = $_.Name; Value = $_.Value } })
    try {
        $output = @(& $Script -Path $Dir -Delete:$Delete -Hook:$Hook -PassThru 6>$null)
        $script:LastExitCode = $LASTEXITCODE
    }
    finally {
        foreach ($variable in $saved) { Set-Item -LiteralPath ('Env:' + $variable.Name) -Value $variable.Value }
    }
    $byName = @{}
    foreach ($result in $output) { $byName[$result.Name] = $result }
    $byName
}

function Test-Decision([hashtable]$Results, [string]$Name, [string]$Decision, [string]$Reason, [string]$Context) {
    $result = $Results[$Name]
    if ($null -eq $result) { Check $false "${Context}: $Name is listed"; return }
    Check ($result.Decision -eq $Decision -and $result.Reason.Contains($Reason)) `
        ("{0}: {1} -> {2} ({3})" -f $Context, $Name, $result.Decision, $result.Reason)
}

function New-LongFile([string]$Folder) {
    # An ignored build file whose full path is longer than 260 characters.
    $dir = Join-Path $Folder ('bin\' + ('d' * 120) + '\' + ('e' * 120))
    $file = Join-Path $dir 'output-with-a-long-name.txt'
    # Windows PowerShell reaches such a path only with the \\?\ prefix.
    [void][System.IO.Directory]::CreateDirectory('\\?\' + $dir)
    [System.IO.File]::WriteAllText('\\?\' + $file, 'x')
    '\\?\' + $file
}

function Remove-TestRoot {
    if (-not [System.IO.Directory]::Exists($Root)) { return }
    $stack = New-Object System.Collections.Stack
    $stack.Push((New-Object System.IO.DirectoryInfo $Root))
    while ($stack.Count -gt 0) {
        foreach ($item in $stack.Pop().GetFileSystemInfos()) {
            $attributes = [int]$item.Attributes
            if ($attributes -band 1) { $item.Attributes = [System.IO.FileAttributes]($attributes -band (-bnot 1)) }
            if ($item -is [System.IO.DirectoryInfo]) { $stack.Push($item) }
        }
    }
    try { [System.IO.Directory]::Delete($Root, $true) }
    catch { [System.IO.Directory]::Delete('\\?\' + $Root, $true) }
}

function Test-Decisions {
    Write-Host 'Each condition, listing and deleting'
    $repo = New-Repo 'matrix'
    foreach ($n in 1..3) { Add-Commit $repo "history$n.txt" "commit $n" }
    Add-Commit $repo 'Proj\code.txt' 'a subproject'
    Add-Commit $repo 'A\B\code.txt' 'a subproject two folders down'
    $wt = Join-Path $repo '.claude\worktrees'

    $done = New-Worktree $repo '.claude\worktrees\done'
    $ignoredOnly = New-Worktree $repo '.claude\worktrees\ignored-only'
    New-File (Join-Path $ignoredOnly 'bin\Debug\app.txt') 'build output' | Out-Null
    New-File (Join-Path $ignoredOnly 'obj\project.assets.txt') 'restore output' | Out-Null
    $onBranch = New-Worktree $repo '.claude\worktrees\on-branch' -Branch 'feature/on-branch'
    $notInMain = New-Worktree $repo '.claude\worktrees\not-in-main'
    Add-Commit $notInMain 'extra.txt' 'never merged'
    $modified = New-Worktree $repo '.claude\worktrees\modified'
    New-File (Join-Path $modified 'readme.txt') "changed`n" | Out-Null
    $staged = New-Worktree $repo '.claude\worktrees\staged'
    New-File (Join-Path $staged 'staged.txt') 'staged' | Out-Null
    Invoke-Git $staged @('add', 'staged.txt') | Out-Null
    $untracked = New-Worktree $repo '.claude\worktrees\untracked'
    New-File (Join-Path $untracked 'notes.txt') 'never added' | Out-Null
    $locked = New-Worktree $repo '.claude\worktrees\locked'
    Invoke-Git $repo @('worktree', 'lock', '--reason', 'kept for a demo', $locked) | Out-Null
    $rebasing = New-Worktree $repo '.claude\worktrees\rebasing' -Branch 'feature/rebasing'
    Add-Commit $rebasing 'rebased.txt' 'to rebase'
    # A rebase that stops at once (break), with HEAD detached on main's tip and nothing changed.
    Invoke-Git $rebasing @('rebase', '-i', 'main') -Environment @{ GIT_SEQUENCE_EDITOR = 'sed -i 1ibreak' } -AllowFailure | Out-Null
    $bisecting = New-Worktree $repo '.claude\worktrees\bisecting'
    Invoke-Git $bisecting @('bisect', 'start', 'main', 'main~3') | Out-Null
    $app = New-Worktree $repo '.claude\worktrees\infallible-mcnulty-e29c47'
    $holder = New-Worktree $repo '.claude\worktrees\holder'
    $inner = New-Worktree $repo '.claude\worktrees\holder\.claude\worktrees\inner'
    $outside = New-Worktree $repo 'scratch-worktree'
    $sub = New-Worktree $repo 'Proj\.claude\worktrees\sub-done'
    $deep = New-Worktree $repo 'A\B\.claude\worktrees\deep-done'
    $readOnly = New-Worktree $repo '.claude\worktrees\read-only'
    New-File (Join-Path $readOnly 'bin\out.txt') 'build output' | Out-Null
    Set-ReadOnly @($readOnly, (Join-Path $readOnly 'Proj'), (Join-Path $readOnly 'A\B'), (Join-Path $readOnly 'bin'))
    # Its entry in .git/worktrees read-only too, with the folders in it, as a sync client leaves it.
    $readOnlyEntry = Get-Entry $readOnly
    Set-ReadOnly (@($readOnlyEntry) + @(Get-ChildItem -LiteralPath $readOnlyEntry -Directory -Force | ForEach-Object { $_.FullName }))
    Check ((Test-ReadOnly $readOnlyEntry) -and (Test-ReadOnly (Join-Path $readOnlyEntry 'logs'))) 'setup: a worktree entry in .git/worktrees, and its logs folder, are read-only'
    $longPath = New-Worktree $repo '.claude\worktrees\long-path'
    $longFile = New-LongFile $longPath
    Check ([System.IO.File]::Exists($longFile) -and $longFile.Length -gt 264) 'setup: an ignored file with a path over 260 characters exists'
    $openFile = New-Worktree $repo '.claude\worktrees\open-file'
    $busy = New-Worktree $repo '.claude\worktrees\busy-folder'
    # A worktree removed by git itself while its folders are read-only: git stops at the first
    # folder it cannot delete, forgets the worktree all the same, and leaves the rest behind.
    $removedByGit = New-Worktree $repo '.claude\worktrees\removed-read-only'
    Set-ReadOnly @($removedByGit, (Join-Path $removedByGit 'Proj'), (Join-Path $removedByGit 'A'), (Join-Path $removedByGit 'A\B'))
    $gitRemove = Invoke-Git $repo @('worktree', 'remove', $removedByGit) -AllowFailure
    $leftByGit = [System.IO.Directory]::Exists($removedByGit)
    if ($leftByGit) {
        $leftFiles = @(Get-ChildItem -LiteralPath $removedByGit -Recurse -Force -File).Count
        Write-Note ("git worktree remove on read-only folders: exit {0}, {1} of 8 files left behind, git knows the worktree: {2}" -f
            $gitRemove.ExitCode, $leftFiles, (Test-Registered $repo $removedByGit))
    }
    else { Write-Note 'git worktree remove deleted read-only folders by itself' }
    $emptyFolder = New-Directory (Join-Path $wt 'empty-folder\sub\subsub')
    $emptyFolder = Join-Path $wt 'empty-folder'
    $folderWithFiles = Split-Path (New-File (Join-Path $wt 'folder-with-files\x.txt') 'left over') -Parent
    $appFolder = New-Directory (Join-Path $wt 'hopeful-herschel-9bf7d8')
    $subEmptyFolder = New-Directory (Join-Path $repo 'Proj\.claude\worktrees\sub-empty-folder')

    $expected = [ordered]@{
        '.claude\worktrees\done'                              = @('Delete', 'is in main')
        '.claude\worktrees\ignored-only'                      = @('Delete', 'nothing uncommitted')
        '.claude\worktrees\on-branch'                         = @('Keep', 'on branch feature/on-branch')
        '.claude\worktrees\not-in-main'                       = @('Keep', 'is not in main')
        '.claude\worktrees\modified'                          = @('Keep', 'uncommitted changes: 1')
        '.claude\worktrees\staged'                            = @('Keep', 'uncommitted changes: 1')
        '.claude\worktrees\untracked'                         = @('Keep', 'untracked files or folders: 1')
        '.claude\worktrees\locked'                            = @('Keep', 'locked: kept for a demo')
        '.claude\worktrees\rebasing'                          = @('Keep', 'a rebase is under way')
        '.claude\worktrees\bisecting'                         = @('Keep', 'a bisect is under way')
        '.claude\worktrees\infallible-mcnulty-e29c47'         = @('Keep', 'Claude app')
        '.claude\worktrees\holder'                            = @('Keep', 'holds the worktree .claude\worktrees\holder\.claude\worktrees\inner')
        '.claude\worktrees\holder\.claude\worktrees\inner'    = @('Delete', 'is in main')
        'scratch-worktree'                                    = @('Keep', 'not in a .claude/worktrees folder')
        'Proj\.claude\worktrees\sub-done'                     = @('Delete', 'is in main')
        'A\B\.claude\worktrees\deep-done'                     = @('Delete', 'is in main')
        '.claude\worktrees\read-only'                         = @('Delete', 'is in main')
        '.claude\worktrees\long-path'                         = @('Delete', 'is in main')
        '.claude\worktrees\open-file'                         = @('Delete', 'is in main')
        '.claude\worktrees\busy-folder'                       = @('Delete', 'is in main')
        '.claude\worktrees\empty-folder'                      = @('Delete', 'holds no file')
        '.claude\worktrees\folder-with-files'                 = @('Report', 'holds 1 file(s)')
        '.claude\worktrees\hopeful-herschel-9bf7d8'           = @('Keep', 'Claude app')
        'Proj\.claude\worktrees\sub-empty-folder'             = @('Delete', 'holds no file')
    }
    if ($leftByGit) { $expected['.claude\worktrees\removed-read-only'] = @('Report', 'not a worktree git knows, and it holds') }

    # Listing: every decision, and nothing changed on disk or in git.
    $snapshot = {
        (Invoke-Git $repo @('worktree', 'list', '--porcelain')).Out +
        ((@($wt, (Join-Path $repo 'Proj\.claude\worktrees'), (Join-Path $repo 'A\B\.claude\worktrees')) |
            ForEach-Object { Get-ChildItem -LiteralPath $_ -Force -Name }) -join '|')
    }
    $before = & $snapshot
    $listing = Invoke-Clean $repo
    foreach ($name in $expected.Keys) { Test-Decision $listing $name $expected[$name][0] $expected[$name][1] 'listing' }
    Check ($listing.Count -eq $expected.Count) "listing: lists exactly the $($expected.Count) worktrees and folders expected (got $($listing.Count))"
    Check ($script:LastExitCode -eq 0) 'listing: exit code 0'
    Check ((& $snapshot) -eq $before -and (Test-ReadOnly $readOnly)) 'listing: changes nothing, not even the read-only mark'

    # The same answers from inside a linked worktree, and with GIT_DIR and GIT_WORK_TREE set to
    # another worktree, as a hook may receive them.
    $fromInside = Invoke-Clean $onBranch
    Check (@($fromInside.Values | Where-Object { $_.Repository -ne $repo }).Count -eq 0 -and $fromInside.Count -eq $expected.Count) 'listing from a linked worktree: works on the whole repository'
    $env:GIT_DIR = (Invoke-Git $done @('rev-parse', '--absolute-git-dir')).Out.Trim()
    $env:GIT_WORK_TREE = $done
    try {
        $misled = (Invoke-Git $modified @('status', '--porcelain')).Out.Trim()
        $poisoned = Invoke-Clean $repo
    }
    finally { Remove-Item -LiteralPath Env:GIT_DIR, Env:GIT_WORK_TREE -ErrorAction SilentlyContinue }
    if (-not $misled) { Write-Note 'with GIT_DIR and GIT_WORK_TREE of another worktree, git status in "modified" reports nothing' }
    Test-Decision $poisoned '.claude\worktrees\modified' 'Keep' 'uncommitted changes: 1' 'with GIT_DIR of another worktree'
    Test-Decision $poisoned '.claude\worktrees\untracked' 'Keep' 'untracked' 'with GIT_DIR of another worktree'
    Test-Decision $poisoned '.claude\worktrees\done' 'Delete' 'is in main' 'with GIT_DIR of another worktree'

    # Deleting, while a program has a file open in one worktree and works in another.
    $deletedFirst = @('.claude\worktrees\done', '.claude\worktrees\ignored-only', '.claude\worktrees\holder\.claude\worktrees\inner',
        'Proj\.claude\worktrees\sub-done', 'A\B\.claude\worktrees\deep-done', '.claude\worktrees\read-only',
        '.claude\worktrees\long-path', '.claude\worktrees\empty-folder', 'Proj\.claude\worktrees\sub-empty-folder')
    $deletedSecond = @('.claude\worktrees\open-file', '.claude\worktrees\busy-folder', '.claude\worktrees\holder')
    $entryOf = @{}
    foreach ($name in ($deletedFirst + $deletedSecond)) {
        $full = Join-Path $repo $name
        if (Test-Registered $repo $full) { $entryOf[$name] = Get-Entry $full }
    }
    $entryGone = { param($Name) -not $entryOf.ContainsKey($Name) -or -not [System.IO.Directory]::Exists($entryOf[$Name]) }
    $stream = [System.IO.File]::Open((Join-Path $openFile 'readme.txt'), 'Open', 'Read', 'Read')
    $sleeper = Start-Process -FilePath 'powershell.exe' -ArgumentList '-NoProfile', '-NonInteractive', '-Command', 'Start-Sleep -Seconds 120' `
        -WorkingDirectory $busy -WindowStyle Hidden -PassThru
    $script:Started.Add($sleeper)
    Start-Sleep -Milliseconds 500
    try { $first = Invoke-Clean $repo -Delete }
    finally {
        $stream.Dispose()
        Stop-Process -Id $sleeper.Id -Force -ErrorAction SilentlyContinue
        [void]$sleeper.WaitForExit(10000)
    }
    Check ($script:LastExitCode -eq 0) 'deleting: exit code 0'
    foreach ($name in $deletedFirst) {
        $result = $first[$name]
        $full = Join-Path $repo $name
        Check ($null -ne $result -and $result.Deleted -and -not [System.IO.Directory]::Exists($full) -and
            -not (Test-Registered $repo $full) -and (& $entryGone $name)) `
            "deleting: $name is gone, from disk, from git and from .git/worktrees"
    }
    Check (-not [System.IO.Directory]::Exists($readOnlyEntry)) 'deleting: the read-only entry in .git/worktrees goes too'
    Check (-not [System.IO.File]::Exists($longFile)) 'deleting: a file with a path over 260 characters goes too'
    foreach ($name in @('.claude\worktrees\open-file', '.claude\worktrees\busy-folder')) {
        $result = $first[$name]
        $full = Join-Path $repo $name
        Check ($null -ne $result -and $result.Decision -eq 'Keep' -and $result.InUse -and [System.IO.Directory]::Exists($full) -and
            (Test-Registered $repo $full) -and [System.IO.File]::Exists((Join-Path $full 'readme.txt'))) `
            "deleting: $name is kept whole while a program uses it ($($result.Reason))"
    }
    $keptNames = @($expected.Keys | Where-Object { $expected[$_][0] -ne 'Delete' })
    foreach ($name in $keptNames) {
        $result = $first[$name]
        Check ($null -ne $result -and $result.Decision -eq $expected[$name][0] -and -not $result.Deleted -and
            [System.IO.Directory]::Exists((Join-Path $repo $name))) "deleting: $name is still there ($($expected[$name][0]))"
    }
    Check ([System.IO.File]::Exists((Join-Path $folderWithFiles 'x.txt'))) 'deleting: the file in the folder git does not know is untouched'

    # Once the program is gone, the next run deletes them, and the worktree that held another.
    $second = Invoke-Clean $repo -Delete
    foreach ($name in $deletedSecond) {
        $result = $second[$name]
        Check ($null -ne $result -and $result.Deleted -and -not [System.IO.Directory]::Exists((Join-Path $repo $name)) -and (& $entryGone $name)) `
            "deleting again: $name is gone once nothing holds it, its .git/worktrees entry too"
    }
    $left = @($second.Values | Where-Object { -not $_.Deleted } | ForEach-Object { $_.Name } | Sort-Object)
    $expectedLeft = @($keptNames | Where-Object { $_ -ne '.claude\worktrees\holder' } | Sort-Object)
    Check (($left -join ',') -eq ($expectedLeft -join ',')) "deleting again: only the kept ones are left ($($left.Count))"
}

function Test-OtherBranchName {
    Write-Host 'A main checkout whose branch is not called main'
    $repo = New-Repo 'trunk' -Branch 'trunk'
    New-Worktree $repo '.claude\worktrees\freed' | Out-Null
    $ahead = New-Worktree $repo '.claude\worktrees\ahead'
    Add-Commit $ahead 'more.txt' 'more'
    $results = Invoke-Clean $repo
    Test-Decision $results '.claude\worktrees\freed' 'Delete' 'is in trunk' 'branch trunk'
    Test-Decision $results '.claude\worktrees\ahead' 'Keep' 'is not in trunk' 'branch trunk'
}

function Set-Hook([string]$Repo) {
    Invoke-Git $Repo @('config', 'hook.clean-worktrees.event', 'post-merge') | Out-Null
    Invoke-Git $Repo @('config', 'hook.clean-worktrees.command', $HookCommand) | Out-Null
}

function Test-Hook {
    Write-Host 'The post-merge hook, through real merges'
    $repo = New-Repo 'hooks'
    Set-Hook $repo
    # The project's own hooks folder: git runs the hook of the configuration all the same.
    New-Directory (Join-Path $repo '.project-hooks') | Out-Null
    Invoke-Git $repo @('config', 'core.hooksPath', '.project-hooks') | Out-Null

    $freed1 = New-Worktree $repo '.claude\worktrees\freed1'
    $task1 = New-Worktree $repo '.claude\worktrees\task1' -Branch 'feature/task1'
    Add-Commit $task1 'task1.txt' 'task 1'
    $merge = Invoke-Git $repo @('merge', '--ff-only', 'feature/task1')
    Check (-not (Test-Path -LiteralPath $freed1)) 'fast-forward in the main checkout (project has core.hooksPath): deletes the freed worktree'
    Check (Test-Path -LiteralPath $task1) 'fast-forward: keeps the worktree whose branch it merged, still on that branch'
    Check ($merge.Text.Contains('clean-worktrees: deleted .claude\worktrees\freed1')) 'fast-forward: says what it deleted'
    # Released as the rule says: detached, and the branch deleted.
    Invoke-Git $task1 @('switch', '--detach') | Out-Null
    Invoke-Git $repo @('branch', '-d', 'feature/task1') | Out-Null

    $task2 = New-Worktree $repo '.claude\worktrees\task2' -Branch 'feature/task2'
    Add-Commit $task2 'task2.txt' 'task 2'
    $merge = Invoke-Git $repo @('merge', '--no-ff', '--no-edit', 'feature/task2')
    Check (-not (Test-Path -LiteralPath $task1)) 'merge commit (--no-ff): deletes the worktree released after the previous merge'
    Check (Test-Path -LiteralPath $task2) 'merge commit: keeps the worktree whose branch it merged'
    Invoke-Git $task2 @('switch', '--detach') | Out-Null
    Invoke-Git $repo @('branch', '-d', 'feature/task2') | Out-Null

    $task3 = New-Worktree $repo '.claude\worktrees\task3' -Branch 'feature/task3'
    Add-Commit $task3 'task3.txt' 'task 3'
    $merge = Invoke-Git $repo @('merge', '--squash', 'feature/task3')
    Invoke-Git $repo @('commit', '-q', '-m', 'task 3, squashed') | Out-Null
    Check (-not (Test-Path -LiteralPath $task2)) 'squash merge (git passes the hook the argument 1): deletes the released worktree'
    Check (Test-Path -LiteralPath $task3) 'squash merge: keeps the worktree still on its branch'

    $freed4 = New-Worktree $repo '.claude\worktrees\freed4'
    $merge = Invoke-Git $task3 @('merge', '--no-edit', 'main')
    Check ($merge.ExitCode -eq 0 -and (Test-Path -LiteralPath $freed4)) 'main brought into a task branch, in its worktree: deletes nothing'
    Check (-not $merge.Text.Contains('clean-worktrees')) 'main brought into a task branch: prints nothing'
    # The script's own test, for when the sh test lets it run in a linked worktree.
    $fromTask = Invoke-Clean $task3 -Delete -Hook
    Check ($fromTask.Count -eq 0 -and $script:LastExitCode -eq 0 -and (Test-Path -LiteralPath $freed4)) `
        'the script as hook, started in a linked worktree: does nothing'

    # A deletion that fails: the merge holds, the error shows, the rest is still cleaned up.
    $task5 = New-Worktree $repo '.claude\worktrees\task5' -Branch 'feature/task5'
    Add-Commit $task5 'task5.txt' 'task 5'
    $failing = New-Worktree $repo '.claude\worktrees\undeletable'
    $heldFolder = New-Directory (Join-Path $failing 'bin\held')
    $heldFile = New-File (Join-Path $heldFolder 'output.bin') 'cannot go'
    Set-DeleteDenied $heldFolder $heldFile
    $before = (Invoke-Git $repo @('rev-parse', 'main')).Out.Trim()
    $merge = Invoke-Git $repo @('merge', '--ff-only', 'feature/task5') -AllowFailure
    $after = (Invoke-Git $repo @('rev-parse', 'main')).Out.Trim()
    Check ($merge.ExitCode -eq 0 -and $after -ne $before) 'failed deletion: the merge succeeds all the same'
    Check ($merge.Err.Contains('clean-worktrees: could not delete .claude\worktrees\undeletable') -and
        $merge.Err.Contains('git no longer knows it as a worktree')) 'failed deletion: the error shows in the merge output, with what was left'
    Check (-not (Test-Path -LiteralPath $freed4)) 'failed deletion: the other freed worktree is deleted all the same'
    $afterFailure = Invoke-Clean $repo
    Test-Decision $afterFailure '.claude\worktrees\undeletable' 'Report' 'not a worktree git knows, and it holds' 'after the failed deletion'
    Clear-DeleteDenied

    Write-Host 'The hook where there is no .claude/worktrees folder'
    $plain = New-Repo 'plain'
    Set-Hook $plain
    Invoke-Git $plain @('switch', '-q', '-c', 'feature/x') | Out-Null
    Add-Commit $plain 'x.txt' 'x'
    Invoke-Git $plain @('switch', '-q', 'main') | Out-Null
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $merge = Invoke-Git $plain @('merge', '--ff-only', 'feature/x')
    $clock.Stop()
    Check ($merge.ExitCode -eq 0 -and -not $merge.Text.Contains('clean-worktrees')) 'no .claude/worktrees folder: the hook says nothing'
    Invoke-Git $plain @('switch', '-q', '-c', 'feature/y') | Out-Null
    Add-Commit $plain 'y.txt' 'y'
    Invoke-Git $plain @('switch', '-q', 'main') | Out-Null
    # Both keys go: with the event left and no command, git refuses every merge.
    Invoke-Git $plain @('config', '--remove-section', 'hook.clean-worktrees') | Out-Null
    $bare = [System.Diagnostics.Stopwatch]::StartNew()
    Invoke-Git $plain @('merge', '--ff-only', 'feature/y') | Out-Null
    $bare.Stop()
    Write-Note ('a merge there took {0:N2} s with the hook and {1:N2} s without it' -f $clock.Elapsed.TotalSeconds, $bare.Elapsed.TotalSeconds)
    $results = Invoke-Clean $plain
    Check ($results.Count -eq 0 -and $script:LastExitCode -eq 0) 'no .claude/worktrees folder, run by hand: nothing to do, exit code 0'
}

$savedGlobal = $env:GIT_CONFIG_GLOBAL
# Read before the global configuration is swapped for an empty one below.
$installed = (Invoke-Git $PSScriptRoot @('config', '--global', '--get', 'hook.clean-worktrees.command') -AllowFailure).Out.Trim()
try {
    New-Directory $Root | Out-Null
    Write-Host 'The global hook'
    if ($installed) { Check ($installed -eq $HookCommand) 'the global hook runs the command tested here' }
    else { Write-Note 'the global hook is not installed; the tests set it in their sample repositories only' }
    # The sample commands read an empty global configuration: no hook, alias or setting of the
    # owner's reaches them. The script itself clears this variable and reads the real one.
    $env:GIT_CONFIG_GLOBAL = New-File (Join-Path $Root 'global.gitconfig') ''
    Write-Host "Temporary folder: $Root"
    Test-Decisions
    Test-OtherBranchName
    Test-Hook
}
catch {
    $Failures.Add('the tests stopped: ' + $_.Exception.Message + ' at ' + $_.InvocationInfo.PositionMessage)
    Write-Host ('  FAIL  the tests stopped: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host $_.InvocationInfo.PositionMessage
}
finally {
    foreach ($process in $Started) { if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue } }
    Clear-DeleteDenied
    if ($null -eq $savedGlobal) { Remove-Item -LiteralPath Env:GIT_CONFIG_GLOBAL -ErrorAction SilentlyContinue }
    else { $env:GIT_CONFIG_GLOBAL = $savedGlobal }
    if ($KeepTemp) { Write-Host "Kept: $Root" }
    else {
        try { Remove-TestRoot }
        catch { Write-Host "Could not delete $Root by itself: $($_.Exception.Message)" }
    }
}

Write-Host ''
Write-Host ('{0} passed, {1} failed.' -f $Passed, $Failures.Count)
foreach ($failure in $Failures) { Write-Host "  FAIL  $failure" -ForegroundColor Red }
if ($Failures.Count -gt 0) { exit 1 }
exit 0
