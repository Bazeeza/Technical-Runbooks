# Pester 5 tests for 06-Printer-Troubleshooting/Reset-PrintQueue.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# No test touches the real Print Spooler: Stop-Service, Start-Service and Get-Service are replaced by
# functions that only record the call, and every test uses a temporary spool folder.
# The script checks for administrator rights with Windows classes, so these tests run on Windows
# only. The test that needs a standard user is skipped when the console is elevated (as on the
# GitHub Windows runner), because it checks the refusal of a non-elevated run.
# The functions read $Fake* without the $script: prefix on purpose: called from the tested script,
# $script: would mean the scope of that script, not the scope of this file.

BeforeDiscovery {
    $script:OnWindows = [System.Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT
    $script:IsElevated = $false
    if ($script:OnWindows) {
        $script:IsElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
            [Security.Principal.WindowsBuiltInRole]::Administrator)
    }
}

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Resetter = Join-Path -Path $root -ChildPath '06-Printer-Troubleshooting/Reset-PrintQueue.ps1'

    Set-Item -Path 'function:Stop-Service' -Value { $FakeCalls.Add('Stop-Service') }
    Set-Item -Path 'function:Start-Service' -Value { $FakeCalls.Add('Start-Service') }
    Set-Item -Path 'function:Get-Service' -Value {
        $FakeCalls.Add('Get-Service')
        $service = [pscustomobject]@{ Name = 'Spooler'; Status = 'Running' }
        $service | Add-Member -MemberType ScriptMethod -Name WaitForStatus -Value { }
        $service
    }
}

Describe 'Reset-PrintQueue.ps1' -Skip:(-not $OnWindows) {

    BeforeEach {
        $script:FakeCalls = New-Object -TypeName System.Collections.Generic.List[string]
        $script:Spool = Join-Path -Path $TestDrive -ChildPath ([guid]::NewGuid().ToString())
        $null = New-Item -Path $script:Spool -ItemType Directory
        Set-Content -LiteralPath (Join-Path $script:Spool '00001.SPL') -Value 'job'
        Set-Content -LiteralPath (Join-Path $script:Spool '00001.SHD') -Value 'job'
    }

    It 'lists the pending files with -WhatIf and changes nothing' {
        $text = & $script:Resetter -SpoolPath $script:Spool -WhatIf *>&1 | Out-String

        $text | Should -Match 'Pending files: 2'
        $text | Should -Match '00001\.SPL'
        $script:FakeCalls | Should -Not -Contain 'Stop-Service'
        @(Get-ChildItem -LiteralPath $script:Spool -File).Count | Should -Be 2
        $LASTEXITCODE | Should -Be 0
    }

    It 'says the number of pending files is unknown when the folder cannot be read' {
        # A standard user cannot list the real spool folder: the script must not answer 0
        # Defined in this test only: the scope of the function ends with the test
        Set-Item -Path 'function:Get-ChildItem' -Value {
            Write-Error -Exception (New-Object -TypeName System.UnauthorizedAccessException -ArgumentList 'Access to the path is denied.') `
                -ErrorId 'DirUnauthorizedAccessError,Microsoft.PowerShell.Commands.GetChildItemCommand' -ErrorAction Stop
        }
        $text = & $script:Resetter -SpoolPath $script:Spool -WhatIf *>&1 | Out-String

        $text | Should -Match 'Pending files: unknown'
        $text | Should -Not -Match 'Pending files: 0'
        $text | Should -Match 'cannot be read without administrator rights'
        $script:FakeCalls | Should -Not -Contain 'Stop-Service'
    }

    It 'stops with exit code 1 when the spool folder does not exist' {
        $missing = Join-Path -Path $TestDrive -ChildPath 'missing'
        # The script reports with Write-Error, which stays non-terminating in a normal console
        $text = & { $ErrorActionPreference = 'Continue'; & $script:Resetter -SpoolPath $missing -WhatIf } *>&1 | Out-String -Width 500

        $LASTEXITCODE | Should -Be 1
        $text | Should -Match 'Spool folder not found'
        $script:FakeCalls | Should -Not -Contain 'Stop-Service'
    }

    It 'refuses to clear the queue from a console that is not elevated' -Skip:$IsElevated {
        $text = & { $ErrorActionPreference = 'Continue'; & $script:Resetter -SpoolPath $script:Spool -Confirm:$false } *>&1 | Out-String -Width 500

        $LASTEXITCODE | Should -Be 1
        $text | Should -Match 'Run this script from an elevated PowerShell'
        $script:FakeCalls | Should -Not -Contain 'Stop-Service'
        @(Get-ChildItem -LiteralPath $script:Spool -File).Count | Should -Be 2
    }
}
