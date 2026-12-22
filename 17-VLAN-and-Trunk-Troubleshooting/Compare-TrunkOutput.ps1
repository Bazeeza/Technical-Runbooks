<#
.SYNOPSIS
    Compares the "show interfaces trunk" output of the two ends of a trunk and says which link of
    the chain breaks a VLAN.

.DESCRIPTION
    Runs steps 3 and 4 of runbook 17 on text that the technician has already copied from the two
    switches. The script never connects to a switch: it reads two text files and prints one report:

      - For each end: mode, encapsulation, status and native VLAN of the trunk port
      - The VLANs allowed on one end only
      - For each VLAN given with -Vlan: whether it is allowed, active and forwarding on each end
      - Findings: what the differences point to, and the step of the runbook to read next

    A file may contain a whole session capture: only the four blocks of "show interfaces trunk" are
    read, and every other line is ignored. A VLAN list that wraps onto the next line is joined.

    The output of the switches can contain internal names and addresses: treat the report as
    internal ticket data.

.PARAMETER LocalPath
    Text file with the "show interfaces trunk" output of the first switch (for example the access
    switch).

.PARAMETER RemotePath
    Text file with the "show interfaces trunk" output of the switch at the other end of the link.

.PARAMETER LocalPort
    Trunk port on the first switch, short or long name (Gi1/0/25 or GigabitEthernet1/0/25).
    Optional when the file lists only one trunk port.

.PARAMETER RemotePort
    Trunk port on the other switch. Optional when the file lists only one trunk port.

.PARAMETER Vlan
    Optional. One or more VLANs to follow across the trunk, for example the VLAN of the user.

.PARAMETER OutputPath
    Optional. Path of a text file where the same report is saved for the ticket.

.EXAMPLE
    .\Compare-TrunkOutput.ps1 -LocalPath .\access-trunk.txt -RemotePath .\dist-trunk.txt -LocalPort Gi1/0/25 -RemotePort Gi1/0/3 -Vlan 10
    Compares the two ends of the uplink and follows VLAN 10 across it.

.EXAMPLE
    .\Compare-TrunkOutput.ps1 -LocalPath .\access-trunk.txt -RemotePath .\dist-trunk.txt -OutputPath .\trunk-report.txt
    Compares the only trunk port of each file and saves the report for the ticket.

.NOTES
    Author : bazeeza
    Tested : Windows PowerShell 5.1 on Windows 11, with Pester tests on sample text
    Source : https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vlan_trunks.html
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $true)]
    [string]$LocalPath,

    [Parameter(Mandatory = $true)]
    [string]$RemotePath,

    [string]$LocalPort,

    [string]$RemotePort,

    [ValidateRange(1, 4094)]
    [int[]]$Vlan,

    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

# Short, lower-case key of an interface name: GigabitEthernet1/0/25 and Gi1/0/25 give gi1/0/25.
# Two letters keep TenGigabitEthernet (te) and TwentyFiveGigE (tw) apart.
function ConvertTo-PortKey {
    param([string]$Name)
    $clean = $Name.Trim().ToLowerInvariant()
    if ($clean -match '^([a-z-]+)\s*([0-9/.:]+)$') {
        return ($Matches[1].Substring(0, [Math]::Min(2, $Matches[1].Length)) + $Matches[2])
    }
    return $clean
}

# Turns "1-3,10,20" into the list of VLAN numbers. "none" and an empty string give an empty list.
function ConvertFrom-VlanList {
    param([string]$Text)
    $result = New-Object -TypeName System.Collections.Generic.List[int]
    $clean = ($Text -replace '\s', '')
    if ($clean -eq '' -or $clean -eq 'none') { return , $result.ToArray() }
    foreach ($part in ($clean -split ',')) {
        if ($part -match '^(\d+)-(\d+)$') {
            foreach ($number in ([int]$Matches[1])..([int]$Matches[2])) { $result.Add($number) }
        }
        elseif ($part -match '^\d+$') { $result.Add([int]$part) }
    }
    return , $result.ToArray()
}

