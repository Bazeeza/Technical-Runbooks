# Optical Readings on the Switch

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](OPTICAL-READINGS.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](OPTICAL-READINGS.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Cisco%20IOS%20XE%20%7C%20PowerShell%205.1-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The optical power that the transceivers of a fiber link report to the switch. |
| **Sender** | **bazeeza** |
| **Message** | Read the Tx and Rx power of both ends, place each value among its four thresholds, recognize the log messages of a weak link, turn the monitoring on when it is off, and compare the two ends to find which fiber has the problem. |
| **Receiver** | Network and field technicians, telecommunication students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Cisco IOS XE commands · PowerShell 5.1 for the offline comparison |
| **Reference** | [Cisco: Troubleshoot transceivers in Cisco IOS XE](https://www.cisco.com/c/en/us/support/docs/ios-nx-os-software/ios-xe-17/226619-troubleshoot-transceivers-in-cisco-ios.html) · [Cisco: Catalyst 9300 interface and hardware commands](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/command_reference/b_179_9300_cr/interface_and_hardware_commands.html) · [Cisco: Troubleshoot port flaps on Catalyst 9000](https://www.cisco.com/c/en/us/support/docs/switches/catalyst-9500-series-switches/218397-troubleshoot-port-flaps-on-catalyst-9000.html) |

---

> [!NOTE]
> **Key points**
>
> - One reading says little: a fiber runs from the Tx of one switch to the Rx of the other, so read both ends before deciding.
> - The value to watch is Rx, compared with the thresholds printed on the same row, which belong to that transceiver model.
> - `-40.0` dBm means no light. On the Rx side, look at the path; on the Tx side, look at the port that sends, which is often shut down.
> - A `THRESHOLD_VIOLATION` message in the logs dates the start of the problem: compare it with the changes made that day.
> - `Compare-OpticalPower.ps1` does the subtraction for both fibers from two text files, without connecting to a switch.

## Objective

Step 2 of the runbook says to read the optical power. This guide explains how to turn those numbers into a decision: which fiber, which direction, and whether the problem is new. It needs no test equipment and does not cut the link, so it comes before any connector is unplugged.

Back to the main runbook: [20 Fiber Optic Basics](README.md).

## Prerequisites

- [ ] Read access to **both** switches (`show` commands)
- [ ] The two ports of the link, from the labels or from `show cdp neighbors`
- [ ] Transceivers that support digital optical monitoring (DOM)
- [ ] For the script: Windows PowerShell 5.1 and the output of both switches saved as text

---

## Step 1 — Read one row

```text
show interfaces TenGigabitEthernet1/1/1 transceiver detail
```

The command prints one table each for the temperature, the voltage, the laser current, the transmit power and the receive power. This made-up receive power table shows the layout; some versions add a `Lane` column after the port:

```text
           Optical            High Alarm  High Warn  Low Warn   Low Alarm
           Receive Power      Threshold   Threshold  Threshold  Threshold
Port       (dBm)              (dBm)       (dBm)      (dBm)      (dBm)
---------  -----------------  ----------  ---------  ---------  ---------
Te1/1/1    -10.5  -           2.0         -1.0       -9.9       -13.9
```

The value, -10.5 dBm, is between the low warning (-9.9) and the low alarm (-13.9): the `-` flag says the same thing.

| Flag | Name | Meaning on the Rx row |
|---|---|---|
| `++` | High alarm | Far too much light: wrong transceiver or missing attenuator |
| `+` | High warning | More light than the receiver is made for |
| none | Normal | Between the two warnings |
| `-` | Low warning | The link may work, with no margin left: clean it before it fails |
| `--` | Low alarm | Not enough light: errors, flapping or link down |

**Expected result:** no flag on any row, at both ends.

> [!NOTE]
> The thresholds come from the transceiver, so two models give two sets of limits. Always compare a value with its own row, never with the numbers of another port or of this example.

## Step 2 — Turn the monitoring on if it is off

Some switches print that **transceiver monitoring is disabled for all interfaces**. Readings can still appear under that line, but the switch does not poll the transceivers by itself. Turning it on is a configuration change, for the network team:

```text
configure terminal
 transceiver type all
  monitoring
 end
```

The switch then polls the transceivers every 600 seconds by default. `monitoring interval` accepts 300 to 3600 seconds, so a message about a weak signal can come several minutes after the fault.

**Expected result:** the line about disabled monitoring is gone from `show interfaces transceiver detail`.

If a transceiver does not support DOM, its values stay `N/A` or it does not appear. `show interfaces transceiver supported-list` lists the models that support it. For the others, use a [light source and power meter](LOSS-BUDGET-AND-TESTING.md#measure-the-loss-with-a-light-source-and-power-meter).

## Step 3 — Look for the start of the problem in the logs

```text
show logging | include SFF8472|UPDOWN|ERR_DISABLE
```

A switch that monitors its transceivers logs the crossing of a threshold, with the value and the limit:

```text
%SFF8472-5-THRESHOLD_VIOLATION: Te1/1: Rx power low warning; Operating value: -13.8 dBm, Threshold value: -9.9 dBm.
```

| What the logs show | What it suggests |
|---|---|
| A low warning that starts at a precise time | Something was touched: a cord moved, a rack door closed on a cable, work in the panel |
| Warnings that return and disappear | A loose connector or a cord under tension |
| The value goes straight to -40 dBm | The light stopped: cord unplugged, fiber cut, or far port shut down |
| Rx warnings on several ports at the same time | A shared cable, panel or device, not one connector |
| The message comes from a port that is not in use | A transceiver without a cord: remove it or shut the port down (network team) |

The right column is a place to start looking, not a proof: confirm it on site.

## Step 4 — Compare the two ends

Subtract in both directions, one fiber at a time:

```text
Loss of fiber 1 (dB) = Tx of switch A (dBm) - Rx of switch B (dBm)
Loss of fiber 2 (dB) = Tx of switch B (dBm) - Rx of switch A (dBm)
```

```mermaid
flowchart TD
    A["Tx and Rx read<br/>on both switches"] --> B{"Tx normal at the<br/>end that sends?"}
    B -->|No| B1["Port shut down or<br/>weak transceiver"]
    B -->|Yes| C{"Rx normal at the<br/>other end?"}
    C -->|"No light, about -40 dBm"| C1["Connectors, polarity,<br/>then a broken fiber"]
    C -->|"Low, with a flag"| C2["Inspect and clean<br/>this path only"]
    C -->|Yes| D{"Loss below the<br/>loss budget?"}
    D -->|No| C2
    D -->|Yes| E["This fiber is good:<br/>check the other direction"]
```

| Fiber 1 | Fiber 2 | Conclusion |
|---|---|---|
| Normal | Normal | The fiber is not the problem: transceiver types, port configuration, errors |
| Low or none | Normal | One path only: the connectors, cord and splices of fiber 1 |
| Low | Low | Something shared: a bent or damaged cable, a dirty duplex connector or a panel |
| None | None | Fibers swapped ([step 4 of the runbook](README.md#step-4--check-polarity)), both cords unplugged, or cable cut |

## Automated comparison

[`Compare-OpticalPower.ps1`](Compare-OpticalPower.ps1) does step 4 on text that you have already copied. Save the output of `show interfaces <port> transceiver detail` of each switch in its own file, then:

```powershell
# One port in each file
.\Compare-OpticalPower.ps1 -LocalPath .\switch-a.txt -RemotePath .\switch-b.txt
# Several ports in the files, and the loss budget of the link
.\Compare-OpticalPower.ps1 -LocalPath .\switch-a.txt -RemotePath .\switch-b.txt -LocalPort Te1/1/1 -RemotePort Te1/1/4 -MaxLossDb 2.03
```

It returns one object per fiber:

| Value | Meaning |
|---|---|
| `TxDbm`, `RxDbm`, `RxFlag` | The power sent by one end, received by the other, and the flag of the receiver |
| `LossDb` | Tx minus Rx |
| `RxMarginDb` | Distance between Rx and its low warning: a small or negative value means no margin |
| `Verdict` | `OK`, or the first problem found with the place to look |

Limits: the script knows only what is in the files, takes -35 dBm or less as "no light" and refuses transceivers with several lanes (40 and 100 Gb/s modules, for example). Its tests use made-up text that follows Cisco's documented layout, not a capture from a real switch: check the first result by hand. Calculate `-MaxLossDb` with [`Get-FiberLossBudget.ps1`](LOSS-BUDGET-AND-TESTING.md#automated-calculation).

---

## Verification

- [ ] No flag on the Tx and Rx rows at both ends
- [ ] The loss is known in both directions and is below the [loss budget](LOSS-BUDGET-AND-TESTING.md#calculate-a-loss-budget)
- [ ] No new `THRESHOLD_VIOLATION` message after the repair, for longer than one polling interval
- [ ] The Tx and Rx values are in the ticket, before and after: they are the reference for the next fault

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `N/A` instead of a value | The transceiver does not support DOM, or nothing is measured | `supported-list`, then a power meter |
| Tx at -40 dBm | The laser is off: the port is shut down or err-disabled, or the transceiver has failed | `show interfaces status`, then swap the transceiver in a change window |
| Rx slightly higher than the Tx of the other end | Imprecision of the readings on a very short link | Nothing to fix if there is no flag |
| Rx much higher than the Tx of the other end | The two ports do not face each other | Check the labels and `show cdp neighbors` |
| Good readings, but errors keep increasing | Not a loss problem | Another transceiver or cord, then the port ([runbook 17](../17-VLAN-and-Trunk-Troubleshooting/README.md) for a trunk) |

## Rollback

The `show` commands change nothing. To turn the monitoring off again, enter `no monitoring` under `transceiver type all`.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 20: Fiber Optic Basics](README.md) · [Loss budget and testing](LOSS-BUDGET-AND-TESTING.md) · [Contents](../README.md#runbooks)
