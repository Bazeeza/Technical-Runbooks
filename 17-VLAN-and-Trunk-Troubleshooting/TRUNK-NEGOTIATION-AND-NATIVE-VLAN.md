# Trunk Negotiation and the Native VLAN

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](TRUNK-NEGOTIATION-AND-NATIVE-VLAN.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](TRUNK-NEGOTIATION-AND-NATIVE-VLAN.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Cisco%20IOS%20%7C%20IOS%20XE-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | A link between two switches that does not become a trunk, or a trunk whose two ends disagree on the native VLAN. |
| **Sender** | **bazeeza** |
| **Message** | Read the trunk mode on both ends, predict the result of DTP negotiation, align the native VLAN, and configure a static trunk that does not depend on negotiation. |
| **Receiver** | Junior network technicians, IT students preparing for switching labs. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Cisco IOS CLI |
| **Reference** | [Cisco: Configuring VLAN Trunks, Catalyst 9300 VLAN Configuration Guide (IOS XE 17.9)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vlan_trunks.html) · [Cisco: Configuring VLANs, same guide](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vlans.html) · [Cisco: Configuring VTP, same guide](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vtp.html) |

---

> [!NOTE]
> **Key points**
>
> - Read the mode of each end with `show interfaces GigabitEthernet1/0/25 switchport` on both switches of the link, because half of the answer is on the far end.
> - `dynamic auto` on both ends never forms a trunk, and `trunk` facing `access` gives a link where only the traffic of one VLAN gets through.
> - The native VLAN must be the same on both ends: the fix for a mismatch is to align both ends on the site standard, never to move the trunk back to a user VLAN.
> - The baseline does not rely on negotiation: both ends are set statically with `switchport mode trunk` and `switchport nonegotiate`, the same native VLAN and the same allowed list.
> - On a trunk in service, a list without `add` replaces the existing one and can cut off VLANs still in use: use `switchport trunk allowed vlan add <vlan>`.
> - Verify with `show interfaces trunk` on both switches: the port is `trunking`, with the same native VLAN and the same allowed VLANs.

## Objective

Step 3 of the [VLAN and trunk runbook](README.md) found an uplink that is not listed by `show interfaces trunk`, or step 4 found a native VLAN mismatch. Both come from the way the two ends of the link are configured. This page explains what each end decides, why some combinations never form a trunk, and why the [baseline](../11-Cisco-Switch-Baseline/README.md) sets trunks statically with negotiation turned off.

## Prerequisites

- [ ] Privileged EXEC access to **both** switches of the link (the far end too: half of the answer is there)
- [ ] The site standard for trunks: native VLAN, allowed VLANs
- [ ] For any change: an approved change ticket and, ideally, console access, because a trunk change on the uplink can cut off your SSH session

---

## Step 1 — Read the mode of each end

```text
show interfaces GigabitEthernet1/0/25 switchport
```

| Field | What it means |
|---|---|
| **Administrative Mode** | What the port is configured to do: `static access`, `trunk`, `dynamic auto` or `dynamic desirable` |
| **Operational Mode** | What the port does now: `trunk` or `static access` (or `down`) |
| **Administrative Trunking Encapsulation** | `dot1q` (802.1Q). Older models that also support ISL can show `negotiate` |
| **Negotiation of Trunking** | `On` when DTP frames are sent, `Off` with `switchport nonegotiate` or `switchport mode access` |
| **Trunking Native Mode VLAN** | The native VLAN of this end |

**Expected result:** on a working uplink, **Operational Mode** is `trunk` on both switches and **Trunking Native Mode VLAN** is the same on both. Write down the administrative mode of each end for step 2.

## Step 2 — Predict the result of DTP

**DTP** (Dynamic Trunking Protocol) is a Cisco protocol that lets two ports agree to form a trunk. The result depends on the pair of modes:

| This end ↓ / Other end → | `dynamic auto` | `dynamic desirable` | `trunk` | `access` |
|---|---|---|---|---|
| **`dynamic auto`** | Access | Trunk | Trunk | Access |
| **`dynamic desirable`** | Trunk | Trunk | Trunk | Access |
| **`trunk`** | Trunk | Trunk | Trunk | Limited connectivity |
| **`access`** | Access | Access | Limited connectivity | Access |

Two cases surprise people:

- **`dynamic auto` on both ends never forms a trunk.** Each end waits for the other to ask. Two new switches connected with their default settings can therefore end up as a plain access link in VLAN 1.
- **`trunk` facing `access`** gives a link that half works: the trunk end tags frames, the access end does not expect tags. Only the traffic of one VLAN gets through, which is harder to diagnose than a link that does not work at all.

The default mode of a port depends on the model and the software version: read it with step 1 rather than assuming it. For the Catalyst 9300, Cisco gives `dynamic auto` as the default mode of all Ethernet interfaces: two of these switches linked with their default settings fall in the first case above.

DTP also needs the two switches to be in the **same VTP domain**: Cisco states that the interfaces must be in the same VTP domain to autonegotiate trunking. Two `dynamic desirable` ends in different VTP domains can therefore stay an access link. Compare **VTP Domain Name** in `show vtp status` on both switches; a static trunk on both ends (step 4) does not rely on negotiation.

> [!NOTE]
> DTP exists only on Cisco switches, and a port set with `switchport nonegotiate` sends no DTP frames. Facing another vendor's switch, or a port with negotiation off, only a static `switchport mode trunk` on both ends forms the trunk.

## Step 3 — Check the native VLAN on both ends

```text
show interfaces trunk
show logging | include NATIVE_VLAN_MISMATCH
show spanning-tree inconsistentports
```

The native VLAN is the only VLAN sent **untagged** on the trunk. If one end uses 998 and the other 1, untagged frames leave the first switch from VLAN 998 and enter the second switch in VLAN 1: the two VLANs are joined by accident. That is why the two ends must match:

- CDP reports the mismatch with a `%CDP-4-NATIVE_VLAN_MISMATCH` log message;
- spanning tree can also put the port in an inconsistent state for the VLANs concerned, listed by `show spanning-tree inconsistentports`, and stop forwarding them until the ends agree;
- the Cisco trunk guide lists a matching native VLAN as a prerequisite of every 802.1Q trunk, and warns that a native VLAN that differs between the two ends can result in **spanning-tree loops**. A mismatch is therefore fixed in the same change window, not left for later.

```mermaid
flowchart LR
    A["First switch<br/>native VLAN 998"] -->|untagged frames from VLAN 998| L[Trunk link]
    L -->|enter in VLAN 1| B["Second switch<br/>native VLAN 1"]
    B -.-> J["VLAN 998 and VLAN 1<br/>joined by accident"]
    B -.-> C["CDP log message<br/>%CDP-4-NATIVE_VLAN_MISMATCH"]
    B -.-> ST["Spanning tree<br/>inconsistent port, stops forwarding"]
    J --> FIX["Align both ends<br/>on the site standard"]
```

**Expected result:** the `Native vlan` column of `show interfaces trunk` shows the same value on both switches, no new mismatch message, and no inconsistent port. To compare the two ends from saved outputs, use the [automated check of runbook 17](README.md#automated-check): it reports a native VLAN mismatch and the VLANs allowed on one end only.

> [!WARNING]
> The baseline moves the native VLAN to an unused VLAN (998) on purpose. A native VLAN equal to a user VLAN lets an attacker in that VLAN send double-tagged frames that reach another VLAN (**VLAN hopping by double tagging**). The fix for a mismatch is to align both ends on the site standard, never to move the trunk back to a user VLAN.

## Step 4 — Configure a static trunk (network team)

The baseline does not rely on negotiation: both ends are set statically, with the same native VLAN and the same allowed list.

```text
configure terminal
interface GigabitEthernet1/0/25
 description UPLINK to distribution switch
 switchport mode trunk
 switchport nonegotiate
 switchport trunk native vlan 998
 switchport trunk allowed vlan 10,20,99
end
show interfaces trunk
```

On models that support both ISL and 802.1Q (for example Catalyst 3560 or 3750), `switchport mode trunk` is refused until the encapsulation is set: add `switchport trunk encapsulation dot1q` first. On models that support only 802.1Q, the command does not exist and is not needed.

| Line | Why |
|---|---|
| `switchport mode trunk` | The port is a trunk whatever the other end says |
| `switchport nonegotiate` | No DTP: nobody can plug in a device that asks the port to become a trunk (**switch spoofing**) |
| `switchport trunk native vlan 998` | Untagged traffic lands in an empty VLAN, the same on both ends |
| `switchport trunk allowed vlan 10,20,99` | Only the VLANs this switch needs cross the link |

Without the last two lines, Cisco's defaults apply: every VLAN from 1 to 4094 is allowed on the trunk, and the native VLAN is VLAN 1. A VLAN list is written **without any space**: single VLANs separated by commas, and ranges as two numbers joined by a hyphen, the lower one first, for example `10,20,30-35`.

> [!WARNING]
> The full `allowed vlan 10,20,99` form is for a **new** trunk. On a trunk in service, a list without `add` replaces the existing one and can cut off VLANs still in use: use `switchport trunk allowed vlan add <vlan>` (see [step 6 of the runbook](README.md#step-6--fix-the-broken-link-network-team)).

**Expected result:** `show interfaces trunk` on both switches shows the port `trunking`, encapsulation `802.1q`, native VLAN 998 and the same allowed VLANs. `show interfaces Gi1/0/25 switchport` shows `Negotiation of Trunking: Off`.

---

## Verification

- [ ] **Operational Mode** is `trunk` on both ends of the link
- [ ] The native VLAN is the same on both ends and matches the site standard
- [ ] No `NATIVE_VLAN_MISMATCH` message after the change, and `show spanning-tree inconsistentports` is empty
- [ ] The allowed list is the same on both ends and contains every VLAN the access switch serves
- [ ] The configuration is saved on both switches and the change is recorded in the ticket

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Uplink not listed by `show interfaces trunk`, both ends `dynamic auto` | Nobody asks to form the trunk | Static `switchport mode trunk` on both ends (step 4) |
| Uplink not trunking although one end is `dynamic desirable` | The two switches are in different VTP domains, so DTP does not negotiate | Compare `show vtp status` on both ends, then static trunk on both ends (step 4) |
| `switchport mode trunk` refused with an encapsulation message | Model that supports ISL and 802.1Q | `switchport trunk encapsulation dot1q` first |
| Only one VLAN works across the link | `trunk` on one end, `access` on the other | Set both ends to trunk |
| `%CDP-4-NATIVE_VLAN_MISMATCH` | Different native VLAN on the two ends | Align on the site standard (step 3) |
| VLANs stop forwarding on the uplink, inconsistent port listed | Spanning tree reacting to the native VLAN mismatch | Align the native VLAN; the port recovers once both ends agree |
| Trunk to another vendor's switch does not come up | DTP is Cisco only | Static trunk on both ends, check the other vendor's tagging settings |

## Rollback

Before any change, copy `show running-config interface <port>` of **both** ends into the ticket. To undo, re-apply those lines on the same interfaces. If the change cut off the SSH session, connect to the console and restore the saved lines; as long as nothing was saved with `copy running-config startup-config`, a `reload` from the console returns to the saved configuration, at the cost of an outage for every user of that switch.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 17: VLAN and Trunk Troubleshooting (Cisco IOS)](README.md) · [Contents](../README.md#runbooks)
