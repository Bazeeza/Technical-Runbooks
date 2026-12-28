<#
.SYNOPSIS
    Checks that the switch ports in a saved Cisco configuration are ready for an IP phone and a PC.
    Offline: it reads one text file.

.DESCRIPTION
    Runs the table of step 2 of runbook 21 on text that the technician has already copied from the
    switch ("show running-config", or "show running-config interface <port>"). The script never
    connects to a switch and changes nothing. It returns one object per port with:

      - The data VLAN, the voice VLAN, PortFast and the port security maximum read in the file
      - Problems: what stops a phone from working on this port
      - Warnings: what the file alone cannot prove, or what differs from the baseline of runbook 11
      - Verdict: Ready, Check (warnings only) or Not ready

    A configuration does not show the PoE budget, the VLANs that exist or the state of the port:
    "Ready" means that the configuration is right, not that the phone works.

    A full configuration contains password hashes and internal addresses. Copy only the interfaces
    when that is enough, and treat the file as internal ticket data.

.PARAMETER Path
    Text file with the configuration.

.PARAMETER Port
    Optional. One or more ports to check, short or long name (Gi1/0/7 or GigabitEthernet1/0/7).
    Without it, every Ethernet port that is neither a trunk nor shut down is checked.

.PARAMETER VoiceVlan
    Optional. Voice VLAN of the site. Without it, the script only checks that a voice VLAN is set.

.PARAMETER DataVlan
    Optional. Data VLAN of the site.

.PARAMETER Discovery
    How the phone learns the voice VLAN: CDP for Cisco phones (default), LLDP for phones that use
    LLDP-MED.

.EXAMPLE
    .\Test-PhonePortConfig.ps1 -Path .\port.txt -DataVlan 10 -VoiceVlan 20
    Checks the ports of the file for a Cisco phone.

.EXAMPLE
    .\Test-PhonePortConfig.ps1 -Path .\switch.txt -Port Gi1/0/7 -VoiceVlan 20 -Discovery LLDP | Format-List
    Checks one port for a phone that uses LLDP-MED, with the full text of the problems.

.NOTES
    Author : bazeeza
    Tested : Windows PowerShell 5.1 on Windows 11, with Pester tests on made-up sample text
    Source : https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_voice_vlans.html
             https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/sec/b_179_sec_9300_cg/port_security.html
             https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-14/configuration_guide/int_hw/b_1714_int_and_hw_9300_cg/configuring_lldp__lldp_med__and_wired_location_service.html
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Path,

    [string[]]$Port,

    [ValidateRange(1, 4094)]
    [int]$VoiceVlan,

    [ValidateRange(1, 4094)]
    [int]$DataVlan,

    [ValidateSet('CDP', 'LLDP')]
    [string]$Discovery = 'CDP'
)

$ErrorActionPreference = 'Stop'

# Cisco: a phone needs up to two secure addresses, and each PC behind it one more
$minimumSecureAddresses = 3

# Short, lower-case key of a port name: GigabitEthernet1/0/7 and Gi1/0/7 give gi1/0/7
function ConvertTo-PortKey {
    param([string]$Name)
    $clean = $Name.Trim().ToLowerInvariant()
    if ($clean -match '^([a-z-]+)\s*([0-9/.:]+)$') {
        return ($Matches[1].Substring(0, [Math]::Min(2, $Matches[1].Length)) + $Matches[2])
    }
    return $clean
}

# Splits the file into the global lines and one list of lines per interface
function Read-SwitchConfig {
    param([string]$File)
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { throw ('File not found: {0}' -f $File) }
    $global = New-Object -TypeName System.Collections.Generic.List[string]
    $interfaces = New-Object -TypeName System.Collections.Generic.List[object]
    $current = $null
    foreach ($line in (Get-Content -LiteralPath $File)) {
        if ($line -match '^interface\s+(.+?)\s*$') {
            $current = [pscustomobject]@{ Name = $Matches[1]; Lines = (New-Object -TypeName System.Collections.Generic.List[string]) }
            $interfaces.Add($current)
        }
        elseif ($line -match '^\s+\S' -and $current) { $current.Lines.Add($line.Trim()) }
        elseif ($line -match '^\S') {
            # A comment, a prompt or another global command ends the interface
            $current = $null
            $global.Add($line.Trim())
        }
    }
    [pscustomobject]@{ Global = $global; Interfaces = $interfaces }
}

# Value captured by a pattern in the last matching line, or null
function Get-LineValue {
    param([string[]]$Line, [string]$Pattern)
    $value = $null
    foreach ($text in $Line) { if ($text -match $Pattern) { $value = $Matches[1] } }
    return $value
}

