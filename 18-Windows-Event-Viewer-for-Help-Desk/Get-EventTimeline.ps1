<#
.SYNOPSIS
    Collects, for a time window, the events of the runbook 18 tables and prints a read-only timeline
    for a ticket.

.DESCRIPTION
    Runs steps 1 to 5 of runbook 18 from a terminal and prints one report:

      - Timeline: every matching event in time order, with its log, source, ID, meaning and the
        fields that matter (stop code, process that asked for a restart, faulting module, service)
      - Program crashes grouped by program and faulting module
      - Queries that could not be read, and why
      - Findings: what the events point to, and the guide or runbook to read next

    Each query names the source and the event ID together, because the same ID can mean different
    things for two different sources. The events are those of the common event IDs guide:
    restarts, program crashes, services, disks, network, Windows Update, BitLocker recoveries,
    suspensions and failed recovery key backups (runbook 19) and, with -IncludeSecurity, sign-ins.

    The script only reads the logs: it changes nothing, and it never clears a log. The report
    contains computer names, account names and file paths: treat it as internal ticket data.

.PARAMETER Start
    Start of the time window. Default: 24 hours ago.

.PARAMETER End
    End of the time window. Default: now.

.PARAMETER IncludeSecurity
    Also reads the sign-in events of the Security log (4625, 4740 and 1102). Needs a console run as
    administrator; without it, the report says that the Security log was not read.

.PARAMETER MaxEvents
    Highest number of events read per query. Default: 500. The report says when a query reaches it.

.PARAMETER OutputPath
    Optional. Path of a text file where the same report is saved for the ticket.

.EXAMPLE
    .\Get-EventTimeline.ps1
    Shows the events of the last 24 hours on screen.

.EXAMPLE
    .\Get-EventTimeline.ps1 -Start '2026-01-05 09:00' -End '2026-01-05 10:00' -OutputPath "$env:USERPROFILE\Desktop\events.txt"
    Shows the events between 9:00 and 10:00 on 5 January 2026 and saves the report to the desktop.

.NOTES
    Author : bazeeza
    Tested : Windows PowerShell 5.1 on Windows 11
    Source : https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent
             https://learn.microsoft.com/en-us/powershell/scripting/samples/creating-get-winevent-queries-with-filterhashtable
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [datetime]$Start = (Get-Date).AddHours(-24),

    [datetime]$End = (Get-Date),

    [switch]$IncludeSecurity,

    [ValidateRange(1, 100000)]
    [int]$MaxEvents = 500,

    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

if ($Start -ge $End) {
    throw ('The start of the window ({0:yyyy-MM-dd HH:mm}) must be before its end ({1:yyyy-MM-dd HH:mm}).' -f $Start, $End)
}

# --- Queries: one source per query, with the IDs of the common event IDs guide ---------------------
$queries = @(
    @{ Area = 'Restart'; Log = 'System'; Provider = 'Microsoft-Windows-Kernel-Power'; Ids = 41 }
    @{ Area = 'Restart'; Log = 'System'; Provider = 'EventLog'; Ids = 6005, 6006, 6008 }
    @{ Area = 'Restart'; Log = 'System'; Provider = 'User32'; Ids = 1074 }
    @{ Area = 'Restart'; Log = 'System'; Provider = 'Microsoft-Windows-WER-SystemErrorReporting'; Ids = 1001 }
    @{ Area = 'Crash'; Log = 'Application'; Provider = 'Application Error'; Ids = 1000 }
    @{ Area = 'Crash'; Log = 'Application'; Provider = 'Application Hang'; Ids = 1002 }
    @{ Area = 'Service'; Log = 'System'; Provider = 'Service Control Manager'; Ids = 7000, 7009, 7031, 7034 }
    @{ Area = 'Disk'; Log = 'System'; Provider = 'disk'; Ids = 7, 51, 153 }
    @{ Area = 'Network'; Log = 'System'; Provider = 'Tcpip'; Ids = 4199 }
    @{ Area = 'Network'; Log = 'System'; Provider = 'Microsoft-Windows-DNS-Client'; Ids = 1014 }
    @{ Area = 'Update'; Log = 'System'; Provider = 'Microsoft-Windows-WindowsUpdateClient'; Ids = 20 }
    # Startups with a recovery key, and why the boot manager could not use the TPM (runbook 19)
    @{ Area = 'BitLocker'; Log = 'System'; Provider = 'Microsoft-Windows-BitLocker-Driver'; Ids = 24635, 24637, 24652, 24654, 24657, 24658 }
    # Optional: a computer without BitLocker may not have this log, which is then not reported
    @{ Area = 'BitLocker'; Log = 'Microsoft-Windows-BitLocker/BitLocker Management'; Provider = 'Microsoft-Windows-BitLocker-API'; Ids = 773, 774, 785, 829, 846; Optional = $true }
)
if ($IncludeSecurity) {
    $queries += @{ Area = 'Sign-in'; Log = 'Security'; Provider = 'Microsoft-Windows-Security-Auditing'; Ids = 4625, 4740 }
    $queries += @{ Area = 'Sign-in'; Log = 'Security'; Provider = 'Microsoft-Windows-Eventlog'; Ids = 1102 }
}

