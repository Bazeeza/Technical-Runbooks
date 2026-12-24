<#
.SYNOPSIS
    Calculates the loss budget of a fiber link and compares it with a measurement and with the
    transceivers. Offline: it reads nothing from the PC or the network.

.DESCRIPTION
    Does the arithmetic of the loss budget guide of runbook 20:

      - Loss budget: length x attenuation + connections x 0.75 dB + splices x 0.3 dB, with the
        TIA-568 maximum values listed by the Fiber Optic Association
      - Test limit: the same budget without the connections that the reference method hides
        (none with one reference cord, one with two cords, two with three cords)
      - Verdict: a loss measured with a light source and power meter against the test limit
      - Power budget: minimum Tx power minus minimum Rx power, from the data sheet, and what is left
        after the loss of the link

.PARAMETER LengthKm
    Length of the link in kilometres. 150 m is 0.15.

.PARAMETER FiberType
    Multimode, SingleModeInside (inside plant) or SingleModeOutside (outside plant).

.PARAMETER WavelengthNm
    Test wavelength: 850 or 1300 for multimode, 1310 or 1550 for single-mode.

.PARAMETER Connections
    Number of mated connector pairs, with the one at each end of the link. Default: 2.

.PARAMETER Splices
    Number of splices. Default: 0.

.PARAMETER ReferenceCords
    Number of reference cords used to set the meter to 0 dB: 1, 2 or 3. Default: 1.

.PARAMETER MeasuredLossDb
    Optional. Loss read on the power meter, in dB.

.PARAMETER TxMinDbm
    Optional, with -RxMinDbm. Minimum transmit power of the transceiver, from its data sheet.

.PARAMETER RxMinDbm
    Optional, with -TxMinDbm. Minimum receive power (sensitivity) of the transceiver at the other end.

.EXAMPLE
    .\Get-FiberLossBudget.ps1 -LengthKm 0.15 -FiberType Multimode -WavelengthNm 850
    Example 1 of the guide: a 150 m multimode link with one connection at each end.

.EXAMPLE
    .\Get-FiberLossBudget.ps1 -LengthKm 2 -FiberType SingleModeOutside -WavelengthNm 1310 -Splices 2 -MeasuredLossDb 1.9
    Example 2 of the guide, compared with a loss of 1.9 dB read on the meter.

.EXAMPLE
    .\Get-FiberLossBudget.ps1 -LengthKm 0.15 -FiberType Multimode -WavelengthNm 850 -TxMinDbm -7.3 -RxMinDbm -9.9
    Compares the link with the power budget of a 10GBASE-SR transceiver.

.NOTES
    Author : bazeeza
    Tested : Windows PowerShell 5.1 on Windows 11
    Source : https://www.thefoa.org/tech/lossbudg.htm
             https://www.thefoa.org/tech/ref/testing/5ways/fiveways.html
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateRange(0.001, 200)]
    [decimal]$LengthKm,

    [Parameter(Mandatory = $true)]
    [ValidateSet('Multimode', 'SingleModeInside', 'SingleModeOutside')]
    [string]$FiberType,

    [Parameter(Mandatory = $true)]
    [ValidateSet(850, 1300, 1310, 1550)]
    [int]$WavelengthNm,

    [ValidateRange(0, 50)]
    [int]$Connections = 2,

    [ValidateRange(0, 200)]
    [int]$Splices = 0,

    [ValidateRange(1, 3)]
    [int]$ReferenceCords = 1,

    [Nullable[decimal]]$MeasuredLossDb,

    [Nullable[decimal]]$TxMinDbm,

    [Nullable[decimal]]$RxMinDbm
)

$ErrorActionPreference = 'Stop'

# Maximum values of TIA-568, in dB/km, as listed by the Fiber Optic Association
$attenuation = @{
    'Multimode 850'          = 3.5d
    'Multimode 1300'         = 1.5d
    'SingleModeInside 1310'  = 1.0d
    'SingleModeInside 1550'  = 1.0d
    'SingleModeOutside 1310' = 0.5d
    'SingleModeOutside 1550' = 0.5d
}
$lossPerConnection = 0.75d
$lossPerSplice = 0.3d

$key = '{0} {1}' -f $FiberType, $WavelengthNm
if (-not $attenuation.ContainsKey($key)) {
    throw ('{0} fiber is not tested at {1} nm: use 850 or 1300 for multimode, 1310 or 1550 for single-mode.' -f $FiberType, $WavelengthNm)
}
if (($null -eq $TxMinDbm) -ne ($null -eq $RxMinDbm)) {
    throw 'Give both -TxMinDbm and -RxMinDbm: the power budget is the difference between them.'
}

# Decimal numbers, rounded half up as on paper: 2.025 dB is written 2.03 dB
function Get-Rounded { param([decimal]$Value) [math]::Round($Value, 2, [MidpointRounding]::AwayFromZero) }

$fiberLoss = $LengthKm * $attenuation[$key]
$spliceLoss = $Splices * $lossPerSplice
$budget = $fiberLoss + $Connections * $lossPerConnection + $spliceLoss

# Each reference cord after the first hides one connection of the link in the 0 dB reference
$counted = [math]::Max(0, $Connections - ($ReferenceCords - 1))
$limit = $fiberLoss + $counted * $lossPerConnection + $spliceLoss

$verdict = 'Not measured'
if ($null -ne $MeasuredLossDb) {
    $verdict = if ($MeasuredLossDb -lt 0) { 'Invalid: a gain is not possible, set the reference again' }
    elseif ($MeasuredLossDb -le $limit) { 'Pass' }
    else { 'Fail' }
}

$powerBudget = $null
$powerLeft = $null
if ($null -ne $TxMinDbm) {
    $powerBudget = Get-Rounded ($TxMinDbm - $RxMinDbm)
    # The transceivers see every connection, whatever the reference method: the worst case is used
    $powerLeft = Get-Rounded ($TxMinDbm - $RxMinDbm - $budget)
}

[pscustomobject]@{
    Link              = '{0} km, {1}, {2} nm' -f $LengthKm.ToString([cultureinfo]::InvariantCulture), $FiberType, $WavelengthNm
    FiberLossDb       = Get-Rounded $fiberLoss
    ConnectionLossDb  = Get-Rounded ($Connections * $lossPerConnection)
    SpliceLossDb      = Get-Rounded $spliceLoss
    LossBudgetDb      = Get-Rounded $budget
    ReferenceCords    = $ReferenceCords
    TestLimitDb       = Get-Rounded $limit
    MeasuredLossDb    = $MeasuredLossDb
    Verdict           = $verdict
    PowerBudgetDb     = $powerBudget
    PowerLeftDb       = $powerLeft
}
