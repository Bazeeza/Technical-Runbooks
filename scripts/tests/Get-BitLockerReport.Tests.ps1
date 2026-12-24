# Pester 5 tests for 19-BitLocker-Recovery/Get-BitLockerReport.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# No test reads the real drives or the real event logs. Get-BitLockerVolume and Get-WinEvent are
# replaced by functions that answer from the $Fake* variables of each test: PowerShell finds a
# function before a cmdlet of the same name, so the tests also run on Linux.
# The functions read $Fake* without the $script: prefix on purpose: called from the tested script,
# $script: would mean the scope of that script, not the scope of this file.
# Every ID and recovery password below is made up.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Reporter = Join-Path -Path $root -ChildPath '19-BitLocker-Recovery/Get-BitLockerReport.ps1'
    $script:Api = 'Microsoft-Windows-BitLocker-API'
    $script:Driver = 'Microsoft-Windows-BitLocker-Driver'
    $script:Management = 'Microsoft-Windows-BitLocker/BitLocker Management'
    $script:KeyA = 'AAAAAAAA-1111-2222-3333-444444444444'
    $script:KeyB = 'BBBBBBBB-1111-2222-3333-444444444444'

    Set-Item -Path 'function:Get-BitLockerVolume' -Value {
        [CmdletBinding()] param()
        if ($FakeVolumeError) { Write-Error -Message 'fake error' -ErrorId $FakeVolumeError -ErrorAction Stop }
        $FakeVolumes
    }

    Set-Item -Path 'function:Get-WinEvent' -Value {
        param([hashtable]$FilterHashtable)
        $FakeFilters.Add($FilterHashtable)
        if ($FakeEventErrors.ContainsKey($FilterHashtable.LogName)) {
            Write-Error -Message 'fake error' -ErrorId $FakeEventErrors[$FilterHashtable.LogName] -ErrorAction Stop
        }
        $found = @($FakeEvents | Where-Object {
                $_.Log -eq $FilterHashtable.LogName -and $_.ProviderName -eq $FilterHashtable.ProviderName -and
                @($FilterHashtable.Id) -contains $_.Id -and
                (-not $FilterHashtable.ContainsKey('StartTime') -or $_.TimeCreated -ge $FilterHashtable.StartTime)
            } | Sort-Object -Property TimeCreated -Descending)
        if ($found.Count -eq 0) {
            Write-Error -Message 'No events were found that match the specified selection criteria.' `
                -ErrorId 'NoMatchingEventsFound,Microsoft.PowerShell.Commands.GetWinEventCommand' -ErrorAction Stop
        }
        $found
    }

    function Get-FakeEvent {
        param([string]$Log, [string]$Provider, [int]$Id, [datetime]$Time, [hashtable]$Fields = @{})
        $items = foreach ($name in $Fields.Keys) { '<Data Name="{0}">{1}</Data>' -f $name, $Fields[$name] }
        $xml = '<Event xmlns="http://schemas.microsoft.com/win/2004/08/events/event"><System><EventID>{0}</EventID></System><EventData>{1}</EventData></Event>' -f $Id, (@($items) -join '')
        $record = [pscustomobject]@{ Log = $Log; ProviderName = $Provider; Id = $Id; TimeCreated = $Time; Xml = $xml }
        $record | Add-Member -MemberType ScriptMethod -Name ToXml -Value { $this.Xml }
        $record
    }

    function Get-FakeVolume {
        param([string]$Status = 'FullyEncrypted', [string]$Protection = 'On', [string]$Lock = 'Unlocked', [string[]]$RecoveryIds = @())
        $keys = @([pscustomobject]@{ KeyProtectorType = 'Tpm'; KeyProtectorId = '{CCCCCCCC-1111-2222-3333-444444444444}'; RecoveryPassword = '' })
        foreach ($id in $RecoveryIds) {
            $keys += [pscustomobject]@{ KeyProtectorType = 'RecoveryPassword'; KeyProtectorId = "{$id}"; RecoveryPassword = '111111-222222-333333-444444-555555-666666-777777-888888' }
        }
        [pscustomobject]@{
            MountPoint = 'C:'; VolumeType = 'OperatingSystem'; VolumeStatus = $Status; ProtectionStatus = $Protection
            LockStatus = $Lock; EncryptionPercentage = 100; EncryptionMethod = 'XtsAes256'; KeyProtector = $keys
        }
    }
}

Describe 'Get-BitLockerReport.ps1' {

    BeforeEach {
        $script:FakeVolumes = @(Get-FakeVolume -RecoveryIds $script:KeyA)
        $script:FakeVolumeError = ''
        $script:FakeEvents = @()
        $script:FakeEventErrors = @{}
        $script:FakeFilters = New-Object -TypeName System.Collections.Generic.List[hashtable]
        $script:Now = Get-Date
    }

    Context 'Safety' {

        It 'never prints a recovery password' {
            $text = & $script:Reporter | Out-String
            $text | Should -Match $script:KeyA
            $text | Should -Not -Match '\d{6}-\d{6}'
        }

        It 'never reads the RecoveryPassword property' {
            $trap = [pscustomobject]@{ KeyProtectorType = 'RecoveryPassword'; KeyProtectorId = "{$($script:KeyA)}" }
            $reads = New-Object -TypeName System.Collections.Generic.List[string]
            $trap | Add-Member -MemberType ScriptProperty -Name RecoveryPassword -Value { $reads.Add('read'); 'x' }.GetNewClosure()
            $script:FakeVolumes[0].KeyProtector = @($trap)

            $null = & $script:Reporter
            $reads.Count | Should -Be 0
            # The trap itself works: reading the property is counted
            $null = $trap.RecoveryPassword
            $reads.Count | Should -Be 1
        }

        It 'saves the report only without -WhatIf' {
            $path = Join-Path -Path $TestDrive -ChildPath 'bitlocker.txt'
            $null = & $script:Reporter -OutputPath $path -WhatIf
            Test-Path -LiteralPath $path | Should -BeFalse

            $null = & $script:Reporter -OutputPath $path
            Get-Content -LiteralPath $path -Raw | Should -Match 'BitLocker report'
        }
    }

    Context 'Without administrator rights' {

        BeforeEach {
            $script:FakeVolumeError = 'HRESULT 0x80041003,Microsoft.Management.Infrastructure.CimCmdlets.GetCimInstanceCommand'
        }

        It 'says that the volumes were not read, and never that there are none' {
            $text = & $script:Reporter | Out-String
            $text | Should -Match 'Volumes\s+not read'
            $text | Should -Match 'Volumes and key protectors: administrator rights needed'
            $text | Should -Match 'run the console as administrator'
            $text | Should -Not -Match 'Nothing to correct'
        }

        It 'still reports the recoveries' {
            $script:FakeEvents = @(Get-FakeEvent -Log 'System' -Provider $script:Driver -Id 24652 -Time $script:Now.AddDays(-1) -Fields @{ OptionalGUID = "{$($script:KeyA)}" })
            $text = & $script:Reporter | Out-String
            $text | Should -Match 'Windows started with a recovery password'
            $text | Should -Match "$($script:KeyA) was used: check that it was replaced"
        }

        It 'reports another error with its identifier' {
            $script:FakeVolumeError = 'CommandNotFoundException'
            & $script:Reporter | Out-String | Should -Match 'Volumes and key protectors: CommandNotFoundException'
        }
    }

    Context 'Volumes' {

        It 'finds a suspended protection' {
            $script:FakeVolumes = @(Get-FakeVolume -Protection 'Off' -RecoveryIds $script:KeyA)
            & $script:Reporter | Out-String | Should -Match 'C: is encrypted but protection is off'
        }

        It 'does not call an encryption in progress a suspension' {
            $script:FakeVolumes = @(Get-FakeVolume -Status 'EncryptionInProgress' -Protection 'Off' -RecoveryIds $script:KeyA)
            $text = & $script:Reporter | Out-String
            $text | Should -Match 'partly encrypted \(EncryptionInProgress\)'
            $text | Should -Not -Match 'is encrypted but'
        }

        It 'reports a volume that is not encrypted without asking for a recovery password' {
            $script:FakeVolumes = @(Get-FakeVolume -Status 'FullyDecrypted' -Protection 'Off')
            $text = & $script:Reporter | Out-String
            $text | Should -Match 'C: is not encrypted'
            $text | Should -Not -Match 'has no recovery password'
        }

        It 'reports a locked volume' {
            $script:FakeVolumes = @(Get-FakeVolume -Lock 'Locked' -Protection 'Unknown')
            & $script:Reporter | Out-String | Should -Match 'C: is locked'
        }

        It 'warns when an encrypted volume has no recovery password' {
            $script:FakeVolumes = @(Get-FakeVolume)
            & $script:Reporter | Out-String | Should -Match 'C: has no recovery password'
        }
    }

    Context 'Backup evidence' {

        It 'links each recovery password to the backup event with the same ID, even an old one' {
            $script:FakeVolumes = @(Get-FakeVolume -RecoveryIds $script:KeyA, $script:KeyB)
            $script:FakeEvents = @(Get-FakeEvent -Log $script:Management -Provider $script:Api -Id 845 -Time ([datetime]'2025-02-03 10:00') -Fields @{ ProtectorGUID = "{$($script:KeyA.ToLowerInvariant())}" })
            $text = & $script:Reporter | Out-String

            $text | Should -Match "$($script:KeyA)\s+Microsoft Entra ID, 2025-02-03"
            $text | Should -Match "$($script:KeyB)\s+no backup event"
            $text | Should -Match "names the recovery password $($script:KeyB)"
            $text | Should -Not -Match "names the recovery password $($script:KeyA)"
        }

        It 'reports failed backups' {
            $script:FakeEvents = @(Get-FakeEvent -Log $script:Management -Provider $script:Api -Id 846 -Time $script:Now.AddDays(-2) -Fields @{ ErrorCode = '0x1' })
            $text = & $script:Reporter | Out-String
            $text | Should -Match 'Recovery password backup to Microsoft Entra ID failed'
            $text | Should -Match '1 failed backup or rotation event'
        }
    }

    Context 'Recoveries at startup' {

        It 'gives the reason logged at the same startup, once, and not the one of another day' {
            $day = $script:Now.AddDays(-3)
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider $script:Driver -Id 24652 -Time $day -Fields @{ OptionalGUID = "{$($script:KeyA)}" }
                Get-FakeEvent -Log 'System' -Provider $script:Driver -Id 24657 -Time $day
                Get-FakeEvent -Log 'System' -Provider $script:Api -Id 823 -Time $day.AddSeconds(5)
                Get-FakeEvent -Log 'System' -Provider $script:Api -Id 525 -Time $day.AddDays(-5)
            )
            $line = @((& $script:Reporter | Out-String) -split "`r?`n" | Where-Object { $_ -match 'started with a recovery password' })
            $line.Count | Should -Be 1
            $line[0] | Should -Match 'Secure Boot was disabled\s*$'
            $line[0] | Should -Not -Match 'TPM is disabled|;'
        }

        It 'asks to replace a used key that is still on the drive' {
            $script:FakeEvents = @(Get-FakeEvent -Log 'System' -Provider $script:Driver -Id 24652 -Time $script:Now.AddDays(-1) -Fields @{ OptionalGUID = "{$($script:KeyA)}" })
            & $script:Reporter | Out-String | Should -Match "$($script:KeyA) was used and still unlocks the drive"
        }

        It 'recognizes a used key that was already replaced' {
            $script:FakeEvents = @(Get-FakeEvent -Log 'System' -Provider $script:Driver -Id 24652 -Time $script:Now.AddDays(-1) -Fields @{ OptionalGUID = "{$($script:KeyB)}" })
            & $script:Reporter | Out-String | Should -Match "$($script:KeyB) was used and is no longer on the drive"
        }

        It 'says when the recovery repeats' {
            $script:FakeEvents = @(1, 2 | ForEach-Object { Get-FakeEvent -Log 'System' -Provider $script:Driver -Id 24652 -Time $script:Now.AddDays(-$_) -Fields @{ OptionalGUID = "{$($script:KeyA)}" } })
            & $script:Reporter | Out-String | Should -Match '2 startups with a recovery key in 30 days'
        }

        It 'reads only the requested number of days' {
            $script:FakeEvents = @(Get-FakeEvent -Log 'System' -Provider $script:Driver -Id 24652 -Time $script:Now.AddDays(-10) -Fields @{ OptionalGUID = "{$($script:KeyA)}" })
            & $script:Reporter -Days 7 | Out-String | Should -Match 'Startups with a recovery key\s+none'
        }
    }

    Context 'Suspensions and queries' {

        It 'finds a suspension without a resume event' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log $script:Management -Provider $script:Api -Id 774 -Time $script:Now.AddDays(-5)
                Get-FakeEvent -Log $script:Management -Provider $script:Api -Id 773 -Time $script:Now.AddDays(-2)
            )
            & $script:Reporter | Out-String | Should -Match 'no resume event follows'
        }

        It 'accepts a suspension that was resumed' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log $script:Management -Provider $script:Api -Id 773 -Time $script:Now.AddDays(-2)
                Get-FakeEvent -Log $script:Management -Provider $script:Api -Id 774 -Time $script:Now.AddDays(-1)
            )
            & $script:Reporter | Out-String | Should -Not -Match 'no resume event follows'
        }

        It 'names the source with the IDs in every query' {
            $null = & $script:Reporter
            $script:FakeFilters.Count | Should -BeGreaterOrEqual 5
            foreach ($filter in $script:FakeFilters) {
                $filter.ProviderName | Should -BeIn $script:Api, $script:Driver
                @($filter.Id).Count | Should -BeGreaterThan 0
            }
        }

        It 'lists a log that cannot be read' {
            $script:FakeEventErrors = @{ $script:Management = 'NoMatchingLogsFound,Microsoft.PowerShell.Commands.GetWinEventCommand' }
            & $script:Reporter | Out-String | Should -Match 'BitLocker Management / Microsoft-Windows-BitLocker-API: NoMatchingLogsFound'
        }
    }
}
