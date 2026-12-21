# Pester 5 tests for 16-DNS-and-DHCP-Troubleshooting/Get-DnsDhcpStatus.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# No test reads the real computer or the network. The three Windows commands of the script are
# replaced by functions that return the $Fake* data of each test. PowerShell finds a function before
# a cmdlet of the same name, so the tests also run on Linux, where these cmdlets do not exist.
# The functions read $Fake* without the $script: prefix on purpose: called from the tested script,
# $script: would mean the scope of that script, not the scope of this file.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Reporter = Join-Path -Path $root -ChildPath '16-DNS-and-DHCP-Troubleshooting/Get-DnsDhcpStatus.ps1'

    Set-Item -Path 'function:Get-CimInstance' -Value { $FakeAdapters }
    Set-Item -Path 'function:Get-NetIPAddress' -Value { $FakeAddresses }
    Set-Item -Path 'function:Resolve-DnsName' -Value {
        param($Name, $Type, $Server, [switch]$DnsOnly, [switch]$NoHostsFile, [switch]$CacheOnly)
        $kind = if ($CacheOnly) { 'cache' } elseif ($Server) { 'outside' } elseif ($DnsOnly -and $NoHostsFile) { 'dns' } else { 'normal' }
        $FakeQueries.Add(('{0} {1} {2}' -f $kind, $Name, $Type))
        $answer = $FakeAnswers["$kind $Name"]
        if ($answer -match '^\d') { [pscustomobject]@{ Type = 'A'; IPAddress = $answer } }
        elseif ($answer -eq 'SOA') { [pscustomobject]@{ Type = 'SOA' } }
        else { Write-Error -Message 'fake DNS error' -ErrorId $answer -ErrorAction Stop }
    }

    function Get-FakeAdapter {
        param([bool]$Dhcp = $true, [string]$Gateway = '192.168.10.1', [string[]]$Dns = @('192.168.1.10'))
        [pscustomobject]@{
            InterfaceIndex = 5; Description = 'Example Ethernet'; DHCPEnabled = $Dhcp
            DefaultIPGateway = @($Gateway | Where-Object { $_ }); DHCPServer = '192.168.1.10'
            DHCPLeaseObtained = [datetime]'2026-01-05 08:00'; DHCPLeaseExpires = [datetime]'2026-01-13 08:00'
            DNSServerSearchOrder = $Dns; DNSDomain = 'corp.example.com'
        }
    }

    function Get-FakeAddress {
        param([string]$Address, [string]$State = 'Preferred')
        [pscustomobject]@{ InterfaceIndex = 5; IPAddress = $Address; AddressState = $State }
    }
}

