# DHCP Options for IP Phones

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](DHCP-OPTIONS-FOR-PHONES.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](DHCP-OPTIONS-FOR-PHONES.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%20Server%20DHCP%20%7C%20Cisco%20IOS-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The DHCP options that tell an IP phone where its provisioning server is and what time it is: 66, 150 and 42. |
| **Sender** | **bazeeza** |
| **Message** | Read the options a voice scope gives, set the provisioning server and NTP options on a Windows DHCP server or a Cisco IOS DHCP pool, and prove that a phone received them. |
| **Receiver** | Network and system administrators, technicians who prepare a site for IP phones, telecommunication students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · PowerShell `DhcpServer` module, Cisco IOS DHCP server · examples use documentation names and private addresses |
| **Reference** | [RFC 2132: DHCP options (42, 66, 67)](https://datatracker.ietf.org/doc/html/rfc2132) · [RFC 5859: TFTP server address option (150)](https://datatracker.ietf.org/doc/html/rfc5859) · [Set-DhcpServerv4OptionValue](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/set-dhcpserverv4optionvalue) · [Add-DhcpServerv4OptionDefinition](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/add-dhcpserverv4optiondefinition) · [Add-DhcpServerv4Reservation](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/add-dhcpserverv4reservation) · [Microsoft: Introduction to DHCP policies](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/dn425039(v=ws.11)) · [Cisco Unified CME: network parameters, DHCP option 150](https://www.cisco.com/c/en/us/td/docs/voice_ip_comm/cucme/admin/configuration/manual/cmeadm/cmenetwk.html) |

---

> [!NOTE]
> **Key points**
>
> - A factory-new phone learns the address of its provisioning server from DHCP: when that option is missing or wrong, it gets an address, then stops with a provisioning or TFTP error.
> - Set only the options the phone models of the site really use: 66 for most SIP phone brands, 150 for Cisco phones, and 42 for the NTP servers.
> - Read the options of the voice scope itself, not only the server options, because a scope option wins over a server option.
> - On a Windows DHCP server, option 150 is not predefined: run `Add-DhcpServerv4OptionDefinition` only when `Get-DhcpServerv4OptionDefinition` returns an error saying the option does not exist.
> - Record the old value in the change ticket before any change.
> - Prove the result on the phone's status page, which must show the same provisioning server, and with its lease in the voice scope.

## Objective

A factory-new phone knows nothing about the site: it learns the address of its provisioning server from DHCP, in the same answer that gives it its IP address. When that option is missing or wrong, the phone gets an address, then stops with a provisioning or TFTP error. This guide shows how to read and set those options, on the two DHCP servers most often met in small and medium sites.

Back to the main runbook: [21 IP Phone Provisioning Checklist](README.md).

## Prerequisites

- [ ] The voice scope (examples here: `192.168.20.0/24` on VLAN 20) and the DHCP server that serves it (examples: Windows server `dhcp01`, or the Cisco router or switch of the site)
- [ ] The provisioning server's name or address (examples: `prov.corp.example.com`, `192.168.1.20`) and the NTP server (example: `192.168.1.10`)
- [ ] The phone vendor's provisioning guide: which option the model reads, and in which format
- [ ] Administrator rights on the DHCP server for any change, with a change ticket

---

## The options

| Option | Name | Value | Defined in | Used by |
|---|---|---|---|---|
| **66** | TFTP server name | Text: a name or an address; many SIP phones also accept a URL such as `https://prov.corp.example.com/` | RFC 2132, section 9.4 | Most SIP phone brands |
| **67** | Bootfile name | Text: a file name | RFC 2132, section 9.5 | Some phones, to name the first file to download |
| **150** | TFTP server address | One or more IPv4 addresses | RFC 5859 | Cisco phones |
| **42** | NTP servers | One or more IPv4 addresses | RFC 2132, section 8.3 | Every phone that shows the time or checks certificates |

Set only the options the phone models of the site really use: the vendor's provisioning guide says which one is read first. The voice scope also needs the usual options 3 (router) and 6 (DNS servers), checked in [DHCP scopes, leases and relay](../16-DNS-and-DHCP-Troubleshooting/DHCP-SCOPE-AND-RELAY.md#step-3--are-the-scope-options-right).

Three facts from RFC 5859 help when both options exist, or when option 150 lists several servers:

- A device that receives both should give option 150 **priority over** option 66. An old value forgotten in option 150 can therefore hide a correct option 66.
- The addresses are listed in order of preference, and the phone tries them one after the other.
- Each address is tried four times, with a wait of four seconds. A dead first server therefore does not stop the phone, but delays each boot by about 16 seconds.

> [!IMPORTANT]
> The vendor's guide comes before the general rule. Cisco's CallManager guide says **not to use option 66 together with option 150**: on a site with Cisco phones and phones of another brand, give each brand its own option with a DHCP policy, as described [below](#test-a-new-value-on-one-phone-first), instead of sending both to everyone. Yealink phones also read option 43 when option 66 gives nothing: check that an option 43 meant for other equipment, such as access points, is not sent to them. The full order for each brand is in [Provisioning files, step 3](PROVISIONING-FILES.md#step-3--find-which-server-the-phone-uses).

## On a Windows DHCP server

### Read the options of the voice scope

```powershell
Get-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0
Get-DhcpServerv4OptionValue -ComputerName dhcp01
```

The first command lists the options of the scope, the second the options set for the whole server. A scope option wins over a server option.

**Expected result:** the rows for options 3, 6 and 42, and 66 or 150, with the values of the site.

### Set options 66 and 42

Options 66 and 42 are predefined on a Windows DHCP server: they can be set at once.

```powershell
Set-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0 -OptionId 66 -Value 'prov.corp.example.com'
Set-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0 -OptionId 42 -Value 192.168.1.10
```

### Set option 150

Option 150 is not predefined. Check whether it was already defined on this server, define it once if not, then set it on the scope:

```powershell
Get-DhcpServerv4OptionDefinition -ComputerName dhcp01 -OptionId 150

Add-DhcpServerv4OptionDefinition -ComputerName dhcp01 -Name 'TFTP Server Address' -OptionId 150 -Type IPv4Address -MultiValued

Set-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0 -OptionId 150 -Value 192.168.1.20
```

Run `Add-DhcpServerv4OptionDefinition` only when the first command returns an error saying the option does not exist. With several provisioning servers, give the addresses as a list: `-Value 192.168.1.20, 192.168.1.21`.

```mermaid
flowchart TD
    A["Get-DhcpServerv4OptionDefinition<br/>-OptionId 150"] --> B{"Error: the option<br/>does not exist?"}
    B -->|Yes| C["Add-DhcpServerv4OptionDefinition<br/>once on this server"]
    B -->|"No, already defined"| D["Set-DhcpServerv4OptionValue<br/>on the voice scope"]
    C --> D
    D --> E["Get-DhcpServerv4OptionValue shows<br/>option 150 with its value"]
```

**Expected result:** `Get-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0` now shows the new option with its value.

### Test a new value on one phone first

A wrong value in the scope reaches every phone of the site at its next restart. A **reservation** has its own options, and they win over those of the scope, so the change can be tested on one phone:

```powershell
# Turn the current lease of the test phone into a reservation
Get-DhcpServerv4Lease -ComputerName dhcp01 -IPAddress 192.168.20.51 |
    Add-DhcpServerv4Reservation -ComputerName dhcp01
# Give the new value to this phone only, then restart it
Set-DhcpServerv4OptionValue -ComputerName dhcp01 -ReservedIP 192.168.20.51 -OptionId 66 -Value 'prov.corp.example.com'
```

When the phone provisions correctly, set the same value on the scope, then remove the test:

```powershell
Remove-DhcpServerv4OptionValue -ComputerName dhcp01 -ReservedIP 192.168.20.51 -OptionId 66
Remove-DhcpServerv4Reservation -ComputerName dhcp01 -IPAddress 192.168.20.51
```

Windows DHCP applies the most specific value: reservation, then scope policy, then server policy, then scope, then server. Two brands that need two different values in the same scope can use this order too: a **DHCP policy** based on the vendor class, which the phone sends in option 60, gives each brand its own option.

**Expected result:** the test phone uses the new server, and the other phones have not changed.

## On a Cisco IOS DHCP pool

On small sites, the router or the layer 3 switch is often the DHCP server of the voice VLAN:

```text
ip dhcp excluded-address 192.168.20.1 192.168.20.10
!
ip dhcp pool VOICE
 network 192.168.20.0 255.255.255.0
 default-router 192.168.20.1
 dns-server 192.168.1.10
 option 42 ip 192.168.1.10
 option 150 ip 192.168.1.20
```

For phones that read option 66, use a text value instead of option 150 (not next to it when Cisco phones share the pool, see [the options](#the-options)):

```text
ip dhcp pool VOICE
 option 66 ascii prov.corp.example.com
```

To read the pool and its leases:

```text
show running-config | section ip dhcp pool VOICE
show ip dhcp pool VOICE
show ip dhcp binding
```

**Expected result:** the pool shows the options set, and its leases include addresses given to the phones.

## Prove that a phone received the options

1. On the phone, open the network status page (menu or web page): it shows the address, the gateway and, on most models, the provisioning or TFTP server it uses.
2. On a Windows DHCP server, find the phone's lease by its MAC address:

```powershell
Get-DhcpServerv4Lease -ComputerName dhcp01 -ScopeId 192.168.20.0 |
    Where-Object ClientId -eq '00-00-5e-00-53-01'
```

Replace `00-00-5e-00-53-01` (a documentation MAC address) with the phone's MAC address, with dashes. If nothing is found, the phone may send a client ID that is not its MAC address: look up the lease by the IP address shown on the phone instead (`Get-DhcpServerv4Lease -ComputerName dhcp01 -IPAddress 192.168.20.51`).

3. A phone that received the option but still fails to provision is now a server or file problem: the provisioning server must answer from the voice VLAN, and hold a file for that MAC address ([runbook 21, step 1](README.md#step-1--prepare-the-pbx-account-and-the-provisioning-file)).

> [!NOTE]
> A phone that already has a provisioning server typed in its own menu, or one that keeps the server it learned before, can ignore a new DHCP value. After changing the option, restart the phone; if it still uses the old server, check its settings for a manual or "alternate" server.

---

## Verification

- [ ] The voice scope gives options 3, 6 and 42, and the provisioning option (66 or 150) the phone models read
- [ ] The phone's status page shows the same provisioning server
- [ ] The phone has a lease in the voice scope with its MAC address

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `Set-DhcpServerv4OptionValue` fails for option 150 | The option is not defined on this server | Define it with `Add-DhcpServerv4OptionDefinition`, then set it again |
| Phones of one brand provision, the other brand does not | Each brand reads a different option, or a different format | Check the vendor guide; set the option that brand reads |
| The option is set on the server, not received by the phone | Set on another scope or server, or a scope option overrides it | Read the options of the voice scope itself, not only the server options |
| Wrong time on every phone | Option 42 missing, or the NTP server not reachable from the voice VLAN | Set option 42; check that the firewall allows NTP (UDP 123) from the voice VLAN |

## Rollback

Record the old value in the change ticket before any change.

```powershell
Remove-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0 -OptionId 150
```

On Cisco IOS, remove an option with the `no` form in the pool, for example `no option 150`. The new value reaches each phone only when it renews its lease or restarts.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 21: IP Phone Provisioning Checklist](README.md) · [Contents](../README.md#runbooks)
