# Pester 5 tests for 17-VLAN-and-Trunk-Troubleshooting/Compare-TrunkOutput.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# The script only reads text files, so no switch is needed. Each test writes sample text in the
# layout of "show interfaces trunk" to TestDrive and checks the report. The samples are made up for
# the tests: they are not captures of a real switch.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Comparer = Join-Path -Path $root -ChildPath '17-VLAN-and-Trunk-Troubleshooting/Compare-TrunkOutput.ps1'

    # Builds the four blocks of "show interfaces trunk" for one port
    function Get-TrunkText {
        param(
            [string]$Port = 'Gi1/0/25', [string]$Mode = 'on', [string]$Encapsulation = '802.1q',
            [string]$Status = 'trunking', [int]$Native = 998,
            [string]$Allowed = '10,20,99', [string]$Active = '10,20,99', [string]$Forwarding = '10,20,99'
        )
        @(
            'Port        Mode             Encapsulation  Status        Native vlan'
            ('{0,-11} {1,-16} {2,-14} {3,-13} {4}' -f $Port, $Mode, $Encapsulation, $Status, $Native)
            ''
            'Port        Vlans allowed on trunk'
            ('{0,-11} {1}' -f $Port, $Allowed)
            ''
            'Port        Vlans allowed and active in management domain'
            ('{0,-11} {1}' -f $Port, $Active)
            ''
            'Port        Vlans in spanning tree forwarding state and not pruned'
            ('{0,-11} {1}' -f $Port, $Forwarding)
        )
    }

    function Invoke-Comparer {
        param([string[]]$Local, [string[]]$Remote, [hashtable]$Extra = @{})
        $localFile = Join-Path -Path $TestDrive -ChildPath 'local.txt'
        $remoteFile = Join-Path -Path $TestDrive -ChildPath 'remote.txt'
        Set-Content -LiteralPath $localFile -Value $Local
        Set-Content -LiteralPath $remoteFile -Value $Remote
        (& $script:Comparer -LocalPath $localFile -RemotePath $remoteFile @Extra) -join "`n"
    }
}