Describe 'Get-DnsDhcpStatus.ps1' {

    BeforeEach {
        # A healthy workstation; each test then breaks one thing
        $script:FakeQueries = New-Object -TypeName System.Collections.Generic.List[string]
        $script:FakeAdapters = @(Get-FakeAdapter)
        $script:FakeAddresses = @(Get-FakeAddress '192.168.10.42')
        $script:FakeAnswers = @{
            'cache intranet.corp.example.com'  = 'RECORD_DOES_NOT_EXIST'
            'normal intranet.corp.example.com' = '192.168.1.20'
            'dns intranet.corp.example.com'    = '192.168.1.20'
            'dns www.microsoft.com'            = '203.0.113.10'
            'outside www.microsoft.com'        = '203.0.113.10'
        }
        $script:Hosts = Join-Path -Path $TestDrive -ChildPath ([guid]::NewGuid().ToString())
        Set-Content -LiteralPath $script:Hosts -Value "# comment`r`n   # 192.168.1.99 intranet.corp.example.com"
        $script:Common = @{ InternalName = 'intranet.corp.example.com'; HostsPath = $script:Hosts }
    }

    Context 'Healthy workstation' {

        It 'reports the lease and finds nothing unusual' {
            $options = $script:Common
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match '192\.168\.10\.42 \(Preferred\)'
            $text | Should -Match 'DhcpServer\s+: 192\.168\.1\.10'
            $text | Should -Match 'Nothing unusual found'
            $text | Should -Match 'NotInCache'
        }

        It 'reads the cache before any query that could fill it' {
            $options = $script:Common
            $null = & $script:Reporter @options

            $script:FakeQueries[0] | Should -Be 'cache intranet.corp.example.com A'
        }

        It 'tests only the public name without -InternalName' {
            $null = & $script:Reporter -HostsPath $script:Hosts

            $script:FakeQueries.Count | Should -Be 2
        }

        It 'sends nothing to an outside resolver when -PublicResolver is empty' {
            $options = $script:Common
            $null = & $script:Reporter @options -PublicResolver ''

            @($script:FakeQueries | Where-Object { $_ -like 'outside*' }).Count | Should -Be 0
        }
    }

    Context 'Adapter findings' {

        It 'reports a self-assigned address as no DHCP answer' {
            $script:FakeAddresses = @(Get-FakeAddress '169.254.10.20')
            $options = $script:Common

            & $script:Reporter @options | Out-String | Should -Match 'no DHCP server answered'
        }

        It 'reports a duplicate address' {
            $script:FakeAddresses = @(Get-FakeAddress '192.168.10.42' 'Duplicate')
            $options = $script:Common

            & $script:Reporter @options | Out-String | Should -Match 'duplicate address'
        }

        It 'reports a static address on an adapter with a gateway' {
            $script:FakeAdapters = @(Get-FakeAdapter -Dhcp $false)
            $options = $script:Common

            & $script:Reporter @options | Out-String | Should -Match 'Example Ethernet: static address'
        }

        It 'accepts a static virtual adapter without a gateway' {
            $script:FakeAdapters = @(Get-FakeAdapter -Dhcp $false -Gateway '')
            $options = $script:Common

            & $script:Reporter @options | Out-String | Should -Not -Match 'static address'
        }

        It 'reports a gateway without DNS servers' {
            $script:FakeAdapters = @(Get-FakeAdapter -Dns @())
            $options = $script:Common

            & $script:Reporter @options | Out-String | Should -Match 'a gateway but no DNS server'
        }

        It 'still reports when no adapter is active' {
            $script:FakeAdapters = @()
            $script:FakeAddresses = @()
            $options = $script:Common

            & $script:Reporter @options | Out-String | Should -Match 'No active adapter'
        }
    }

    Context 'Name findings' {

        It 'points to the hosts file when it has a line for the internal name' {
            Set-Content -LiteralPath $script:Hosts -Value '192.168.1.99  intranet intranet.corp.example.com # old project'
            $script:FakeAnswers['normal intranet.corp.example.com'] = '192.168.1.99'
            $options = $script:Common
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match 'hosts file has a line for intranet\.corp\.example\.com'
            $text | Should -Match 'get different addresses'
        }

        It 'tells a name that DNS does not know from a server that does not answer' {
            $script:FakeAnswers['normal intranet.corp.example.com'] = 'DNS_ERROR_RCODE_NAME_ERROR'
            $script:FakeAnswers['dns intranet.corp.example.com'] = 'DNS_ERROR_RCODE_NAME_ERROR'
            $options = $script:Common
            $text = & $script:Reporter @options | Out-String

            $text | Should -Match 'answered that the internal name does not exist'
            $text | Should -Not -Match 'do not answer'
        }

        It 'reports a name that works only outside DNS' {
            $script:FakeAnswers['dns intranet.corp.example.com'] = 'DNS_ERROR_RCODE_NAME_ERROR'
            $options = $script:Common

            & $script:Reporter @options | Out-String | Should -Match 'works for applications but not in DNS'
        }

        It 'reports a name without an A record' {
            $script:FakeAnswers['normal intranet.corp.example.com'] = 'SOA'
            $script:FakeAnswers['dns intranet.corp.example.com'] = 'SOA'
            $options = $script:Common

            & $script:Reporter @options | Out-String | Should -Match 'has no A record'
        }

        It 'blames the configured servers when only the public resolver answers' {
            $script:FakeAnswers['dns www.microsoft.com'] = 'ERROR_TIMEOUT'

            & $script:Reporter -HostsPath $script:Hosts | Out-String | Should -Match 'configured DNS servers do not answer'
        }

        It 'points to the lease, the gateway or a filter when no server answers' {
            $script:FakeAnswers['dns www.microsoft.com'] = 'ERROR_TIMEOUT'
            $script:FakeAnswers['outside www.microsoft.com'] = 'ERROR_TIMEOUT'

            & $script:Reporter -HostsPath $script:Hosts | Out-String | Should -Match 'No DNS server answers'
        }

        It 'does not present a blocked public resolver as a fault' {
            $script:FakeAnswers['outside www.microsoft.com'] = 'ERROR_TIMEOUT'

            & $script:Reporter -HostsPath $script:Hosts | Out-String | Should -Match 'normal when the firewall allows only'
        }

        It 'shows the code of an error it does not know' {
            $script:FakeAnswers['dns www.microsoft.com'] = 'DNS_ERROR_RCODE_SERVER_FAILURE'

            & $script:Reporter -HostsPath $script:Hosts | Out-String | Should -Match 'Error: DNS_ERROR_RCODE_SERVER_FAILURE'
        }
    }

    Context 'Files' {

        It 'says so when the hosts file cannot be read' {
            & $script:Reporter -HostsPath (Join-Path -Path $TestDrive -ChildPath 'missing') | Out-String |
                Should -Match 'hosts file could not be read'
        }

        It 'saves the same report with -OutputPath' {
            $target = Join-Path -Path $TestDrive -ChildPath 'report.txt'
            $options = $script:Common
            $null = & $script:Reporter @options -OutputPath $target

            Get-Content -LiteralPath $target -Raw | Should -Match 'Nothing unusual found'
        }

        It 'writes no file with -WhatIf' {
            $target = Join-Path -Path $TestDrive -ChildPath 'whatif.txt'
            $options = $script:Common
            $null = & $script:Reporter @options -OutputPath $target -WhatIf

            Test-Path -LiteralPath $target | Should -Be $false
        }
    }
}
