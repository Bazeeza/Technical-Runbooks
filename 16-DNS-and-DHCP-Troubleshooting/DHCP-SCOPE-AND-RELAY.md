# DHCP Scopes, Leases and Relay: When a Whole VLAN Has No Address

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](DHCP-SCOPE-AND-RELAY.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](DHCP-SCOPE-AND-RELAY.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%20Server%20%7C%20Cisco%20IOS-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The server side of DHCP: the service, the scope of a VLAN, its options, its leases, and the relay that brings requests from other VLANs. |
| **Sender** | **bazeeza** |
| **Message** | Check in order that the server runs and is authorized, that the scope is active and not full, that its options are right, and that the relay forwards the requests. |
| **Receiver** | Junior system and network administrators, help desk technicians with read access to the DHCP server. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · DhcpServer PowerShell module, Cisco IOS CLI |
| **Reference** | [Microsoft: Guidance for troubleshooting DHCP](https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/troubleshoot-dhcp-guidance) · [Get-DhcpServerv4ScopeStatistics](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/get-dhcpserverv4scopestatistics) · [Get-DhcpServerv4Lease](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/get-dhcpserverv4lease) · [RFC 2131: DHCP](https://www.rfc-editor.org/rfc/rfc2131) |

---

> [!NOTE]
> **Key points**
>
> - Check in order that the server runs and is authorized, that the scope is active and not full, that its options are right, and that the relay forwards the requests.
> - In a domain, a Windows DHCP server that is not authorized does not hand out addresses.
> - Enlarging the range, shortening the lease or correcting a scope option is a decision for the administrators: escalate with `PercentageInUse` and `LeaseDuration`.
> - No lease at all for the client's MAC address means the request never reached the server: check `ip helper-address` on the SVI, often missing after a network change.
> - Steps 1 to 4 only read; record the old value in the change ticket before any administrator change.
> - Verify that after `ipconfig /renew`, an affected PC gets a lease and `Get-DhcpServerv4Lease` shows it on the server.

## Objective

Step 3 of the [DNS and DHCP runbook](README.md) found that the problem is not one PC: a known good laptop gets no address either, or a whole VLAN is affected. This page checks the four things that can break DHCP for many users at once, from the server to the network, and says which ones the help desk may fix and which ones are decisions for the administrators.

```mermaid
flowchart TD
    S1{"Step 1 - service Running<br/>and server authorized?"} -->|Not authorized| N1[The server hands out no addresses]
    S1 -->|Yes| S2{"Step 2 - scope Active<br/>and not full?"}
    S2 -->|"Exhausted"| E2["Escalate with PercentageInUse<br/>and LeaseDuration"]
    S2 -->|Yes| S3{"Step 3 - options 3, 6 and 15<br/>right?"}
    S3 -->|No| E3["Correct the scope option<br/>(administrators)"]
    S3 -->|Yes| S4{"Step 4 - lease for<br/>this MAC address?"}
    S4 -->|"Yes, still valid"| P["Problem between the server<br/>and the PC, or on the PC"]
    S4 -->|No lease at all| S5{"Step 5 - ip helper-address<br/>on the SVI?"}
    S5 -->|"No line, or an old server address"| E5["Add ip helper-address<br/>(network team)"]
```

## Prerequisites

- [ ] Read access to the DHCP server: the **DHCP Users** group exists for read-only access, so no change can be made by mistake
- [ ] The **DHCP Server Tools** (RSAT) on the admin workstation, or a session on the server
- [ ] The subnet of the affected VLAN (for example `192.168.10.0/24`) and, for step 5, read access to the router or layer 3 switch
- [ ] The MAC address of one affected device, from `ipconfig /all` (**Physical Address**)

The examples use a DHCP server named `dhcp01` at `192.168.1.10` and a user VLAN 10 in `192.168.10.0/24`. Replace them with the site values.

---

## Step 1 — Is the service running and authorized?

```powershell
Get-Service -Name DHCPServer
Get-DhcpServerInDC
```

**Expected result:** the service is `Running`, and the server appears in the list of DHCP servers authorized in Active Directory. In a domain, a Windows DHCP server that is not authorized does not hand out addresses: this protects the network from a server installed by mistake.

## Step 2 — Is the scope active and not full?

```powershell
Get-DhcpServerv4Scope -ComputerName dhcp01 |
    Select-Object ScopeId, Name, State, StartRange, EndRange, LeaseDuration
Get-DhcpServerv4ScopeStatistics -ComputerName dhcp01 |
    Where-Object PercentageInUse -gt 80
```

| What you see | Meaning |
|---|---|
| `State` is not `Active` | The scope exists but hands out nothing, often after maintenance |
| `PercentageInUse` close to 100 | The scope is exhausted: new devices get no address, devices that already have a lease keep it until it expires |
| No scope with the VLAN's `ScopeId` | The server has no range for this subnet: the request arrives but cannot be answered |

A scope fills up when the range is too small for the VLAN, or when the lease is long and many devices pass through (guest Wi-Fi, a training room). Enlarging the range or shortening the lease is a design decision: escalate with the percentage and the lease duration.

## Step 3 — Are the scope options right?

```powershell
Get-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.10.0
Get-DhcpServerv4OptionValue -ComputerName dhcp01
```

The first command lists the options of the scope, the second the options set for the whole server. A scope option wins over a server option.

| Option | Name | Expected value |
|---|---|---|
| 3 | Router | The gateway of this VLAN, for example `192.168.10.1` |
| 6 | DNS Servers | The internal DNS servers, never a public resolver on a domain network |
| 15 | DNS Domain Name | The internal domain, for example `corp.example.com`: it becomes the connection suffix of step 4 of the runbook |

**Expected result:** the values match what the PCs receive in `ipconfig /all`. A wrong option 3 gives "an address but no Internet", a wrong option 6 gives "Internet but no internal names". The scope of a voice VLAN usually has more options, for the provisioning server and the time of the IP phones: see [DHCP options for IP phones](../21-IP-Phone-Provisioning/DHCP-OPTIONS-FOR-PHONES.md).

## Step 4 — What happened to this client?

```powershell
Get-DhcpServerv4Lease -ComputerName dhcp01 -ScopeId 192.168.10.0 |
    Where-Object ClientId -eq 'aa-bb-cc-dd-ee-ff'
Get-DhcpServerv4Reservation -ComputerName dhcp01 -ScopeId 192.168.10.0
Get-DhcpServerv4ExclusionRange -ComputerName dhcp01 -ScopeId 192.168.10.0
```

Write the MAC address with dashes, as the server stores it in `ClientId`. `ipconfig /all` shows it in upper case, which does not matter: `-eq` is not case sensitive in PowerShell.

| Finding | Meaning |
|---|---|
| A lease for this MAC address, still valid | The server answered: the problem is between the server and the PC, or on the PC itself |
| No lease at all | The request never reached the server: check the relay in step 5 |
| A reservation for this MAC address with an address already used by another device | Conflict: the reservation or the other device must change |
| Leases named `BAD_ADDRESS` | A client refused the offered address because another device already used it: a static device inside the range |

A static device (printer, camera, server) whose address is inside the range but not in an exclusion is a classic cause of conflicts. The fix is an exclusion or a reservation for that address: an administrator change.

The server also keeps a daily text log in `%windir%\System32\dhcp\` (`DhcpSrvLog-Mon.log`, `DhcpSrvLog-Tue.log`...). Each file starts with a legend of its event codes; search it for the client's MAC address to see each lease, renewal and refusal with its time.

## Step 5 — Does the relay forward the requests?

A DHCPDISCOVER is a broadcast, and routers do not forward broadcasts. When the server is in another VLAN, the gateway of the user VLAN must **relay** the request to the server's address. On Cisco IOS, this is `ip helper-address` on the interface that faces the clients (the SVI `Vlan10` on a layer 3 switch):

```text
show running-config interface Vlan10
show ip interface Vlan10 | include Helper
```

**Expected result:** `Helper address is 192.168.1.10`, the address of the DHCP server. No line, or an old server address, means requests from this VLAN never reach the server: every device in the VLAN that needs a new lease fails, while the others keep working until their lease runs out.

The correct configuration, applied by the network team:

```text
configure terminal
interface Vlan10
 ip helper-address 192.168.1.10
end
```

With two DHCP servers (failover), the interface has one `ip helper-address` line for each server.

> [!NOTE]
> A missing relay often appears after a network change: a new VLAN, a replaced core switch, an SVI moved to another device. "Since the maintenance last night, the third floor has no network" points here first.

---

## Verification

- [ ] The service is `Running` and the server is listed by `Get-DhcpServerInDC`
- [ ] The VLAN's scope is `Active` and below 80 % in use
- [ ] Options 3, 6 and 15 match the VLAN's gateway, the internal DNS servers and the internal domain
- [ ] The interface of the user VLAN has `Helper address is` with the right server
- [ ] After `ipconfig /renew`, an affected PC gets a lease and `Get-DhcpServerv4Lease` shows it on the server

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| New devices fail, old ones work | Scope exhausted | Escalate with `PercentageInUse` and `LeaseDuration`; the administrators enlarge the range or shorten the lease |
| A whole VLAN fails right after a network change | Relay missing on the new gateway | Add `ip helper-address` on the SVI (network team) |
| Address received but no gateway or wrong gateway | Option 3 missing or wrong in the scope | Correct the scope option (administrators) |
| Internal names fail for a whole VLAN | Option 6 or 15 wrong in the scope | Correct the scope option, then `ipconfig /renew` on one PC to prove it |
| Many `BAD_ADDRESS` leases | Static devices inside the range | Find them, add exclusions or reservations |
| The server has a lease for the PC, the PC still shows `169.254` | The DHCPOFFER does not come back: firewall between the VLANs, or the PC's own firewall or VPN client | Test with a known good laptop, check filtering of UDP ports 67 and 68 |

## Rollback

Steps 1 to 4 only read. The relay change of step 5 is undone with `no ip helper-address 192.168.1.10` on the same interface. Scope, option, exclusion and reservation changes are administrator changes: record the old value in the change ticket before applying them, so the same command with the old value restores it.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 16: DNS and DHCP Troubleshooting (Windows)](README.md) · [Contents](../README.md#runbooks) · [See also: DNS records and the domain controller locator](DNS-RECORDS-AND-DC-LOCATOR.md)
