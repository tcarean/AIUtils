#Requires -Version 5.1
<#
.SYNOPSIS
    Deletes the git worktrees that finished tasks left in the .claude/worktrees folders of a
    repository. Without -Delete it only lists what it would delete and why it keeps the rest.

.DESCRIPTION
    It works on the repository that holds -Path (the current folder by default), from any of
    its worktrees, and looks in every .claude/worktrees folder of the main checkout: the one at
    its root, those of subprojects up to two folders down, and any other that holds a worktree
    git knows.

    A worktree there is deleted only when all of these are true:
      - it is not the main checkout, and its folder name is not one the Claude app makes (two
        words and a code, like infallible-mcnulty-e29c47): the app cleans those up itself;
      - it is on no branch (detached HEAD), and no rebase, merge, cherry-pick, revert or bisect
        is under way in it;
      - its commit is in the history of the branch checked out in the main checkout;
      - it has no uncommitted change and no untracked file (files git ignores do not count:
        they go with the folder);
      - it holds no other worktree;
      - it is not locked (git worktree lock), and no program uses it: the folder can be renamed
        and renamed back, which Windows refuses while a program has a file open in it or works
        in it.
    A folder there that git does not know as a worktree is deleted only when it holds no file;
    otherwise it is reported and left alone.

    To delete a worktree it clears the read-only mark from the folder, its subfolders and its
    files, and from the worktree's entry in .git/worktrees (git cannot delete a read-only folder
    on Windows, and a sync client may mark both), then runs git worktree remove, never with
    --force. An empty folder that git does not know it deletes itself.

    -Hook is the mode of the global post-merge hook. It does nothing unless the merge ran in
    the main checkout, and it prints only what it deleted, what failed and what needs a
    decision. Where there is no .claude/worktrees folder it exits at once, without a word.

.PARAMETER Path
    A folder of the repository. The current folder when not given.

.PARAMETER Delete
    Delete what qualifies. Without it, nothing is changed.

.PARAMETER Hook
    Run as the post-merge hook (see above).

.PARAMETER PassThru
    Also return one object per worktree or folder looked at, with Repository, Path, Name,
    Kind (Worktree or Folder), Decision (Delete, Keep or Report), Reason, InUse, Deleted and
    Error.

.EXAMPLE
    clean-worktrees.ps1
    Lists, for the repository of the current folder, what would be deleted and what is kept.

.EXAMPLE
    clean-worktrees.ps1 -Path D:\Work\Repo -Delete
    Deletes what qualifies in that repository, and says what it kept and why.

.NOTES
    The global hook that runs it after each merge (the same two commands in PowerShell or Git
    Bash):
        git config --global hook.clean-worktrees.event post-merge
        git config --global hook.clean-worktrees.command 'if test -d .claude/worktrees || ls -d */.claude/worktrees */*/.claude/worktrees 2>/dev/null | grep -q .; then exec powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File C:/Users/User/.claude/scripts/clean-worktrees.ps1 -Delete -Hook; fi; :'
    git runs the command with sh, in the worktree where the merge ran. The sh test in front
    starts PowerShell (close to a second) only where a .claude/worktrees folder lies at the root
    or one or two folders down; elsewhere, and in a task's worktree, the hook ends at once. The
    final ":" takes the argument git appends (1 after a squash merge).
    git runs the hook after every kind of merge (fast-forward, merge commit, squash), also where
    a project sets core.hooksPath, and ignores its exit code: a failure here never undoes the
    merge, but its message shows. To turn the hook off, remove both keys at once
    (git config --global --remove-section hook.clean-worktrees): with the event left and no
    command, git refuses every merge.
    The tests are in clean-worktrees.Tests.ps1, next to this file; once the hook is installed
    they also check that it runs the command they test.
