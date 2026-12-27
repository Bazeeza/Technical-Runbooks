# Pester 5 tests for 20-Fiber-Optic-Basics/Compare-OpticalPower.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
# The sample text is made up. Its layout follows the examples of Cisco's command references: a value,
# an optional flag, four thresholds, and a Lane column on recent versions.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Compare = Join-Path -Path $root -ChildPath '20-Fiber-Optic-Basics/Compare-OpticalPower.ps1'

    # Writes a capture with one row per port in each table. Each row is the text after the port name.
    function Export-Capture {
        param([string]$Name, [System.Collections.IDictionary]$Tx, [System.Collections.IDictionary]$Rx)
        $lines = @(
            'switch#show interfaces transceiver detail'
            '++ : high alarm, +  : high warning, -  : low warning, -- : low alarm.'
            ''
            '                              High Alarm  High Warn  Low Warn   Low Alarm'
            '           Temperature        Threshold   Threshold  Threshold  Threshold'
            'Port       (Celsius)          (Celsius)   (Celsius)  (Celsius)  (Celsius)'
            '---------  -----------------  ----------  ---------  ---------  ---------'
            'Te1/1/1    30.1               75.0        70.0       0.0        -5.0'
            ''
            '           Optical            High Alarm  High Warn  Low Warn   Low Alarm'
            '           Transmit Power     Threshold   Threshold  Threshold  Threshold'
            'Port       (dBm)              (dBm)       (dBm)      (dBm)      (dBm)'
            '---------  -----------------  ----------  ---------  ---------  ---------'
        )
        $lines += @($Tx.Keys | ForEach-Object { '{0}    {1}' -f $_, $Tx[$_] })
        $lines += @(
            ''
            '           Optical            High Alarm  High Warn  Low Warn   Low Alarm'
            '           Receive Power      Threshold   Threshold  Threshold  Threshold'
            'Port       (dBm)              (dBm)       (dBm)      (dBm)      (dBm)'
            '---------  -----------------  ----------  ---------  ---------  ---------'
        )
        $lines += @($Rx.Keys | ForEach-Object { '{0}    {1}' -f $_, $Rx[$_] })
        $lines += 'switch#'
        $path = Join-Path -Path $TestDrive -ChildPath $Name
        Set-Content -LiteralPath $path -Value $lines -Encoding ASCII
        return $path
    }

    $script:TxLimits = '1.7  -1.3  -7.3  -11.3'
    $script:RxLimits = '2.0  -1.0  -9.9  -13.9'

    # Compares switch A (always healthy, Tx -2.0) with a switch B that has the given readings
    function Invoke-Comparison {
        param([string]$RemoteTx = '-2.5', [string]$RemoteRx = '-3.5', [hashtable]$Option = @{})
        $a = Export-Capture -Name 'a.txt' -Tx @{ 'Te1/1/1' = "-2.0  $script:TxLimits" } -Rx @{ 'Te1/1/1' = "-4.0  $script:RxLimits" }
        $b = Export-Capture -Name 'b.txt' -Tx @{ 'Te1/1/4' = "$RemoteTx  $script:TxLimits" } -Rx @{ 'Te1/1/4' = "$RemoteRx  $script:RxLimits" }
        & $script:Compare -LocalPath $a -RemotePath $b @Option
    }
}

