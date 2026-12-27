# Loss Budget and Testing

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](LOSS-BUDGET-AND-TESTING.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](LOSS-BUDGET-AND-TESTING.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-15%E2%80%9330%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Fiber%20%7C%20Cisco%20IOS%20XE-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | How much light a fiber link may lose, and how to measure what it really loses. |
| **Sender** | **bazeeza** |
| **Message** | Calculate the loss budget of a link from its length, connections and splices, check it against the transceivers, measure the loss with a light source and power meter, and use the switch's optical readings as a quick estimate. |
| **Receiver** | Field and network technicians, telecommunication students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Cisco IOS XE `show` commands · light source and power meter |
| **Reference** | [FOA: Calculating fiber optic loss budgets](https://www.thefoa.org/tech/lossbudg.htm) · [FOA: Five ways to test loss](https://www.thefoa.org/tech/ref/testing/5ways/fiveways.html) · [Cisco: 10GBASE SFP+ modules data sheet](https://www.cisco.com/c/en/us/products/collateral/interfaces-modules/transceiver-modules/data_sheet_c78-455693.html) · [Cisco: SFP modules for Gigabit Ethernet data sheet](https://www.cisco.com/c/en/us/products/collateral/interfaces-modules/gigabit-ethernet-gbic-sfp-modules/product_data_sheet0900aecd8033f885.html) · [Cisco: Troubleshoot transceivers in Cisco IOS XE](https://www.cisco.com/c/en/us/support/docs/ios-nx-os-software/ios-xe-17/226619-troubleshoot-transceivers-in-cisco-ios.html) |

---

> [!NOTE]
> **Key points**
>
> - Calculate the loss budget before testing, as the sum of the fiber, connection and splice losses, using the maximum values of the cabling standard.
> - The loss of the link must also stay lower than the power budget of the transceivers, with some margin left: check both numbers.
> - The light source and power meter test is the reference test: inspect and clean every connector first, and write down the reference method with the result.
> - Connectors dominate short links: a dirty connector can add several dB and is enough to take a short link down while the fiber itself is fine.
> - The readings of `show interfaces TenGigabitEthernet1/1/1 transceiver detail` are a quick estimate to decide where to look, not to certify a link.
> - Compare the measured loss with the budget, per fiber and per wavelength: lower is a pass, higher is a fail.

## Objective

"Is this link good?" has a numeric answer. Every fiber, connection and splice loses a little light, and the sum must stay below what the cabling standard allows and what the transceivers can tolerate. This guide shows how to calculate that number before testing, so that a measurement can be read as **pass** or **fail** instead of "looks OK".

Back to the main runbook: [20 Fiber Optic Basics](README.md).

## Prerequisites

- [ ] The link length, and the number of connections and splices on the path (from the cabling records or the labels)
- [ ] The fiber type (OM3, OM4, OS2...) and the operating wavelength of the transceivers
- [ ] The data sheet of the transceivers, for their power budget
- [ ] For a measurement: a light source and a power meter for that wavelength, test reference cords of the same fiber type, inspection and cleaning tools

---

## Calculate a loss budget

The loss budget of a link is the sum of the losses of its parts:

```text
Loss budget (dB) = fiber length (km) x fiber attenuation (dB/km)
                 + number of connections x loss per connection (dB)
                 + number of splices x loss per splice (dB)
```

A **connection** is one mated pair of connectors (a patch cord plugged into a panel port). Use the maximum values of the cabling standard, so that a link built to the standard always passes. The values below are the TIA-568 maximums, as listed by the Fiber Optic Association:

| Component | Maximum loss |
|---|---|
| Multimode fiber at 850 nm | 3.5 dB/km |
| Multimode fiber at 1300 nm | 1.5 dB/km |
| Single-mode fiber, inside plant, at 1310 and 1550 nm | 1.0 dB/km |
| Single-mode fiber, outside plant, at 1310 and 1550 nm | 0.5 dB/km |
| Connection (mated connector pair) | 0.75 dB |
| Splice | 0.3 dB |

### Example 1: multimode link inside a building

A 150 m OM4 link from a patch panel in one telecommunications room to a patch panel in another, tested panel to panel at 850 nm, with one connection at each end and no splice:

```text
Fiber        : 0.150 km x 3.5 dB/km = 0.53 dB
Connections  : 2 x 0.75 dB          = 1.50 dB
Splices      : 0                    = 0.00 dB
Loss budget                         = 2.03 dB
```

### Example 2: single-mode link between two buildings

A 2 km outside plant single-mode link at 1310 nm, with one connection at each end and two splices where the outdoor cable meets the indoor cable:

```text
Fiber        : 2.0 km x 0.5 dB/km   = 1.00 dB
Connections  : 2 x 0.75 dB          = 1.50 dB
Splices      : 2 x 0.3 dB           = 0.60 dB
Loss budget                         = 3.10 dB
```

These are calculations, not measurements: the real loss of a well-built link is usually lower, because typical connector and splice losses are well under the maximums.

> [!NOTE]
> Connectors dominate short links. In example 1, the two connections are three quarters of the budget: that is why a dirty connector, which can add several dB, is enough to take a short link down while the fiber itself is fine.

## Compare with the transceivers

The transceivers have their own limit: the **power budget**, the difference between the weakest light the transmitter may send and the weakest light the receiver can still read. It comes from the data sheet:

```text
Power budget (dB) = minimum Tx power (dBm) - receiver sensitivity (dBm)
```

The link works when the loss of the link is **lower** than the power budget, with some margin left for ageing and future repairs. A link that is inside the cabling loss budget but uses transceivers with a smaller power budget is still a problem: check both numbers.

Values from the Cisco data sheets of common transceivers, with the power budget calculated from them:

| Transceiver | Minimum Tx | Minimum Rx | Power budget | Maximum loss of the link given by the data sheet |
|---|---|---|---|---|
| 1000BASE-SX | -9.5 dBm | -17 dBm | 7.5 dB | 3.6 dB on OM2, 5 dB on OM3, OM4 and OM5 |
| 1000BASE-LX/LH | -9.5 dBm | -20 dBm | 10.5 dB | 6 dB on single-mode |
| 10GBASE-SR | -7.3 dBm | -9.9 dBm | 2.6 dB | Not given in the table: use the power budget and the reach |
| 10GBASE-LR | -8.2 dBm | -14.4 dBm | 6.2 dB | Not given in the table: use the power budget and the reach |

Two lessons from this table:

- **The power budget is not enough at 1 Gb/s.** The data sheet gives a lower maximum loss for the link, and both limits must be met: a 1000BASE-SX link on OM2 that loses 5 dB is out of specification, even though 7.5 dB looks sufficient.
- **10GBASE-SR leaves almost no room.** Example 1 (2.03 dB) uses most of its 2.6 dB: one dirty connector can take the link down, and the margin of about 3 dB that the Fiber Optic Association recommends does not exist. Keep the number of patch panels low on these links.

### Too much light

On short single-mode links, also check the **maximum** receive power: a long-reach transceiver can overload, and even damage, the receiver at the other end of a short fiber. Values from Cisco's 10 Gb/s data sheet:

| Transceiver | Maximum Rx | Fixed attenuator required by the data sheet |
|---|---|---|
| 10GBASE-SR | -1.0 dBm | None listed |
| 10GBASE-LR | 0.5 dBm | None listed |
| 10GBASE-ER | -1 dBm | 5 dB under 20 km |
| 10GBASE-ZR | -7 dBm | 15 dB under 5 km, 10 dB from 5 to 25 km, 5 dB from 25 to 45 km |

Never test a pair of ER or ZR transceivers back to back with a short patch cord and no attenuator.

## Measure the loss with a light source and power meter

This is the reference test for a fiber link, used to accept new cabling and to prove a fault.

1. **Inspect and clean** the test reference cords and every connector to be tested ([step 3 of the runbook](README.md#step-3--inspect-and-clean-every-connector)).
2. **Set the reference:** connect the light source to the power meter with the reference cords, and set the meter to 0 dB (or note the reading) at the wavelength to test. The way the reference is set (with one, two or three reference cords) decides which connections are included in the result: use the method required by the cabling standard or the contractor, and **write it down** with the result.
3. **Connect the link** between the reference cords, without unplugging the cord from the source.
4. **Read the loss** in dB at each operating wavelength: 850 and 1300 nm on multimode, 1310 and 1550 nm on single-mode.
5. **Compare** with the loss budget: lower is a pass, higher is a fail.

**Expected result:** a loss per fiber and per wavelength, all below the budget, recorded with the date, the equipment and the reference method.

### Match the budget with the reference method

Setting the meter to 0 dB through several cords hides the connections between those cords: the result is lower for the same link. The budget must leave out the same number of connections, or a bad link passes:

| Reference set with | Connections hidden in the reference | Connections to count in the budget | Limit for example 1 |
|---|---|---|---|
| 1 cord | 0 | All, with both ends of the link | 2.03 dB |
| 2 cords | 1 | All but one | 1.28 dB |
| 3 cords | 2 | All but the two ends | 0.53 dB |

In a test published by the Fiber Optic Association, the same 520 m multimode link at 850 nm gave 2.96 dB with one cord, 2.66 dB with two and 2.48 dB with three. A loss without its reference method cannot be compared with anything.

## Estimate the loss from the switch

When both ends have transceivers with digital optical monitoring, the switches give a quick estimate without unplugging anything:

```text
show interfaces TenGigabitEthernet1/1/1 transceiver detail
```

```text
Estimated loss (dB) = Tx power at the far end (dBm) - Rx power at the near end (dBm)
```

Do it in both directions, one fiber at a time: switch A Tx to switch B Rx, then switch B Tx to switch A Rx. Two different losses on the two fibers of one link point to the fiber or connector with the problem.

The transceiver readings are less precise than a calibrated power meter. Use them to decide where to look and to compare before and after cleaning, not to certify a link. The guide [Optical readings on the switch](OPTICAL-READINGS.md) explains the thresholds, and [`Compare-OpticalPower.ps1`](Compare-OpticalPower.ps1) does this subtraction in both directions.

## Read the result

```mermaid
flowchart TD
    M["Measured loss, per fiber<br/>and per wavelength"] --> B{"Below the<br/>loss budget?"}
    B -->|Yes| U{"Link up and stable?"}
    U -->|Yes| G["The link is good:<br/>record the values"]
    U -->|"No, link down"| N["Not a loss problem: polarity,<br/>transceiver type or port configuration"]
    B -->|No| F{"Above the budget<br/>on how many fibers?"}
    F -->|One fiber only| F1["Inspect and clean that path again,<br/>then an OTDR to locate it"]
    F -->|Both fibers| F2["Clean every connection,<br/>then an OTDR"]
```

| Result | Meaning | Next step |
|---|---|---|
| Loss below the budget, link up and stable | The link is good | Record the values for the next comparison |
| Loss below the budget, link down | Not a loss problem | Polarity ([step 4](README.md#step-4--check-polarity)), transceiver type ([step 1](README.md#step-1--identify-both-ends)) or port configuration |
| Loss above the budget on one fiber only | One connector, splice or cord on that fiber | Inspect and clean that path again; then an OTDR to locate it |
| Loss above the budget on both fibers | Dirty or damaged connections on the shared path, or a damaged cable | Clean every connection; then an OTDR |
| Loss much higher at 1550 nm than at 1310 nm on single-mode | Tight bends: longer wavelengths leak more at bends | Check the cable path in the racks and trays |

## Automated calculation

[`Get-FiberLossBudget.ps1`](Get-FiberLossBudget.ps1) does this arithmetic with the maximum values of the table above. It works offline and reads nothing from the PC or the switches:

```powershell
# Example 1, then example 2 with a loss of 1.9 dB read on the meter
.\Get-FiberLossBudget.ps1 -LengthKm 0.15 -FiberType Multimode -WavelengthNm 850
.\Get-FiberLossBudget.ps1 -LengthKm 2 -FiberType SingleModeOutside -WavelengthNm 1310 -Splices 2 -MeasuredLossDb 1.9
# Example 1 with a two-cord reference and the power values of a 10GBASE-SR transceiver
.\Get-FiberLossBudget.ps1 -LengthKm 0.15 -FiberType Multimode -WavelengthNm 850 -ReferenceCords 2 -TxMinDbm -7.3 -RxMinDbm -9.9
```

| Value | Meaning |
|---|---|
| `LossBudgetDb` | The loss budget with every connection |
| `TestLimitDb` | The limit for the meter, without the connections hidden by the reference method (`-ReferenceCords`, 1 by default) |
| `Verdict` | `Pass` or `Fail` for `-MeasuredLossDb`; a negative loss is reported as invalid |
| `PowerLeftDb` | What is left of the power budget if the link loses its whole budget: a negative value means that these transceivers do not suit the link |

`-Connections` counts the one at each end of the link, and is 2 by default. The script does not know the maximum loss given by a data sheet at 1 Gb/s: check it in the [transceiver table](#compare-with-the-transceivers).

---

## Verification

- [ ] The loss budget of the link is written in the ticket or the cabling record, with the values used
- [ ] The measured loss (or the estimate from the switch) is compared with it, per fiber and per wavelength
- [ ] The reference method and the test equipment are recorded with any meter measurement

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| The meter shows a gain (negative loss) | The reference was set with dirty cords, or the cord was unplugged from the source after the reference | Clean the cords, set the reference again without disconnecting the source |
| Results change each time the link is reconnected | A dirty or worn connector, often a test cord | Inspect and clean; replace worn test cords |
| No transceiver readings on the switch | Monitoring is turned off, or the transceiver or the platform does not support it | [Check the monitoring](OPTICAL-READINGS.md#step-2--turn-the-monitoring-on-if-it-is-off), then use a light source and power meter |

## Rollback

Calculations and measurements change nothing on the link. Unplugging a link to test it cuts the traffic it carries: do it in a change window and reconnect with clean connectors.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 20: Fiber Optic Basics](README.md) · [Contents](../README.md#runbooks)
