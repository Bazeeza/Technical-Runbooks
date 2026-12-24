<#
.SYNOPSIS
    Reports the BitLocker state of a PC, its key protector IDs, the backup evidence of each recovery
    password and the recoveries at startup with their cause. Read-only, for a ticket.

.DESCRIPTION
    Gathers the checks of runbook 19 (step 6 and the key protectors guide) in one report:

      - Volumes: encryption and protection status of each volume
      - Key protectors: type and ID of each protector and, for each recovery password, the backup
        event (Microsoft Entra ID, AD DS or Microsoft account) that names the same ID
      - Startups with a recovery key, and the reasons that the boot manager logged
      - Suspensions, failed backups and failed rotations
      - What could not be read, and why
      - Findings: what the facts point to, and the step to do next

    The script never reads nor prints a recovery password: only the protector IDs, which are safe to
    write in a ticket. It only reads: it changes nothing on the drive, the TPM or the logs.

    The volumes and the protectors need a console run as administrator. Without it, the report says
    so and still shows the events, which a standard user can read.

.PARAMETER Days
    Number of days of events to read. Default: 30. The backup events are searched in the whole log,
    because a key is often backed up on the day the PC was prepared.

.PARAMETER OutputPath
    Optional. Path of a text file where the same report is saved for the ticket.

.EXAMPLE
    .\Get-BitLockerReport.ps1
    Shows the report on screen, with the events of the last 30 days.

.EXAMPLE
    .\Get-BitLockerReport.ps1 -Days 7 -OutputPath "$env:USERPROFILE\Desktop\bitlocker.txt"
    Shows the events of the last 7 days and saves the report to the desktop.

.NOTES
    Author : bazeeza
    Tested : Windows PowerShell 5.1 on Windows 11
    Source : https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume
             https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-process
             Event IDs and fields: definitions published by the sources Microsoft-Windows-BitLocker-API
             and Microsoft-Windows-BitLocker-Driver on Windows 11 (Get-WinEvent -ListProvider)
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateRange(1, 3650)]
    [int]$Days = 30,

    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

$api = 'Microsoft-Windows-BitLocker-API'
$driver = 'Microsoft-Windows-BitLocker-Driver'
$managementLog = 'Microsoft-Windows-BitLocker/BitLocker Management'
$since = (Get-Date).AddDays(-$Days)
$notRead = New-Object -TypeName System.Collections.Generic.List[string]
$findings = New-Object -TypeName System.Collections.Generic.List[string]

# Why the boot manager could not use the TPM. Both sources can log the same reason.
$reasons = @{
    "$api 521"      = 'The boot measurements (PCRs) did not match'
    "$api 522"      = 'A boot application changed'
    "$api 523"      = 'A boot configuration data setting changed'
    "$api 524"      = 'The TPM storage root key is not compatible with BitLocker'
    "$api 525"      = 'The TPM is disabled'
    "$api 526"      = 'The TPM is not accessible'
    "$api 528"      = 'Boot debugging is enabled'
    "$api 529"      = 'Driver signature enforcement is disabled'
    "$api 530"      = 'Device locked out after too many failed password attempts'
    "$api 531"      = 'Device lockout state could not be validated'
    "$api 532"      = 'The TPM is not present or not recognized'
    "$api 823"      = 'Secure Boot was disabled'
    "$api 824"      = 'The Secure Boot configuration changed'
    "$driver 24603" = 'A boot application changed'
    "$driver 24604" = 'A boot configuration data setting changed'
    "$driver 24627" = 'Boot debugging is enabled'
    "$driver 24633" = 'The TPM is disabled'
    "$driver 24634" = 'The TPM storage root key is not compatible with BitLocker'
    "$driver 24635" = 'The boot measurements (PCRs) did not match'
    "$driver 24636" = 'The TPM did not release the key'
    "$driver 24637" = 'A boot application changed'
    "$driver 24638" = 'The TPM and PIN did not release the key'
    "$driver 24657" = 'Secure Boot was disabled'
    "$driver 24658" = 'The Secure Boot configuration changed'
}
$recoveries = @{
    "$driver 24652" = 'Windows started with a recovery password'
    "$driver 24654" = 'Windows started with a recovery key'
}
$backups = @{
    "$api 784" = 'AD DS'
    "$api 828" = 'Microsoft account'
    "$api 845" = 'Microsoft Entra ID'
}
$changes = @{
    "$api 773" = 'BitLocker suspended'
    "$api 774" = 'BitLocker resumed'
    "$api 785" = 'Recovery password backup to AD DS failed'
    "$api 829" = 'Recovery password backup to the Microsoft account failed'
    "$api 846" = 'Recovery password backup to Microsoft Entra ID failed'
    "$api 858" = 'Recovery password rotation failed'
}

