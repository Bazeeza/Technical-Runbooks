<#
.SYNOPSIS
    Collects read-only facts about the DHCP lease and the DNS resolution of a workstation, for a ticket.

.DESCRIPTION
    Runs the client-side checks of runbook 16 (steps 1, 4, 5 and the hosts file of step 6) and prints
    one report:

      - For each active adapter: IPv4 addresses and their state, gateway, DHCP server, lease dates,
        DNS servers and connection suffix
      - The active lines of the hosts file
      - The name tests of step 5, with their result and the addresses returned
      - Findings: what the facts point to, and the step of the runbook to read next

    The facts come from Windows objects, not from the text of ipconfig, so the script gives the same
    result on an English or a French Windows.

    The script changes nothing: it does not release or renew the lease, and it does not clear the
    resolver cache. The report contains internal addresses and names: treat it as internal ticket data.

.PARAMETER InternalName
    Optional. Full name of an internal service, for example intranet.corp.example.com. Without it,
    only the public name is tested.

.PARAMETER PublicName
    Public name used for the comparison. Default: www.microsoft.com

.PARAMETER PublicResolver
    Public DNS server used for the comparison. Default: 1.1.1.1. Use an empty string to skip this
    test when the organization does not allow queries to an outside resolver.

.PARAMETER HostsPath
    Path of the hosts file. Default: the hosts file of Windows.

.PARAMETER OutputPath
    Optional. Path of a text file where the same report is saved for the ticket.

.EXAMPLE
    .\Get-DnsDhcpStatus.ps1 -InternalName intranet.corp.example.com
    Shows the lease, the DNS settings and the name tests on screen.

.EXAMPLE
    .\Get-DnsDhcpStatus.ps1 -InternalName intranet.corp.example.com -OutputPath "$env:USERPROFILE\Desktop\dns-dhcp.txt"
    Shows the report and saves it to a text file on the desktop.

.NOTES
    Author : bazeeza
    Tested : Windows PowerShell 5.1 on Windows 11
    Source : https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-networkadapterconfiguration
             https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$InternalName,

    [ValidateNotNullOrEmpty()]
    [string]$PublicName = 'www.microsoft.com',

    [AllowEmptyString()]
    [string]$PublicResolver = '1.1.1.1',

    [string]$HostsPath = "$env:windir\System32\drivers\etc\hosts",

    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

# Runs one Resolve-DnsName test and turns the answer, or the error, into one word
function Test-DnsAnswer {
    param([string]$Label, [string]$Name, [hashtable]$Option = @{})

    $status = 'Answered'
    $addresses = @()
    try {
        $records = @(Resolve-DnsName -Name $Name -Type A @Option -ErrorAction Stop)
        $addresses = @($records | Where-Object { $_.Type -eq 'A' } | ForEach-Object { [string]$_.IPAddress } | Sort-Object -Unique)
        # A name can exist without an A record: the answer then holds only the SOA record of the zone
        if ($addresses.Count -eq 0) { $status = 'NoAddress' }
    }
    catch {
        # The error code does not depend on the display language of Windows, the message does
        $code = ($_.FullyQualifiedErrorId -split ',')[0]
        switch ($code) {
            'DNS_ERROR_RCODE_NAME_ERROR' { $status = 'NameNotFound' }
            'RECORD_DOES_NOT_EXIST'      { $status = 'NotInCache' }
            'ERROR_TIMEOUT'              { $status = 'NoAnswer' }
            default                      { $status = 'Error: {0}' -f $code }
        }
    }
    [pscustomobject]@{ Test = $Label; Name = $Name; Status = $status; Addresses = ($addresses -join ', ') }
}

