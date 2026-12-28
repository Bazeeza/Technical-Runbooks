# Pester 5 tests for 21-IP-Phone-Provisioning/Test-PhonePortConfig.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
# The sample text is made up. One test also reads the switch baseline of runbook 11.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Check = Join-Path -Path $root -ChildPath '21-IP-Phone-Provisioning/Test-PhonePortConfig.ps1'
    $script:Baseline = Join-Path -Path $root -ChildPath '11-Cisco-Switch-Baseline/access-switch-baseline.cfg'

    $script:Good = @(
        'switchport access vlan 10'
        'switchport mode access'
        'switchport voice vlan 20'
        'switchport port-security maximum 3'
        'switchport port-security'
        'spanning-tree portfast'
    )

    # Writes a file with one port, and optional global lines before it
    function Export-Config {
        param([string[]]$Line = $script:Good, [string[]]$Global = @(), [string]$Name = 'GigabitEthernet1/0/7')
        $path = Join-Path -Path $TestDrive -ChildPath 'port.txt'
        $text = $Global + @('!', ('interface {0}' -f $Name)) + @($Line | ForEach-Object { ' ' + $_ }) + @('!', 'end')
        Set-Content -LiteralPath $path -Value $text -Encoding ASCII
        return $path
    }
}

Describe 'Test-PhonePortConfig.ps1' {

    Context 'A port that follows the baseline' {

        It 'is ready, with its values' {
            $r = & $script:Check -Path (Export-Config) -DataVlan 10 -VoiceVlan 20
            $r.Port | Should -Be 'GigabitEthernet1/0/7'
            $r.DataVlan | Should -Be '10'
            $r.VoiceVlan | Should -Be '20'
            $r.PortFast | Should -BeTrue
            $r.SecureMaximum | Should -Be 3
            $r.Verdict | Should -Be 'Ready'
            $r.Problems.Count | Should -Be 0
        }

        It 'accepts the user ports of runbook 11 for a Cisco phone' {
            $r = @(& $script:Check -Path $script:Baseline -DataVlan 10 -VoiceVlan 20)
            $r.Count | Should -Be 1
            $r[0].Port | Should -Match '^range GigabitEthernet1/0/1'
            $r[0].Verdict | Should -Be 'Ready'
        }

        It 'reports that the baseline leaves LLDP off for other phones' {
            $r = & $script:Check -Path $script:Baseline -Discovery LLDP
            $r.Verdict | Should -Be 'Not ready'
            $r.Problems | Should -BeLike '*lldp run*'
        }
    }

    Context 'Problems on the port' {

        It 'finds <Case>' -ForEach @(
            @{ Case = 'a missing voice VLAN'; Remove = 'switchport voice vlan 20'; Add = @(); Expected = 'No "switchport voice vlan"*' }
            @{ Case = 'another voice VLAN'; Remove = 'switchport voice vlan 20'; Add = @('switchport voice vlan 30'); Expected = 'Voice VLAN 30 instead of 20' }
            @{ Case = 'a voice VLAN without a number'; Remove = 'switchport voice vlan 20'; Add = @('switchport voice vlan dot1p'); Expected = 'Voice VLAN set to "dot1p"*' }
            @{ Case = 'another data VLAN'; Remove = 'switchport access vlan 10'; Add = @('switchport access vlan 11'); Expected = 'Data VLAN 11 instead of 10' }
            @{ Case = 'the default data VLAN'; Remove = 'switchport access vlan 10'; Add = @(); Expected = 'Data VLAN 1 instead of 10' }
            @{ Case = 'PoE turned off'; Remove = ''; Add = @('power inline never'); Expected = '"power inline never"*' }
            @{ Case = 'CDP turned off on the port'; Remove = ''; Add = @('no cdp enable'); Expected = 'CDP is off on this port*' }
            @{ Case = 'the default of one secure address'; Remove = 'switchport port-security maximum 3'; Add = @(); Expected = 'Port security allows 1 *' }
        ) {
            $lines = @($script:Good | Where-Object { $_ -ne $Remove }) + $Add
            $r = & $script:Check -Path (Export-Config -Line $lines) -DataVlan 10 -VoiceVlan 20
            $r.Verdict | Should -Be 'Not ready'
            @($r.Problems).Count | Should -Be 1
            $r.Problems[0] | Should -BeLike $Expected
        }

        It 'finds a voice VLAN equal to the data VLAN' {
            $lines = $script:Good -replace 'voice vlan 20', 'voice vlan 10'
            (& $script:Check -Path (Export-Config -Line $lines)).Problems | Should -BeLike '*are the same (10)'
        }

        It 'finds CDP turned off on the whole switch' {
            (& $script:Check -Path (Export-Config -Global 'no cdp run')).Problems | Should -BeLike 'CDP is off on the whole switch*'
        }

        It 'ignores port security lines when port security is not enabled' {
            $lines = @($script:Good | Where-Object { $_ -notlike '*port-security*' }) + 'switchport port-security maximum 1'
            $r = & $script:Check -Path (Export-Config -Line $lines)
            $r.SecureMaximum | Should -BeNullOrEmpty
            $r.Verdict | Should -Be 'Ready'
        }
    }

    Context 'What the file cannot prove' {

        It 'warns, without a problem, when an extract does not show lldp run' {
            $r = & $script:Check -Path (Export-Config) -Discovery LLDP
            $r.Verdict | Should -Be 'Check'
            $r.Warnings | Should -BeLike '*show lldp*'
        }

        It 'accepts lldp run in a full configuration' {
            $path = Export-Config -Global 'hostname SW-ACCESS-01', 'lldp run'
            (& $script:Check -Path $path -Discovery LLDP).Verdict | Should -Be 'Ready'
        }

        It 'warns when PortFast is missing, but accepts the global default' {
            $lines = @($script:Good | Where-Object { $_ -notlike 'spanning-tree*' })
            (& $script:Check -Path (Export-Config -Line $lines)).Verdict | Should -Be 'Check'
            (& $script:Check -Path (Export-Config -Line $lines -Global 'spanning-tree portfast default')).Verdict | Should -Be 'Ready'
        }

        It 'does not judge a port that uses a template' {
            $r = & $script:Check -Path (Export-Config -Line 'source template PHONE')
            $r.Verdict | Should -Be 'Check'
            $r.Warnings | Should -BeLike '*template PHONE*show derived-config interface*'
        }
    }

    Context 'Choice of the ports' {

        BeforeAll {
            $script:Many = Join-Path -Path $TestDrive -ChildPath 'many.txt'
            Set-Content -LiteralPath $script:Many -Encoding ASCII -Value @(
                'interface GigabitEthernet1/0/1', ' switchport mode access', ' switchport voice vlan 20', ' spanning-tree portfast', '!'
                'interface GigabitEthernet1/0/2', ' switchport mode access', '!'
                'interface GigabitEthernet1/0/24', ' switchport mode access', ' shutdown', '!'
                'interface GigabitEthernet1/0/25', ' switchport mode trunk', '!'
                'interface Vlan99', ' ip address 192.168.99.11 255.255.255.0', '!'
            )
        }

        It 'checks the user ports only' {
            (& $script:Check -Path $script:Many).Port | Should -Be @('GigabitEthernet1/0/1', 'GigabitEthernet1/0/2')
        }

        It 'finds a port by its short name, even a trunk or a port that is shut down' {
            (& $script:Check -Path $script:Many -Port 'gi1/0/25').Problems[0] | Should -BeLike 'The port is a trunk*'
            (& $script:Check -Path $script:Many -Port 'Gi1/0/24').Problems[0] | Should -Be 'The port is shut down'
        }

        It 'refuses a port that is not in the file' {
            { & $script:Check -Path $script:Many -Port 'Gi1/0/9' } | Should -Throw '*Gi1/0/9 is not in the file*'
        }

        It 'refuses a file without an interface, and a missing file' {
            $file = Join-Path -Path $TestDrive -ChildPath 'other.txt'
            Set-Content -LiteralPath $file -Value 'Port  Name  Status' -Encoding ASCII
            { & $script:Check -Path $file } | Should -Throw '*No interface in the file*'
            { & $script:Check -Path (Join-Path $TestDrive 'none.txt') } | Should -Throw '*File not found*'
        }
    }
}
