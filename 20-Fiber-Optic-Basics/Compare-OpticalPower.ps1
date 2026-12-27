<#
.SYNOPSIS
    Compares the optical power read on the two ends of a fiber link and gives the loss and a verdict
    for each fiber. Offline: it reads two text files.

.DESCRIPTION
    Does the arithmetic of the optical readings guide of runbook 20 on text that the technician has
    already copied from the two switches ("show interfaces <port> transceiver detail"). The script
    never connects to a switch. It returns one object per direction, so two for a duplex link:

      - Loss: Tx power of one end minus Rx power of the other end
      - Margin: Rx power minus the low warning threshold of the receiving transceiver
      - Verdict: the first problem found, or OK

    A file may contain a whole session capture: only the transmit and receive power tables are read,
    with or without the Lane column. The readings of a transceiver are less precise than a power
    meter: use the result to decide where to look, not to certify a link.

    The output of a switch can contain internal names: treat the files as internal ticket data.

.PARAMETER LocalPath
    Text file with the output of the first switch.

.PARAMETER RemotePath
    Text file with the output of the switch at the other end of the fiber.

.PARAMETER LocalPort
    Port on the first switch, short or long name (Te1/1/1 or TenGigabitEthernet1/1/1). Optional when
    the file lists only one port.

.PARAMETER RemotePort
    Port on the other switch. Optional when the file lists only one port.

.PARAMETER MaxLossDb
    Optional. Loss budget of the link in dB, for example the LossBudgetDb of Get-FiberLossBudget.ps1.

.EXAMPLE
    .\Compare-OpticalPower.ps1 -LocalPath .\switch-a.txt -RemotePath .\switch-b.txt
    Compares the only port of each file.

.EXAMPLE
    .\Compare-OpticalPower.ps1 -LocalPath .\switch-a.txt -RemotePath .\switch-b.txt -LocalPort Te1/1/1 -RemotePort Te1/1/4 -MaxLossDb 2.03
    Compares the two ends of the uplink, and the loss of each fiber with a budget of 2.03 dB.

.NOTES
    Author : bazeeza
    Tested : Windows PowerShell 5.1 on Windows 11, with Pester tests on made-up sample text
    Source : https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/command_reference/b_179_9300_cr/interface_and_hardware_commands.html
             https://www.cisco.com/c/en/us/support/docs/ios-nx-os-software/ios-xe-17/226619-troubleshoot-transceivers-in-cisco-ios.html
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$LocalPath,

    [Parameter(Mandatory = $true)]
    [string]$RemotePath,

    [string]$LocalPort,

    [string]$RemotePort,

    [ValidateRange(0, 100)]
    [Nullable[decimal]]$MaxLossDb
)

$ErrorActionPreference = 'Stop'

# Limits chosen for this script. A receiver without light reads about -40 dBm. A small gain is only
# the imprecision of the transceivers; a large one means that the two ports do not face each other.
$noLightDbm = -35
$gainLimitDb = 3

# Short, lower-case key of a port name: TenGigabitEthernet1/1/1 and Te1/1/1 give te1/1/1
function ConvertTo-PortKey {
    param([string]$Name)
    $clean = $Name.Trim().ToLowerInvariant()
    if ($clean -match '^([a-z-]+)\s*([0-9/.:]+)$') {
        return ($Matches[1].Substring(0, [Math]::Min(2, $Matches[1].Length)) + $Matches[2])
    }
    return $clean
}

# "-2.5" gives a number, "N/A" gives null. The switch always writes a point as decimal separator.
function ConvertTo-Reading {
    param([string]$Text)
    if ($Text -eq 'N/A') { return $null }
    return [decimal]::Parse($Text, [cultureinfo]::InvariantCulture)
}

# Reads the power tables of a file and returns one object per table row
function Read-PowerTable {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw ('File not found: {0}' -f $Path) }
    $table = $null
    foreach ($line in (Get-Content -LiteralPath $Path)) {
        if ($line -match 'Transmit Power') { $table = 'Tx'; continue }
        if ($line -match 'Receive Power') { $table = 'Rx'; continue }
        if ($line -match 'Temperature|Voltage|Current') { $table = $null; continue }
        if (-not $table -or $line -notmatch '^\s*([A-Za-z-]+\d+(?:/\d+)*)\s+(.+?)\s*$') { continue }
        $port = $Matches[1]

        # Raw readouts in parentheses are dropped, and an alarm flag is separated from its value
        $rest = $Matches[2] -replace '\([^)]*\)', ' ' -replace '(?<=[0-9A])(\+\+|--|\+|-)(?=\s|$)', ' $1'
        $words = @($rest -split '\s+' | Where-Object { $_ })
        $flag = @($words | Where-Object { $_ -match '^(\+\+|--|\+|-)$' }) -join ''
        $values = @($words | Where-Object { $_ -notmatch '^(\+\+|--|\+|-)$' })

        # Value and four thresholds, after an optional lane
        if ($values.Count -lt 5 -or $values.Count -gt 6) { continue }
        if (@($values | Where-Object { $_ -notmatch '^(N/A|-?\d+(\.\d+)?)$' }).Count -gt 0) { continue }
        $n = $values.Count
        [pscustomobject]@{
            Key = ConvertTo-PortKey -Name $port; Port = $port; Table = $table; Flag = $flag
            Value = ConvertTo-Reading -Text $values[$n - 5]
            HighAlarm = ConvertTo-Reading -Text $values[$n - 4]
            HighWarning = ConvertTo-Reading -Text $values[$n - 3]
            LowWarning = ConvertTo-Reading -Text $values[$n - 2]
            LowAlarm = ConvertTo-Reading -Text $values[$n - 1]
        }
    }
}