$meanings = @{
    'Microsoft-Windows-Kernel-Power 41'              = 'Restart without a clean shutdown'
    'EventLog 6005'                                  = 'Event log service started (boot)'
    'EventLog 6006'                                  = 'Event log service stopped (clean shutdown)'
    'EventLog 6008'                                  = 'The previous shutdown was unexpected'
    'User32 1074'                                    = 'Planned restart or shutdown'
    'Microsoft-Windows-WER-SystemErrorReporting 1001' = 'Restart after a blue screen'
    'Application Error 1000'                         = 'Program crash'
    'Application Hang 1002'                          = 'Program stopped responding and was closed'
    'Service Control Manager 7000'                   = 'Service failed to start'
    'Service Control Manager 7009'                   = 'Service did not answer in time during its start'
    'Service Control Manager 7031'                   = 'Service stopped unexpectedly, recovery action applied'
    'Service Control Manager 7034'                   = 'Service stopped unexpectedly'
    'disk 7'                                         = 'Bad block on the device'
    'disk 51'                                        = 'Error during a paging operation'
    'disk 153'                                       = 'Input/output operation retried'
    'Tcpip 4199'                                     = 'IP address conflict'
    'Microsoft-Windows-DNS-Client 1014'              = 'Name resolution timed out'
    'Microsoft-Windows-WindowsUpdateClient 20'       = 'Update failed to install'
    'Microsoft-Windows-BitLocker-Driver 24635'       = 'BitLocker: the boot measurements did not match'
    'Microsoft-Windows-BitLocker-Driver 24637'       = 'BitLocker: a boot application changed'
    'Microsoft-Windows-BitLocker-Driver 24652'       = 'Windows started with a BitLocker recovery password'
    'Microsoft-Windows-BitLocker-Driver 24654'       = 'Windows started with a BitLocker recovery key'
    'Microsoft-Windows-BitLocker-Driver 24657'       = 'BitLocker: Secure Boot was disabled'
    'Microsoft-Windows-BitLocker-Driver 24658'       = 'BitLocker: the Secure Boot configuration changed'
    'Microsoft-Windows-BitLocker-API 773'            = 'BitLocker suspended'
    'Microsoft-Windows-BitLocker-API 774'            = 'BitLocker resumed'
    'Microsoft-Windows-BitLocker-API 785'            = 'Recovery key backup to AD DS failed'
    'Microsoft-Windows-BitLocker-API 829'            = 'Recovery key backup to the Microsoft account failed'
    'Microsoft-Windows-BitLocker-API 846'            = 'Recovery key backup to Microsoft Entra ID failed'
    'Microsoft-Windows-Security-Auditing 4625'       = 'Sign-in failed'
    'Microsoft-Windows-Security-Auditing 4740'       = 'Account locked out'
    'Microsoft-Windows-Eventlog 1102'                = 'Audit log cleared'
}

# Reads the EventData fields of an event from its XML: by name, or by position for the older
# sources whose fields have no name (Service Control Manager, EventLog)
function Get-EventData {
    param($EventRecord)
    $list = New-Object -TypeName System.Collections.Generic.List[object]
    try {
        $data = ([xml]$EventRecord.ToXml()).Event.EventData.Data
        foreach ($item in @($data)) {
            if ($null -eq $item) { continue }
            if ($item -is [string]) { $list.Add([pscustomobject]@{ Name = ''; Value = $item }) }
            else { $list.Add([pscustomobject]@{ Name = [string]$item.Name; Value = [string]$item.'#text' }) }
        }
    }
    catch {
        Write-Verbose ('Event {0} has no readable XML: {1}' -f $EventRecord.Id, $_.Exception.Message)
    }
    , $list.ToArray()
}

