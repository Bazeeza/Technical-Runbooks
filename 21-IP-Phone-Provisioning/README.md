# IP Phone Provisioning Checklist

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-15%E2%80%9330%20min%20per%20phone-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-SIP%20%7C%20Cisco%20IOS%20%7C%20DHCP-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | Putting a new IP desk phone into service: the PBX account, the provisioning file, the switch port, the voice VLAN, DHCP and the first boot. |
| **Sender** | **bazeeza** |
| **Message** | Prepare everything the phone will ask for before plugging it in, follow its boot sequence step by step, and hand over a phone that registers, calls in both directions and is recorded. |
| **Receiver** | Field and help desk technicians who deploy IP phones, telecommunication students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Cisco IOS `show` commands, DHCP options, Asterisk CLI · examples use a generic SIP PBX and private example addresses |
| **Reference** | [Cisco: Configuring Power over Ethernet (Catalyst 9300)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-11/configuration_guide/int_hw/b_1711_int_and_hw_9300_cg/configuring_poe.html) · [Cisco: Voice VLAN configuration example](https://www.cisco.com/c/en/us/support/docs/switches/catalyst-2950-series-switches/113260-voice-vlan-00.html) · [Cisco: Configuring LLDP and LLDP-MED (Catalyst 9300)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-14/configuration_guide/int_hw/b_1714_int_and_hw_9300_cg/configuring_lldp__lldp_med__and_wired_location_service.html) · [RFC 2132: DHCP options](https://datatracker.ietf.org/doc/html/rfc2132) · [Cisco Unified CME: network parameters, DHCP option 150](https://www.cisco.com/c/en/us/td/docs/voice_ip_comm/cucme/admin/configuration/manual/cmeadm/cmenetwk.html) · [Grandstream: SIP device provisioning guide](https://documentation.grandstream.com/knowledge-base/sip-device-provisioning-guide/) · [Asterisk: res_pjsip options, qualify_frequency](https://docs.asterisk.org/Latest_API/API_Documentation/Module_Configuration/res_pjsip/) · CRTC, Telecom Decisions 2010-387 and 2011-72 (emergency address of VoIP customers) |

---

> [!NOTE]
> **Key points**
>
> - Prepare every answer the phone will ask for before plugging it in: power, voice VLAN, address, provisioning server, configuration file and PBX registration.
> - Create the extension and assign the phone's MAC address in the provisioning tool, then check that the configuration file exists on the provisioning server under the name the model expects.
> - The configuration file contains the SIP secret: never send the secret to the user or paste it in the ticket.
> - Check that the switch port has the data VLAN, the voice VLAN, `spanning-tree portfast`, PoE budget and CDP or LLDP, otherwise the phone boots in the data VLAN.
> - The voice DHCP scope must have free addresses and the gateway, DNS, NTP and provisioning server options (66 or 150) the phone model uses.
> - Hand over the phone only when `pjsip show contacts` lists it as `Avail`, calls work in both directions with audio both ways, and the inventory record is complete.

## Objective

A new IP phone does nothing by itself: when it is plugged in, it asks the network for power, a VLAN, an address, the address of a provisioning server, then a configuration file, and only then registers with the PBX. If one of those answers is missing, the phone stops at that step and the user gets a dark screen or "No service" on their first day. This checklist prepares every answer **before** the phone is plugged in, then follows the boot step by step, so each phone works the first time and the next technician can find how it was set up.

The companion guide [DHCP options for IP phones](DHCP-OPTIONS-FOR-PHONES.md) shows how to set the provisioning server options on a Windows DHCP server and on a Cisco IOS DHCP pool. [Provisioning files](PROVISIONING-FILES.md) gives the file that each brand asks for, and [Deploying several IP phones](MULTI-PHONE-DEPLOYMENT.md) covers a whole floor. When a phone that used to work stops working, use [runbook 10](../10-VoIP-SIP-Phone-Troubleshooting/README.md) instead.

## Prerequisites

- [ ] The request: user, extension number, phone model, location and the jack label
- [ ] The phone's **MAC address**, from the label under the phone or on the box
- [ ] Access to the PBX administration (or a contact in the telephony team) and to the provisioning tool the site uses
- [ ] Read access to the access switch (`show` commands); configuration changes are made by the network team or with their approval
- [ ] The site's voice VLAN number and voice DHCP scope (examples here: VLAN 20, subnet `192.168.20.0/24`)

---

## How a phone boots

```mermaid
flowchart TD
    P[Power: PoE from the switch port] --> V[Voice VLAN learned<br/>with CDP or LLDP-MED]
    V --> D[DHCP in the voice VLAN:<br/>address, gateway, DNS, NTP,<br/>provisioning server]
    D --> F[Firmware and configuration file<br/>downloaded from the provisioning server]
    F --> R[SIP registration<br/>with the PBX]
    R --> OK[Line ready:<br/>extension shown on the screen]
```

| Boot step | What the phone needs | Where it comes from | Checklist section |
|---|---|---|---|
| Power | PoE of the right class | Switch port and its power budget | [Switch port](#step-2--prepare-the-switch-port) |
| Voice VLAN | The VLAN number for voice | CDP or LLDP-MED from the switch port | [Switch port](#step-2--prepare-the-switch-port) |
| Address | An address, a gateway, DNS servers and the time | The voice DHCP scope | [DHCP](#step-3--check-the-voice-dhcp-scope) |
| Provisioning | The address of the provisioning server | DHCP option 66 or 150, or typed on the phone | [DHCP](#step-3--check-the-voice-dhcp-scope) |
| Configuration | A file for this phone, usually named after its MAC address | The provisioning server (TFTP, HTTP or HTTPS) | [PBX and provisioning](#step-1--prepare-the-pbx-account-and-the-provisioning-file) |
| Registration | Extension, authentication ID, secret, PBX address | Inside the configuration file | [PBX and provisioning](#step-1--prepare-the-pbx-account-and-the-provisioning-file) |

## Step 1 — Prepare the PBX account and the provisioning file

1. **Create the extension** on the PBX with the user's name and number, or check that it exists and is not used by another phone. Let the PBX generate a long random secret.
2. **Assign the phone in the provisioning tool**: most PBXs and phone vendors provide one (an endpoint manager module, a vendor provisioning portal). Enter the phone's **MAC address**, the model and the extension. The tool writes the configuration file the phone will download, with the extension, the secret, the PBX address, the time zone and the line keys.
3. **Check the file exists** on the provisioning server, under the name the model expects (often the MAC address in lowercase, without separators, with an extension such as `.cfg` or `.xml`, depending on the vendor). Grandstream phones, for example, ask for `cfg` followed by the MAC address, such as `cfg000b820102ab.xml`, then for a file named after the model, then for `cfg.xml`: a phone that receives only general settings, without its extension, has probably missed its own file. The names for Cisco, Grandstream and Yealink, and a test of the server that never shows the secret, are in [Provisioning files](PROVISIONING-FILES.md).

**Expected result:** an extension ready on the PBX, and a configuration file for that MAC address on the provisioning server.

> [!WARNING]
> The configuration file contains the SIP secret. Prefer HTTPS provisioning with authentication when the phones support it; with TFTP or plain HTTP, the provisioning server must be reachable from the voice VLAN only, never from the Internet. Never send the secret to the user or paste it in the ticket.

## Step 2 — Prepare the switch port

Follow the jack label to the patch panel and the switch port ([patch panels and labeling](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.md)), then check the port:

```text
show running-config interface GigabitEthernet1/0/7
show power inline GigabitEthernet1/0/7
show power inline
```

Replace `GigabitEthernet1/0/7` with the port of the jack.

| Check | Expected | Why |
|---|---|---|
| `switchport access vlan` | The data VLAN (10 in the examples) | The PC behind the phone stays in the data VLAN |
| `switchport voice vlan` | The voice VLAN (20 in the examples) | Tells the phone which VLAN to tag its voice frames with |
| `spanning-tree portfast` | Present | The port forwards at once, so the phone does not time out during its first DHCP request |
| Port security | Allows at least the phone and a PC | The [baseline](../11-Cisco-Switch-Baseline/README.md) allows 3 addresses per user port for that reason |
| PoE | No `power inline never` line on the port; the switch has budget left in `show power inline` | A phone with a colour screen or an expansion module may need PoE+ ([power table](../10-VoIP-SIP-Phone-Troubleshooting/VOICE-NETWORK-READINESS.md#power-over-ethernet)) |
| CDP or LLDP | CDP on for Cisco phones; `lldp run` for phones that use LLDP-MED | Without it, the phone does not learn the voice VLAN and boots in the data VLAN. LLDP is **off by default** on a Catalyst 9300, so phones of another brand than Cisco often fail here on a new switch: check with `show lldp` |
| The voice VLAN itself | Listed as `active` in `show vlan brief` | A voice VLAN that does not exist on the switch carries nothing, even when the port is right |

[`Test-PhonePortConfig.ps1`](Test-PhonePortConfig.ps1) reads the first six rows from the saved output of `show running-config interface`, without connecting to the switch (it cannot see the PoE budget nor the list of VLANs):

```powershell
.\Test-PhonePortConfig.ps1 -Path .\port.txt -DataVlan 10 -VoiceVlan 20 | Format-List
```

Its verdict is `Ready`, `Not ready` with the problems found, or `Check` when the file does not prove everything. Add `-Discovery LLDP` for a phone that uses LLDP-MED.

**Expected result:** the port configuration matches the [Cisco switch baseline](../11-Cisco-Switch-Baseline/README.md) user ports, and the switch has power budget for one more phone.

## Step 3 — Check the voice DHCP scope

The phone asks for an address in the voice VLAN. The scope of that VLAN must have free addresses and the options the phone needs:

| Option | Name | Purpose for the phone |
|---|---|---|
| 3 | Router | Gateway of the voice VLAN |
| 6 | DNS servers | To resolve the PBX and provisioning server names |
| 42 | NTP servers | Correct time: call logs, voicemail time stamps, certificate checks for TLS |
| 66 | TFTP server name | Provisioning server, as a name or an address (most SIP phones) |
| 150 | TFTP server address | Provisioning server addresses (Cisco phones) |

Free addresses and the relay are checked as in [DHCP scopes, leases and relay](../16-DNS-and-DHCP-Troubleshooting/DHCP-SCOPE-AND-RELAY.md). How to read and set options 66 and 150 is in [DHCP options for IP phones](DHCP-OPTIONS-FOR-PHONES.md).

**Expected result:** the voice scope is active, not full, and gives the gateway, DNS, NTP and provisioning server options the phone model uses.

## Step 4 — Connect and watch the first boot

1. Connect the phone to the jack with a known-good patch cord; connect the user's PC to the phone's PC port.
2. Watch the screen: the phone powers up, shows the network or VLAN step, downloads (a progress message or a restart after a firmware update is normal), then shows the extension.
3. On the switch, check what it sees:

```text
show power inline GigabitEthernet1/0/7
show cdp neighbors GigabitEthernet1/0/7 detail
show lldp neighbors GigabitEthernet1/0/7 detail
show mac address-table interface GigabitEthernet1/0/7
```

**Expected result:** power `on` with the phone's class, the phone listed as a neighbour (CDP or LLDP, depending on the model), and its MAC address learned in the voice VLAN (20). The PC's MAC address, if a PC is connected, is in the data VLAN (10).

| Where the phone stops | Likely cause | Fix |
|---|---|---|
| Screen stays dark | No PoE, or not enough | `show power inline`; another port; PoE class ([runbook 10](../10-VoIP-SIP-Phone-Troubleshooting/README.md#step-1--check-power-and-network)) |
| Address in the data subnet | Voice VLAN not learned | CDP or `lldp run` on the switch; voice VLAN on the port |
| No address | Voice scope full, missing, or relay missing on the voice VLAN | Step 3 |
| "Provisioning failed", "TFTP timeout", or stays on its factory settings | Option 66 or 150 missing or wrong, server unreachable, or no file for this MAC | Step 3, then step 1 (file name and MAC address); [ask the server for the file](PROVISIONING-FILES.md#step-4--ask-the-server-for-the-file-like-the-phone-does) |
| Downloads, then "No service" or "Unregistered" | Extension, secret or PBX address wrong in the file | [Runbook 10, step 3](../10-VoIP-SIP-Phone-Troubleshooting/README.md#step-3--fix-a-phone-that-does-not-register) |

## Step 5 — Check the registration and the calls

On the PBX (Asterisk with the PJSIP driver):

```bash
asterisk -rx "pjsip show contacts"
```

**Expected result:** the extension listed with status `Avail` and the phone's address in the voice subnet.

> [!NOTE]
> `Avail` means that the PBX tests the phone regularly and that the phone answers. That test exists only when `qualify_frequency` is more than 0 on the PBX, and its default in Asterisk is 0. Without it, a registered phone is listed as `NonQual` (not tested): this is not a fault, but the listing no longer proves that the phone still answers, so rely on the test calls below.

Then test with the user, or with a colleague at the other end:

- [ ] An internal call, in both directions, with audio both ways
- [ ] An outside call, in both directions
- [ ] Voicemail: the message light and access to the mailbox
- [ ] The time and date on the screen are right (NTP)
- [ ] The PC behind the phone has a data address and network access

## Step 6 — Record and hand over

- Record in the asset inventory: phone model, MAC address, serial number, extension, user, location and switch port.
- Show the user the basics they asked for (voicemail, transfer, line keys) or point them to the site's quick guide.
- Close the ticket with the checks of step 5.

## Move, replace or withdraw a phone

The same steps serve for the rest of the phone's life, but not all of them are needed each time:

| Request | What changes | Steps to do |
|---|---|---|
| **Move** to another desk | The port, and the location in the records | Step 2 on the new port, then steps 5 and 6. The extension and the file stay the same, because they follow the MAC address |
| **Replace** a broken phone | The MAC address | Step 1: assign the new MAC address to the **same** extension and remove the old one; then steps 4 to 6 |
| **Give to another user** | The extension | Factory reset, then step 1 with the new extension; then steps 4 to 6 |
| **Withdraw** | Nothing may stay active | Disable the extension, remove the file and the assignment, factory reset, update the inventory |

> [!CAUTION]
> **A move can send 9-1-1 to the wrong place.** The address known to the emergency service comes from the records of the telephone provider or of the PBX, not from the position of the phone. When a phone moves to another floor, another building or a home, ask the telephony team to update its emergency address **before** the phone is used there. Never make a test call to 9-1-1 without an agreement with the telephony team.

> [!WARNING]
> A phone that leaves the site without a factory reset still holds the SIP secret of its last user. If it is lost or stolen, have the secret of the extension changed at once.

---

## Verification

- [ ] The phone shows the extension, and `pjsip show contacts` lists it as `Avail`
- [ ] The phone is in the voice VLAN with an address from the voice scope; the PC behind it is in the data VLAN
- [ ] Internal and outside calls connect in both directions with audio both ways
- [ ] The time on the phone is right
- [ ] The inventory record has the MAC address, the extension and the switch port

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| The phone keeps the settings of its previous user | It was reused without a factory reset, or a file for its MAC address still exists | Reset the phone to factory settings (procedure in the vendor's guide), then check the file assigned to its MAC address |
| The phone reboots in a loop during the first boot | Firmware download interrupted, or a PoE budget too small for the model | Leave it powered on a port with budget; check `show power inline` |
| Works on one desk, not after a move | The new port is not configured like a user port | Step 2 on the new port |
| Several new phones fail at once, old ones work | Voice scope full, or provisioning server down | Step 3; check the provisioning server with the telephony team |
| The PC behind the phone has no network | The phone's PC port, or the data VLAN on the switch port | Plug the PC directly into the jack to compare; step 2 |

## Rollback

- **PBX:** an extension that is no longer needed is disabled or deleted by the telephony team; the phone assignment is removed from the provisioning tool.
- **Switch port:** changes are made by the network team, who keep the previous configuration.
- **Phone:** a factory reset returns it to its default settings; the provisioning file stays on the server until it is removed.

## Information to give when escalating

```text
User / extension                      :
Phone model / MAC address             :
Location (building / floor / jack)    :
Switch and port                       :
Where the boot stops                  : power / VLAN / address / provisioning / registration
Phone address and VLAN                :
Provisioning server shown on phone    :
Registered (pjsip show contacts)      : yes / no
Actions already done                  :
```

## Related work

- [DHCP options for IP phones](DHCP-OPTIONS-FOR-PHONES.md): options 66, 150 and 42 on Windows DHCP and on Cisco IOS
- [Provisioning files](PROVISIONING-FILES.md): the file name for each brand, and a test of the server without a phone
- [Deploying several IP phones](MULTI-PHONE-DEPLOYMENT.md): PoE budget, free addresses, pilot phone and batches
- [`Test-PhonePortConfig.ps1`](Test-PhonePortConfig.ps1) and [`Test-PhoneList.ps1`](Test-PhoneList.ps1): offline checks of the switch ports and of the list of phones
- [10 VoIP / SIP Phone Troubleshooting](../10-VoIP-SIP-Phone-Troubleshooting/README.md): when a phone that worked stops working
- [Voice network readiness](../10-VoIP-SIP-Phone-Troubleshooting/VOICE-NETWORK-READINESS.md): codecs, bandwidth, QoS, voice VLAN and PoE budget
- [11 Cisco Switch Baseline](../11-Cisco-Switch-Baseline/README.md): the user port configuration with the voice VLAN
- [16 DNS and DHCP Troubleshooting](../16-DNS-and-DHCP-Troubleshooting/README.md): when the phone gets no address
- [22 New Employee Workstation Onboarding](../22-New-Employee-Workstation-Onboarding/README.md): the phone is part of the desk prepared before the first day

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Previous: 20 Fiber Optic Basics](../20-Fiber-Optic-Basics/README.md) · [Contents](../README.md#runbooks) · [Next: 22 New Employee Workstation Onboarding →](../22-New-Employee-Workstation-Onboarding/README.md)
