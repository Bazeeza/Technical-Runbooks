# Pester 5 tests for 22-New-Employee-Workstation-Onboarding/Get-WorkstationReadiness.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# No test reads the real computer. The Windows commands of the script are replaced by functions that
# return the $Fake data of each test. PowerShell finds a function before a cmdlet or a program of the
# same name, so the tests also run on Linux, where these commands do not exist.
# The functions read $Fake without the $script: prefix on purpose: called from the tested script,
# $script: would mean the scope of that script, not the scope of this file.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Checker = Join-Path -Path $root -ChildPath '22-New-Employee-Workstation-Onboarding/Get-WorkstationReadiness.ps1'

    Set-Item -Path 'function:Get-CimInstance' -Value {
        param($ClassName, $Filter)
        $null = $Filter
        $Fake[$ClassName]
    }
    Set-Item -Path 'function:dsregcmd.exe' -Value { $Fake.Dsreg }
    Set-Item -Path 'function:Test-Path' -Value { param($LiteralPath) $LiteralPath -like $Fake.PendingKey }
    Set-Item -Path 'function:Get-NetFirewallProfile' -Value { $Fake.Firewall }
    Set-Item -Path 'function:Get-MpComputerStatus' -Value { $Fake.Defender }
    Set-Item -Path 'function:Get-LocalGroupMember' -Value { $Fake.Admins }
    Set-Item -Path 'function:Get-BitLockerVolume' -Value {
        if (-not $Fake.BitLocker) { throw 'made-up access denied' }
        $Fake.BitLocker
    }
    Set-Item -Path 'function:Get-WinEvent' -Value {
        if (-not $Fake.LapsEvent) { Write-Error -Message 'made-up message' -ErrorId $Fake.LapsError -ErrorAction Stop }
        $Fake.LapsEvent
    }

    function Get-Check {
        param([string]$Name, [hashtable]$Option = @{})
        & $script:Checker @Option | Where-Object Check -eq $Name
    }
}

