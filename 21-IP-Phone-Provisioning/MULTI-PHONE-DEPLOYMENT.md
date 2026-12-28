# Deploying Several IP Phones: Capacity, Pilot and Batches

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](MULTI-PHONE-DEPLOYMENT.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](MULTI-PHONE-DEPLOYMENT.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-SIP%20%7C%20Cisco%20IOS%20%7C%20DHCP-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The deployment of a group of IP phones on a floor or a site, instead of one phone at a time. |
| **Sender** | **bazeeza** |
| **Message** | Check the list, the PoE budget and the voice scope before the day, prove the settings on one pilot phone, then connect the others in small batches and count them. |
| **Receiver** | Field and help desk technicians who take part in a phone deployment, telecommunication students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Windows PowerShell 5.1, Cisco IOS `show` commands, Asterisk CLI · private example addresses |
| **Reference** | [Cisco: Configuring Power over Ethernet (Catalyst 9300)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-11/configuration_guide/int_hw/b_1711_int_and_hw_9300_cg/configuring_poe.html) · [Cisco: Perpetual PoE and Fast PoE (Catalyst 9300)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-11/configuration_guide/int_hw/b_1711_int_and_hw_9300_cg/configuring_perpetual_poe_and_fast_poe.html) · [Microsoft: Get-DhcpServerv4ScopeStatistics](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/get-dhcpserverv4scopestatistics) |

---

> [!NOTE]
> **Key points**
>
> - One wrong setting on one phone is an incident; the same setting on thirty phones is an outage. Prove it on one pilot phone first.
> - Check the list before the day: a wrong MAC address or a duplicate extension is corrected in a minute at a desk, not on a ladder.
> - Calculate the PoE budget with the power that the switch **reserves**, not with the power that the phone really uses.
> - Count the free addresses of the voice scope before connecting anything.
> - Connect in batches and count after each one: when a batch fails, only that batch has to be understood.

## Objective

[Runbook 21](README.md) puts **one** phone into service. With twenty or fifty phones, three things that never fail for one phone start to fail: the power budget of the switch, the number of addresses in the voice scope, and the accuracy of the list. This guide checks them before the day, then gives an order of work that keeps a mistake small.

## Prerequisites

- [ ] The list of phones: MAC address, extension, brand, user, jack label
- [ ] The extensions and the configuration files, created as in [runbook 21, step 1](README.md#step-1--prepare-the-pbx-account-and-the-provisioning-file)
- [ ] Read access to the switches and to the voice DHCP scope
- [ ] A date agreed with the users, and what they use to call while a phone is replaced

---

## The order of work

```mermaid
flowchart LR
    L[List checked] --> C["Capacity:<br/>PoE and addresses"]
    C --> P[Ports checked]
    P --> T[One pilot phone]
    T -->|works| B[Batches]
    T -->|fails| X[Correct, test again]
    X --> T
    B --> N[Count and record]
```

## Step 1 — Check the list

```powershell
.\Test-PhoneList.ps1 -Path .\phones.csv | Where-Object Verdict -eq 'Fix'
```

[`Test-PhoneList.ps1`](Test-PhoneList.ps1) finds the MAC addresses that are wrong or repeated and the extensions used twice. With `-ProvisioningPath`, it also checks that each phone has its configuration file ([provisioning files](PROVISIONING-FILES.md)).

**Expected result:** no line. Every phone of the list has the verdict `OK`.

> [!TIP]
> Scan the bar code of the label instead of typing the MAC address, and format the column as **text** in Excel before the first entry: a MAC address made only of digits is otherwise turned into a number.

## Step 2 — Calculate the PoE budget

The switch reserves power according to the **class** that the phone announces. On a Catalyst 9300:

| PoE class of the phone | Maximum power of the class |
|---|---|
| 1 | 4 W |
| 2 | 7 W |
| 0 or 3 | 15.4 W |
| 4 | 30 W (15.4 W at first, until the phone asks for more) |

Multiply by the number of phones of each switch, and compare with the `Remaining` column:

```text
show power inline
```

**Example** (calculated, not measured): 24 phones of class 2 need 24 × 7 = 168 W. The same 24 phones in class 3 need 24 × 15.4 = 369.6 W. The phones look alike on the desk, but the second group does not fit on a switch with 300 W left.

The real reservation can be lower, because a phone can negotiate its power with CDP or LLDP. The class gives the safe value for the plan.

**Expected result:** for each switch, the power needed is lower than `Remaining`, with a margin for the access points and cameras that share the same budget.

## Step 3 — Count the free addresses

```powershell
Get-DhcpServerv4ScopeStatistics -ComputerName dhcp01 -ScopeId 192.168.20.0 | Format-List
```

Compare the free addresses with the number of phones. During a replacement, the old phone and the new one **both** hold a lease: count the new phones on top of the old ones until the old leases expire.

**Expected result:** more free addresses than new phones. If not, ask for a larger scope or a shorter lease time before the day ([DHCP scopes, leases and relay](../16-DNS-and-DHCP-Troubleshooting/DHCP-SCOPE-AND-RELAY.md)).

## Step 4 — Check all the switch ports at once

Save the output of `show running-config` of the switch in a text file, then:

```powershell
.\Test-PhonePortConfig.ps1 -Path .\switch.txt -DataVlan 10 -VoiceVlan 20 | Where-Object Verdict -ne 'Ready' | Format-List Port, Problems, Warnings
```

Add `-Discovery LLDP` for phones that learn their VLAN with LLDP-MED. The script reads the file and never connects to the switch.

**Expected result:** no line for the ports of the deployment. A port that appears is corrected by the network team before the day.

> [!WARNING]
> A full configuration contains password hashes and internal addresses. Keep the file only for the time of the check, never attach it to a ticket, and delete it afterwards.

## Step 5 — Prove everything on one pilot phone

Take one phone of **each model**, connect it to a real jack of the floor, not to the bench, and follow [runbook 21, steps 4 and 5](README.md#step-4--connect-and-watch-the-first-boot) to the end: power, voice VLAN, address, file, registration, calls in both directions, network of the PC behind the phone.

Leave it in service for a day if the calendar allows it, then restart it once: a phone that only works after a manual setting fails at this restart.

**Expected result:** the pilot restarts and registers alone, without any manual setting.

## Step 6 — Connect in batches

1. Choose batches that share the same switch, for example 8 to 10 phones.
2. Connect the batch, wait until every phone shows its extension, then count:

```text
show power inline | include auto.*on
show mac address-table vlan 20
```

```bash
asterisk -rx "pjsip show contacts"
```

3. Make one test call per phone before the next batch.
4. If two phones of a batch fail in the same way, **stop**: look for the common cause (scope, server, switch) before connecting more of them.

A firmware update makes the first boot longer. When all the phones download the same file at the same time, the server becomes slow: another reason to work in batches.

**Expected result:** the number of registered phones grows by the size of the batch, and no phone that worked before has stopped.

## Step 7 — Finish and record

- Record each phone as in [runbook 21, step 6](README.md#step-6--record-and-hand-over): the list of step 1, completed with the switch port, is a good inventory.
- Read `show power inline` one last time and write the remaining power in the site documentation: the next person who adds an access point needs it.
- Remove the extensions, files and leases of the old phones, and reset the old phones to factory settings: their memory still holds a SIP secret.

> [!NOTE]
> **When the switch restarts, all its phones lose power.** On a Catalyst 9300, *Perpetual PoE* keeps the power on while the switch reloads, and *Fast PoE* restores it within seconds after a power cut. Cisco asks to configure them **before** connecting the devices: suggest it to the network team before the deployment, not after.

---

## Verification

- [ ] Every phone of the list has the verdict `OK`, and its port the verdict `Ready`
- [ ] The number of registered phones is equal to the number of phones connected
- [ ] The PoE budget and the voice scope both have a margin left, written in the documentation
- [ ] The old phones are reset, and their extensions and files are removed

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| The first phones work, the last ones stay dark | PoE budget used up | `show power inline`: step 2; spread the phones over several switches |
| The first phones work, the last ones get no address | Voice scope full | Step 3 |
| All the phones of one switch are in the data VLAN | `lldp run` missing on that switch, or the voice VLAN missing on the uplink | Step 4 with `-Discovery LLDP`; [runbook 17](../17-VLAN-and-Trunk-Troubleshooting/README.md) |
| All the phones fail at the download | Provisioning server or DHCP option | [Provisioning files, step 4](PROVISIONING-FILES.md#step-4--ask-the-server-for-the-file-like-the-phone-does) |
| Two users receive each other's calls | Two phones exchanged between two desks | Compare the MAC address under each phone with the list |

## Rollback

Keep the old phones and their extensions until the end of the batch: putting the old phone back on the same jack restores the service of a user. After step 7, the old phone must be provisioned again like a new one.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 21: IP Phone Provisioning Checklist](README.md) · [Contents](../README.md#runbooks) · [See also: Provisioning files](PROVISIONING-FILES.md)
