# Pester 5 tests for 15-Microsoft-365-Outlook-Basics/Get-OutlookClientInfo.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# No test reads the real registry, the real Outlook profiles or the real data files of the user.
# Get-ItemProperty, Test-Path, Get-ChildItem, Get-AppxPackage, Get-Process and Get-PSDrive are
# replaced by functions that answer from the $Fake* data of each test, and LOCALAPPDATA points to a
# made-up folder. The script uses Windows drive letters, so these tests run on Windows only.
# The functions read $Fake* without the $script: prefix on purpose: called from the tested script,
# $script: would mean the scope of that script, not the scope of this file.

BeforeDiscovery {
    $script:OnWindows = [System.Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT
}

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Reporter = Join-Path -Path $root -ChildPath '15-Microsoft-365-Outlook-Basics/Get-OutlookClientInfo.ps1'
    $script:SavedLocalAppData = $env:LOCALAPPDATA
    # Join-Path needs a drive that exists: the made-up folder is under the test drive, never created
    $script:FakeLocal = Join-Path -Path $TestDrive -ChildPath 'FakeUser\AppData\Local'
    $script:OutlookFolder = Join-Path -Path $script:FakeLocal -ChildPath 'Microsoft\Outlook'
    # No Split-Path -Qualifier here: this block may also run on Linux, where paths have no drive
    $script:DriveLetter = if ($TestDrive -match '^([A-Za-z]):') { $Matches[1] } else { '' }
    $script:ClassicExe = 'X:\Program Files\Microsoft Office\root\Office16\OUTLOOK.EXE'
    $script:ProfilesKey = 'HKCU:\Software\Microsoft\Office\16.0\Outlook\Profiles'

    Set-Item -Path 'function:Get-ItemProperty' -Value {
        param([string]$LiteralPath, [string]$Name)
        $value = $FakeRegistry[('{0}|{1}' -f $LiteralPath, $Name)]
        if ($null -eq $value) { Write-Error -Message 'fake: property not found' -ErrorAction Stop }
        [pscustomobject]@{ $Name = $value }
    }
    Set-Item -Path 'function:Test-Path' -Value {
        param([string]$LiteralPath, [string]$Path)
        $target = if ($LiteralPath) { $LiteralPath } else { $Path }
        if ($FakePaths -contains $target) { return $true }
        # The output file of -OutputPath is a real temporary file
        if ($target -like "$TestDrive*") { return (Microsoft.PowerShell.Management\Test-Path -LiteralPath $target) }
        $false
    }
    Set-Item -Path 'function:Get-ChildItem' -Value {
        param([string]$LiteralPath)
        if ($LiteralPath -eq $FakeProfilesKey) {
            foreach ($name in $FakeProfiles) { [pscustomobject]@{ PSChildName = $name } }
            return
        }
        @($FakeFiles | Where-Object { $_.DirectoryName -eq $LiteralPath })
    }
    Set-Item -Path 'function:Get-AppxPackage' -Value { $FakeNewOutlook }
    Set-Item -Path 'function:Get-Process' -Value { }
    Set-Item -Path 'function:Get-PSDrive' -Value { [pscustomobject]@{ Name = 'C'; Free = $FakeFreeGB * 1GB } }

    function Get-FakeDataFile {
        param([string]$Name, [double]$SizeGB)
        [pscustomobject]@{
            Name = $Name; Extension = [System.IO.Path]::GetExtension($Name); Length = [long]($SizeGB * 1GB)
            LastWriteTime = [datetime]'2026-01-05 08:00'; DirectoryName = $script:OutlookFolder
        }
    }
}

AfterAll {
    $env:LOCALAPPDATA = $script:SavedLocalAppData
}

