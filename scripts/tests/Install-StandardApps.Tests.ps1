# Pester 5 tests for 03-Software-Deployment/Install-StandardApps.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# No test installs anything. winget is replaced by a function that answers from the $Fake* data of
# each test, with the exit codes of the real winget: 0 when "winget list" finds the package, and
# 0x8A150014 (no installed package found) when it does not. PowerShell finds a function before an
# external program of the same name, so the tests also run on Linux. The log goes to a temporary
# folder.
# The functions read $Fake* without the $script: prefix on purpose: called from the tested script,
# $script: would mean the scope of that script, not the scope of this file.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Installer = Join-Path -Path $root -ChildPath '03-Software-Deployment/Install-StandardApps.ps1'

    Set-Item -Path 'function:winget' -Value {
        $verb = $args[0]
        $id = $args[[array]::IndexOf($args, '--id') + 1]
        $FakeCalls.Add(('{0} {1}' -f $verb, $id))
        if ($verb -eq 'list') {
            $global:LASTEXITCODE = if ($FakeInstalled.Contains($id)) { 0 } else { -1978335212 }
        }
        elseif ($verb -eq 'install') {
            if ($FakeWorks.Contains($id)) { $null = $FakeInstalled.Add($id) }
            $global:LASTEXITCODE = if ($FakeCodes.ContainsKey($id)) { $FakeCodes[$id] } else { 0 }
        }
    }
}

Describe 'Install-StandardApps.ps1' {

    BeforeEach {
        $script:FakeCalls = New-Object -TypeName System.Collections.Generic.List[string]
        $script:FakeInstalled = New-Object -TypeName System.Collections.Generic.HashSet[string]
        $script:FakeWorks = New-Object -TypeName System.Collections.Generic.HashSet[string]
        $script:FakeCodes = @{}
        $script:Log = Join-Path -Path $TestDrive -ChildPath ('{0}/install.log' -f [guid]::NewGuid())
    }

    It 'skips an application that is already installed' {
        $null = $script:FakeInstalled.Add('Example.Editor')
        $text = & $script:Installer -Apps 'Example.Editor' -LogPath $script:Log *>&1 | Out-String

        $text | Should -Match 'Already installed'
        $script:FakeCalls | Should -Not -Contain 'install Example.Editor'
        $LASTEXITCODE | Should -Be 0
    }

    It 'installs nothing with -WhatIf and says what would be installed' {
        $null = $script:FakeWorks.Add('Example.Browser')
        $text = & $script:Installer -Apps 'Example.Browser' -LogPath $script:Log -WhatIf *>&1 | Out-String

        $text | Should -Match 'Would be installed'
        $script:FakeCalls | Should -Not -Contain 'install Example.Browser'
        $LASTEXITCODE | Should -Be 0
    }

    It 'installs a missing application and verifies it with winget list' {
        $null = $script:FakeWorks.Add('Example.Browser')
        $text = & $script:Installer -Apps 'Example.Browser' -LogPath $script:Log *>&1 | Out-String

        $text | Should -Match 'Example\.Browser installed and verified \(exit code 0\)'
        @($script:FakeCalls) | Should -Be @('list Example.Browser', 'install Example.Browser', 'list Example.Browser')
        $LASTEXITCODE | Should -Be 0
    }

    It 'reports a failure when winget returns 0 but the application is not there' {
        # An exit code alone is not proof: the check after the installation decides
        $text = & $script:Installer -Apps 'Example.Viewer' -LogPath $script:Log *>&1 | Out-String

        $text | Should -Match 'Example\.Viewer FAILED \(exit code 0\)'
        $LASTEXITCODE | Should -Be 1
    }

    It 'trusts the check, not the exit code, when the application is present after a non-zero code' {
        $null = $script:FakeWorks.Add('Example.Player')
        $script:FakeCodes['Example.Player'] = 3010
        $text = & $script:Installer -Apps 'Example.Player' -LogPath $script:Log *>&1 | Out-String

        $text | Should -Match 'Example\.Player installed and verified \(exit code 3010\)'
        $LASTEXITCODE | Should -Be 0
    }

    It 'returns the number of failures as its exit code and goes on after a failure' {
        $null = $script:FakeWorks.Add('Example.Browser')
        $text = & $script:Installer -Apps 'Example.Viewer', 'Example.Tool', 'Example.Browser' -LogPath $script:Log *>&1 | Out-String

        $LASTEXITCODE | Should -Be 2
        $text | Should -Match 'Example\.Browser installed and verified'
        $text | Should -Match 'End - 2 failure\(s\)'
    }

    It 'writes every action to the log file, in a folder it creates' {
        $null = $script:FakeInstalled.Add('Example.Editor')
        $null = & $script:Installer -Apps 'Example.Editor' -LogPath $script:Log *>&1

        Test-Path -LiteralPath $script:Log | Should -BeTrue
        $lines = @(Get-Content -LiteralPath $script:Log)
        $lines[0] | Should -Match '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2} \[INFO\] Start on .* - 1 application\(s\)$'
        @($lines | Where-Object { $_ -match '\[OK\] Example\.Editor is already installed, skipped$' }).Count | Should -Be 1
        $lines[-1] | Should -Match '\[OK\] End - 0 failure\(s\)'
    }
}