Describe 'Get-WorkstationReadiness.ps1' {

    BeforeEach {
        # A workstation that is ready; each test then breaks one thing
        $script:Fake = @{
            Win32_ComputerSystem = [pscustomobject]@{ Name = 'MTL-LT-0042'; PartOfDomain = $true; Domain = 'contoso.com' }
            Win32_LogicalDisk    = [pscustomobject]@{ FreeSpace = 200GB }
            Win32_PnPEntity      = @()
            Win32_UserProfile    = @()
            Dsreg                = 'AzureAdJoined : NO'
            PendingKey           = 'none'
            Firewall             = @([pscustomobject]@{ Name = 'Domain'; Enabled = 'True' }, [pscustomobject]@{ Name = 'Public'; Enabled = 'True' })
            Defender             = [pscustomobject]@{ RealTimeProtectionEnabled = $true; AntivirusSignatureAge = 0 }
            Admins               = @([pscustomobject]@{ Name = 'MTL-LT-0042\Administrator'; SID = 'S-1-5-21-1-2-3-500' }, [pscustomobject]@{ Name = 'CONTOSO\Domain Admins'; SID = 'S-1-5-21-4-5-6-512' })
            BitLocker            = [pscustomobject]@{ ProtectionStatus = 'On'; VolumeStatus = 'FullyEncrypted'; KeyProtector = @([pscustomobject]@{ KeyProtectorType = 'Tpm' }, [pscustomobject]@{ KeyProtectorType = 'RecoveryPassword'; RecoveryPassword = 'made-up-secret' }) }
            LapsEvent            = [pscustomobject]@{ Id = 10018; TimeCreated = [datetime]'2027-01-08 14:30' }
            LapsError            = 'NoMatchingEventsFound,made-up'
        }
    }

    Context 'Workstation that is ready' {

        It 'returns eleven checks, all OK' {
            $r = @(& $script:Checker -NamePattern '^MTL-(LT|DT)-\d{4}$')
            $r.Count | Should -Be 11
            @($r | Where-Object Status -ne 'OK').Count | Should -Be 0
        }

        It 'never shows a recovery password' {
            & $script:Checker | Format-List | Out-String -Width 500 | Should -Not -Match 'made-up-secret'
        }
    }

    Context 'Identity' {

        It 'reports <Name> as <Status> without a naming rule' -ForEach @(
            @{ Name = 'DESKTOP-A1B2C3D'; Status = 'Fix' }
            @{ Name = 'MTL-LT-0042'; Status = 'Review' }
        ) {
            $script:Fake.Win32_ComputerSystem.Name = $Name
            (Get-Check 'Name').Status | Should -Be $Status
        }

        It 'reports a name that does not follow the rule of the site' {
            (Get-Check 'Name' @{ NamePattern = '^QC-' }).Detail | Should -BeLike '*naming rule*'
        }

        It 'names both joins of a hybrid joined PC' {
            $script:Fake.Dsreg = '             AzureAdJoined : YES'
            (Get-Check 'Join').Detail | Should -Be 'Active Directory domain contoso.com and Microsoft Entra ID'
        }

        It 'reports a PC that is not joined' {
            $script:Fake.Win32_ComputerSystem.PartOfDomain = $false
            (Get-Check 'Join').Status | Should -Be 'Fix'
        }
    }

    Context 'Updates and disk' {

        It 'reports a restart asked by <Key>' -ForEach @(@{ Key = '*RebootRequired' }, @{ Key = '*RebootPending' }) {
            $script:Fake.PendingKey = $Key
            (Get-Check 'Restart').Status | Should -Be 'Fix'
        }

        It 'uses the limit given for the free space' {
            $script:Fake.Win32_LogicalDisk.FreeSpace = 40GB
            (Get-Check 'Disk space').Status | Should -Be 'OK'
            (Get-Check 'Disk space' @{ MinimumFreeGB = 50 }).Status | Should -Be 'Fix'
        }
    }

    Context 'Security' {

        It 'reports BitLocker that is off or suspended' {
            $script:Fake.BitLocker.ProtectionStatus = 'Off'
            (Get-Check 'BitLocker').Status | Should -Be 'Fix'
        }

        It 'reports a drive without a recovery password' {
            $script:Fake.BitLocker.KeyProtector = @([pscustomobject]@{ KeyProtectorType = 'Tpm' })
            (Get-Check 'BitLocker').Detail | Should -BeLike '*no recovery password'
        }

        It 'asks to review an encryption that is not finished' {
            $script:Fake.BitLocker.VolumeStatus = 'EncryptionInProgress'
            (Get-Check 'BitLocker').Status | Should -Be 'Review'
        }

        It 'continues with the other checks when BitLocker cannot be read' {
            $script:Fake.BitLocker = $null
            $r = @(& $script:Checker)
            ($r | Where-Object Check -eq 'BitLocker').Status | Should -Be 'NotRead'
            $r.Count | Should -Be 11
        }

        It 'names the firewall profile that is off' {
            $script:Fake.Firewall[1].Enabled = 'False'
            (Get-Check 'Firewall').Detail | Should -BeLike '*Public'
        }

        It 'reports old definitions, and asks to review another antivirus' {
            $script:Fake.Defender.AntivirusSignatureAge = 12
            (Get-Check 'Antivirus').Status | Should -Be 'Fix'
            $script:Fake.Defender.RealTimeProtectionEnabled = $false
            (Get-Check 'Antivirus').Status | Should -Be 'Review'
        }

        It 'lists an unexpected local administrator, and accepts it when it is expected' {
            $script:Fake.Admins += [pscustomobject]@{ Name = 'CONTOSO\jdoe'; SID = 'S-1-5-21-4-5-6-1105' }
            (Get-Check 'Administrators').Detail | Should -BeLike '*: CONTOSO\jdoe'
            (Get-Check 'Administrators' @{ ExpectedAdministrator = 'CONTOSO\jdoe' }).Status | Should -Be 'OK'
        }
    }

    Context 'Devices, profiles and LAPS' {

        It 'names a device with its problem code' {
            $script:Fake.Win32_PnPEntity = @([pscustomobject]@{ Name = 'Example adapter'; ConfigManagerErrorCode = 28 })
            (Get-Check 'Devices').Detail | Should -Be 'Example adapter (code 28)'
        }

        It 'lists the user profiles left on the PC' {
            $script:Fake.Win32_UserProfile = @([pscustomobject]@{ LocalPath = 'C:\Users\asmith' })
            (Get-Check 'Profiles').Detail | Should -BeLike '*C:\Users\asmith*'
        }

        It 'ignores the profile of a service' {
            $script:Fake.Win32_UserProfile = @([pscustomobject]@{ LocalPath = 'C:\Windows\ServiceProfiles\ExampleService' })
            (Get-Check 'Profiles').Status | Should -Be 'OK'
        }

        It 'tells the two LAPS directories apart' {
            (Get-Check 'LAPS').Detail | Should -Be 'Local administrator password saved in Active Directory on 2027-01-08 14:30'
            $script:Fake.LapsEvent.Id = 10029
            (Get-Check 'LAPS').Detail | Should -BeLike '*Microsoft Entra ID*'
        }

        It 'tells an empty LAPS log from a log that cannot be read' {
            $script:Fake.LapsEvent = $null
            (Get-Check 'LAPS').Status | Should -Be 'Review'
            $script:Fake.LapsError = 'made-up-other-error'
            (Get-Check 'LAPS').Status | Should -Be 'NotRead'
        }
    }
}