# --- Adapters and leases (step 1 and step 4) -----------------------------------------------
$addressTable = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue)
$adapters = @(Get-CimInstance -ClassName Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE' | ForEach-Object {
    $config = $_
    $ipv4 = @($addressTable | Where-Object { $_.InterfaceIndex -eq $config.InterfaceIndex })
    [pscustomobject]@{
        Adapter       = $config.Description
        IPv4          = (@($ipv4 | ForEach-Object { '{0} ({1})' -f $_.IPAddress, $_.AddressState }) -join ', ')
        Gateway       = (@($config.DefaultIPGateway) -join ', ')
        DhcpEnabled   = [bool]$config.DHCPEnabled
        DhcpServer    = $config.DHCPServer
        LeaseObtained = $config.DHCPLeaseObtained
        LeaseExpires  = $config.DHCPLeaseExpires
        DnsServers    = (@($config.DNSServerSearchOrder) -join ', ')
        DnsSuffix     = $config.DNSDomain
        # Kept for the findings, not printed
        HasGateway    = (@($config.DefaultIPGateway | Where-Object { $_ }).Count -gt 0)
        SelfAssigned  = (@($ipv4 | Where-Object { $_.IPAddress -like '169.254.*' }).Count -gt 0)
        Routable      = (@($ipv4 | Where-Object { $_.IPAddress -notlike '169.254.*' }).Count -gt 0)
        Duplicate     = (@($ipv4 | Where-Object { [string]$_.AddressState -eq 'Duplicate' }).Count -gt 0)
    }
})

# --- hosts file (step 6) -------------------------------------------------------------------
$hostsLines = @()
$hostsRead = $false
try {
    $hostsLines = @(Get-Content -LiteralPath $HostsPath -ErrorAction Stop |
        Where-Object { $_ -match '^\s*[^#\s]' } | ForEach-Object { $_.Trim() })
    $hostsRead = $true
}
catch {
    Write-Verbose ('hosts file not read: {0}' -f $_.Exception.Message)
}

# --- Name tests (step 5) -------------------------------------------------------------------
$cached = $null
$normal = $null
$dnsOnly = $null
$tests = @()
if ($InternalName) {
    # The cache is read first: the next query would fill it
    $cached  = Test-DnsAnswer -Label 'Internal, cache only' -Name $InternalName -Option @{ CacheOnly = $true }
    $normal  = Test-DnsAnswer -Label 'Internal, like an application' -Name $InternalName
    $dnsOnly = Test-DnsAnswer -Label 'Internal, DNS without hosts' -Name $InternalName -Option @{ DnsOnly = $true; NoHostsFile = $true }
    $tests += $cached, $normal, $dnsOnly
}
$public = Test-DnsAnswer -Label 'Public, configured servers' -Name $PublicName -Option @{ DnsOnly = $true; NoHostsFile = $true }
$tests += $public
$outside = $null
if ($PublicResolver) {
    $outside = Test-DnsAnswer -Label ('Public, server {0}' -f $PublicResolver) -Name $PublicName -Option @{ DnsOnly = $true; Server = $PublicResolver }
    $tests += $outside
}

# --- Findings ------------------------------------------------------------------------------
$findings = New-Object -TypeName System.Collections.Generic.List[string]
if ($adapters.Count -eq 0) {
    $findings.Add('No active adapter: check the cable, the Wi-Fi and the driver (runbook 04, step 1).')
}
foreach ($adapter in $adapters) {
    if ($adapter.DhcpEnabled -and $adapter.SelfAssigned -and -not $adapter.Routable) {
        $findings.Add(('{0}: 169.254.x.x address, no DHCP server answered. Go to step 2, then step 3.' -f $adapter.Adapter))
    }
    if ($adapter.Duplicate) {
        $findings.Add(('{0}: duplicate address, another device already uses it. Escalate with the address.' -f $adapter.Adapter))
    }
    # Virtual and VPN adapters are often static on purpose: only an adapter with a gateway counts
    if (-not $adapter.DhcpEnabled -and $adapter.HasGateway) {
        $findings.Add(('{0}: static address. If DHCP is expected, see the rollback section.' -f $adapter.Adapter))
    }
    if ($adapter.HasGateway -and -not $adapter.DnsServers) {
        $findings.Add(('{0}: a gateway but no DNS server. Read the DNS client settings (step 4).' -f $adapter.Adapter))
    }
}