function Get-Field {
    param([object[]]$Data, [string]$Name, [int]$Index = -1)
    if ($Name) {
        $match = @($Data | Where-Object { $_.Name -eq $Name } | Select-Object -First 1)
        if ($match.Count -gt 0) { return ([string]$match[0].Value).Trim() }
    }
    if ($Index -ge 0 -and $Index -lt @($Data).Count) {
        # Older sources write dates with invisible direction marks: they are removed for the ticket
        return (([string]$Data[$Index].Value) -replace '[\u200E\u200F]', '').Trim()
    }
    ''
}

# The detail of each event: only the fields that the common event IDs guide says to read
function Get-EventDetail {
    param([string]$Key, [object[]]$Data)
    switch ($Key) {
        'Microsoft-Windows-Kernel-Power 41' {
            $code = Get-Field $Data 'BugcheckCode'
            # Microsoft's Event ID 41 article: a PowerButtonTimestamp other than 0 means the power
            # button was pressed and held
            $button = Get-Field $Data 'PowerButtonTimestamp'
            $held = if ($button -and $button -ne '0') { ' | power button held' } else { '' }
            $number = [uint64]0
            if ($code -and [uint64]::TryParse($code, [ref]$number) -and $number -ne 0) { return ('BugcheckCode 0x{0:X}: blue screen{1}' -f $number, $held) }
            if ($code) { return ('BugcheckCode 0: no stop code{0}' -f $held) }
            return $held.TrimStart(' |')
        }
        'EventLog 6008' {
            $time = Get-Field $Data '' 0
            $day = Get-Field $Data '' 1
            if ($day -or $time) { return ('Previous shutdown: {0} {1}' -f $day, $time).Trim() }
            return ''
        }
        'User32 1074' {
            return ('Process: {0} | Type: {1} | Reason: {2}' -f (Get-Field $Data 'param1' 0), (Get-Field $Data 'param5' 4), (Get-Field $Data 'param3' 2))
        }
        'Microsoft-Windows-WER-SystemErrorReporting 1001' { return ('Stop code: {0}' -f (Get-Field $Data 'param1' 0)) }
        'Application Error 1000' {
            return ('Program: {0} | Module: {1} | Exception: {2}' -f (Get-Field $Data 'AppName' 0), (Get-Field $Data 'ModuleName' 3), (Get-Field $Data 'ExceptionCode' 6))
        }
        'Application Hang 1002' { return ('Program: {0}' -f (Get-Field $Data 'AppName' 0)) }
        'Service Control Manager 7000' { return ('Service: {0} | Error: {1}' -f (Get-Field $Data 'param1' 0), (Get-Field $Data 'param2' 1)) }
        # In the message of 7009, the first value is the timeout and the second the service
        'Service Control Manager 7009' { return ('Service: {0} | Timeout (ms): {1}' -f (Get-Field $Data 'param2' 1), (Get-Field $Data 'param1' 0)) }
        'Service Control Manager 7031' { return ('Service: {0} | Times: {1}' -f (Get-Field $Data 'param1' 0), (Get-Field $Data 'param2' 1)) }
        'Service Control Manager 7034' { return ('Service: {0} | Times: {1}' -f (Get-Field $Data 'param1' 0), (Get-Field $Data 'param2' 1)) }
        'Microsoft-Windows-DNS-Client 1014' { return ('Name: {0}' -f (Get-Field $Data 'QueryName' 0)) }
        'Microsoft-Windows-WindowsUpdateClient 20' { return ('Update: {0} | Error: {1}' -f (Get-Field $Data 'updateTitle' 1), (Get-Field $Data 'errorCode' 0)) }
        { $_ -in 'Microsoft-Windows-BitLocker-Driver 24652', 'Microsoft-Windows-BitLocker-Driver 24654' } { return ('Key ID: {0}' -f (Get-Field $Data 'OptionalGUID')) }
        'Microsoft-Windows-Security-Auditing 4625' {
            return ('Account: {0} | Logon type: {1} | Status: {2} | Sub status: {3}' -f (Get-Field $Data 'TargetUserName'), (Get-Field $Data 'LogonType'), (Get-Field $Data 'Status'), (Get-Field $Data 'SubStatus'))
        }
        'Microsoft-Windows-Security-Auditing 4740' {
            return ('Account: {0} | Caller computer: {1}' -f (Get-Field $Data 'TargetUserName'), (Get-Field $Data 'TargetDomainName'))
        }
        default { return '' }
    }
}

