# Pester 5 tests for 20-Fiber-Optic-Basics/Get-FiberLossBudget.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
# The script only calculates: the tests check it against the worked examples of the guide and of the
# Fiber Optic Association (https://www.thefoa.org/tech/lossbudg.htm).

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Calculator = Join-Path -Path $root -ChildPath '20-Fiber-Optic-Basics/Get-FiberLossBudget.ps1'
}

Describe 'Get-FiberLossBudget.ps1' {

    Context 'Loss budget' {

        It 'gives the 2.03 dB of example 1 of the guide' {
            $r = & $script:Calculator -LengthKm 0.15 -FiberType Multimode -WavelengthNm 850
            $r.FiberLossDb | Should -Be 0.53
            $r.ConnectionLossDb | Should -Be 1.5
            $r.LossBudgetDb | Should -Be 2.03
            $r.Verdict | Should -Be 'Not measured'
        }

        It 'gives the 3.10 dB of example 2 of the guide' {
            $r = & $script:Calculator -LengthKm 2 -FiberType SingleModeOutside -WavelengthNm 1310 -Splices 2
            $r.SpliceLossDb | Should -Be 0.6
            $r.LossBudgetDb | Should -Be 3.1
        }

        It 'gives the maximum of the FOA example at <Wavelength> nm' -ForEach @(
            @{ Wavelength = 850; Expected = 3.25 }
            @{ Wavelength = 1300; Expected = 2.85 }
        ) {
            $r = & $script:Calculator -LengthKm 0.2 -FiberType Multimode -WavelengthNm $Wavelength -Connections 3 -Splices 1
            $r.LossBudgetDb | Should -Be $Expected
        }

        It 'allows more loss per kilometre inside a building than outside' {
            (& $script:Calculator -LengthKm 1 -FiberType SingleModeInside -WavelengthNm 1550).FiberLossDb | Should -Be 1
            (& $script:Calculator -LengthKm 1 -FiberType SingleModeOutside -WavelengthNm 1550).FiberLossDb | Should -Be 0.5
        }

        It 'refuses <Type> at <Wavelength> nm' -ForEach @(
            @{ Type = 'Multimode'; Wavelength = 1310 }
            @{ Type = 'SingleModeOutside'; Wavelength = 850 }
        ) {
            { & $script:Calculator -LengthKm 1 -FiberType $Type -WavelengthNm $Wavelength } | Should -Throw '*is not tested at*'
        }
    }

    Context 'Reference method and verdict' {

        It 'removes the hidden connections with <Cords> reference cord(s)' -ForEach @(
            @{ Cords = 1; Limit = 2.03 }
            @{ Cords = 2; Limit = 1.28 }
            @{ Cords = 3; Limit = 0.53 }
        ) {
            $r = & $script:Calculator -LengthKm 0.15 -FiberType Multimode -WavelengthNm 850 -ReferenceCords $Cords
            $r.TestLimitDb | Should -Be $Limit
            $r.LossBudgetDb | Should -Be 2.03
        }

        It 'never counts a negative number of connections' {
            (& $script:Calculator -LengthKm 1 -FiberType Multimode -WavelengthNm 850 -Connections 0 -ReferenceCords 3).TestLimitDb | Should -Be 3.5
        }

        It 'can fail with three cords a loss that passes with one' {
            $link = @{ LengthKm = 0.15; FiberType = 'Multimode'; WavelengthNm = 850; MeasuredLossDb = 1.5 }
            (& $script:Calculator @link -ReferenceCords 1).Verdict | Should -Be 'Pass'
            (& $script:Calculator @link -ReferenceCords 3).Verdict | Should -Be 'Fail'
        }

        It 'accepts a loss equal to the limit and a loss of 0 dB' {
            $link = @{ LengthKm = 2; FiberType = 'SingleModeOutside'; WavelengthNm = 1310; Splices = 2 }
            (& $script:Calculator @link -MeasuredLossDb 3.1).Verdict | Should -Be 'Pass'
            (& $script:Calculator @link -MeasuredLossDb 0).Verdict | Should -Be 'Pass'
        }

        It 'does not call a gain a pass' {
            (& $script:Calculator -LengthKm 1 -FiberType Multimode -WavelengthNm 850 -MeasuredLossDb -0.4).Verdict | Should -Match '^Invalid'
        }
    }

    Context 'Transceivers' {

        It 'subtracts the loss of the link from the power budget' {
            $r = & $script:Calculator -LengthKm 0.15 -FiberType Multimode -WavelengthNm 850 -TxMinDbm -7.3 -RxMinDbm -9.9
            $r.PowerBudgetDb | Should -Be 2.6
            # 2.6 - 2.025 = 0.575
            $r.PowerLeftDb | Should -Be 0.58
        }

        It 'shows a negative value when the link loses more than the transceivers allow' {
            (& $script:Calculator -LengthKm 0.4 -FiberType Multimode -WavelengthNm 850 -TxMinDbm -7.3 -RxMinDbm -9.9).PowerLeftDb | Should -BeLessThan 0
        }

        It 'refuses one power value without the other' {
            { & $script:Calculator -LengthKm 1 -FiberType Multimode -WavelengthNm 850 -TxMinDbm -7.3 } | Should -Throw '*both -TxMinDbm and -RxMinDbm*'
        }
    }
}
