# Pester 5 tests for 18-Windows-Event-Viewer-for-Help-Desk/Get-EventTimeline.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# No test reads the real event logs. Get-WinEvent is replaced by a function that answers from the
# $FakeEvents of each test, like the event log service: by log, source, ID and time window, newest
# first, with the same error identifiers as the real cmdlet. PowerShell finds a function before a
# cmdlet of the same name, so the tests also run on Linux, where Get-WinEvent does not exist.
# The function reads $Fake* without the $script: prefix on purpose: called from the tested script,
# $script: would mean the scope of that script, not the scope of this file.
# The account names, computer names and programs below are made up.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Reporter = Join-Path -Path $root -ChildPath '18-Windows-Event-Viewer-for-Help-Desk/Get-EventTimeline.ps1'

    Set-Item -Path 'function:Get-WinEvent' -Value {
        param([hashtable]$FilterHashtable, [string]$LogName, [int]$MaxEvents = 100000)
        if ($LogName) {
            # The direct read that the script uses to test access to the Security log
            $FakeQueries.Add(('direct {0}' -f $LogName))
            if ($LogName -eq 'Security' -and $FakeSecurityDenied) {
                Write-Error -Exception (New-Object -TypeName System.UnauthorizedAccessException -ArgumentList 'Attempted to perform an unauthorized operation.') `
                    -ErrorId 'System.UnauthorizedAccessException,Microsoft.PowerShell.Commands.GetWinEventCommand' -ErrorAction Stop
            }
            return
        }
        $FakeQueries.Add(('{0} | {1} | {2}' -f $FilterHashtable.LogName, $FilterHashtable.ProviderName, (@($FilterHashtable.Id) -join ',')))
        $FakeFilters.Add($FilterHashtable)
        if ($FakeErrors.ContainsKey($FilterHashtable.ProviderName)) {
            Write-Error -Message 'fake error' -ErrorId $FakeErrors[$FilterHashtable.ProviderName] -ErrorAction Stop
        }
        $found = @($FakeEvents | Where-Object {
                $_.Log -eq $FilterHashtable.LogName -and $_.ProviderName -eq $FilterHashtable.ProviderName -and
                @($FilterHashtable.Id) -contains $_.Id -and
                $_.TimeCreated -ge $FilterHashtable.StartTime -and $_.TimeCreated -le $FilterHashtable.EndTime
            } | Sort-Object -Property TimeCreated -Descending | Select-Object -First $MaxEvents)
        if ($found.Count -eq 0) {
            Write-Error -Message 'No events were found that match the specified selection criteria.' `
                -ErrorId 'NoMatchingEventsFound,Microsoft.PowerShell.Commands.GetWinEventCommand' -ErrorAction Stop
        }
        $found
    }

    # A fake event: named fields as an ordered hashtable, or unnamed fields as an array
    function Get-FakeEvent {
        param([string]$Log, [string]$Provider, [int]$Id, [datetime]$Time, $Fields = @())
        $items = if ($Fields -is [System.Collections.IDictionary]) {
            foreach ($name in $Fields.Keys) { '<Data Name="{0}">{1}</Data>' -f $name, [System.Security.SecurityElement]::Escape([string]$Fields[$name]) }
        }
        else {
            foreach ($value in @($Fields)) { '<Data>{0}</Data>' -f [System.Security.SecurityElement]::Escape([string]$value) }
        }
        $xml = '<Event xmlns="http://schemas.microsoft.com/win/2004/08/events/event"><System><EventID>{0}</EventID></System><EventData>{1}</EventData></Event>' -f $Id, (@($items) -join '')
        $record = [pscustomobject]@{ Log = $Log; ProviderName = $Provider; Id = $Id; TimeCreated = $Time; Xml = $xml }
        $record | Add-Member -MemberType ScriptMethod -Name ToXml -Value { $this.Xml }
        $record
    }
}

