# VLAN and Trunk Troubleshooting (Cisco IOS)

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9330%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Cisco%20IOS%20%7C%20IOS%20XE-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | A device with a link but no network, or a whole VLAN cut off, because a port is in the wrong VLAN or a trunk does not carry it. |
| **Sender** | **bazeeza** |
| **Message** | Follow a VLAN from the user's port to the gateway: access port, VLAN database, trunk on both ends, gateway interface, and fix only the link that breaks the chain. |
| **Receiver** | Field technicians and junior network technicians with read access to the switches, help desk technicians escalating a network fault. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Cisco IOS CLI |
| **Reference** | [Cisco: Configuring VLANs, Catalyst 9300 VLAN Configuration Guide (IOS XE 17.9)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vlans.html) · [Cisco: Configuring VLAN Trunks, same guide](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vlan_trunks.html) · [Cisco: Configuring VTP, same guide](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vtp.html) |

---

> [!NOTE]
> **Key points**
>
> - Follow the VLAN hop by hop with `show` commands, from the access port to the VLAN database, the trunk on both ends and the gateway, and fix only the link that breaks the chain.
> - A VLAN works only when every link of the chain carries it: the access port is in it, the VLAN exists on each switch, each trunk allows it, and its gateway interface is up.
> - A port whose VLAN was deleted from the switch stays assigned to it and shows `(Inactive)`: it forwards nothing, and the fix is to create the VLAN again on that switch, not to change the PC.
> - Run `show interfaces trunk` on both ends of each trunk: the VLAN must appear in all three VLAN blocks, with the same native VLAN.
> - Save the interface configuration in the ticket before any change, and never use `switchport trunk allowed vlan 10` without `add` on a trunk in service, because it replaces the whole list.
> - After the fix, steps 1 to 5 pass, the PC gets an address in its VLAN after `ipconfig /renew`, and the configuration is saved with `copy running-config startup-config`.

## Objective

A port in the wrong VLAN looks perfect from the PC: the link is up, the LEDs blink, and yet the PC gets an address from the wrong subnet, or `169.254.x.x`, or nothing works. The same happens to a whole floor when a trunk stops carrying its VLAN. This runbook follows the VLAN hop by hop with `show` commands, so the broken link is found with proof. The configuration commands are given for the network team; the examples use the VLANs of the [switch baseline](../11-Cisco-Switch-Baseline/README.md).

Companion files:

- [Trunk negotiation and the native VLAN](TRUNK-NEGOTIATION-AND-NATIVE-VLAN.md): why a trunk does not come up, DTP modes, native VLAN mismatches.
- [`Compare-TrunkOutput.ps1`](Compare-TrunkOutput.ps1): offline comparison of the `show interfaces trunk` output of both ends, for steps 3 and 4.

## Prerequisites

- [ ] Console or SSH access to the access switch and its uplink switch; privileged EXEC (`enable`) for `show running-config`, `show logging` and any change
- [ ] The MAC address of the device (from `ipconfig /all`, **Physical Address**) or its switch port (wall jack label, see [runbook 08](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.md))
- [ ] The expected VLAN for this jack, from the site documentation
- [ ] For any change: an approved change ticket. A wrong trunk command can cut off a whole switch, including your own SSH session

---

## The path of a VLAN

```mermaid
flowchart LR
    PC[PC] ---|"access port Gi1/0/7<br/>untagged, VLAN 10"| ACC[Access switch]
    ACC ---|"trunk Gi1/0/25<br/>tagged 10, 20, 99<br/>native 998"| DIST[Distribution switch]
    DIST --> SVI["SVI Vlan10<br/>gateway 192.168.10.1"]
```

| Term | Meaning |
|---|---|
| **Access port** | Belongs to one data VLAN (plus an optional voice VLAN). Frames to and from the PC carry no tag |
| **Trunk** | Carries several VLANs between switches. Each frame carries an **802.1Q tag** with its VLAN number |
| **Native VLAN** | The one VLAN whose frames cross a trunk **without** a tag. Both ends must agree on it |
| **Allowed list** | The VLANs a trunk may carry. A VLAN missing from the list on one end does not cross |
| **SVI** | The `interface VlanX` of a layer 3 switch or router: the gateway of the VLAN |