# Turns a list of numbers back into the short Cisco form: 1-3,10,20
function ConvertTo-VlanText {
    param([int[]]$Number)
    if (-not $Number -or $Number.Count -eq 0) { return 'none' }
    $sorted = @($Number | Sort-Object -Unique)
    $parts = New-Object -TypeName System.Collections.Generic.List[string]
    $start = $sorted[0]
    $previous = $sorted[0]
    foreach ($current in ($sorted | Select-Object -Skip 1)) {
        if ($current -eq $previous + 1) { $previous = $current; continue }
        if ($start -eq $previous) { $parts.Add([string]$start) } else { $parts.Add(('{0}-{1}' -f $start, $previous)) }
        $start = $current
        $previous = $current
    }
    if ($start -eq $previous) { $parts.Add([string]$start) } else { $parts.Add(('{0}-{1}' -f $start, $previous)) }
    return ($parts -join ',')
}

# Reads the four blocks of "show interfaces trunk" and returns one object per trunk port
function Read-TrunkOutput {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw ('File not found: {0}' -f $Path)
    }
    $ports = [ordered]@{}
    $block = $null
    $lastPort = $null
    foreach ($line in (Get-Content -LiteralPath $Path)) {
        if ($line -match '^\s*Port\s+Mode\s+Encapsulation\s+Status\s+Native vlan') { $block = 'Status'; $lastPort = $null; continue }
        if ($line -match '^\s*Port\s+Vlans allowed on trunk') { $block = 'Allowed'; $lastPort = $null; continue }
        if ($line -match '^\s*Port\s+Vlans allowed and active in management domain') { $block = 'Active'; $lastPort = $null; continue }
        if ($line -match '^\s*Port\s+Vlans in spanning tree forwarding state and not pruned') { $block = 'Forwarding'; $lastPort = $null; continue }
        if (-not $block) { continue }

        if ($line -match '^\s*$') { $lastPort = $null; continue }
        # A long VLAN list continues on the next line, indented, without a port name
        if ($block -ne 'Status' -and $lastPort -and $line -match '^\s+([0-9][0-9,\-]*)\s*$') {
            $ports[$lastPort].$block += $Matches[1]
            continue
        }
        # Any other line ends the block: the prompt of the next command, for example
        if ($block -eq 'Status' -and $line -match '^(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s+(\d+)\s*$') {
            $key = ConvertTo-PortKey -Name $Matches[1]
            $ports[$key] = [pscustomobject]@{
                Port = $Matches[1]; Mode = $Matches[2]; Encapsulation = $Matches[3]; Status = $Matches[4]
                Native = [int]$Matches[5]; Allowed = ''; Active = ''; Forwarding = ''
            }
            $lastPort = $key
            continue
        }
        if ($block -ne 'Status' -and $line -match '^(\S+)\s+(none|[0-9][0-9,\-]*)\s*$') {
            $key = ConvertTo-PortKey -Name $Matches[1]
            if ($ports.Contains($key)) {
                $ports[$key].$block = $Matches[2]
                $lastPort = $key
                continue
            }
        }
        $block = $null
        $lastPort = $null
    }
    foreach ($port in $ports.Values) {
        foreach ($name in 'Allowed', 'Active', 'Forwarding') {
            $port | Add-Member -NotePropertyName ($name + 'Vlans') -NotePropertyValue (ConvertFrom-VlanList -Text $port.$name)
        }
    }
    return , @($ports.Values)
}

