# Fiber Optic Basics: Connectors, Testing and Cleaning

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner%E2%80%93Intermediate-2b9dff?style=flat-square)
![Time](https://img.shields.io/badge/Time-15%E2%80%9345%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Fiber%20%7C%20Cisco%20IOS%20XE-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The fiber links between switches, racks and buildings: recognizing the fiber and connector types, and bringing a fiber link that is down or unstable back up. |
| **Sender** | **bazeeza** |
| **Message** | Identify the fiber, the connectors and the transceivers at both ends, read the optical power from the switch, inspect and clean every connector before blaming anything else, check polarity, and escalate with measurements. |
| **Receiver** | Field and network technicians, telecommunication students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Cisco IOS XE `show` commands · fiber inspection scope, visual fault locator, light source and power meter |
| **Reference** | [FOA: Fiber optic safety](https://www.thefoa.org/tech/safety.htm) · [FOA: Cleaning](https://www.thefoa.org/tech/ref/termination/cleaning.html) · [FOA: Inspection with a microscope](https://www.thefoa.org/tech/ref/testing/test/scope.html) · [FOA: Connector identification](https://www.thefoa.org/tech/connID.htm) · [FOA: Color codes](https://www.thefoa.org/tech/ColCodes.htm) · [FOA: Fiber polarity](https://www.thefoa.org/tech/ref/install/polarity.html) · [FOA: Visual tracing and fault location](https://www.thefoa.org/tech/ref/testing/test/visual.html) · [Cisco: Inspection and cleaning procedures for fiber-optic connections](https://www.cisco.com/c/en/us/support/docs/optical/synchronous-digital-hierarchy-sdh/51834-cleanfiber2.html) · [Cisco: SFP modules for Gigabit Ethernet data sheet](https://www.cisco.com/c/en/us/products/collateral/interfaces-modules/gigabit-ethernet-gbic-sfp-modules/product_data_sheet0900aecd8033f885.html) · [Cisco: Troubleshoot transceivers in Cisco IOS XE](https://www.cisco.com/c/en/us/support/docs/ios-nx-os-software/ios-xe-17/226619-troubleshoot-transceivers-in-cisco-ios.html) · [Cisco: Unsupported transceiver, gbic-invalid](https://www.cisco.com/c/en/us/support/docs/interfaces-modules/gbics/200296-Unsupported-GBIC-SFP-in-sub-module-of.html) |

---

> [!NOTE]
> **Key points**
>
> - Never look into a fiber end, a connector or a transceiver port, because the infrared light is invisible and can damage the eye: inspect only with a fiber inspection scope.
> - Both ends of a link must use transceivers of the same standard and the same fiber type, since single-mode and multimode cannot be mixed and SR never links with LR.
> - Read the Tx and Rx power on both switches with `show interfaces TenGigabitEthernet1/1/1 transceiver detail` before touching the cabling.
> - Inspect, clean, inspect again, then connect, for every connector and every port on the path, because a dirty connector also dirties the clean one it is plugged into.
> - When both ends show no Rx light and the connectors are clean, swap the two fibers of the duplex connector at one end only.
> - If clean, correctly polarized connectors still give too little light, measure the loss, compare it with the loss budget, and escalate with the numbers.

## Objective

Fiber links carry the uplinks of a network: from the access switches to the core, between racks and between buildings. When one goes down, a whole floor can lose the network. Most fiber faults are not broken fibers but **dirty connectors**, **swapped fibers** or **mismatched transceivers**, and all three can be found and fixed in minutes by a technician who knows what to look for. This runbook covers multimode and single-mode duplex links with LC or SC connectors, the most common case in buildings.

The companion guide [Loss budget and testing](LOSS-BUDGET-AND-TESTING.md) explains how to calculate how much loss a link may have, and how to read a power meter or the switch's optical readings against that number.

## Prerequisites

- [ ] The link identification: the two switches and ports, and the patch panel positions at both ends (labels, see [patch panels and labeling](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.md))
- [ ] Read access to both switches (`show` commands)
- [ ] A fiber inspection scope or video probe with the right tip (LC or SC), and fiber cleaning tools: one-click cleaners for ports and connectors, lint-free wipes, cleaning fluid made for fiber
- [ ] Dust caps for every connector and port you open
- [ ] A change window if the link is still in service: unplugging a working uplink cuts every user behind it

---

## Safety first

> [!WARNING]
> Light in network fiber is **infrared**: it is invisible, and it can damage the eye even when nothing seems to be lit. Never look into a fiber end, a connector or a transceiver port, with or without a magnifier. Inspect only with a fiber inspection scope (or a video probe), and only on a fiber that is disconnected from active equipment at the far end, or with the transceiver removed.

- Keep the dust caps on until the moment you connect, and put them back at once.
- Prove that a fiber is dark with a power meter, not with your eyes. A phone camera is not a proof either: the Fiber Optic Association notes that recent phones no longer show infrared light reliably.
- Wear safety glasses with side shields when you handle bare fiber. The Fiber Optic Association considers glass scraps in the eye a more real danger than the light of most networks.
- Fiber shards from a broken or cleaved fiber are tiny glass splinters: drop them in a marked container, never on the floor or the bench, and do not eat or drink at the work area.
- Do not bend a patch cord tighter than its rated bend radius or crush it in a door or a cable tie: the light leaks out at sharp bends.

## Know what you are looking at

### Fiber types

| Type | Core | Jacket colour (common) | Light source | Typical use |
|---|---|---|---|---|
| Single-mode **OS1 / OS2** | 9 µm | Yellow | Laser, 1310 and 1550 nm | Between buildings, long runs, provider links |
| Multimode **OM1** | 62.5 µm | Orange | LED or VCSEL, 850 and 1300 nm | Older installations |
| Multimode **OM2** | 50 µm | Orange | 850 nm | Older installations |
| Multimode **OM3 / OM4** | 50 µm | Aqua (OM4 sometimes violet) | VCSEL, 850 nm | Inside a building, 10 Gb/s and more |
| Multimode **OM5** | 50 µm | Lime green | 850 to 950 nm | Recent data center links |

Single-mode and multimode **cannot be mixed** on one link: the transceivers, the patch cords and the cabling must all be of the same kind.

### Connectors

| Connector | Look | Where it is found |
|---|---|---|
| **LC** | Small, square, latch like an RJ45; duplex pairs clipped together | SFP and SFP+ transceivers, most patch panels |
| **SC** | Larger, square, push-pull | Older panels, provider equipment |
| **ST** | Round, bayonet twist-lock | Old multimode installations |
| **MPO / MTP** | Flat, rectangular, 8 to 24 fibers in one connector | High-density data center trunks |

The ferrule, the white cylinder that holds the fiber, is 1.25 mm wide on an LC connector and 2.5 mm on SC and ST: a cleaning tool or a microscope tip made for one size does not fit the other.

The colour of the connector body also helps, under the TIA-598 colour code. Treat it as a clue and confirm it with the text printed on the cable:

| Connector body | Fiber |
|---|---|
| Beige | Multimode 62.5 µm (OM1) |
| Black | Multimode 50 µm (OM2) |
| Aqua | Multimode 50 µm, laser-optimized (OM3, OM4) |
| Blue | Single-mode |
| Green | Single-mode, angled end face (APC) |

The end face is polished in one of two ways. **UPC** connectors are flat and usually **blue** on single-mode; **APC** connectors are angled at 8 degrees and always **green**. An APC connector must never be mated with a UPC connector: the end faces do not touch correctly, the loss is high and both can be damaged.

### Transceivers

The switch port does not talk to fiber directly: an optical **transceiver** (SFP for 1 Gb/s, SFP+ for 10 Gb/s, and so on) converts the signal to light. Both ends of a link must use transceivers of the **same standard**:

| Standard | Fiber | Wavelength | Reach (per IEEE 802.3, typical cabling) |
|---|---|---|---|
| 1000BASE-SX | Multimode | 850 nm | Up to 550 m on 50 µm fiber of 500 MHz·km (such as OM2) |
| 1000BASE-LX | Single-mode | 1310 nm | Up to 5 km (10 km with many vendors' optics) |
| 10GBASE-SR | Multimode | 850 nm | 300 m on OM3, 400 m on OM4 |
| 10GBASE-LR | Single-mode | 1310 nm | 10 km |

An SR transceiver at one end and an LR transceiver at the other never form a link, even on a perfect fiber.

> [!NOTE]
> There is one documented exception to the rule on mixing fibers. Cisco's data sheet allows 1000BASE-LX/LH transceivers on older multimode fiber, up to 550 m, with a special **mode-conditioning** patch cord at the transceivers. Do not replace such a cord with an ordinary one.

## Decision flow

```mermaid
flowchart TD
    A[Fiber link down or flapping] --> B[Step 1: Same transceiver type<br/>and fiber type at both ends?]
    B -->|No| B1[Replace with matching<br/>transceivers or cords]
    B -->|Yes| C[Step 2: Read the optical<br/>power on both switches]
    C -->|Rx power normal| C1[Not the fiber: check speed,<br/>port config, errors]
    C -->|Rx low or absent| D[Step 3: Inspect and clean<br/>every connector]
    D -->|Link up| OK[Verify and close]
    D -->|Still down| E[Step 4: Check polarity]
    E -->|Link up| OK
    E -->|Still down| F[Step 5: Test the link<br/>and escalate with numbers]
```

## Step 1 — Identify both ends

Follow the link label from one switch port, through the patch panels, to the other switch port, and note for **each end**: the switch and port, the transceiver model, the fiber type of the patch cord (jacket colour) and the connector type.

On each switch:

```text
show interfaces status
show inventory
show interfaces TenGigabitEthernet1/1/1 transceiver detail
```

Replace `TenGigabitEthernet1/1/1` with the uplink port. `show inventory` lists every installed transceiver with its product ID (for example `SFP-10G-SR` or `SFP-10G-LR`).

**Expected result:** the same transceiver standard on both ends, and patch cords of the same fiber type as the transceivers (aqua for SR, yellow for LR, for example).

## Step 2 — Read the optical power

Most modern transceivers report their own measurements (**digital optical monitoring**, DOM): temperature, voltage, laser current, transmitted (**Tx**) and received (**Rx**) power in dBm. Read them on **both** switches:

```text
show interfaces TenGigabitEthernet1/1/1 transceiver detail
```

**Expected result:** a table with the current value and four thresholds (high alarm, high warning, low warning, low alarm). Flags next to a value mark a reading outside the thresholds: `++` high alarm, `+` high warning, `-` low warning, `--` low alarm.

| What you see | Meaning | Next step |
|---|---|---|
| Tx normal, Rx normal on both ends, link still down | Light passes in both directions: the fiber is fine | Check the port configuration, speed and errors ([runbook 17](../17-VLAN-and-Trunk-Troubleshooting/README.md) for a trunk) |
| Rx with a `-` or `--` flag, Tx normal at the other end | Light arrives too weak: dirty connector, bad patch cord, tight bend or long link | Step 3 |
| Rx at the lowest possible value (often around -40 dBm) on one or both ends | No light arrives at all: fibers swapped, wrong patch panel port, broken fiber, or the far transceiver is off | Step 3, then step 4 |
| Rx high alarm (`++`) on a short single-mode link | Too much light: a long-reach transceiver on a very short fiber | Use the right transceiver, or an attenuator as specified by the transceiver's data sheet |
| `Transceiver monitoring is disabled` or no DOM data | Monitoring is turned off in the switch configuration, or the transceiver or platform does not report DOM | Have the [monitoring turned on](OPTICAL-READINGS.md#step-2--turn-the-monitoring-on-if-it-is-off) by the network team first; if the transceiver has no DOM, use a power meter (step 5) |

The guide [Optical readings on the switch](OPTICAL-READINGS.md) goes further: the log messages that date the start of a fault, a table to read both directions together, and a script that compares the two ends offline.

> [!NOTE]
> dBm is a power level on a logarithmic scale: 0 dBm is 1 mW, -3 dBm is half of that, -10 dBm is one tenth. A difference of 3 dB between two readings means half the light was lost. The companion guide explains how to compare readings with a [loss budget](LOSS-BUDGET-AND-TESTING.md#calculate-a-loss-budget).

## Step 3 — Inspect and clean every connector

Size matters on a 9 µm single-mode core. Cisco's cleaning guide gives two figures: a 1 µm dust particle can block up to 1% of the light (0.05 dB), and a 9 µm speck, too small to see without a microscope, can block the core completely. The rule is **inspect, clean, inspect again, then connect**, for every connector **and** every port on the path, because a dirty connector also dirties the clean one it is plugged into.

1. If the link is in service, agree on the change window: unplugging cuts the link.
2. Remove the transceiver or disconnect the far end, then disconnect one connector at a time.
3. **Inspect** the end face with the scope. A clean end face shows an even core and cladding, with no spots, film or scratches in the centre.
4. If it is dirty, **dry clean** first: a one-click cleaner for ports and connectors, or a lint-free wipe for a connector.
5. **Inspect again.** If dirt remains, repeat the dry cleaning once with a clean part of the tool, and inspect. Only if that fails too, **wet clean** with one drop of 99% isopropyl alcohol on a wipe, immediately followed by a dry wipe so that no fluid dries on the end face, then inspect a last time. Do not wet clean inside a port or a transceiver receptacle: Cisco warns that it can damage the equipment. Alcohol is very flammable: keep it away from flames and sparks.
6. A scratch or chip in the core does not clean off: the connector or patch cord must be replaced.
7. Connect at once, holding the connector by its housing, and put the caps on everything left open.

The guide [Connector inspection and cleaning](CONNECTOR-CLEANING.md) shows how to recognize each kind of mark, how to use each tool on a cord or in a port, and when to stop cleaning and replace.

**Expected result:** clean end faces on every connector of the path, and a better Rx reading in step 2, or the link up.

> [!TIP]
> Never blow on a connector or wipe it on clothing or cotton: that adds moisture, oil, dust and threads. Canned air can leave a residue of its propellant, and shop compressed air sprays a fine mist of oil. A dust cap protects from damage but does not keep an end face clean, because its own plastic can carry mould release agent: inspect after removing a cap, and inspect new patch cords out of the bag too.

## Step 4 — Check polarity

A duplex link uses two fibers: each transmitter (**Tx**) must reach the receiver (**Rx**) at the other end. If the two fibers are swapped somewhere along the path, Tx meets Tx and nothing is received at either end.

```mermaid
flowchart LR
    subgraph SA[Switch A]
        ATX[Tx]
        ARX[Rx]
    end
    subgraph SB[Switch B]
        BTX[Tx]
        BRX[Rx]
    end
    ATX -->|fiber 1| BRX
    BTX -->|fiber 2| ARX
```

Know how the permanent cabling is built before you swap anything. In the design the Fiber Optic Association describes, the cabling itself is crossed: fiber 1 of one patch panel arrives at position 2 of the other panel, and ordinary duplex patch cords are used at both ends. When the cabling is not crossed (fiber 1 to position 1), one duplex cord of the link must be a crossed one. That is why a link that worked can fail after a cord is replaced: compare the old and the new cord before blaming the panel.

Signs of a polarity fault: the link never came up since it was patched, both ends show no Rx light at all, and the connectors are clean. To fix it, swap the two fibers of the duplex connector **at one end only**, on the patch cord (many LC duplex clips allow this without tools). If a visual fault locator is available, its red light shows which fiber at the far end is the one you inject into.

**Expected result:** Rx power appears on both ends and the link comes up.

## Step 5 — Test the link and escalate

When clean, correctly polarized connectors still give no light or too little, the fault is in the cabling itself (a broken fiber, a bad splice, a damaged connector in a panel) and needs test equipment:

| Tool | What it shows | When to use it |
|---|---|---|
| **Visual fault locator** (red laser, 635 to 650 nm) | Continuity over a few kilometres (typically 3 to 5 km), and a red glow at breaks or tight bends, through yellow or orange jackets but not through black or grey ones | Find which fiber is which, find a break inside a rack or a panel |
| **Light source and power meter** (optical loss test set) | The total loss of the link in dB, at the operating wavelength | Compare with the loss budget: pass or fail |
| **OTDR** | Where along the fiber each connector, splice, bend or break is, and how much it loses | Long links, locating a fault between buildings; usually the cabling contractor's tool |

Measure the loss, compare it with the [loss budget](LOSS-BUDGET-AND-TESTING.md), and escalate to the cabling team or contractor with the numbers.

---

## Verification

- [ ] The link is up on both switches (`show interfaces status`)
- [ ] Rx power on both ends is inside the thresholds, with no flag, in `show interfaces ... transceiver detail`
- [ ] The interface error counters do not increase over a few minutes (`show interfaces TenGigabitEthernet1/1/1 | include errors`)
- [ ] Every open port and connector has its dust cap back
- [ ] The ticket lists what was cleaned or replaced, and the Rx values before and after

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Link up, but CRC or input errors keep increasing | Weak signal near the low threshold: dirty connector or a damaged patch cord | Step 3; replace the patch cord; compare Rx with the thresholds |
| Link flaps up and down | Marginal Rx power, a loose connector, or a cord pinched by a door or tie | Reseat and clean; check the cord path; Rx history in the logs |
| Port err-disabled as soon as the transceiver is inserted, with `gbic-invalid error detected` in `show logging` | Transceiver not supported by the switch or by its software version | Look up the pair in [Cisco's compatibility matrix](https://tmgmatrix.cisco.com/), use a listed transceiver, then `shutdown` and `no shutdown` on the port (network team) |
| Link never comes up, with clean connectors and light at both ends | Transceivers of different speeds or standards: a 1 Gb/s module does not link with a 10 Gb/s one | Step 1: matching transceivers at both ends |
| Link up at 1 Gb/s on a 10 Gb/s port | Both ends hold 1 Gb/s modules (SFP instead of SFP+) | `show inventory` on both switches, then a pair of 10 Gb/s modules suited to the fiber |
| Works with a short test cord, fails through the panels | A fault in the permanent cabling | Step 5: test and escalate to cabling |

> [!NOTE]
> Cisco also documents `service unsupported-transceiver` and `no errdisable detect cause gbic-invalid`, which make the switch accept such a module. They remove a protection for the whole switch, so they are a decision of the network team, not a help desk fix.

## Rollback

Cleaning does not change anything that needs to be undone. A swapped polarity or a replaced patch cord can be put back as it was if the result is worse: note the original position of each connector before changing it. Transceivers are hot-swappable on most switches, but replacing one on an uplink cuts the link for a moment: do it in the change window.

## Information to give when escalating

```text
Link (switch A port / switch B port)   :
Patch panel positions at each end      :
Transceivers at each end (model)       :
Fiber type and connector (OM4, LC...)  :
Rx / Tx power on each end (dBm)        :
Connectors inspected and cleaned       : yes / no, which ones
Polarity checked                       : yes / no
Loss measured (dB, wavelength)         :
Loss budget of the link (dB)           :
Actions already done                   :
```

## Related work

- [Connector inspection and cleaning](CONNECTOR-CLEANING.md): the details of step 3, tool by tool
- [Optical readings on the switch](OPTICAL-READINGS.md): turn the Tx and Rx power of both ends into a decision
- [Loss budget and testing](LOSS-BUDGET-AND-TESTING.md): calculate the loss a link may have and compare measurements with it
- [08 Network Cabling and Termination](../08-Network-Cabling-and-Termination/README.md): copper cabling, the other half of the physical layer
- [Patch panels and labeling](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.md): the same labeling rules apply to fiber panels
- [04 Network Troubleshooting](../04-Network-Troubleshooting/README.md): the layer-by-layer method this runbook applies to fiber uplinks
- [17 VLAN and Trunk Troubleshooting](../17-VLAN-and-Trunk-Troubleshooting/README.md): when the fiber uplink is up but a VLAN does not cross it

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Previous: 19 BitLocker Recovery Procedure](../19-BitLocker-Recovery/README.md) · [Contents](../README.md#runbooks) · [Next: 21 IP Phone Provisioning Checklist →](../21-IP-Phone-Provisioning/README.md)