A VLAN works only when **every** link of the chain carries it: the access port is in it, the VLAN exists on each switch, each trunk allows it, and its gateway interface is up.

## Step 1 — Find the port and its state

From the MAC address (Cisco writes it in three groups of four hex digits):

```text
show mac address-table address aabb.ccdd.eeff
show interfaces status
```

**Expected result:** the MAC address table gives the VLAN and the port where the device was seen. `show interfaces status` gives for each port its state (`connected`, `notconnect`, `err-disabled`), its VLAN, or `trunk`.

| What you see | Next |
|---|---|
| The MAC address is learned on the expected port, in the **wrong** VLAN | Step 2: the port is in the wrong VLAN |
| The MAC address is learned on a port marked `trunk` | The device is behind another switch or an IP phone: follow the trunk to the next switch and start again there |
| The MAC address is not learned anywhere | No frame arrives: cable, err-disabled port or a port that is down ([runbook 11](../11-Cisco-Switch-Baseline/PORT-SECURITY-AND-ERR-DISABLED.md), [runbook 08](../08-Network-Cabling-and-Termination/CABLE-TESTING.md)) |
| The port is `connected` in the right VLAN | Step 3: the problem is further up the chain |

## Step 2 — Check the access port and the VLAN database

```text
show interfaces GigabitEthernet1/0/7 switchport
show vlan brief
```

| Field of `show interfaces switchport` | Healthy user port |
|---|---|
| **Administrative Mode** | `static access` |
| **Operational Mode** | `static access` (a `trunk` here on a user port is a configuration error) |
| **Negotiation of Trunking** | `Off` |
| **Access Mode VLAN** | `10 (USERS)` |
| **Voice VLAN** | `20 (VOICE)` on a port with an IP phone |

**Expected result:** the access VLAN is the one expected for this jack, and `show vlan brief` lists that VLAN as `active` with this port in its line.

> [!NOTE]
> When a VLAN is deleted from the switch, by hand or by a VTP update, its ports are not moved: Cisco states that they become inactive and stay inactive until they are assigned to another VLAN. The output then shows the VLAN as **`(Inactive)`**, for example `Access Mode VLAN: 30 (Inactive)`, and the port forwards nothing. The fix is to create the VLAN again on that switch, not to change the PC.
>
> The reverse case does not happen from the command line: on a Catalyst 9300, `switchport access vlan 30` for a VLAN that does not exist creates VLAN 30. Cisco makes one exception, interface templates, where the VLAN must be created first. An inactive port therefore points to a VLAN that was deleted, or to a template applied before its VLAN existed.

> [!TIP]
> Before creating a missing VLAN, run `show vtp status` and read **VTP Operating Mode** and **VTP Domain Name**. VTP server is the default mode, but on a VTP **client** you cannot create, change or delete VLANs: the VLAN is created on the VTP server of the domain. Extended range VLANs (1006 to 4094) are not saved in the VLAN database and are not recognized by VTP unless the switch runs VTP version 3.

## Step 3 — Check the trunk to the uplink switch

```text
show interfaces trunk
```

The output has four blocks. Read them in order for the uplink port:

| Block | What to check |
|---|---|
| **Port, Mode, Encapsulation, Status, Native vlan** | `Status` is `trunking`, and `Native vlan` is the agreed value (998 in the baseline) |
| **Vlans allowed on trunk** | The VLAN in question is in the list |
| **Vlans allowed and active in management domain** | The VLAN is allowed **and** exists on this switch |
| **Vlans in spanning tree forwarding state and not pruned** | The VLAN is really forwarded. Missing here only: spanning tree blocks it on this port, or pruning removed it |

**Expected result:** the user's VLAN appears in all three VLAN blocks of the uplink. If the uplink port does not appear at all, it is not trunking: see the [trunk negotiation guide](TRUNK-NEGOTIATION-AND-NATIVE-VLAN.md).

## Step 4 — Compare with the other end

A trunk has two ends, and both must agree. Find the neighbor and run step 3 again on it:

```text
show cdp neighbors GigabitEthernet1/0/25 detail
show logging | include NATIVE_VLAN_MISMATCH
```