Describe 'Compare-OpticalPower.ps1' {

    Context 'Loss of each fiber' {

        It 'crosses the Tx of one end with the Rx of the other' {
            $r = @(Invoke-Comparison)
            $r.Count | Should -Be 2
            $r[0].From | Should -Be 'Te1/1/1'
            $r[0].To | Should -Be 'Te1/1/4'
            $r[0].LossDb | Should -Be 1.5
            $r[1].From | Should -Be 'Te1/1/4'
            $r[1].LossDb | Should -Be 1.5
            $r.Verdict | Should -Be @('OK', 'OK')
        }

        It 'gives the margin above the low warning threshold' {
            (Invoke-Comparison)[0].RxMarginDb | Should -Be 6.4
        }

        It 'compares the loss with the budget of the link' {
            (Invoke-Comparison -Option @{ MaxLossDb = 1.5 })[0].Verdict | Should -Be 'OK'
            (Invoke-Comparison -Option @{ MaxLossDb = 1.4 })[0].Verdict | Should -Match '^Loss over the budget'
        }
    }

    Context 'Verdict' {

        It 'reports <Rx> as <Expected>' -ForEach @(
            @{ Rx = '-10.5 -'; Flag = '-'; Expected = 'Rx low warning' }
            @{ Rx = '-16.7 --'; Flag = '--'; Expected = 'Rx low alarm' }
            @{ Rx = '-40.0 --'; Flag = '--'; Expected = 'No light received' }
            @{ Rx = '2.5 ++'; Flag = '++'; Expected = 'Too much light' }
        ) {
            $r = (Invoke-Comparison -RemoteRx $Rx)[0]
            $r.RxFlag | Should -Be $Flag
            $r.Verdict | Should -Match ('^' + $Expected)
        }

        It 'blames only the fiber with the problem' {
            $r = @(Invoke-Comparison -RemoteRx '-16.7 --')
            $r[0].Verdict | Should -Match '^Rx low alarm'
            $r[1].Verdict | Should -Be 'OK'
        }

        It 'blames the transmitter before the fiber when no light is sent' {
            (Invoke-Comparison -RemoteTx '-40.0 --')[1].Verdict | Should -Match '^Weak transmitter'
        }

        It 'does not call a missing reading a success' {
            $r = (Invoke-Comparison -RemoteRx 'N/A')[0]
            $r.LossDb | Should -BeNullOrEmpty
            $r.Verdict | Should -Match '^No reading'
        }

        It 'accepts a small gain but refuses a large one' {
            (Invoke-Comparison -RemoteTx '-4.5')[1].Verdict | Should -Be 'OK'
            (Invoke-Comparison -RemoteTx '-7.2')[1].Verdict | Should -Match '^Invalid'
        }
    }

    Context 'Layouts of the switch output' {

        It 'reads <Case>' -ForEach @(
            @{ Case = 'a lane column'; Rx = 'N/A  -3.5'; Value = -3.5 }
            @{ Case = 'a numbered lane'; Rx = '1  -3.5'; Value = -3.5 }
            @{ Case = 'a raw readout in parentheses'; Rx = '-3.5 ( -3.7)'; Value = -3.5 }
            @{ Case = 'a flag stuck to the value'; Rx = '-10.5-'; Value = -10.5 }
        ) {
            (Invoke-Comparison -RemoteRx $Rx)[0].RxDbm | Should -Be $Value
        }

        It 'finds a port by its long name in a file with several ports' {
            $ports = [ordered]@{ 'Te1/1/1' = "-2.0  $script:TxLimits"; 'Te1/1/2' = "-3.0  $script:TxLimits" }
            $rx = [ordered]@{ 'Te1/1/1' = "-4.0  $script:RxLimits"; 'Te1/1/2' = "-5.0  $script:RxLimits" }
            $file = Export-Capture -Name 'many.txt' -Tx $ports -Rx $rx
            $r = @(& $script:Compare -LocalPath $file -RemotePath $file -LocalPort 'TenGigabitEthernet1/1/2' -RemotePort 'te1/1/1')
            $r[0].TxDbm | Should -Be (-3)
            $r[0].RxDbm | Should -Be (-4)
            { & $script:Compare -LocalPath $file -RemotePath $file } | Should -Throw '*lists several ports*-LocalPort*'
            { & $script:Compare -LocalPath $file -RemotePath $file -LocalPort 'Te1/1/9' } | Should -Throw '*No Tx and Rx power*'
        }
    }

    Context 'Files that cannot be compared' {

        It 'refuses a file without a power table' {
            $file = Join-Path -Path $TestDrive -ChildPath 'other.txt'
            Set-Content -LiteralPath $file -Value 'Te1/1/1  uplink  connected  trunk  full  10G' -Encoding ASCII
            { & $script:Compare -LocalPath $file -RemotePath $file } | Should -Throw '*No power table*'
        }

        It 'refuses a missing file' {
            { & $script:Compare -LocalPath (Join-Path $TestDrive 'none.txt') -RemotePath (Join-Path $TestDrive 'none.txt') } | Should -Throw '*File not found*'
        }

        It 'refuses a transceiver with several lanes' {
            $file = Export-Capture -Name 'one.txt' -Tx @{ 'Te1/1/1' = "-2.0  $script:TxLimits" } -Rx @{ 'Te1/1/1' = "-4.0  $script:RxLimits" }
            Add-Content -LiteralPath $file -Value "Te1/1/1    2  -4.1  $script:RxLimits" -Encoding ASCII
            { & $script:Compare -LocalPath $file -RemotePath $file } | Should -Throw '*several lanes are not supported*'
        }
    }
}
