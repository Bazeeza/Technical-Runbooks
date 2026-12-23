# Pester 5 tests for 09-WiFi-Troubleshooting/Export-WifiDiagnostics.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# No test reads the real Wi-Fi adapter. netsh.exe, ipconfig.exe, Get-NetAdapter and Get-Service are
# replaced by functions that return the text of each test: PowerShell finds a function before an
# external program or a cmdlet of the same name, so the tests also run on Linux. Every test writes
# into a temporary folder.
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
    $script:Exporter = Join-Path -Path $root -ChildPath '09-WiFi-Troubleshooting/Export-WifiDiagnostics.ps1'

    Set-Item -Path 'function:netsh.exe' -Value {
        $FakeCalls.Add(('netsh {0}' -f ($args -join ' ')))
        'fake netsh output: {0}' -f ($args -join ' ')
    }
    Set-Item -Path 'function:ipconfig.exe' -Value {
        $FakeCalls.Add(('ipconfig {0}' -f ($args -join ' ')))
        'fake ipconfig output'
    }
    Set-Item -Path 'function:Get-NetAdapter' -Value {
        $FakeCalls.Add('Get-NetAdapter')
        if ($FakeAdapterError) { throw 'fake adapter error' }
        [pscustomobject]@{ Name = 'Wi-Fi'; InterfaceDescription = 'Example Wireless Adapter'; Status = 'Up'; LinkSpeed = '866.7 Mbps'; MacAddress = '00-00-5E-00-53-01' }
    }
    Set-Item -Path 'function:Get-Service' -Value {
        if ($FakeWlanStatus) { [pscustomobject]@{ Name = 'WlanSvc'; Status = $FakeWlanStatus } }
    }
}

Describe 'Export-WifiDiagnostics.ps1' {

    BeforeEach {
        $script:FakeCalls = New-Object -TypeName System.Collections.Generic.List[string]
        $script:FakeWlanStatus = 'Running'
        $script:FakeAdapterError = $false
        $script:Folder = Join-Path -Path $TestDrive -ChildPath ([guid]::NewGuid().ToString())
    }

    It 'saves the output of each command to its own file' {
        $text = & $script:Exporter -OutputPath $script:Folder 3>&1 | Out-String

        $files = @(Get-ChildItem -LiteralPath $script:Folder -File | ForEach-Object { $_.Name } | Sort-Object)
        $files | Should -Be @('01-wlan-interfaces.txt', '02-wlan-drivers.txt', '03-wlan-networks.txt', '04-wlan-profiles.txt', '05-ipconfig-all.txt', '06-net-adapters.txt')
        Get-Content -LiteralPath (Join-Path $script:Folder '03-wlan-networks.txt') -Raw | Should -Match 'fake netsh output: wlan show networks mode=bssid'
        Get-Content -LiteralPath (Join-Path $script:Folder '05-ipconfig-all.txt') -Raw | Should -Match 'fake ipconfig output'
        Get-Content -LiteralPath (Join-Path $script:Folder '06-net-adapters.txt') -Raw | Should -Match 'Example Wireless Adapter'
        $text | Should -Match 'Diagnostics saved to'
    }

    It 'lists the saved profiles by name only and never asks netsh for the keys' {
        $null = & $script:Exporter -OutputPath $script:Folder

        $script:FakeCalls | Should -Contain 'netsh wlan show profiles'
        @($script:FakeCalls | Where-Object { $_ -match 'key' }).Count | Should -Be 0
        (Get-Content -LiteralPath $script:Exporter -Raw) | Should -Not -Match 'key\s*=\s*clear'
    }

    It 'creates nothing and runs no command with -WhatIf' {
        $null = & $script:Exporter -OutputPath $script:Folder -WhatIf

        Test-Path -LiteralPath $script:Folder | Should -BeFalse
        $script:FakeCalls.Count | Should -Be 0
    }

    It 'stops with a warning when the computer has no Wi-Fi service' {
        $script:FakeWlanStatus = $null
        $text = & $script:Exporter -OutputPath $script:Folder 3>&1 | Out-String

        $text | Should -Match 'WlanSvc\) is not installed'
        Test-Path -LiteralPath $script:Folder | Should -BeFalse
        $script:FakeCalls.Count | Should -Be 0
    }

    It 'warns when the Wi-Fi service is stopped and still collects the files' {
        $script:FakeWlanStatus = 'Stopped'
        $text = & $script:Exporter -OutputPath $script:Folder 3>&1 | Out-String -Width 300

        $text | Should -Match 'service is Stopped'
        @(Get-ChildItem -LiteralPath $script:Folder -File).Count | Should -Be 6
    }

    It 'writes the error into the file of a failed command and saves the others' {
        $script:FakeAdapterError = $true
        $text = & $script:Exporter -OutputPath $script:Folder 3>&1 | Out-String -Width 300

        Get-Content -LiteralPath (Join-Path $script:Folder '06-net-adapters.txt') -Raw | Should -Match 'Command failed: fake adapter error'
        Get-Content -LiteralPath (Join-Path $script:Folder '01-wlan-interfaces.txt') -Raw | Should -Match 'fake netsh output'
        $text | Should -Match '06-net-adapters\.txt: fake adapter error'
    }

    It 'skips the wireless report with a warning from a console that is not elevated' -Skip:(-not $OnWindows -or $IsElevated) {
        $text = & $script:Exporter -OutputPath $script:Folder -IncludeWlanReport 3>&1 | Out-String -Width 300

        $text | Should -Match 'needs an elevated PowerShell'
        $script:FakeCalls | Should -Not -Contain 'netsh wlan show wlanreport'
        @(Get-ChildItem -LiteralPath $script:Folder -File).Count | Should -Be 6
    }
}