# An ID can be written with or without braces, in upper or lower case, depending on the source
function Get-PlainId { param([string]$Id) $Id.Trim().Trim('{', '}').ToUpperInvariant() }

function Get-EventField {
    param($EventRecord, [string]$Name)
    foreach ($item in @(([xml]$EventRecord.ToXml()).Event.EventData.Data)) {
        if ($null -ne $item -and $item -isnot [string] -and $item.Name -eq $Name) { return ([string]$item.'#text').Trim() }
    }
    ''
}

# Reads the events of a table such as $reasons: one query per source. Returns an array, oldest first.
function Get-KnownEvent {
    param([hashtable]$Table, [string]$Log, $After)
    $found = New-Object -TypeName System.Collections.Generic.List[object]
    foreach ($group in @($Table.Keys | Group-Object -Property { ($_ -split ' ')[0] })) {
        $ids = @($group.Group | ForEach-Object { [int]($_ -split ' ')[1] } | Sort-Object)
        $filter = @{ LogName = $Log; ProviderName = $group.Name; Id = $ids }
        if ($After) { $filter.StartTime = $After }
        try {
            foreach ($record in @(Get-WinEvent -FilterHashtable $filter -ErrorAction Stop)) {
                $found.Add([pscustomobject]@{
                        Time    = $record.TimeCreated
                        Id      = $record.Id
                        Meaning = $Table[('{0} {1}' -f $group.Name, $record.Id)]
                        Record  = $record
                    })
            }
        }
        catch {
            $code = ($_.FullyQualifiedErrorId -split ',')[0]
            # No event, or a PC without this source: an answer, not a failure
            if ($code -notin 'NoMatchingEventsFound', 'NoMatchingProvidersFound') {
                $notRead.Add(('{0} / {1}: {2}' -f $Log, $group.Name, $code))
            }
        }
    }
    , @($found | Sort-Object -Property Time)
}

# --- Volumes and protectors ----------------------------------------------------------------------------
$volumes = @()
$volumesRead = $false
try {
    $volumes = @(Get-BitLockerVolume -ErrorAction Stop)
    $volumesRead = $true
}
catch {
    if ($_.FullyQualifiedErrorId -like 'HRESULT 0x80041003*') {
        $notRead.Add('Volumes and key protectors: administrator rights needed')
        $findings.Add('The volumes were not read: run the console as administrator to see the protection status and the protector IDs.')
    }
    else {
        $notRead.Add(('Volumes and key protectors: {0}' -f ($_.FullyQualifiedErrorId -split ',')[0]))
        $findings.Add('The volumes were not read: check the state with manage-bde -status in a console run as administrator.')
    }
}

# --- Events ----------------------------------------------------------------------------------------------
$backupEvents = Get-KnownEvent -Table $backups -Log $managementLog
$changeEvents = Get-KnownEvent -Table $changes -Log $managementLog -After $since
$recoveryEvents = Get-KnownEvent -Table $recoveries -Log 'System' -After $since
$reasonEvents = Get-KnownEvent -Table $reasons -Log 'System' -After $since