function Test-PhonePort {
    param($Interface, [string[]]$GlobalLine, [bool]$IsFullConfig, [int]$ExpectedData, [int]$ExpectedVoice, [string]$Protocol)
    $lines = $Interface.Lines.ToArray()
    $problems = New-Object -TypeName System.Collections.Generic.List[string]
    $warnings = New-Object -TypeName System.Collections.Generic.List[string]

    $data = Get-LineValue -Line $lines -Pattern '^switchport access vlan (\S+)$'
    $voice = Get-LineValue -Line $lines -Pattern '^switchport voice vlan (\S+)$'
    $template = Get-LineValue -Line $lines -Pattern '^source template (\S+)'
    if (-not $data) { $data = '1' }

    # Port mode and state
    if ($lines -contains 'shutdown') { $problems.Add('The port is shut down') }
    if ($lines -contains 'switchport mode trunk') { $problems.Add('The port is a trunk: the voice VLAN is supported on access ports only') }
    elseif ($lines -notcontains 'switchport mode access') { $warnings.Add('No "switchport mode access": the baseline sets it on every user port') }

    # VLANs
    if ($ExpectedData -and $data -ne [string]$ExpectedData) { $problems.Add(('Data VLAN {0} instead of {1}' -f $data, $ExpectedData)) }
    if (-not $voice) { $problems.Add('No "switchport voice vlan": the phone stays in the data VLAN') }
    elseif ($voice -notmatch '^\d+$') { $problems.Add(('Voice VLAN set to "{0}": the phone does not learn a VLAN number' -f $voice)) }
    elseif ($ExpectedVoice -and $voice -ne [string]$ExpectedVoice) { $problems.Add(('Voice VLAN {0} instead of {1}' -f $voice, $ExpectedVoice)) }
    elseif ($voice -eq $data) { $problems.Add(('The voice VLAN and the data VLAN are the same ({0})' -f $voice)) }

    # Power
    if ($lines -contains 'power inline never') { $problems.Add('"power inline never": the port gives no power') }

    # Discovery of the voice VLAN
    if ($Protocol -eq 'CDP') {
        if ($GlobalLine -contains 'no cdp run') { $problems.Add('CDP is off on the whole switch ("no cdp run")') }
        elseif ($lines -contains 'no cdp enable') { $problems.Add('CDP is off on this port ("no cdp enable")') }
    }
    else {
        if ($lines -contains 'no lldp transmit' -or $lines -contains 'no lldp receive') { $problems.Add('LLDP is partly or completely off on this port') }
        if ($GlobalLine -notcontains 'lldp run') {
            if ($IsFullConfig) { $problems.Add('No "lldp run" in the configuration: LLDP is off by default on switches such as the Catalyst 9300') }
            else { $warnings.Add('The file does not show whether "lldp run" is set: check with "show lldp"') }
        }
    }

    # PortFast, set on the port or for all access ports
    $portFast = [bool](@($lines -match '^spanning-tree portfast( edge)?$').Count -or
        @($GlobalLine -match '^spanning-tree portfast (edge )?default$').Count)
    if ($lines -contains 'spanning-tree portfast disable') { $portFast = $false }
    if (-not $portFast) { $warnings.Add('No PortFast in the file: without it, the first DHCP request can time out') }

    # Port security: the maximum of the whole port, one address by default
    $maximum = $null
    if ($lines -contains 'switchport port-security') {
        $text = Get-LineValue -Line $lines -Pattern '^switchport port-security maximum (\d+)$'
        $maximum = if ($text) { [int]$text } else { 1 }
        if ($maximum -lt $minimumSecureAddresses) {
            $problems.Add(('Port security allows {0} address(es): a phone and a PC can need {1}' -f $maximum, $minimumSecureAddresses))
        }
    }

    # The lines of a template are not in the running configuration of the port
    if ($template) {
        $problems.Clear()
        $warnings.Clear()
        $warnings.Add(('The port uses the template {0}: save the output of "show derived-config interface" and check that file' -f $template))
    }

    [pscustomobject]@{
        Port              = $Interface.Name
        DataVlan          = $data
        VoiceVlan         = $voice
        PortFast          = $portFast
        SecureMaximum     = $maximum
        Verdict           = if ($problems.Count) { 'Not ready' } elseif ($warnings.Count) { 'Check' } else { 'Ready' }
        Problems          = $problems.ToArray()
        Warnings          = $warnings.ToArray()
    }
}

$config = Read-SwitchConfig -File $Path
if ($config.Interfaces.Count -eq 0) {
    throw 'No interface in the file: copy the output of show running-config, or of show running-config interface <port>.'
}
# Only a whole configuration starts with a host name: a missing global line then means "not set"
$isFull = @($config.Global -match '^hostname\s').Count -gt 0

if ($Port) {
    $selected = foreach ($name in $Port) {
        $key = ConvertTo-PortKey -Name $name
        $found = @($config.Interfaces | Where-Object { (ConvertTo-PortKey -Name $_.Name) -eq $key })
        if ($found.Count -eq 0) { throw ('{0} is not in the file.' -f $name) }
        $found[-1]
    }
}
else {
    $selected = $config.Interfaces | Where-Object {
        $_.Name -match 'Ethernet|GigE' -and $_.Lines -notcontains 'switchport mode trunk' -and
        $_.Lines -notcontains 'shutdown' -and $_.Lines -notcontains 'no switchport'
    }
}
if (-not $selected) { throw 'No user port in the file: every Ethernet port is a trunk, a routed port or shut down. Choose one with -Port.' }

foreach ($interface in $selected) {
    Test-PhonePort -Interface $interface -GlobalLine $config.Global.ToArray() -IsFullConfig $isFull `
        -ExpectedData $DataVlan -ExpectedVoice $VoiceVlan -Protocol $Discovery
}