# --- Security log access ----------------------------------------------------------------------------
# Without administrator rights, -FilterHashtable on the Security log answers "No events were found"
# instead of "access denied". A direct read of the log tells the two cases apart.
$securityReadable = $true
if ($IncludeSecurity) {
    try {
        $null = Get-WinEvent -LogName 'Security' -MaxEvents 1 -ErrorAction Stop
    }
    catch {
        if ($_.FullyQualifiedErrorId -like 'System.UnauthorizedAccessException*' -or $_.Exception -is [System.UnauthorizedAccessException]) {
            $securityReadable = $false
        }
    }
}

# --- Read the events ---------------------------------------------------------------------------------
$events = New-Object -TypeName System.Collections.Generic.List[object]
$notRead = New-Object -TypeName System.Collections.Generic.List[string]
$limitReached = New-Object -TypeName System.Collections.Generic.List[string]

foreach ($query in $queries) {
    $label = '{0} / {1} / {2}' -f $query.Log, $query.Provider, ($query.Ids -join ', ')
    if ($query.Log -eq 'Security' -and -not $securityReadable) {
        $notRead.Add(('{0}: administrator rights needed' -f $label))
        continue
    }
    $filter = @{ LogName = $query.Log; ProviderName = $query.Provider; Id = $query.Ids; StartTime = $Start; EndTime = $End }
    $found = @()
    try {
        $found = @(Get-WinEvent -FilterHashtable $filter -MaxEvents $MaxEvents -ErrorAction Stop)
    }
    catch {
        $code = ($_.FullyQualifiedErrorId -split ',')[0]
        switch ($code) {
            # No event in the window is an answer, not a failure
            'NoMatchingEventsFound'    { }
            # The source is not installed on this computer: nothing to read
            'NoMatchingProvidersFound' { }
            'NoMatchingLogsFound'      { if (-not $query.Optional) { $notRead.Add(('{0}: the log does not exist on this computer' -f $label)) } }
            default                    { $notRead.Add(('{0}: {1}' -f $label, $code)) }
        }
    }
    if ($found.Count -ge $MaxEvents) { $limitReached.Add($label) }

    foreach ($record in $found) {
        $key = '{0} {1}' -f $record.ProviderName, $record.Id
        $data = Get-EventData -EventRecord $record
        $events.Add([pscustomobject]@{
            Time     = $record.TimeCreated
            Log      = $query.Log
            Area     = $query.Area
            Source   = $record.ProviderName
            Id       = $record.Id
            Meaning  = $meanings[$key]
            Detail   = Get-EventDetail -Key $key -Data $data
            # Kept for the findings, not printed
            Key      = $key
            Data     = $data
        })
    }
}

$timeline = @($events | Sort-Object -Property Time)

# --- Findings ------------------------------------------------------------------------------------------
$findings = New-Object -TypeName System.Collections.Generic.List[string]
# Always returns an array: in Windows PowerShell 5.1, a single [pscustomobject] has no Count
function Get-ByKey { param([string]$Key) , @($timeline | Where-Object { $_.Key -eq $Key }) }

$unclean = Get-ByKey 'Microsoft-Windows-Kernel-Power 41'
if ($unclean.Count -gt 0) {
    $stops = @($unclean | Where-Object { $_.Detail -like '*blue screen*' })
    $findings.Add(('{0} restart(s) without a clean shutdown (Kernel-Power 41).' -f $unclean.Count))
    if ($stops.Count -gt 0) {
        $findings.Add(('{0} of them with a stop code: blue screen. Give the stop code in the ticket, with the BugCheck 1001 event.' -f $stops.Count))
    }
    if ($stops.Count -lt $unclean.Count) {
        $findings.Add('BugcheckCode 0 or missing: a freeze, a power problem or a forced power off. Read Microsoft''s Event ID 41 article before replacing hardware.')
    }
    $buttons = @($unclean | Where-Object { $_.Detail -like '*power button held*' })
    if ($buttons.Count -gt 0) {
        $findings.Add(('{0} of them after the power button was pressed and held (PowerButtonTimestamp): ask the user why the PC was turned off this way.' -f $buttons.Count))
    }
}
$planned = Get-ByKey 'User32 1074'
if ($planned.Count -gt 0) {
    $processes = @($planned | ForEach-Object { Get-Field $_.Data 'param1' 0 } | Where-Object { $_ } | Sort-Object -Unique)
    $findings.Add(('{0} planned restart(s) or shutdown(s) (User32 1074), asked by: {1}. A policy question, not a fault.' -f $planned.Count, ($processes -join ', ')))
}