#>
[CmdletBinding(PositionalBinding = $false)]
param(
    [string]$Path = '.',
    [switch]$Delete,
    [switch]$Hook,
    [switch]$PassThru,
    # git appends the post-merge argument (1 after a squash merge) to the hook's command.
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$HookArguments
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

# A hook inherits GIT_DIR and other GIT_* variables that point at the worktree where the merge
# ran. Left in place, git would answer about that worktree when asked about another one.
foreach ($variable in @(Get-ChildItem -Path Env: | Where-Object { $_.Name -like 'GIT_*' })) {
    Remove-Item -LiteralPath ('Env:' + $variable.Name)
}

# The Claude app names its worktrees with two words and a code, like infallible-mcnulty-e29c47.
$AppFolderPattern = '^[a-z]+-[a-z]+-[0-9a-f]{6}$'
# How deep below the main checkout subprojects are looked for, and which folders are not entered.
$SubprojectDepth = 2
$SkippedFolders = @('bin', 'obj', 'node_modules', 'packages')
# What in a worktree's git folder says that an operation is under way in it.
$OperationMarkers = [ordered]@{
    'rebase-merge'     = 'a rebase is under way'
    'rebase-apply'     = 'a rebase or git am is under way'
    'MERGE_HEAD'       = 'a merge is under way'
    'CHERRY_PICK_HEAD' = 'a cherry-pick is under way'
    'REVERT_HEAD'      = 'a revert is under way'
    'BISECT_LOG'       = 'a bisect is under way'
}
$ReadOnlyFlag = [int][System.IO.FileAttributes]::ReadOnly
$ReparsePointFlag = [int][System.IO.FileAttributes]::ReparsePoint
$GitExe = ''
$Repository = ''
$WorktreeEntries = ''

function ConvertTo-FullPath([string]$Value) {
    [System.IO.Path]::GetFullPath($Value.Replace('/', '\')).TrimEnd('\')
}

function ConvertTo-ExtendedPath([string]$Value) {
    # .NET in Windows PowerShell reaches paths longer than 260 characters only in this form,
    # and builds leave such paths in bin and obj.
    if ($Value.StartsWith('\\?\')) { return $Value }
    if ($Value.StartsWith('\\')) { return '\\?\UNC\' + $Value.Substring(2) }
    '\\?\' + $Value
}

function Test-IsInside([string]$Child, [string]$Parent) {
    $Child.StartsWith($Parent + '\', [System.StringComparison]::OrdinalIgnoreCase)
}

function Get-Name([string]$FullPath) {
    # The path as it is printed: relative to the main checkout when it lies inside it.
    if (Test-IsInside $FullPath $Repository) { return $FullPath.Substring($Repository.Length + 1) }
    $FullPath
}

function Split-Lines([string]$Text) {
    @($Text -split "`r?`n" | Where-Object { $_ -ne '' })
}

function ConvertTo-ArgumentString([string[]]$Arguments) {
    # Quotes each argument by the rules of CommandLineToArgvW, which git uses to read them.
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

function Invoke-Git([string]$Directory, [string[]]$Arguments) {
    # Through a Process rather than the call operator: stdout and stderr stay apart, nothing
    # turns stderr into PowerShell errors, and the output is read as UTF-8. core.longpaths lets
    # git delete files whose path is longer than 260 characters, which builds leave in bin/obj.
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $GitExe
    $info.Arguments = ConvertTo-ArgumentString (@('-c', 'core.longpaths=true', '-C', $Directory) + $Arguments)
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    # No terminal on stdin: git for Windows then never stops to ask "try again? (y/n)" when it
    # cannot delete a file.
    $info.RedirectStandardInput = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $info.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    $process = [System.Diagnostics.Process]::Start($info)
    $process.StandardInput.Close()
    $errorText = $process.StandardError.ReadToEndAsync()
    $outputText = $process.StandardOutput.ReadToEnd()
    $process.WaitForExit()
    [pscustomobject]@{ ExitCode = $process.ExitCode; Out = $outputText; Err = $errorText.Result.Trim() }
}

function Get-Worktrees([string]$Directory) {
    # Every worktree git knows; the first is the main checkout.
    $listing = Invoke-Git $Directory @('worktree', 'list', '--porcelain', '-z')
    if ($listing.ExitCode -ne 0) { throw "git worktree list failed in ${Directory}: $($listing.Err)" }
    $entry = $null
    foreach ($field in $listing.Out.Split([char]0)) {
        if ($field -eq '') {
            if ($null -ne $entry) { $entry; $entry = $null }
            continue
        }
        $space = $field.IndexOf(' ')
        if ($space -lt 0) { $key = $field; $value = '' }
        else { $key = $field.Substring(0, $space); $value = $field.Substring($space + 1) }
        if ($key -eq 'worktree') {
            $full = ConvertTo-FullPath $value
            $entry = [pscustomobject]@{
                Path = $full; Head = ''; Branch = ''; Detached = $false; Bare = $false
                Locked = $false; LockReason = ''
            }
            continue
        }
        if ($null -eq $entry) { continue }
        switch ($key) {
            'HEAD' { $entry.Head = $value }
            'branch' { $entry.Branch = $value -replace '^refs/heads/', '' }
            'detached' { $entry.Detached = $true }
            'bare' { $entry.Bare = $true }
            'locked' { $entry.Locked = $true; $entry.LockReason = $value }
        }
    }
    if ($null -ne $entry) { $entry }
}

function Find-WorktreeFolders([string]$Root, [object[]]$Worktrees) {
    $found = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $level = @($Root)
    for ($depth = 0; $depth -le $SubprojectDepth; $depth++) {
        $next = New-Object System.Collections.Generic.List[string]
        foreach ($folder in $level) {
            $candidate = Join-Path $folder '.claude\worktrees'
            if ([System.IO.Directory]::Exists($candidate)) { [void]$found.Add($candidate) }
            if ($depth -eq $SubprojectDepth) { continue }
            try { $children = [System.IO.Directory]::GetDirectories($folder) } catch { continue }
            foreach ($child in $children) {
                $name = [System.IO.Path]::GetFileName($child)
                if ($name.StartsWith('.') -or $SkippedFolders -contains $name) { continue }
                if (([int][System.IO.File]::GetAttributes($child)) -band $ReparsePointFlag) { continue }
                $next.Add($child)
            }
        }
        $level = $next.ToArray()
    }
    # Deeper ones, wherever a worktree git knows lies in one.
    foreach ($worktree in $Worktrees) {
        $parent = [System.IO.Path]::GetDirectoryName($worktree.Path)
        if ([System.IO.Path]::GetFileName($parent) -eq 'worktrees' -and
            [System.IO.Path]::GetFileName([System.IO.Path]::GetDirectoryName($parent)) -eq '.claude' -and
            (Test-IsInside $parent $Root) -and [System.IO.Directory]::Exists($parent)) {
            [void]$found.Add($parent)
        }
    }
    , $found
}

function New-Result([string]$FullPath, [string]$Kind, [string]$Decision, [string]$Reason) {
    [pscustomobject]@{
        Repository = $Repository
        Path       = $FullPath
        Name       = (Get-Name $FullPath)
        Kind       = $Kind
        Decision   = $Decision
        Reason     = $Reason
        InUse      = $false
        Deleted    = $false
        Error      = ''
    }
}

function Get-AdminFolder([string]$WorktreePath) {
    # The worktree's entry in the repository's .git/worktrees, as its .git file names it.
    $gitFile = Join-Path $WorktreePath '.git'
    if (-not [System.IO.File]::Exists($gitFile)) { return '' }
    $text = [System.IO.File]::ReadAllText($gitFile).Trim()
    if ($text -match '^gitdir:\s*(.+)$') { $admin = $Matches[1].Trim() }
    else { return '' }
    if (-not [System.IO.Path]::IsPathRooted($admin)) { $admin = Join-Path $WorktreePath $admin }
    ConvertTo-FullPath $admin
}

function Get-OperationUnderWay([string]$WorktreePath) {
    # A rebase or a bisect leaves HEAD detached, but the worktree is still at work.
    if (-not [System.IO.File]::Exists((Join-Path $WorktreePath '.git'))) { return 'its .git file is missing' }
    $admin = Get-AdminFolder $WorktreePath
    if (-not $admin) { return 'its .git file names no git folder' }
    foreach ($marker in $OperationMarkers.Keys) {
        if (Test-Path -LiteralPath (Join-Path $admin $marker)) { return $OperationMarkers[$marker] }
    }
    ''
}

function Test-Worktree([object]$Worktree, [object]$Main, [object[]]$All) {
    $where = $Worktree.Path
    if ([System.IO.Path]::GetFileName($where) -cmatch $AppFolderPattern) {
        return New-Result $where 'Worktree' 'Keep' 'made by the Claude app, which cleans it up itself'
    }
    if (-not [System.IO.Directory]::Exists($where)) {
        return New-Result $where 'Worktree' 'Keep' 'its folder is missing; git worktree prune drops the entry'
    }
    if ($Worktree.Locked) {
        $why = 'locked'
        if ($Worktree.LockReason) { $why += ': ' + $Worktree.LockReason }
        return New-Result $where 'Worktree' 'Keep' $why
    }
    if ($Worktree.Branch) { return New-Result $where 'Worktree' 'Keep' ('on branch ' + $Worktree.Branch) }
    if (-not $Worktree.Detached -or $Worktree.Head.Length -lt 7) {
        return New-Result $where 'Worktree' 'Keep' 'git names neither a branch nor a commit for it'
    }
    $operation = Get-OperationUnderWay $where
    if ($operation) { return New-Result $where 'Worktree' 'Keep' $operation }
    if (-not $Main.Branch) { return New-Result $where 'Worktree' 'Keep' 'the main checkout is on no branch' }

    $commit = $Worktree.Head.Substring(0, 7)
    $mainRef = 'refs/heads/' + $Main.Branch
    $ancestor = Invoke-Git $Repository @('merge-base', '--is-ancestor', $Worktree.Head, $mainRef)
    if ($ancestor.ExitCode -eq 1) {
        return New-Result $where 'Worktree' 'Keep' "commit $commit is not in $($Main.Branch)"
    }
    if ($ancestor.ExitCode -ne 0) {
        return New-Result $where 'Worktree' 'Keep' "cannot tell whether commit $commit is in $($Main.Branch): $($ancestor.Err)"
    }

    $inner = @($All | Where-Object { Test-IsInside $_.Path $where })
    if ($inner.Count -gt 0) { return New-Result $where 'Worktree' 'Keep' ('holds the worktree ' + (Get-Name $inner[0].Path)) }

    $status = Invoke-Git $where @('--no-optional-locks', 'status', '--porcelain', '--untracked-files=normal', '--ignore-submodules=none')
    if ($status.ExitCode -ne 0) { return New-Result $where 'Worktree' 'Keep' ('git status failed: ' + $status.Err) }
    $lines = @(Split-Lines $status.Out)
    $untracked = @($lines | Where-Object { $_.StartsWith('??') }).Count
    $changed = $lines.Count - $untracked
    if ($changed -gt 0 -or $untracked -gt 0) {
        $parts = @()
        if ($changed -gt 0) { $parts += "uncommitted changes: $changed" }
        if ($untracked -gt 0) { $parts += "untracked files or folders: $untracked" }
        return New-Result $where 'Worktree' 'Keep' ($parts -join ', ')
    }
    New-Result $where 'Worktree' 'Delete' "on no branch; commit $commit is in $($Main.Branch); nothing uncommitted"
}

function Get-ContentCount([string]$Folder) {
    # Files and links below the folder; links are counted, not followed.
    $count = 0
    $stack = New-Object System.Collections.Stack
    $stack.Push((New-Object System.IO.DirectoryInfo (ConvertTo-ExtendedPath $Folder)))
    while ($stack.Count -gt 0) {
        foreach ($item in $stack.Pop().GetFileSystemInfos()) {
            if (($item -is [System.IO.DirectoryInfo]) -and -not (([int]$item.Attributes) -band $ReparsePointFlag)) {
                $stack.Push($item)
            }
            else { $count++ }
        }
    }
    $count
}

function Test-Folder([string]$FolderPath) {
    if ([System.IO.Path]::GetFileName($FolderPath) -cmatch $AppFolderPattern) {
        return New-Result $FolderPath 'Folder' 'Keep' 'made by the Claude app, which cleans it up itself'
    }
    if (([int][System.IO.File]::GetAttributes($FolderPath)) -band $ReparsePointFlag) {
        return New-Result $FolderPath 'Folder' 'Keep' 'a link, not a folder'
    }
    $count = Get-ContentCount $FolderPath
    if ($count -gt 0) {
        return New-Result $FolderPath 'Folder' 'Report' "not a worktree git knows, and it holds $count file(s): delete it or keep it by hand"
    }
    New-Result $FolderPath 'Folder' 'Delete' 'not a worktree git knows, and it holds no file'
}

function Test-FolderFree([string]$Folder) {
    # Windows refuses to rename a folder while a program has a file open in it or works in it.
    # A short-lived handle (a virus scanner, a sync client) gets three tries.
    $suffix = '.in-use-probe-' + [System.Guid]::NewGuid().ToString('N').Substring(0, 8)
    $from = ConvertTo-ExtendedPath $Folder
    $moved = $false
    for ($attempt = 1; $attempt -le 3 -and -not $moved; $attempt++) {
        try { [System.IO.Directory]::Move($from, $from + $suffix); $moved = $true }
        catch { if ($attempt -lt 3) { Start-Sleep -Milliseconds 500 } }
    }
    if (-not $moved) { return $false }
    for ($attempt = 1; ; $attempt++) {
        try { [System.IO.Directory]::Move($from + $suffix, $from); return $true }
        catch {
            if ($attempt -ge 10) {
                throw "renamed it to $Folder$suffix to see whether a program uses it, and could not rename it back: $($_.Exception.Message)"
            }
            Start-Sleep -Milliseconds 300
        }
    }
}

function Clear-ReadOnlyFlag([System.IO.FileSystemInfo]$Item) {
    $attributes = [int]$Item.Attributes
    if ($attributes -band $ReadOnlyFlag) {
        $Item.Attributes = [System.IO.FileAttributes]($attributes -band (-bnot $ReadOnlyFlag))
    }
}

function Clear-ReadOnly([string]$Folder) {
    # git cannot delete a folder that carries the read-only mark (a sync client may set it).
    $root = New-Object System.IO.DirectoryInfo (ConvertTo-ExtendedPath $Folder)
    Clear-ReadOnlyFlag $root
    $stack = New-Object System.Collections.Stack
    $stack.Push($root)
    while ($stack.Count -gt 0) {
        foreach ($item in $stack.Pop().GetFileSystemInfos()) {
            Clear-ReadOnlyFlag $item
            if (($item -is [System.IO.DirectoryInfo]) -and -not (([int]$item.Attributes) -band $ReparsePointFlag)) {
                $stack.Push($item)
            }
        }
    }
}

function Remove-EmptyTree([string]$Folder) {
    # Deletes folders only; it fails rather than delete a file that appeared meanwhile.
    foreach ($child in [System.IO.Directory]::GetDirectories($Folder)) { Remove-EmptyTree $child }
    [System.IO.Directory]::Delete($Folder, $false)
}

function Remove-Candidate([object]$Result) {
    try {
        if (-not (Test-FolderFree $Result.Path)) {
            $Result.Decision = 'Keep'
            $Result.InUse = $true
            $Result.Reason = 'in use by a program: the folder cannot be renamed'
            return
        }
        $admin = ''
        if ($Result.Kind -eq 'Worktree') { $admin = Get-AdminFolder $Result.Path }
        Clear-ReadOnly $Result.Path
        # git deletes the worktree's entry in .git/worktrees too, and a sync client marks those
        # folders read-only as well. Only an entry inside this repository's own is touched.
        if ($admin -and (Test-IsInside $admin $WorktreeEntries) -and [System.IO.Directory]::Exists($admin)) {
            Clear-ReadOnly $admin
        }
        if ($Result.Kind -eq 'Folder') {
            if ((Get-ContentCount $Result.Path) -gt 0) {
                $Result.Decision = 'Report'
                $Result.Reason = 'not a worktree git knows, and a file appeared in it: delete it or keep it by hand'
                return
            }
            Remove-EmptyTree (ConvertTo-ExtendedPath $Result.Path)
            $Result.Deleted = $true
            return
        }
        $removal = Invoke-Git $Repository @('worktree', 'remove', $Result.Path)
        $left = [System.IO.Directory]::Exists($Result.Path)
        if ($removal.ExitCode -eq 0 -and -not $left) { $Result.Deleted = $true; return }
        $message = $removal.Err
        if (-not $message) { $message = "git worktree remove ended with code $($removal.ExitCode)." }
        if ($left) {
            $stillKnown = @(Get-Worktrees $Repository | Where-Object { $_.Path -eq $Result.Path }).Count -gt 0
            if ($stillKnown) { $message += ' The worktree is still there, and git still knows it.' }
            else { $message += ' Part of the folder is still there, and git no longer knows it as a worktree: delete what is left by hand.' }
        }
        elseif ($admin -and [System.IO.Directory]::Exists($admin)) {
            $message += " The folder is gone, but part of its entry $admin is left: git worktree prune drops it."
        }
        $Result.Error = $message
    }
    catch { $Result.Error = $_.Exception.Message }
}

function Write-Result([object]$Result, [int]$Width) {
    if ($Hook) {
        if ($Result.Error) { [Console]::Error.WriteLine('clean-worktrees: could not delete ' + $Result.Name + ': ' + $Result.Error) }
        elseif ($Result.Deleted) { Write-Host ('clean-worktrees: deleted ' + $Result.Name) }
        elseif ($Result.InUse) { Write-Host ('clean-worktrees: kept ' + $Result.Name + ': ' + $Result.Reason + '; the next merge tries again') }
        elseif ($Result.Decision -eq 'Report') { Write-Host ('clean-worktrees: left ' + $Result.Name + ': ' + $Result.Reason) }
        return
    }
    if ($Result.Error) { $label = 'FAILED' }
    elseif ($Result.Deleted) { $label = 'deleted' }
    elseif ($Result.Decision -eq 'Delete') { $label = 'would delete' }
    elseif ($Result.Decision -eq 'Report') { $label = 'report' }
    elseif ($Delete) { $label = 'kept' }
    else { $label = 'keep' }
    $line = '  {0,-12}  {1}  {2}' -f $label, $Result.Name.PadRight($Width), $Result.Reason
    if ($Result.Error) {
        [Console]::Error.WriteLine($line)
        [Console]::Error.WriteLine('                ' + $Result.Error)
    }
    else { Write-Host $line }
}

try {
    $GitExe = @(Get-Command -Name git -CommandType Application -ErrorAction Stop)[0].Source
    $start = ConvertTo-FullPath (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath

    if ($Hook) {
        # Only a merge in the main checkout cleans up. One that brings the base into a task
        # branch, in that branch's own worktree, leaves everything as it is.
        $where = Invoke-Git $start @('rev-parse', '--path-format=absolute', '--git-dir', '--git-common-dir')
        $dirs = @(Split-Lines $where.Out)
        if ($where.ExitCode -ne 0 -or $dirs.Count -ne 2 -or
            (ConvertTo-FullPath $dirs[0]) -ne (ConvertTo-FullPath $dirs[1])) { exit 0 }
    }

    $worktrees = @(Get-Worktrees $start)
    $main = $worktrees[0]
    $Repository = $main.Path
    if ($main.Bare) {
        if (-not $Hook) { Write-Host "$Repository is a bare repository: there is no checkout to clean up." }
        exit 0
    }
    $folders = Find-WorktreeFolders $Repository $worktrees
    if ($folders.Count -eq 0) {
        if (-not $Hook) { Write-Host "$Repository has no .claude/worktrees folder: nothing to do." }
        exit 0
    }
    $common = Invoke-Git $Repository @('rev-parse', '--path-format=absolute', '--git-common-dir')
    if ($common.ExitCode -ne 0) { throw "git rev-parse --git-common-dir failed in ${Repository}: $($common.Err)" }
    $WorktreeEntries = Join-Path (ConvertTo-FullPath $common.Out.Trim()) 'worktrees'

    $known = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($worktree in $worktrees) { [void]$known.Add($worktree.Path) }
    $results = New-Object System.Collections.Generic.List[object]
    for ($i = 1; $i -lt $worktrees.Count; $i++) {
        $worktree = $worktrees[$i]
        if ($folders.Contains([System.IO.Path]::GetDirectoryName($worktree.Path))) {
            $results.Add((Test-Worktree $worktree $main $worktrees))
        }
        else {
            $results.Add((New-Result $worktree.Path 'Worktree' 'Keep' 'not in a .claude/worktrees folder'))
        }
    }
    foreach ($folder in @($folders)) {
        foreach ($child in [System.IO.Directory]::GetDirectories($folder)) {
            $full = ConvertTo-FullPath $child
            if (-not $known.Contains($full)) { $results.Add((Test-Folder $full)) }
        }
    }

    $all = @($results | Sort-Object -Property @{ Expression = { $_.Name } })
    $width = 0
    foreach ($result in $all) { if ($result.Name.Length -gt $width) { $width = $result.Name.Length } }
    if ($width -gt 64) { $width = 64 }
    if (-not $Hook) {
        $state = 'on no branch'
        if ($main.Branch) { $state = 'on ' + $main.Branch }
        Write-Host ('{0}  (main checkout {1})' -f $Repository, $state)
    }
    $planned = @($all | Where-Object { $_.Decision -eq 'Delete' })
    $others = @($all | Where-Object { $_.Decision -ne 'Delete' } |
        Sort-Object -Property @{ Expression = { $_.Decision -eq 'Report' } }, @{ Expression = { $_.Name } })
    foreach ($result in $planned) {
        if ($Delete) { Remove-Candidate $result }
        Write-Result $result $width
    }
    foreach ($result in $others) { Write-Result $result $width }

    $deleted = @($all | Where-Object { $_.Deleted }).Count
    $failed = @($all | Where-Object { $_.Error }).Count
    $kept = @($all | Where-Object { $_.Decision -eq 'Keep' }).Count
    $reported = @($all | Where-Object { $_.Decision -eq 'Report' }).Count
    if (-not $Hook) {
        if ($Delete) { Write-Host ('Deleted {0}, kept {1}, reported {2}, failed {3}.' -f $deleted, $kept, $reported, $failed) }
        else { Write-Host ('Would delete {0}, keep {1}, report {2}. Listing only: nothing was changed; -Delete deletes.' -f $planned.Count, $kept, $reported) }
    }
    if ($PassThru) { $all }
    if ($failed -gt 0) { exit 1 }
    exit 0
}
catch {
    [Console]::Error.WriteLine('clean-worktrees: ' + $_.Exception.Message)
    exit 1
}