# Picks the port asked for, or the only trunk port of the file
function Select-TrunkPort {
    param([object[]]$Ports, [string]$Name, [string]$Side)
    if ($Name) {
        $wanted = ConvertTo-PortKey -Name $Name
        return ($Ports | Where-Object { (ConvertTo-PortKey -Name $_.Port) -eq $wanted } | Select-Object -First 1)
    }
    if ($Ports.Count -eq 1) { return $Ports[0] }
    if ($Ports.Count -eq 0) { return $null }
    throw ('The {0} file lists several trunk ports ({1}): choose one with -{0}Port.' -f $Side, (($Ports | ForEach-Object { $_.Port }) -join ', '))
}

$sides = @(
    [pscustomobject]@{ Side = 'Local'; Path = $LocalPath; Port = $LocalPort }
    [pscustomobject]@{ Side = 'Remote'; Path = $RemotePath; Port = $RemotePort }
)
foreach ($side in $sides) {
    $all = Read-TrunkOutput -Path $side.Path
    $side | Add-Member -NotePropertyName Found -NotePropertyValue (Select-TrunkPort -Ports $all -Name $side.Port -Side $side.Side)
    $side | Add-Member -NotePropertyName Listed -NotePropertyValue (($all | ForEach-Object { $_.Port }) -join ', ')
}
$local = $sides[0].Found
$remote = $sides[1].Found

# --- Findings ------------------------------------------------------------------------------
$findings = New-Object -TypeName System.Collections.Generic.List[string]
foreach ($side in $sides) {
    $label = if ($side.Port) { $side.Port } else { 'the uplink' }
    if (-not $side.Found) {
        $findings.Add(('{0}: {1} is not in the output of show interfaces trunk, so it is not trunking. Read its mode on both ends (trunk negotiation guide, steps 1 and 2).' -f $side.Side, $label))
    }
    elseif ($side.Found.Status -ne 'trunking') {
        $findings.Add(('{0}: {1} has the status {2}, not trunking (trunk negotiation guide, step 1).' -f $side.Side, $side.Found.Port, $side.Found.Status))
    }
}
foreach ($port in @($local, $remote | Where-Object { $_ })) {
    if ($port.Mode -eq 'auto' -or $port.Mode -eq 'desirable') {
        $findings.Add(('{0}: mode {1}, the trunk depends on DTP negotiation. The baseline sets both ends statically (trunk negotiation guide, step 4).' -f $port.Port, $port.Mode))
    }
}

$onlyLocal = @()
$onlyRemote = @()
if ($local -and $remote) {
    if ($local.Native -ne $remote.Native) {
        $findings.Add(('Native VLAN mismatch: {0} on {1}, {2} on {3}. Align both ends on the site standard (trunk negotiation guide, step 3).' -f $local.Native, $local.Port, $remote.Native, $remote.Port))
    }
    # "n-802.1q" is the same 802.1Q encapsulation, chosen by negotiation
    if (($local.Encapsulation -replace '^n-', '') -ne ($remote.Encapsulation -replace '^n-', '')) {
        $findings.Add(('Different encapsulation: {0} on {1}, {2} on {3}.' -f $local.Encapsulation, $local.Port, $remote.Encapsulation, $remote.Port))
    }
    # Sets, not arrays: the default list 1-4094 has 4094 numbers on each end
    $localSet = New-Object -TypeName 'System.Collections.Generic.HashSet[int]' -ArgumentList (, [int[]]$local.AllowedVlans)
    $remoteSet = New-Object -TypeName 'System.Collections.Generic.HashSet[int]' -ArgumentList (, [int[]]$remote.AllowedVlans)
    $onlyLocal = @($local.AllowedVlans | Where-Object { -not $remoteSet.Contains($_) })
    $onlyRemote = @($remote.AllowedVlans | Where-Object { -not $localSet.Contains($_) })
    if ($onlyLocal.Count -gt 0 -or $onlyRemote.Count -gt 0) {
        $findings.Add(('The allowed lists differ: a VLAN allowed on one end only does not cross the trunk. Use switchport trunk allowed vlan add on the end that misses it (runbook 17, step 6).'))
    }
}