# Returns the Tx and Rx rows of the port asked for, or of the only port of the file
function Get-PortReading {
    param([string]$Path, [string]$Name, [string]$Side)
    $rows = @(Read-PowerTable -Path $Path)
    if ($rows.Count -eq 0) {
        throw ('No power table in the {0} file: copy the output of show interfaces <port> transceiver detail.' -f $Side)
    }
    $keys = @($rows | ForEach-Object { $_.Key } | Select-Object -Unique)
    if ($Name) { $key = ConvertTo-PortKey -Name $Name }
    elseif ($keys.Count -eq 1) { $key = $keys[0] }
    else { throw ('The {0} file lists several ports ({1}): choose one with -{0}Port.' -f $Side, ($keys -join ', ')) }

    $tx = @($rows | Where-Object { $_.Key -eq $key -and $_.Table -eq 'Tx' })
    $rx = @($rows | Where-Object { $_.Key -eq $key -and $_.Table -eq 'Rx' })
    if ($tx.Count -eq 0 -or $rx.Count -eq 0) {
        throw ('No Tx and Rx power for {0} in the {1} file. Ports in the file: {2}' -f $key, $Side, ($keys -join ', '))
    }
    if ($tx.Count -gt 1 -or $rx.Count -gt 1) {
        throw ('{0} has several rows in the {1} file: keep one capture per file. Transceivers with several lanes are not supported.' -f $key, $Side)
    }
    [pscustomobject]@{ Port = $tx[0].Port; Tx = $tx[0]; Rx = $rx[0] }
}

# One fiber: from the transmitter of one end to the receiver of the other
function Get-DirectionResult {
    param([string]$Direction, $From, $To, $MaxLoss)
    $tx = $From.Tx
    $rx = $To.Rx
    $loss = $null
    if ($null -ne $tx.Value -and $null -ne $rx.Value) { $loss = $tx.Value - $rx.Value }
    $margin = $null
    if ($null -ne $rx.Value -and $null -ne $rx.LowWarning) { $margin = $rx.Value - $rx.LowWarning }

    $verdict = if ($null -eq $loss) { 'No reading: use a power meter' }
    elseif ($null -ne $tx.LowWarning -and $tx.Value -lt $tx.LowWarning) { 'Weak transmitter: check the port state, then the transceiver that sends' }
    elseif ($rx.Value -le $noLightDbm) { 'No light received: connectors, polarity, then the cable' }
    elseif ($null -ne $rx.LowAlarm -and $rx.Value -lt $rx.LowAlarm) { 'Rx low alarm: inspect and clean this path' }
    elseif ($null -ne $rx.LowWarning -and $rx.Value -lt $rx.LowWarning) { 'Rx low warning: inspect and clean this path' }
    elseif ($null -ne $rx.HighWarning -and $rx.Value -gt $rx.HighWarning) { 'Too much light: check the transceiver type or the attenuator' }
    elseif ($loss -lt - $gainLimitDb) { 'Invalid: more light received than sent, check that the two ports face each other' }
    elseif ($null -ne $MaxLoss -and $loss -gt $MaxLoss) { 'Loss over the budget: inspect and clean this path' }
    else { 'OK' }

    [pscustomobject]@{
        Direction   = $Direction
        From        = $From.Port
        To          = $To.Port
        TxDbm       = $tx.Value
        RxDbm       = $rx.Value
        RxFlag      = $rx.Flag
        LossDb      = $loss
        RxMarginDb  = $margin
        Verdict     = $verdict
    }
}

$local = Get-PortReading -Path $LocalPath -Name $LocalPort -Side 'Local'
$remote = Get-PortReading -Path $RemotePath -Name $RemotePort -Side 'Remote'

Get-DirectionResult -Direction 'Local to remote' -From $local -To $remote -MaxLoss $MaxLossDb
Get-DirectionResult -Direction 'Remote to local' -From $remote -To $local -MaxLoss $MaxLossDb