if ($InternalName) {
    $hostsMatch = @($hostsLines | Where-Object { (($_ -split '#')[0].Trim() -split '\s+') -contains $InternalName })
    if ($hostsMatch.Count -gt 0) {
        $findings.Add(('The hosts file has a line for {0}: it overrides DNS. Copy it into the ticket (step 6).' -f $InternalName))
    }
    if ($normal.Status -eq 'Answered' -and $dnsOnly.Status -ne 'Answered') {
        $findings.Add('The internal name works for applications but not in DNS: the answer comes from the hosts file, the cache or another protocol (step 6).')
    }
    elseif ($normal.Status -eq 'Answered' -and $normal.Addresses -ne $dnsOnly.Addresses) {
        $findings.Add('Applications and DNS get different addresses for the internal name: check the hosts file and the cache (step 6), or a name with several records.')
    }
    elseif ($dnsOnly.Status -eq 'NameNotFound') {
        $findings.Add('The DNS server answered that the internal name does not exist: check the spelling and that the DNS servers are the internal ones, then escalate to the DNS administrators.')
    }
    elseif ($dnsOnly.Status -eq 'NoAddress') {
        $findings.Add('The internal name exists but has no A record: escalate to the DNS administrators with the record type.')
    }
}
if ($public.Status -eq 'NoAnswer' -and $outside -and $outside.Status -eq 'Answered') {
    $findings.Add('The configured DNS servers do not answer, a public resolver does: escalate to the DNS administrators with the server addresses.')
}
elseif ($public.Status -eq 'NoAnswer' -and $outside -and $outside.Status -eq 'NoAnswer') {
    $findings.Add('No DNS server answers, inside or outside: check the lease and the gateway first, then a firewall, VPN or proxy that filters port 53.')
}
elseif ($public.Status -ne 'Answered') {
    $findings.Add(('The configured DNS servers do not resolve {0} ({1}): add this result to the ticket.' -f $PublicName, $public.Status))
}
elseif ($outside -and $outside.Status -ne 'Answered') {
    $findings.Add('The public resolver cannot be reached but the configured servers work: normal when the firewall allows only the internal DNS servers.')
}
if (-not $hostsRead) {
    $findings.Add('The hosts file could not be read: check it by hand (step 6).')
}
if ($findings.Count -eq 0) {
    $findings.Add('Nothing unusual found on the client. Compare the addresses with the expected values of the site.')
}

# --- Report --------------------------------------------------------------------------------
$printed = 'Adapter', 'IPv4', 'Gateway', 'DhcpEnabled', 'DhcpServer', 'LeaseObtained', 'LeaseExpires', 'DnsServers', 'DnsSuffix'
$report = New-Object -TypeName System.Text.StringBuilder
[void]$report.AppendLine(('DNS and DHCP report - {0} - {1}' -f [Environment]::MachineName, (Get-Date -Format 'yyyy-MM-dd HH:mm')))
[void]$report.AppendLine('')
[void]$report.AppendLine('Active adapters')
if ($adapters.Count -eq 0) { [void]$report.AppendLine('  none') }
foreach ($adapter in $adapters) {
    # Written line by line: Format-List can add colour codes to the text in PowerShell 7
    foreach ($property in $printed) {
        $value = $adapter.$property
        if ($value -is [datetime]) { $value = $value.ToString('yyyy-MM-dd HH:mm') }
        [void]$report.AppendLine(('  {0,-13} : {1}' -f $property, $value))
    }
    [void]$report.AppendLine('')
}
[void]$report.AppendLine('Active lines of the hosts file')
if (-not $hostsRead) { [void]$report.AppendLine('  not read') }
elseif ($hostsLines.Count -eq 0) { [void]$report.AppendLine('  none') }
foreach ($line in $hostsLines) { [void]$report.AppendLine(('  {0}' -f $line)) }
[void]$report.AppendLine('')
[void]$report.AppendLine('Name tests')
[void]$report.AppendLine(($tests | Format-Table -AutoSize -Property Test, Name, Status, Addresses | Out-String -Width 200).Trim())
[void]$report.AppendLine('')
[void]$report.AppendLine('Findings')
foreach ($finding in $findings) { [void]$report.AppendLine(('  - {0}' -f $finding)) }

$text = $report.ToString()
Write-Output $text

if ($OutputPath -and $PSCmdlet.ShouldProcess($OutputPath, 'Save the DNS and DHCP report')) {
    Set-Content -LiteralPath $OutputPath -Value $text -Encoding UTF8
    Write-Output ('Report saved to {0}' -f $OutputPath)
}