# The latest backup of each protector ID, with the place that received it
$backupById = @{}
foreach ($item in $backupEvents) {
    $id = Get-PlainId (Get-EventField -EventRecord $item.Record -Name 'ProtectorGUID')
    if ($id) { $backupById[$id] = '{0}, {1:yyyy-MM-dd}' -f $item.Meaning, $item.Time }
}

# --- Only the type and the ID of a protector are read: never its RecoveryPassword property ---------------
$protectors = @(foreach ($volume in $volumes) {
        foreach ($protector in @($volume.KeyProtector)) {
            if ($null -eq $protector) { continue }
            $type = [string]$protector.KeyProtectorType
            $id = Get-PlainId ([string]$protector.KeyProtectorId)
            $backup = '-'
            if ($type -eq 'RecoveryPassword') {
                $backup = if ($backupById.ContainsKey($id)) { $backupById[$id] } else { 'no backup event' }
            }
            [pscustomobject]@{ Volume = [string]$volume.MountPoint; Type = $type; Id = $id; Backup = $backup }
        }
    })

# --- Findings: volumes -------------------------------------------------------------------------------------
foreach ($volume in $volumes) {
    $name = [string]$volume.MountPoint
    $status = [string]$volume.VolumeStatus
    $protection = [string]$volume.ProtectionStatus
    $own = @($protectors | Where-Object { $_.Volume -eq $name })
    $passwords = @($own | Where-Object { $_.Type -eq 'RecoveryPassword' })

    if ([string]$volume.LockStatus -eq 'Locked' -or $protection -eq 'Unknown') {
        $findings.Add(('{0} is locked: its status cannot be read until it is unlocked.' -f $name))
        continue
    }
    if ($status -eq 'FullyDecrypted') {
        $findings.Add(('{0} is not encrypted.' -f $name))
        continue
    }
    if ($protection -eq 'Off') {
        if ($status -like 'FullyEncrypted*') {
            $findings.Add(('{0} is encrypted but protection is off: suspended, or never finished. If no work is planned, run Resume-BitLocker -MountPoint {0} (key protectors guide).' -f $name))
        }
        else {
            $findings.Add(('{0} is partly encrypted ({1}) and protection is off: wait for the end of the operation, then check again.' -f $name, $status))
        }
    }
    if ($passwords.Count -eq 0) {
        $findings.Add(('{0} has no recovery password: the help desk has no way back in. Add one and back it up (key protectors guide).' -f $name))
    }
    foreach ($password in @($passwords | Where-Object { $_.Backup -eq 'no backup event' })) {
        $findings.Add(('{0}: no backup event on this PC names the recovery password {1}. The log may have been overwritten: look for this ID in the key location before backing it up again.' -f $name, $password.Id))
    }
}

# --- Findings: recoveries, with the reasons logged within 10 minutes of each ---------------------------------
$recoveryRows = @(foreach ($item in $recoveryEvents) {
        $near = @($reasonEvents | Where-Object { [math]::Abs(($_.Time - $item.Time).TotalMinutes) -le 10 } | ForEach-Object { $_.Meaning } | Sort-Object -Unique)
        [pscustomobject]@{
            Time   = $item.Time
            Id     = $item.Id
            Event  = $item.Meaning
            KeyId  = Get-PlainId (Get-EventField -EventRecord $item.Record -Name 'OptionalGUID')
            Reason = if ($near.Count -gt 0) { $near -join '; ' } else { 'none logged' }
        }
    })