**Expected result:** CDP (or LLDP on mixed vendor networks) names the uplink switch and its port. Running `show interfaces trunk` on that switch shows the same native VLAN and an allowed list that also contains the user's VLAN. A CDP message `%CDP-4-NATIVE_VLAN_MISMATCH` in the log means the two ends disagree on the native VLAN.

## Step 5 — Check the gateway of the VLAN

On the layer 3 switch or router that holds the gateway:

```text
show ip interface brief | include Vlan
show ip interface Vlan10
```

**Expected result:** `Vlan10` is `up up` with the gateway address. An SVI stays `down` when no active port, access or trunk, carries its VLAN on that switch: it is often the visible symptom of a trunk problem found in steps 3 and 4. If the gateway is up but the PCs of this VLAN get no address, check the DHCP relay of this interface ([DHCP relay guide](../16-DNS-and-DHCP-Troubleshooting/DHCP-SCOPE-AND-RELAY.md)).

## Step 6 — Fix the broken link (network team)

Save the current state of the interface in the ticket **before** any change:

```text
show running-config interface GigabitEthernet1/0/7
show running-config interface GigabitEthernet1/0/25
```

Then apply only the fix that matches the finding:

| Finding | Fix |
|---|---|
| Access port in the wrong VLAN | `interface Gi1/0/7` then `switchport access vlan 10` |
| VLAN missing from the VLAN database | `vlan 10` then `name USERS` on that switch, or on the VTP server of the domain when `show vtp status` shows a VTP client |
| VLAN missing from the trunk's allowed list | `interface Gi1/0/25` then `switchport trunk allowed vlan add 10`, on **each** end that misses it |
| Native VLAN differs between the two ends | `switchport trunk native vlan 998` on the end that is wrong, according to the site standard |

> [!WARNING]
> `switchport trunk allowed vlan 10` **without** `add` replaces the whole list with VLAN 10 alone: every other VLAN, including the management VLAN of the switch, is cut off at once. Always use `add` or `remove` on a trunk in service, and read the result with `show interfaces trunk` before leaving.

**Expected result:** after the fix, steps 1 to 5 pass, and the PC gets an address in its VLAN after `ipconfig /renew`.

## Automated check

Steps 3 and 4 ask you to read two long outputs side by side. [`Compare-TrunkOutput.ps1`](Compare-TrunkOutput.ps1) does that comparison on a workstation, from text you have already copied: it never connects to a switch.

1. On each switch, run `terminal length 0` (no `--More--` pauses for this session), then `show interfaces trunk`.
2. Save each output in a text file, for example `access-trunk.txt` and `dist-trunk.txt`. A whole session log also works: only the four blocks of `show interfaces trunk` are read.
3. Run the script with the uplink port of each end and the VLAN of the user:

```powershell
.\Compare-TrunkOutput.ps1 -LocalPath .\access-trunk.txt -RemotePath .\dist-trunk.txt -LocalPort Gi1/0/25 -RemotePort Gi1/0/3 -Vlan 10
.\Compare-TrunkOutput.ps1 -LocalPath .\access-trunk.txt -RemotePath .\dist-trunk.txt -OutputPath .\trunk-report.txt
```

The port names may be short or long (`Gi1/0/25` or `GigabitEthernet1/0/25`). They are optional when a file lists only one trunk port. If the execution policy refuses the file, allow scripts for this window only: `Set-ExecutionPolicy -Scope Process RemoteSigned`. A copy downloaded with a browser stays blocked: read the script first, then run `Unblock-File .\Compare-TrunkOutput.ps1`.

| Part of the report | What it holds |
|---|---|
| **Local end / Remote end** | Mode, encapsulation, status, native VLAN, and the allowed, active and forwarding VLANs of the port |
| **Allowed on one end only** | The VLANs that one end allows and the other does not: they do not cross the trunk |
| **VLANs followed** | For each `-Vlan`, whether it is allowed, active and forwarding on each end |
| **Findings** | The first block where each VLAN goes missing, a native VLAN mismatch, a port that is not trunking, and the step to read next |