Describe 'Get-OutlookClientInfo.ps1' -Skip:(-not $OnWindows) {

    BeforeEach {
        # A healthy classic Outlook; each test then changes one thing
        $env:LOCALAPPDATA = $script:FakeLocal
        $script:FakeProfilesKey = $script:ProfilesKey
        $script:FakeRegistry = @{
            'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration|VersionToReport'   = '16.0.19000.20000'
            'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration|UpdateChannel'     = 'https://officecdn.microsoft.com/pr/example'
            'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration|ProductReleaseIds' = 'O365ProPlusRetail'
            'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration|Platform'          = 'x64'
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\OUTLOOK.EXE|(default)' = $script:ClassicExe
            'HKCU:\Software\Microsoft\Office\16.0\Outlook|DefaultProfile'                = 'Outlook'
        }
        $script:FakePaths = @($script:ClassicExe, $script:ProfilesKey, $script:OutlookFolder)
        $script:FakeProfiles = @('Outlook')
        $script:FakeFiles = @(Get-FakeDataFile -Name 'user@example.com.ost' -SizeGB 2)
        $script:FakeNewOutlook = $null
        $script:FakeFreeGB = 100
    }

    It 'reports a healthy client and finds nothing unusual' {
        $text = & $script:Reporter | Out-String -Width 300

        $text | Should -Match 'ClassicOutlookPath : X:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK\.EXE'
        $text | Should -Match 'OfficeVersion\s+: 16\.0\.19000\.20000'
        $text | Should -Match 'Classic Outlook profiles \(default: Outlook\)'
        $text | Should -Match 'user@example\.com\.ost'
        $text | Should -Match 'Nothing unusual found in the local client'
    }

    It 'warns about an OST file that nears the default limit of 50 GB' {
        $script:FakeFiles = @(Get-FakeDataFile -Name 'user@example.com.ost' -SizeGB 45)
        $text = & $script:Reporter | Out-String -Width 300

        $text | Should -Match 'user@example\.com\.ost is 45 GB: the default OST limit is 50 GB'
    }

    It 'reminds that a PST file is not on the server' {
        $script:FakeFiles += Get-FakeDataFile -Name 'archive-2024.pst' -SizeGB 1
        $text = & $script:Reporter | Out-String -Width 300

        $text | Should -Match 'archive-2024\.pst is a local PST file: it is not on the server'
    }

    It 'warns when the drive of the data files has little free space' {
        $script:FakeFreeGB = 5
        $text = & $script:Reporter | Out-String -Width 300

        $text | Should -Match ('Only 5 GB free on drive {0}:' -f $script:DriveLetter)
    }

    It 'points to Outlook on the web when no client is installed' {
        $script:FakePaths = @()
        $script:FakeRegistry = @{}
        $script:FakeFiles = @()
        $text = & $script:Reporter | Out-String -Width 300

        $text | Should -Match 'ClassicOutlookPath : Not found'
        $text | Should -Match 'NewOutlook\s+: Not installed'
        $text | Should -Match 'No Outlook client found for this user'
    }

    It 'reports the new Outlook for Windows without the no-client note' {
        $script:FakePaths = @()
        $script:FakeNewOutlook = [pscustomobject]@{ Name = 'Microsoft.OutlookForWindows'; Version = '1.2026.105.100' }
        $text = & $script:Reporter | Out-String -Width 300

        $text | Should -Match 'NewOutlook\s+: Installed, version 1\.2026\.105\.100'
        $text | Should -Not -Match 'No Outlook client found'
    }

    It 'says that the first start creates the profile when classic Outlook has none' {
        $script:FakePaths = @($script:ClassicExe, $script:OutlookFolder)
        $text = & $script:Reporter | Out-String -Width 300

        $text | Should -Match 'Classic Outlook is installed but this user has no profile yet'
    }

    It 'warns when several profiles exist without a default' {
        $script:FakeProfiles = @('Outlook', 'Outlook-New')
        $script:FakeRegistry.Remove('HKCU:\Software\Microsoft\Office\16.0\Outlook|DefaultProfile')
        $text = & $script:Reporter | Out-String -Width 300

        $text | Should -Match 'Classic Outlook profiles \(default: none\)'
        $text | Should -Match 'Several profiles and no default'
    }

    It 'saves the same report to -OutputPath, and nothing with -WhatIf' {
        $path = Join-Path -Path $TestDrive -ChildPath 'outlook.txt'
        $null = & $script:Reporter -OutputPath $path -WhatIf
        Microsoft.PowerShell.Management\Test-Path -LiteralPath $path | Should -BeFalse

        $null = & $script:Reporter -OutputPath $path
        (Get-Content -LiteralPath $path -Raw) | Should -Match 'Outlook client report - '
    }
}