$vlanRows = New-Object -TypeName System.Collections.Generic.List[object]
foreach ($number in @($Vlan | Sort-Object -Unique)) {
    foreach ($port in @($local, $remote | Where-Object { $_ })) {
        $allowed = $port.AllowedVlans -contains $number
        $active = $port.ActiveVlans -contains $number
        $forwarding = $port.ForwardingVlans -contains $number
        $vlanRows.Add([pscustomobject]@{
            Vlan = $number; Port = $port.Port; Allowed = $allowed; Active = $active; Forwarding = $forwarding
        })
        if (-not $allowed) {
            $findings.Add(('VLAN {0} is not allowed on {1}: add it to the allowed list of that end (runbook 17, step 6).' -f $number, $port.Port))
        }
        elseif (-not $active) {
            $findings.Add(('VLAN {0} is allowed but not active on {1}: the VLAN does not exist on that switch. Check show vlan brief and show vtp status (runbook 17, step 2).' -f $number, $port.Port))
        }
        elseif (-not $forwarding) {
            $findings.Add(('VLAN {0} is active but not forwarding on {1}: spanning tree blocks it on this port, or pruning removed it. Run show spanning-tree vlan {0} and escalate the design question.' -f $number, $port.Port))
        }
    }
}
if ($findings.Count -eq 0) {
    $findings.Add('Both ends agree: same native VLAN, same allowed list, and every VLAN asked for crosses the trunk. Look at the access port (step 2) or the gateway (step 5).')
}

# --- Report --------------------------------------------------------------------------------
$report = New-Object -TypeName System.Text.StringBuilder
[void]$report.AppendLine(('Trunk comparison - {0}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm')))
[void]$report.AppendLine('')
foreach ($side in $sides) {
    [void]$report.AppendLine(('{0} end - {1}' -f $side.Side, (Split-Path -Path $side.Path -Leaf)))
    if (-not $side.Found) {
        $listed = if ($side.Listed) { $side.Listed } else { 'none' }
        [void]$report.AppendLine(('  Port not found. Trunk ports in the file: {0}' -f $listed))
    }
    else {
        $port = $side.Found
        $values = [ordered]@{
            Port = $port.Port; Mode = $port.Mode; Encapsulation = $port.Encapsulation; Status = $port.Status
            Native = $port.Native; Allowed = (ConvertTo-VlanText -Number $port.AllowedVlans)
            Active = (ConvertTo-VlanText -Number $port.ActiveVlans); Forwarding = (ConvertTo-VlanText -Number $port.ForwardingVlans)
        }
        foreach ($name in $values.Keys) { [void]$report.AppendLine(('  {0,-13} : {1}' -f $name, $values[$name])) }
    }
    [void]$report.AppendLine('')
}
if ($local -and $remote) {
    [void]$report.AppendLine('Allowed on one end only')
    [void]$report.AppendLine(('  {0,-13} : {1}' -f $local.Port, (ConvertTo-VlanText -Number $onlyLocal)))
    [void]$report.AppendLine(('  {0,-13} : {1}' -f $remote.Port, (ConvertTo-VlanText -Number $onlyRemote)))
    [void]$report.AppendLine('')
}
if ($vlanRows.Count -gt 0) {
    [void]$report.AppendLine('VLANs followed')
    [void]$report.AppendLine(($vlanRows | Format-Table -AutoSize -Property Vlan, Port, Allowed, Active, Forwarding | Out-String -Width 200).Trim())
    [void]$report.AppendLine('')
}
[void]$report.AppendLine('Findings')
foreach ($finding in $findings) { [void]$report.AppendLine(('  - {0}' -f $finding)) }

$text = $report.ToString()
Write-Output $text

if ($OutputPath -and $PSCmdlet.ShouldProcess($OutputPath, 'Save the trunk comparison report')) {
    Set-Content -LiteralPath $OutputPath -Value $text -Encoding UTF8
    Write-Output ('Report saved to {0}' -f $OutputPath)
}
