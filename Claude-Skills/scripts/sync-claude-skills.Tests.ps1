#Requires -Version 5.1
<#
.SYNOPSIS
    Tests for sync-claude-skills.ps1.

.DESCRIPTION
    The tests build a sample global folder and a sample copy in a new temporary folder, run the
    script on them in a powershell.exe of its own, as the hooks do, and delete the folder at the
    end. The real global folder and its copy are not touched.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\User\.claude\scripts\sync-claude-skills.Tests.ps1
#>
[CmdletBinding()]
param()

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$Script = Join-Path $PSScriptRoot 'sync-claude-skills.ps1'
$Root = Join-Path ([System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath())) ('scs-tests-' + [System.Guid]::NewGuid().ToString('N').Substring(0, 8))
$Global = Join-Path $Root 'global folder'
$Copy = Join-Path $Root 'repo\Claude-Skills'
$Passed = 0
$Failures = New-Object System.Collections.Generic.List[string]

function Check([bool]$Condition, [string]$What) {
    if ($Condition) { $script:Passed++; Write-Host "  ok    $What" }
    else { $script:Failures.Add($What); Write-Host "  FAIL  $What" -ForegroundColor Red }
}

function Set-File([string]$Folder, [string]$Name, [string]$Text) {
    $file = Join-Path $Folder $Name
    [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($file))
    [System.IO.File]::WriteAllText($file, $Text)
}

function Get-Text([string]$Name) {
    $file = Join-Path $Copy $Name
    if (Test-Path -LiteralPath $file) { [System.IO.File]::ReadAllText($file) } else { '<missing>' }
}

function Get-Names([string]$Folder) {
    @(Get-ChildItem -LiteralPath $Folder -Recurse -Force | ForEach-Object { $_.FullName.Substring($Folder.Length + 1) } | Sort-Object) -join '|'
}

function Start-Sync([string]$Arguments) {
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = 'powershell.exe'
    $info.Arguments = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$Script`" -Source `"$Global`" $Arguments"
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardInput = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    [System.Diagnostics.Process]::Start($info)
}

function Wait-Sync($Process, [string]$HookInput = '') {
    $Process.StandardInput.Write($HookInput)
    $Process.StandardInput.Close()
    $errorText = $Process.StandardError.ReadToEndAsync()
    $text = $Process.StandardOutput.ReadToEnd().Trim()
    $Process.WaitForExit()
    [pscustomobject]@{ ExitCode = $Process.ExitCode; Out = $text; Err = $errorText.Result }
}