Describe 'Get-EventTimeline.ps1' {

    BeforeEach {
        $script:FakeQueries = New-Object -TypeName System.Collections.Generic.List[string]
        $script:FakeFilters = New-Object -TypeName System.Collections.Generic.List[hashtable]
        $script:FakeEvents = @()
        $script:FakeErrors = @{}
        $script:FakeSecurityDenied = $false
        $script:Day = [datetime]'2026-01-05 00:00'
        $script:Window = @{ Start = $script:Day.AddHours(8); End = $script:Day.AddHours(11) }
    }

    Context 'Queries' {

        It 'reports a quiet window as an answer, not as a failure' {
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match 'Timeline\s+none'
            $text | Should -Match 'Not read\s+none'
            $text | Should -Match 'No event of the runbook 18 tables in this window'
        }

        It 'names the source with the IDs and the time window in every query' {
            $options = $script:Window
            $null = & $script:Reporter @options

            $script:FakeFilters.Count | Should -BeGreaterThan 10
            foreach ($filter in $script:FakeFilters) {
                $filter.ProviderName | Should -Not -BeNullOrEmpty
                @($filter.Id).Count | Should -BeGreaterThan 0
                $filter.StartTime | Should -Be $script:Window.Start
                $filter.EndTime | Should -Be $script:Window.End
            }
        }

        It 'does not read the Security log without -IncludeSecurity' {
            $options = $script:Window
            $null = & $script:Reporter @options

            @($script:FakeQueries | Where-Object { $_ -like '*Security*' }).Count | Should -Be 0
        }

        It 'does not mistake an application crash report 1001 for a blue screen' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'Application' -Provider 'Windows Error Reporting' -Id 1001 -Time $script:Day.AddHours(9) -Fields ([ordered]@{ param1 = 'APPCRASH' })
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Not -Match 'blue screen'
            $text | Should -Match 'Timeline\s+none'
        }

        It 'refuses a window that ends before it starts' {
            { & $script:Reporter -Start $script:Day.AddHours(11) -End $script:Day.AddHours(8) } | Should -Throw '*must be before its end*'
        }

        It 'lists an unexpected error under Not read and goes on with the other queries' {
            $script:FakeErrors = @{ 'disk' = 'System.Diagnostics.Eventing.Reader.EventLogException' }
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'Tcpip' -Id 4199 -Time $script:Day.AddHours(9)
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match 'System / disk / 7, 51, 153: System\.Diagnostics\.Eventing\.Reader\.EventLogException'
            $text | Should -Match 'IP address conflict \(Tcpip 4199\)'
        }

        It 'says when a query reaches the limit of events' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'disk' -Id 153 -Time $script:Day.AddHours(9)
                Get-FakeEvent -Log 'System' -Provider 'disk' -Id 153 -Time $script:Day.AddHours(10)
            )
            $options = $script:Window
            $text = & $script:Reporter @options -MaxEvents 1 | Out-String

            $text | Should -Match 'The limit of 1 events was reached for System / disk'
        }
    }

    Context 'Restarts' {

        It 'reads a stop code in event 41 as a blue screen, in hexadecimal' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'Microsoft-Windows-Kernel-Power' -Id 41 -Time $script:Day.AddHours(9) -Fields ([ordered]@{ BugcheckCode = '159'; BugcheckParameter1 = '0x3' })
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match 'BugcheckCode 0x9F: blue screen'
            $text | Should -Match '1 of them with a stop code'
            $text | Should -Not -Match 'BugcheckCode 0 or missing'
        }

        It 'reads a zero stop code as a freeze, a power problem or a forced power off' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'Microsoft-Windows-Kernel-Power' -Id 41 -Time $script:Day.AddHours(9) -Fields ([ordered]@{ BugcheckCode = '0' })
                Get-FakeEvent -Log 'System' -Provider 'EventLog' -Id 6008 -Time $script:Day.AddHours(9).AddMinutes(1) -Fields @("09:12:30$([char]0x200E)", "$([char]0x200E)2026-01-05")
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match 'BugcheckCode 0: no stop code'
            $text | Should -Match 'BugcheckCode 0 or missing: a freeze, a power problem or a forced power off'
            $text | Should -Match 'Previous shutdown: 2026-01-05 09:12:30'
            $text | Should -Not -Match ([char]0x200E)
        }

        It 'says when the power button was pressed and held before event 41' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'Microsoft-Windows-Kernel-Power' -Id 41 -Time $script:Day.AddHours(9) -Fields ([ordered]@{ BugcheckCode = '0'; PowerButtonTimestamp = '134000000000000000' })
                Get-FakeEvent -Log 'System' -Provider 'Microsoft-Windows-Kernel-Power' -Id 41 -Time $script:Day.AddHours(10) -Fields ([ordered]@{ BugcheckCode = '0'; PowerButtonTimestamp = '0' })
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String -Width 300

            $text | Should -Match 'BugcheckCode 0: no stop code \| power button held'
            $text | Should -Match '1 of them after the power button was pressed and held'
        }

        It 'names the process that asked for a planned restart' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'User32' -Id 1074 -Time $script:Day.AddHours(9) -Fields ([ordered]@{
                        param1 = 'C:\Windows\servicing\TrustedInstaller.exe (PC-EXAMPLE)'; param2 = 'PC-EXAMPLE'
                        param3 = 'Operating System: Upgrade (Planned)'; param4 = '0x80020003'; param5 = 'restart'; param6 = ''; param7 = 'NT AUTHORITY\SYSTEM'
                    })
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match 'Type: restart'
            $text | Should -Match '1 planned restart\(s\) or shutdown\(s\) \(User32 1074\), asked by: C:\\Windows\\servicing\\TrustedInstaller\.exe'
            $text | Should -Match 'not a fault'
        }

        It 'prints the timeline in time order across sources' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'EventLog' -Id 6005 -Time $script:Day.AddHours(9).AddMinutes(5)
                Get-FakeEvent -Log 'System' -Provider 'User32' -Id 1074 -Time $script:Day.AddHours(9) -Fields ([ordered]@{ param1 = 'example.exe'; param5 = 'restart' })
                Get-FakeEvent -Log 'System' -Provider 'EventLog' -Id 6006 -Time $script:Day.AddHours(9).AddMinutes(1)
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $planned = $text.IndexOf('Planned restart or shutdown')
            $stopped = $text.IndexOf('Event log service stopped')
            $started = $text.IndexOf('Event log service started')
            $planned | Should -BeGreaterThan 0
            $planned | Should -BeLessThan $stopped
            $stopped | Should -BeLessThan $started
        }
    }

    Context 'Programs, services, disks, network and updates' {

        It 'groups repeated crashes and points to the faulting module' {
            $fields = [ordered]@{ AppName = 'EXAMPLEAPP.EXE'; AppVersion = '1.0'; AppTimeStamp = '0'; ModuleName = 'example-addin.dll'; ModuleVersion = '2.0'; ModuleTimeStamp = '0'; ExceptionCode = 'c0000005' }
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'Application' -Provider 'Application Error' -Id 1000 -Time $script:Day.AddHours(9) -Fields $fields
                Get-FakeEvent -Log 'Application' -Provider 'Application Error' -Id 1000 -Time $script:Day.AddHours(10) -Fields $fields
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match '2 x EXAMPLEAPP\.EXE \| example-addin\.dll'
            $text | Should -Match 'EXAMPLEAPP\.EXE crashed 2 times in the module example-addin\.dll: the module is not the program itself'
            $text | Should -Match 'Exception: c0000005'
        }

        It 'does not draw a conclusion from a single crash' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'Application' -Provider 'Application Error' -Id 1000 -Time $script:Day.AddHours(9) -Fields ([ordered]@{ AppName = 'EXAMPLEAPP.EXE'; ModuleName = 'example-addin.dll' })
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match '1 x EXAMPLEAPP\.EXE'
            $text | Should -Not -Match 'crashed'
        }

        It 'names the failed services and sends a spooler failure to runbook 06' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'Service Control Manager' -Id 7031 -Time $script:Day.AddHours(9) -Fields ([ordered]@{ param1 = 'Print Spooler'; param2 = '1' })
                Get-FakeEvent -Log 'System' -Provider 'Service Control Manager' -Id 7009 -Time $script:Day.AddHours(10) -Fields ([ordered]@{ param1 = '30000'; param2 = 'Example Service' })
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match '2 service failure\(s\): Example Service, Print Spooler\.'
            $text | Should -Match 'Service: Example Service \| Timeout \(ms\): 30000'
            $text | Should -Match 'continue with runbook 06'
        }

        It 'reads the service of an event whose fields have no name' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'Service Control Manager' -Id 7034 -Time $script:Day.AddHours(9) -Fields @('Example Service', '2')
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match 'Service: Example Service \| Times: 2'
        }

        It 'treats disk warnings as a failing drive' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'disk' -Id 7 -Time $script:Day.AddHours(9)
                Get-FakeEvent -Log 'System' -Provider 'disk' -Id 153 -Time $script:Day.AddHours(10)
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match '2 disk warning\(s\)'
            $text | Should -Match 'Plan a backup now \(runbook 13\)'
        }

        It 'lists the names behind DNS timeouts and the failed updates' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'Microsoft-Windows-DNS-Client' -Id 1014 -Time $script:Day.AddHours(9) -Fields ([ordered]@{ QueryName = 'intranet.corp.example.com' })
                Get-FakeEvent -Log 'System' -Provider 'Microsoft-Windows-WindowsUpdateClient' -Id 20 -Time $script:Day.AddHours(10) -Fields ([ordered]@{ errorCode = '0x80070005'; updateTitle = 'Example update (KB0000001)' })
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match 'timeout\(s\) \(DNS Client 1014\) for: intranet\.corp\.example\.com'
            $text | Should -Match 'Update: Example update \(KB0000001\) \| Error: 0x80070005'
        }
    }

    Context 'BitLocker' {

        BeforeEach {
            $script:BitLockerLog = 'Microsoft-Windows-BitLocker/BitLocker Management'
        }

        It 'warns about a suspension with no resume event after it' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log $script:BitLockerLog -Provider 'Microsoft-Windows-BitLocker-API' -Id 774 -Time $script:Day.AddHours(8).AddMinutes(30)
                Get-FakeEvent -Log $script:BitLockerLog -Provider 'Microsoft-Windows-BitLocker-API' -Id 773 -Time $script:Day.AddHours(9)
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String -Width 300

            $text | Should -Match 'BitLocker was suspended at 2026-01-05 09:00 and no resume event \(774\) follows'
            $text | Should -Match 'manage-bde -status C:'
        }

        It 'treats a suspension followed by a resume as expected' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log $script:BitLockerLog -Provider 'Microsoft-Windows-BitLocker-API' -Id 773 -Time $script:Day.AddHours(9)
                Get-FakeEvent -Log $script:BitLockerLog -Provider 'Microsoft-Windows-BitLocker-API' -Id 774 -Time $script:Day.AddHours(9).AddMinutes(10)
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String -Width 300

            $text | Should -Match 'BitLocker was suspended 1 time\(s\) and resumed after'
            $text | Should -Not -Match 'no resume event'
        }

        It 'reports a failed recovery key backup' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log $script:BitLockerLog -Provider 'Microsoft-Windows-BitLocker-API' -Id 846 -Time $script:Day.AddHours(9)
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String -Width 300

            $text | Should -Match 'Recovery key backup to Microsoft Entra ID failed'
            $text | Should -Match '1 failed recovery key backup\(s\)'
        }

        It 'shows a startup with a recovery password, its key ID and the reason' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'System' -Provider 'Microsoft-Windows-BitLocker-Driver' -Id 24657 -Time $script:Day.AddHours(9)
                Get-FakeEvent -Log 'System' -Provider 'Microsoft-Windows-BitLocker-Driver' -Id 24652 -Time $script:Day.AddHours(9) -Fields ([ordered]@{ OptionalGUID = '{AAAAAAAA-1111-2222-3333-444444444444}' })
            )
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String -Width 300

            $text | Should -Match 'Key ID: \{AAAAAAAA-1111-2222-3333-444444444444\}'
            $text | Should -Match 'Secure Boot was disabled'
            $text | Should -Match 'Windows started 1 time\(s\) with a BitLocker recovery key'
        }

        It 'says nothing when the computer has no BitLocker log' {
            $script:FakeErrors = @{ 'Microsoft-Windows-BitLocker-API' = 'NoMatchingLogsFound,Microsoft.PowerShell.Commands.GetWinEventCommand' }
            $options = $script:Window
            $text = & $script:Reporter @options | Out-String -Width 300

            $text | Should -Match 'Not read\s+none'
        }
    }

    Context 'Sign-ins (Security log)' {

        It 'says that the Security log needs administrator rights instead of reporting no failure' {
            $script:FakeSecurityDenied = $true
            $options = $script:Window
            $text = & $script:Reporter @options -IncludeSecurity | Out-String

            $text | Should -Match 'Security / Microsoft-Windows-Security-Auditing / 4625, 4740: administrator rights needed'
            $text | Should -Match 'The Security log was not read'
            @($script:FakeQueries | Where-Object { $_ -like 'Security |*' }).Count | Should -Be 0
        }

        It 'escalates failed sign-ins for several account names and names the lockout source' {
            $script:FakeEvents = @(
                foreach ($name in 'user.one', 'user.two', 'admin') {
                    Get-FakeEvent -Log 'Security' -Provider 'Microsoft-Windows-Security-Auditing' -Id 4625 -Time $script:Day.AddHours(9) -Fields ([ordered]@{
                            TargetUserName = $name; Status = '0xc000006d'; SubStatus = '0xc0000064'; LogonType = '3'
                        })
                }
                Get-FakeEvent -Log 'Security' -Provider 'Microsoft-Windows-Security-Auditing' -Id 4740 -Time $script:Day.AddHours(10) -Fields ([ordered]@{ TargetUserName = 'user.one'; TargetDomainName = 'PHONE-EXAMPLE' })
            )
            $options = $script:Window
            $text = & $script:Reporter @options -IncludeSecurity | Out-String

            $text | Should -Match '3 failed sign-in\(s\) for 3 different account names'
            $text | Should -Match 'escalate to the security team'
            $text | Should -Match 'Account user\.one locked out, caller computer PHONE-EXAMPLE'
            $text | Should -Match 'Sub status: 0xc0000064'
        }

        It 'treats a cleared audit log as a security event' {
            $script:FakeEvents = @(
                Get-FakeEvent -Log 'Security' -Provider 'Microsoft-Windows-Eventlog' -Id 1102 -Time $script:Day.AddHours(9)
            )
            $options = $script:Window
            $text = & $script:Reporter @options -IncludeSecurity | Out-String

            $text | Should -Match 'The audit log was cleared \(1102\)'
        }
    }

    Context 'Saved report' {

        It 'saves the same report to -OutputPath' {
            $path = Join-Path -Path $TestDrive -ChildPath 'events.txt'
            $options = $script:Window
            $null = & $script:Reporter @options -OutputPath $path

            Test-Path -LiteralPath $path | Should -BeTrue
            (Get-Content -LiteralPath $path -Raw) | Should -Match 'Event report - .* - 2026-01-05 08:00 to 2026-01-05 11:00'
        }

        It 'writes no file with -WhatIf' {
            $path = Join-Path -Path $TestDrive -ChildPath 'whatif.txt'
            $options = $script:Window
            $null = & $script:Reporter @options -OutputPath $path -WhatIf

            Test-Path -LiteralPath $path | Should -BeFalse
        }
    }
}