$crashGroups = @((Get-ByKey 'Application Error 1000') | Group-Object -Property { '{0} | {1}' -f (Get-Field $_.Data 'AppName' 0), (Get-Field $_.Data 'ModuleName' 3) } |
    Sort-Object -Property Count -Descending)
foreach ($group in $crashGroups) {
    $first = $group.Group[0]
    $app = Get-Field $first.Data 'AppName' 0
    $module = Get-Field $first.Data 'ModuleName' 3
    if ($group.Count -ge 2 -and $module -and $module -ne $app) {
        $findings.Add(('{0} crashed {1} times in the module {2}: the module is not the program itself, suspect an add-in or a driver.' -f $app, $group.Count, $module))
    }
    elseif ($group.Count -ge 2) {
        $findings.Add(('{0} crashed {1} times in its own code: give the program version and the exception code in the ticket.' -f $app, $group.Count))
    }
}
$hangs = Get-ByKey 'Application Hang 1002'
if ($hangs.Count -gt 0) {
    $names = @($hangs | ForEach-Object { Get-Field $_.Data 'AppName' 0 } | Where-Object { $_ } | Sort-Object -Unique)
    $findings.Add(('{0} program(s) stopped responding and were closed (Application Hang 1002): {1}.' -f $hangs.Count, ($names -join ', ')))
}

$services = @($timeline | Where-Object { $_.Area -eq 'Service' })
if ($services.Count -gt 0) {
    $names = @($services | ForEach-Object { ($_.Detail -split '\|')[0] -replace '^Service:\s*', '' } | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Sort-Object -Unique)
    $findings.Add(('{0} service failure(s): {1}.' -f $services.Count, ($names -join ', ')))
    if (@($names | Where-Object { $_ -match 'Spooler' }).Count -gt 0) {
        $findings.Add('The print spooler failed: continue with runbook 06, Printer Troubleshooting.')
    }
}

$disks = @($timeline | Where-Object { $_.Area -eq 'Disk' })
if ($disks.Count -gt 0) {
    $findings.Add(('{0} disk warning(s) (disk 7, 51 or 153): a failing drive. Plan a backup now (runbook 13) and escalate.' -f $disks.Count))
}
if ((Get-ByKey 'Tcpip 4199').Count -gt 0) {
    $findings.Add('IP address conflict (Tcpip 4199): another device answers for this address. Escalate with the MAC address of the message (runbook 16).')
}
$dns = Get-ByKey 'Microsoft-Windows-DNS-Client 1014'
if ($dns.Count -gt 0) {
    $names = @($dns | ForEach-Object { Get-Field $_.Data 'QueryName' 0 } | Where-Object { $_ } | Sort-Object -Unique)
    $findings.Add(('{0} name resolution timeout(s) (DNS Client 1014) for: {1}. Test resolution as in runbook 16, step 5.' -f $dns.Count, ($names -join ', ')))
}
$updates = Get-ByKey 'Microsoft-Windows-WindowsUpdateClient 20'
if ($updates.Count -gt 0) {
    $titles = @($updates | ForEach-Object { Get-Field $_.Data 'updateTitle' 1 } | Where-Object { $_ } | Sort-Object -Unique)
    $findings.Add(('{0} failed update installation(s) (Windows Update 20): {1}.' -f $updates.Count, ($titles -join '; ')))
}

$recovered = @($timeline | Where-Object { $_.Key -in 'Microsoft-Windows-BitLocker-Driver 24652', 'Microsoft-Windows-BitLocker-Driver 24654' })
if ($recovered.Count -gt 0) {
    $findings.Add(('Windows started {0} time(s) with a BitLocker recovery key: find the cause and replace the key that was used (runbook 19, steps 6 and 7).' -f $recovered.Count))
}
$suspended = Get-ByKey 'Microsoft-Windows-BitLocker-API 773'
if ($suspended.Count -gt 0) {
    $lastSuspend = $suspended[-1].Time
    $resumedAfter = @((Get-ByKey 'Microsoft-Windows-BitLocker-API 774') | Where-Object { $_.Time -ge $lastSuspend })
    if ($resumedAfter.Count -eq 0) {
        $findings.Add(('BitLocker was suspended at {0:yyyy-MM-dd HH:mm} and no resume event (774) follows in this window: check that protection is on with manage-bde -status C: (runbook 19, step 6).' -f $lastSuspend))
    }
    else {
        $findings.Add(('BitLocker was suspended {0} time(s) and resumed after: expected around firmware and system updates.' -f $suspended.Count))
    }
}
$backupFailures = @($timeline | Where-Object { $_.Key -in 'Microsoft-Windows-BitLocker-API 785', 'Microsoft-Windows-BitLocker-API 829', 'Microsoft-Windows-BitLocker-API 846' })
if ($backupFailures.Count -gt 0) {
    $findings.Add(('{0} failed recovery key backup(s) (BitLocker 785, 829 or 846): the key may be missing from the key location. Check it with the key protectors guide of runbook 19.' -f $backupFailures.Count))
}