function Invoke-Sync { Wait-Sync (Start-Sync "-Target `"$Copy`"") }

function Invoke-Hook([string]$EventName, [string]$Target = $Copy) {
    $hookInput = '{"session_id":"x","hook_event_name":"' + $EventName + '","tool_input":{"content":"' + ('x' * 200000) + '"}}'
    Wait-Sync (Start-Sync "-Target `"$Target`" -Hook") $hookInput
}

try {
    Write-Host 'First copy'
    Set-File $Global 'CLAUDE.md' "rules`r`n"
    Set-File $Global 'settings.json' '{}'
    Set-File $Global 'skills\one\SKILL.md' "one`r`n"
    Set-File $Global 'skills\one\references\more [1].md' 'more'
    Set-File $Global 'skills\two\SKILL.md' "two`r`n"
    Set-File $Global 'skills\two\.claude-plugin\plugin.json' '{}'
    Set-File $Global 'skills\two\.git\HEAD' 'ref'
    Set-File $Global 'skills\synced\account\pdf\SKILL.md' 'pdf'
    Set-File $Global 'skills\.trash\old\SKILL.md' 'old'
    Set-File $Global 'scripts\tool.ps1' "tool`r`n"
    Set-File $Copy 'README.md' 'guide'
    $run = Invoke-Sync
    $all = 'global-CLAUDE.md|README.md|scripts|scripts\tool.ps1|skills|skills\one|skills\one\references|skills\one\references\more [1].md|' +
        'skills\one\SKILL.md|skills\two|skills\two\.claude-plugin|skills\two\.claude-plugin\plugin.json|skills\two\SKILL.md'
    Check ($run.ExitCode -eq 0) 'it ends well'
    Check ((Get-Names $Copy) -eq $all) 'it copies the rules, the skills and the scripts, not the synced skills, dot folders, .git or settings'
    Check ((Get-Text 'global-CLAUDE.md') -ceq "rules`r`n") 'the rules are copied under their other name'
    Check ((Get-Text 'README.md') -ceq 'guide') 'the README.md of the copy is left alone'

    Write-Host 'Nothing changed'
    Check ((Invoke-Sync).Out -like 'Up to date:*') 'by hand it says so'
    Check ((Invoke-Hook 'SessionStart').Out -eq '') 'as a hook it prints nothing'

    Write-Host 'Changes'
    Set-File $Copy 'skills\one\SKILL.md' "one`n"
    Check ((Invoke-Sync).Out -eq 'copied skills\one\SKILL.md') 'other line endings alone are a change, as the copy is exact'
    Set-File $Global 'skills\one\SKILL.md' "ONE`r`n"
    Set-File $Copy 'scripts\tool.ps1' 'edited in the copy'
    Set-File $Global 'rules\new.md' 'new'
    $run = Invoke-Sync
    Check ((Get-Text 'skills\one\SKILL.md') -ceq "ONE`r`n") 'a change of letter case is copied'
    Check ((Get-Text 'scripts\tool.ps1') -ceq "tool`r`n") 'a change made in the copy is overwritten'
    Check ((Get-Text 'rules\new.md') -ceq 'new') 'a rules folder that appears later is copied'
    Check ($run.Out -eq "copied skills\one\SKILL.md`r`ncopied rules\new.md`r`ncopied scripts\tool.ps1") 'it lists exactly what changed'

    Write-Host 'The hook'
    Set-File $Global 'CLAUDE.md' "rules 2`r`n"
    Remove-Item -LiteralPath (Join-Path $Global 'skills\one') -Recurse -Force
    $run = Invoke-Hook 'PostToolUse'
    $answer = ($run.Out | ConvertFrom-Json).hookSpecificOutput
    Check ($answer.hookEventName -eq 'PostToolUse') 'the answer names the event it got'
    Check ($answer.additionalContext -like '*copied global-CLAUDE.md; deleted skills\one\references\more ?1?.md; deleted skills\one\SKILL.md.*') 'it tells Claude what was copied and deleted'
    Check (-not (Test-Path -LiteralPath (Join-Path $Copy 'skills\one'))) 'the folder of a deleted skill goes too'
    Check ((Get-Text 'skills\two\SKILL.md') -ceq "two`r`n") 'the other skills stay'

    Write-Host 'Several sessions at once'
    1..60 | ForEach-Object { Set-File $Global "skills\many\file$_.md" ('text ' * 5000) }
    $runs = @(1..4 | ForEach-Object { Start-Sync "-Target `"$Copy`"" })
    $results = @($runs | ForEach-Object { Wait-Sync $_ })
    Check (@($results | Where-Object { $_.ExitCode -ne 0 }).Count -eq 0) 'none of them fails'
    Check (@($results | Where-Object { $_.Out -like 'copied*' }).Count -eq 1) 'one of them copies, the others find nothing to do'

    Write-Host 'A global folder that lost its files'
    Remove-Item -LiteralPath (Join-Path $Global 'CLAUDE.md') -Force
    'two', 'many' | ForEach-Object { Remove-Item -LiteralPath (Join-Path $Global "skills\$_") -Recurse -Force }
    $run = Invoke-Sync
    Check ($run.Out -like '*kept global-CLAUDE.md*kept skills*') 'it says what it kept'
    Check ((Get-Text 'global-CLAUDE.md') -ceq "rules 2`r`n") 'the rules stay in the copy'
    Check ((Get-Text 'skills\two\SKILL.md') -ceq "two`r`n") 'the skills stay in the copy'

    Write-Host 'No folder to copy to'
    $missing = Join-Path $Root 'moved\Claude-Skills'
    $run = Wait-Sync (Start-Sync "-Target `"$missing`"")
    Check ($run.ExitCode -ne 0 -and $run.Err -like '*there is no folder*') 'by hand it fails'
    $run = Invoke-Hook 'SessionStart' $missing
    Check ($run.ExitCode -eq 0 -and ($run.Out | ConvertFrom-Json).hookSpecificOutput.additionalContext -like '*could not be updated: there is no folder*') 'as a hook it tells Claude'
    Check (-not (Test-Path -LiteralPath $missing)) 'it does not make the folder'
}
catch {
    $Failures.Add('the tests stopped: ' + $_.Exception.Message)
    Write-Host ('  FAIL  the tests stopped: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host $_.InvocationInfo.PositionMessage
}
finally {
    if (Test-Path -LiteralPath $Root) { Remove-Item -LiteralPath $Root -Recurse -Force }
}

Write-Host ''
Write-Host ('{0} passed, {1} failed.' -f $Passed, $Failures.Count)
if ($Failures.Count -gt 0) { exit 1 }
exit 0