if ($recoveryRows.Count -gt 1) {
    $findings.Add(('{0} startups with a recovery key in {1} days: the cause is still there. Do step 6, then suspend and resume BitLocker to renew the boot measurements.' -f $recoveryRows.Count, $Days))
}
foreach ($keyId in @($recoveryRows | Where-Object { $_.Id -eq 24652 -and $_.KeyId } | ForEach-Object { $_.KeyId } | Sort-Object -Unique)) {
    if (-not $volumesRead) {
        $findings.Add(('The recovery password {0} was used: check that it was replaced (step 7).' -f $keyId))
    }
    elseif (@($protectors | Where-Object { $_.Id -eq $keyId }).Count -gt 0) {
        $findings.Add(('The recovery password {0} was used and still unlocks the drive: replace it (step 7).' -f $keyId))
    }
    else {
        $findings.Add(('The recovery password {0} was used and is no longer on the drive: already replaced.' -f $keyId))
    }
}

# --- Findings: suspensions and failed backups ------------------------------------------------------------------
$suspended = @($changeEvents | Where-Object { $_.Id -eq 773 })
if ($suspended.Count -gt 0) {
    $last = $suspended[-1].Time
    if (@($changeEvents | Where-Object { $_.Id -eq 774 -and $_.Time -ge $last }).Count -eq 0) {
        $findings.Add(('BitLocker was suspended at {0:yyyy-MM-dd HH:mm} and no resume event follows: check that protection is on.' -f $last))
    }
}
$failed = @($changeEvents | Where-Object { $_.Id -in 785, 829, 846, 858 })
if ($failed.Count -gt 0) {
    $findings.Add(('{0} failed backup or rotation event(s): the key location may not hold the current key. Compare the IDs above with it.' -f $failed.Count))
}
if ($findings.Count -eq 0) { $findings.Add('Nothing to correct in what was read. Still compare each recovery password ID with the key location.') }

# --- Report ------------------------------------------------------------------------------------------------------
$report = New-Object -TypeName System.Text.StringBuilder
function Add-Section {
    param([string]$Title, [object[]]$Rows, [string]$Empty = 'none')
    [void]$report.AppendLine('')
    [void]$report.AppendLine($Title)
    if (@($Rows).Count -eq 0) { [void]$report.AppendLine(('  {0}' -f $Empty)) }
    else { [void]$report.AppendLine(($Rows | Format-Table -AutoSize -Wrap | Out-String -Width 220).Trim()) }
}
$time = @{ Name = 'Time'; Expression = { $_.Time.ToString('yyyy-MM-dd HH:mm') } }
$emptyVolumes = if ($volumesRead) { 'none' } else { 'not read' }

[void]$report.AppendLine(('BitLocker report - {0} - {1:yyyy-MM-dd HH:mm} - events of the last {2} day(s)' -f [Environment]::MachineName, (Get-Date), $Days))
Add-Section 'Volumes' @($volumes | Select-Object -Property MountPoint, VolumeType, VolumeStatus, ProtectionStatus, EncryptionPercentage, EncryptionMethod) $emptyVolumes
Add-Section 'Key protectors (IDs only, never the passwords)' $protectors $emptyVolumes
Add-Section 'Startups with a recovery key' @($recoveryRows | Select-Object -Property $time, Id, Event, KeyId, Reason)
Add-Section 'Reasons logged at startup' @($reasonEvents | Select-Object -Property $time, Id, Meaning)
Add-Section 'Suspensions, failed backups and rotations' @($changeEvents | Select-Object -Property $time, Id, Meaning)
[void]$report.AppendLine('')
[void]$report.AppendLine('Not read')
if ($notRead.Count -eq 0) { [void]$report.AppendLine('  none') }
foreach ($line in $notRead) { [void]$report.AppendLine(('  - {0}' -f $line)) }
[void]$report.AppendLine('')
[void]$report.AppendLine('Findings')
foreach ($finding in $findings) { [void]$report.AppendLine(('  - {0}' -f $finding)) }

$text = $report.ToString()
Write-Output $text

if ($OutputPath -and $PSCmdlet.ShouldProcess($OutputPath, 'Save the BitLocker report')) {
    Set-Content -LiteralPath $OutputPath -Value $text -Encoding UTF8
    Write-Output ('Report saved to {0}' -f $OutputPath)
}