$failures = Get-ByKey 'Microsoft-Windows-Security-Auditing 4625'
if ($failures.Count -gt 0) {
    $accounts = @($failures | ForEach-Object { Get-Field $_.Data 'TargetUserName' } | Where-Object { $_ } | Sort-Object -Unique)
    if ($accounts.Count -gt 1) {
        $findings.Add(('{0} failed sign-in(s) for {1} different account names: if they are not users of this PC, copy the events into the ticket and escalate to the security team.' -f $failures.Count, $accounts.Count))
    }
    else {
        $findings.Add(('{0} failed sign-in(s) for one account: read the sub status (wrong password, unknown name, locked account).' -f $failures.Count))
    }
}
foreach ($lockout in (Get-ByKey 'Microsoft-Windows-Security-Auditing 4740')) {
    $findings.Add(('Account {0} locked out, caller computer {1}: the device that sent the bad passwords.' -f (Get-Field $lockout.Data 'TargetUserName'), (Get-Field $lockout.Data 'TargetDomainName')))
}
if ((Get-ByKey 'Microsoft-Windows-Eventlog 1102').Count -gt 0) {
    $findings.Add('The audit log was cleared (1102): treat it as a security event and escalate.')
}

if ($IncludeSecurity -and -not $securityReadable) {
    $findings.Add('The Security log was not read: run the console as administrator for the sign-in events, or escalate.')
}
foreach ($label in $limitReached) {
    $findings.Add(('The limit of {0} events was reached for {1}: narrow the time window.' -f $MaxEvents, $label))
}
if ($timeline.Count -eq 0) {
    $findings.Add('No event of the runbook 18 tables in this window. Check the time of the symptom (step 1), widen the window, or look at Administrative Events (step 2).')
}

# --- Report --------------------------------------------------------------------------------------------
$report = New-Object -TypeName System.Text.StringBuilder
[void]$report.AppendLine(('Event report - {0} - {1:yyyy-MM-dd HH:mm} to {2:yyyy-MM-dd HH:mm}' -f [Environment]::MachineName, $Start, $End))
[void]$report.AppendLine('')
[void]$report.AppendLine('Timeline')
if ($timeline.Count -eq 0) { [void]$report.AppendLine('  none') }
else {
    $rows = $timeline | Select-Object -Property @{ Name = 'Time'; Expression = { $_.Time.ToString('yyyy-MM-dd HH:mm:ss') } }, Log, Source, Id, Meaning, Detail
    [void]$report.AppendLine(($rows | Format-Table -AutoSize -Wrap | Out-String -Width 250).Trim())
}
[void]$report.AppendLine('')
[void]$report.AppendLine('Program crashes by program and module')
if ($crashGroups.Count -eq 0) { [void]$report.AppendLine('  none') }
foreach ($group in $crashGroups) { [void]$report.AppendLine(('  {0,3} x {1}' -f $group.Count, $group.Name)) }
[void]$report.AppendLine('')
[void]$report.AppendLine('Not read')
if ($notRead.Count -eq 0) { [void]$report.AppendLine('  none') }
foreach ($line in $notRead) { [void]$report.AppendLine(('  - {0}' -f $line)) }
[void]$report.AppendLine('')
[void]$report.AppendLine('Findings')
foreach ($finding in $findings) { [void]$report.AppendLine(('  - {0}' -f $finding)) }

$text = $report.ToString()
Write-Output $text

if ($OutputPath -and $PSCmdlet.ShouldProcess($OutputPath, 'Save the event report')) {
    Set-Content -LiteralPath $OutputPath -Value $text -Encoding UTF8
    Write-Output ('Report saved to {0}' -f $OutputPath)
}