The findings follow the order of step 3: a VLAN that is **not allowed** needs `allowed vlan add`; **allowed but not active** means the VLAN does not exist on that switch (step 2); **active but not forwarding** points to spanning tree or pruning. The script reads only what the switches printed, so it cannot see the access port or the gateway: steps 2 and 5 stay manual.

> [!NOTE]
> The outputs and the report contain the internal port and VLAN plan of the site: attach them to the ticket, do not post them publicly.

---

## Verification

- [ ] `show interfaces <port> switchport` shows `static access` with the expected access VLAN, not `(Inactive)`
- [ ] `show vlan brief` lists the VLAN as `active` on the access switch
- [ ] `show interfaces trunk` on **both** ends of each trunk lists the VLAN in all three VLAN blocks, with the same native VLAN
- [ ] The SVI of the VLAN is `up up`
- [ ] The device gets an address in the expected subnet and reaches its gateway (steps 2 and 3 of [runbook 04](../04-Network-Troubleshooting/README.md))
- [ ] The configuration is saved (`copy running-config startup-config`) and the change is recorded in the ticket

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| PC gets an address from another department's subnet | Access port in the wrong VLAN | Step 2, then `switchport access vlan` |
| PC gets `169.254.x.x`, port `connected` | VLAN inactive on the switch, or not carried by the trunk | Steps 2 and 3 |
| A whole VLAN fails on one switch, other VLANs work | VLAN missing from the allowed list of the uplink | Step 3 on both ends, then `allowed vlan add` |
| All VLANs fail on one switch after a change | Allowed list replaced without `add`, or trunk turned into an access port | Restore the saved interface configuration from the console |
| `%CDP-4-NATIVE_VLAN_MISMATCH` in the log | Different native VLAN on the two ends | Align both ends on the site standard |
| VLAN allowed but missing from the forwarding block | Spanning tree blocks the port for that VLAN, or VTP pruning | `show spanning-tree vlan 10`, escalate the design question |
| IP phone works, PC behind it does not | Voice VLAN right, data VLAN wrong on the port | Step 2: read both `Access Mode VLAN` and `Voice VLAN` |

## Rollback

Every change in step 6 is undone with the configuration saved before it: re-apply the old `switchport access vlan` value, or `switchport trunk allowed vlan remove 10` for a VLAN that was added by mistake. As long as the change is not saved with `copy running-config startup-config`, a `reload` also returns the switch to its saved configuration, but it cuts off every user of the switch for several minutes: use it only from the console and as a last resort.

## Information to give when escalating

```text
User / device / MAC address   :
Switch / port / wall jack     :
Expected VLAN / VLAN found    :
show interfaces <port> switchport : Operational Mode, Access Mode VLAN, Voice VLAN
Uplink port and neighbor      : show cdp neighbors <port> detail
show interfaces trunk         : allowed / active / forwarding blocks for the VLAN, both ends
SVI state                     : show ip interface brief | include Vlan
VTP                           : show vtp status, VTP Operating Mode and VTP Domain Name
Actions already done          :
```

## Related work

- Before: [04 Network Troubleshooting](../04-Network-Troubleshooting/README.md) step 3, where a failed ping to the gateway leads here
- [Trunk negotiation and the native VLAN](TRUNK-NEGOTIATION-AND-NATIVE-VLAN.md): why a trunk does not come up, DTP modes, native VLAN mismatches
- [11 Cisco Switch Baseline](../11-Cisco-Switch-Baseline/README.md): how the access ports and the restricted trunk are configured in the first place
- [16 DNS and DHCP Troubleshooting](../16-DNS-and-DHCP-Troubleshooting/README.md): a port in the wrong VLAN is a common cause of a wrong DHCP lease
- [10 VoIP / SIP Phone Troubleshooting](../10-VoIP-SIP-Phone-Troubleshooting/README.md): the voice VLAN on the same access port
- [20 Fiber Optic Basics](../20-Fiber-Optic-Basics/README.md): when the trunk is a fiber uplink that is down or flapping, before looking at VLANs

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Previous: 16 DNS and DHCP Troubleshooting (Windows)](../16-DNS-and-DHCP-Troubleshooting/README.md) · [Contents](../README.md#runbooks) · [Next: 18 Windows Event Viewer for Help Desk →](../18-Windows-Event-Viewer-for-Help-Desk/README.md)