Describe 'Compare-TrunkOutput.ps1' {

    It 'parses without errors' {
        $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($script:Comparer, [ref]$null, [ref]$errors) | Out-Null
        $errors | Should -BeNullOrEmpty
    }

    It 'reports agreement when both ends match' {
        $report = Invoke-Comparer -Local (Get-TrunkText) -Remote (Get-TrunkText -Port 'Gi1/0/3') -Extra @{ Vlan = 10 }
        $report | Should -Match 'Both ends agree'
        $report | Should -Not -Match 'mismatch'
    }

    It 'finds a native VLAN mismatch' {
        $report = Invoke-Comparer -Local (Get-TrunkText) -Remote (Get-TrunkText -Port 'Gi1/0/3' -Native 1)
        $report | Should -Match 'Native VLAN mismatch: 998 on Gi1/0/25, 1 on Gi1/0/3'
    }

    It 'lists the VLANs allowed on one end only' {
        $report = Invoke-Comparer -Local (Get-TrunkText) -Remote (Get-TrunkText -Port 'Gi1/0/3' -Allowed '20,99' -Active '20,99' -Forwarding '20,99')
        $report | Should -Match 'Gi1/0/25\s+: 10\b'
        $report | Should -Match 'The allowed lists differ'
    }

    It 'says a followed VLAN is not allowed on the end that misses it' {
        $report = Invoke-Comparer -Local (Get-TrunkText) -Remote (Get-TrunkText -Port 'Gi1/0/3' -Allowed '20,99' -Active '20,99' -Forwarding '20,99') -Extra @{ Vlan = 10 }
        $report | Should -Match 'VLAN 10 is not allowed on Gi1/0/3'
        $report | Should -Not -Match 'VLAN 10 is not allowed on Gi1/0/25'
    }

    It 'says an allowed but inactive VLAN does not exist on that switch' {
        $report = Invoke-Comparer -Local (Get-TrunkText -Active '20,99' -Forwarding '20,99') -Remote (Get-TrunkText -Port 'Gi1/0/3') -Extra @{ Vlan = 10 }
        $report | Should -Match 'VLAN 10 is allowed but not active on Gi1/0/25'
        $report | Should -Match 'show vtp status'
    }

    It 'says an active but not forwarding VLAN points to spanning tree or pruning' {
        $report = Invoke-Comparer -Local (Get-TrunkText -Forwarding '20,99') -Remote (Get-TrunkText -Port 'Gi1/0/3') -Extra @{ Vlan = 10 }
        $report | Should -Match 'VLAN 10 is active but not forwarding on Gi1/0/25'
    }

    It 'says a port missing from the output is not trunking' {
        $report = Invoke-Comparer -Local (Get-TrunkText) -Remote (Get-TrunkText -Port 'Gi1/0/3') -Extra @{ RemotePort = 'Gi1/0/4' }
        $report | Should -Match 'Remote: Gi1/0/4 is not in the output of show interfaces trunk'
        $report | Should -Match 'Trunk ports in the file: Gi1/0/3'
    }

    It 'accepts the long interface name' {
        $report = Invoke-Comparer -Local (Get-TrunkText) -Remote (Get-TrunkText -Port 'Gi1/0/3') -Extra @{ LocalPort = 'GigabitEthernet1/0/25'; RemotePort = 'gigabitethernet1/0/3' }
        $report | Should -Match 'Both ends agree'
    }

    It 'does not confuse TenGigabitEthernet with TwentyFiveGigE' {
        $local = (Get-TrunkText -Port 'Te1/1/1') + (Get-TrunkText -Port 'Twe1/1/1' -Native 1)
        $report = Invoke-Comparer -Local $local -Remote (Get-TrunkText -Port 'Gi1/0/3') -Extra @{ LocalPort = 'TenGigabitEthernet1/1/1' }
        $report | Should -Not -Match 'Native VLAN mismatch'
    }

    It 'asks for a port when the file lists several trunk ports' {
        $local = (Get-TrunkText -Port 'Gi1/0/25') + (Get-TrunkText -Port 'Gi1/0/26')
        { Invoke-Comparer -Local $local -Remote (Get-TrunkText -Port 'Gi1/0/3') } | Should -Throw '*several trunk ports (Gi1/0/25, Gi1/0/26)*'
    }

    It 'expands ranges and keeps the default list fast' {
        $all = '1-4094'
        $report = Invoke-Comparer -Local (Get-TrunkText -Allowed $all -Active '1,10,20,99' -Forwarding '1,10,20,99') -Remote (Get-TrunkText -Port 'Gi1/0/3' -Allowed '1-9,11-4094' -Active '1,20,99' -Forwarding '1,20,99') -Extra @{ Vlan = 10 }
        $report | Should -Match 'Gi1/0/25\s+: 10\r?\n'
        $report | Should -Match 'VLAN 10 is not allowed on Gi1/0/3'
    }

    It 'joins a VLAN list that wraps onto the next line' {
        $local = @(
            'Port        Mode             Encapsulation  Status        Native vlan'
            'Gi1/0/25    on               802.1q         trunking      998'
            ''
            'Port        Vlans allowed on trunk'
            'Gi1/0/25    10,20,30,40,50,60,70,80,'
            '            90,99'
            ''
            'Port        Vlans allowed and active in management domain'
            'Gi1/0/25    10,20,30,40,50,60,70,80,90,99'
            ''
            'Port        Vlans in spanning tree forwarding state and not pruned'
            'Gi1/0/25    10,20,30,40,50,60,70,80,90,99'
        )
        $report = Invoke-Comparer -Local $local -Remote (Get-TrunkText -Port 'Gi1/0/3' -Allowed '10,20,30,40,50,60,70,80,90,99') -Extra @{ Vlan = 99 }
        $report | Should -Match 'Allowed\s+: 10,20,30,40,50,60,70,80,90,99'
        $report | Should -Not -Match 'VLAN 99 is not allowed'
    }

    It 'ignores the other lines of a session capture' {
        $local = @('ACCESS-SW1#show interfaces trunk', '') + (Get-TrunkText) + @('', 'ACCESS-SW1#show vlan brief', 'VLAN Name  Status  Ports', '10   USERS active  Gi1/0/7')
        $report = Invoke-Comparer -Local $local -Remote (Get-TrunkText -Port 'Gi1/0/3')
        $report | Should -Match 'Both ends agree'
    }

    It 'reads none as an empty list' {
        $report = Invoke-Comparer -Local (Get-TrunkText -Forwarding 'none') -Remote (Get-TrunkText -Port 'Gi1/0/3') -Extra @{ Vlan = 10 }
        $report | Should -Match 'Forwarding\s+: none'
        $report | Should -Match 'VLAN 10 is active but not forwarding on Gi1/0/25'
    }

    It 'flags a trunk formed by DTP negotiation and treats n-802.1q as 802.1q' {
        $report = Invoke-Comparer -Local (Get-TrunkText -Mode 'desirable' -Encapsulation 'n-802.1q') -Remote (Get-TrunkText -Port 'Gi1/0/3' -Mode 'auto')
        $report | Should -Match 'Gi1/0/25: mode desirable'
        $report | Should -Match 'Gi1/0/3: mode auto'
        $report | Should -Not -Match 'Different encapsulation'
    }

    It 'reports a port that is not trunking' {
        $report = Invoke-Comparer -Local (Get-TrunkText -Status 'not-trunking') -Remote (Get-TrunkText -Port 'Gi1/0/3')
        $report | Should -Match 'status not-trunking, not trunking'
    }

    It 'stops with a clear message when a file is missing' {
        $missing = Join-Path -Path $TestDrive -ChildPath 'missing.txt'
        $other = Join-Path -Path $TestDrive -ChildPath 'other.txt'
        Set-Content -LiteralPath $other -Value (Get-TrunkText)
        { & $script:Comparer -LocalPath $missing -RemotePath $other } | Should -Throw '*File not found*'
    }

    It 'saves the report only when -OutputPath is given, and honors -WhatIf' {
        $out = Join-Path -Path $TestDrive -ChildPath 'report.txt'
        Invoke-Comparer -Local (Get-TrunkText) -Remote (Get-TrunkText -Port 'Gi1/0/3') -Extra @{ OutputPath = $out; WhatIf = $true } | Out-Null
        Test-Path -LiteralPath $out | Should -BeFalse
        Invoke-Comparer -Local (Get-TrunkText) -Remote (Get-TrunkText -Port 'Gi1/0/3') -Extra @{ OutputPath = $out } | Out-Null
        Get-Content -LiteralPath $out -Raw | Should -Match 'Trunk comparison'
    }
}
