# DNS and DHCP Troubleshooting (Windows)

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner%20to%20Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9330%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Windows%20Server-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | A Windows workstation that gets no address, a wrong address, or cannot resolve names. |
| **Sender** | **bazeeza** |
| **Message** | Read the lease and the DNS settings, prove whether the fault is the client, the path or the server, fix what the help desk can fix and escalate the rest with evidence. |
| **Receiver** | Help desk technicians, junior system and network administrators. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Windows PowerShell and Command Prompt, DhcpServer and DnsServer modules on the server side |
| **Reference** | [Microsoft: Guidance for troubleshooting DHCP](https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/troubleshoot-dhcp-guidance) · [ipconfig](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig) · [Get-NetIPConfiguration](https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-netipconfiguration) · [Resolve-DnsName](https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname) · [Clear-DnsClientCache](https://learn.microsoft.com/en-us/powershell/module/dnsclient/clear-dnsclientcache) · [Get-DnsServerResourceRecord](https://learn.microsoft.com/en-us/powershell/module/dnsserver/get-dnsserverresourcerecord) · [RFC 2131: DHCP](https://www.rfc-editor.org/rfc/rfc2131) · [RFC 3927: IPv4 link-local addresses](https://www.rfc-editor.org/rfc/rfc3927) |

---

> [!NOTE]
> **Key points**
>
> - Check DHCP first, because the DNS server addresses usually arrive inside the DHCP lease.
> - Read the lease with `ipconfig /all`: a `169.254.x.x` address means no DHCP server answered.
> - Locate the fault by asking whether another device on the same wall jack or the same VLAN gets an address, and escalate at once if a whole VLAN is affected.
> - Clear the resolver cache, then use `Resolve-DnsName` with `-DnsOnly -NoHostsFile` to prove whether the answer comes from DNS or from the `hosts` file and the cache.
> - Copy unexpected `hosts` file lines into the ticket instead of deleting them, and leave stale server records to the DNS administrators.
> - Escalate with the facts the system or network team needs: address, DHCP server, DNS servers and the name tested.

## Objective

Steps 2 and 5 of [04 Network Troubleshooting](../04-Network-Troubleshooting/README.md) tell you **that** DHCP or DNS fails. This runbook goes one level deeper and tells you **where**: on the workstation, on the way to the server, or on the server itself. At the end, the workstation has a valid lease and resolves both internal and public names, or the ticket holds the exact facts the system or network team needs.

Companion files:

- [`Get-DnsDhcpStatus.ps1`](Get-DnsDhcpStatus.ps1): read-only report of the lease, the DNS settings, the `hosts` file and the name tests, for the ticket.
- [DHCP scopes, leases and relay](DHCP-SCOPE-AND-RELAY.md): server-side checks for a whole VLAN without addresses.
- [DNS records and the domain controller locator](DNS-RECORDS-AND-DC-LOCATOR.md): record types, TTL and the SRV records of a domain.

## Prerequisites

- [ ] Access to the workstation (on site or with [remote support](../07-Remote-Support/README.md)), PowerShell, administrator rights for the repair commands
- [ ] The expected values, if known: subnet and gateway of the user's VLAN, internal DNS servers, internal domain name
- [ ] For step 7 and the [scope and relay guide](DHCP-SCOPE-AND-RELAY.md) only: read access to the DHCP or DNS server (RSAT tools or a session on the server)

---

## How DHCP and DNS work together

```mermaid
sequenceDiagram
    participant PC as Workstation
    participant SW as Switch and gateway
    participant DHCP as DHCP server
    participant DNS as DNS server
    PC->>SW: DHCPDISCOVER, broadcast UDP 67
    SW->>DHCP: relayed by ip helper-address when the server is in another VLAN
    DHCP-->>PC: DHCPOFFER with address, mask, gateway, DNS servers, lease time
    PC->>DHCP: DHCPREQUEST for the offered address
    DHCP-->>PC: DHCPACK, the lease starts
    PC->>DNS: query for intranet.corp.example.com
    DNS-->>PC: A record, cached by the DNS Client service
```

DNS depends on DHCP: the DNS server addresses usually arrive **inside** the DHCP lease. A PC without a lease, or with a lease from the wrong server, also has the wrong DNS servers. That is why DHCP is checked first.

| Term | Meaning |
|---|---|
| **DORA** | Discover, Offer, Request, Acknowledge: the four messages of a new lease. Discover is a broadcast, so it does not cross a router without a **DHCP relay** |
| **Lease** | The address is lent for a limited time. The client tries to renew at 50 % of the lease and, if its server does not answer, asks any server at 87.5 % (RFC 2131) |
| **APIPA** | `169.254.x.x`: the address Windows gives itself when no DHCP server answered (RFC 3927). It only works with other APIPA hosts on the same link |
| **Scope** | The range of addresses a DHCP server hands out for one subnet, with its options (router, DNS servers, domain name) |
| **Resolver cache** | Windows keeps each answer, good or bad, for the record's time to live: a fixed record can still look broken until the cache is cleared |

---

## Step 1 — Read the client configuration

```powershell
Get-NetIPConfiguration -Detailed
```

```cmd
ipconfig /all
```

Read the active adapter in the `ipconfig /all` output:

| Field | Healthy | What a problem looks like |
|---|---|---|
| **DHCP Enabled** | `Yes` | `No`: someone set a static address, see the rollback section |
| **IPv4 Address** | In the expected subnet, followed by `(Preferred)` | **`Autoconfiguration IPv4 Address 169.254.x.x`**: no DHCP answer · an address in an unexpected subnet: wrong VLAN or a rogue DHCP server · `(Duplicate)`: another device uses the same address |
| **Lease Obtained / Lease Expires** | Recent, expiry in the future | Old date or missing: the lease was never renewed |
| **DHCP Server** | The organization's DHCP server | An unknown address, often a consumer router plugged into the network |
| **DNS Servers** | The internal DNS servers | Public resolvers or the address of a home router on a domain PC: internal names will fail |

**Expected result:** every field matches the expected values. Write down the DHCP server and the DNS servers for the ticket.

## Step 2 — Request a new lease

```cmd
ipconfig /release
ipconfig /renew
```

`/release` gives the address back and `/renew` starts a new DORA exchange. Over a remote session, the connection drops at `/release`: run both commands on one line (`ipconfig /release && ipconfig /renew` in Command Prompt, `ipconfig /release; ipconfig /renew` in Windows PowerShell 5.1) or ask the user to restart the PC instead.

**Expected result:** a valid address within a few seconds. If `/renew` waits about a minute and fails, the Discover message reaches no server: go to step 3.

To see the DHCP client's own messages:

```powershell
Get-WinEvent -ListLog *Dhcp* | Select-Object LogName, RecordCount
Get-WinEvent -LogName 'Microsoft-Windows-Dhcp-Client/Admin' -MaxEvents 20 |
    Format-Table TimeCreated, Id, Message -Wrap
```

| ID | Level | What the client says | Reading |
|---|---|---|---|
| 1001 | Error | No address was assigned by the DHCP server | Same case as `169.254.x.x`: go to step 3 |
| 1002 | Error | The DHCP server denied the lease (DHCPNACK) | The PC asked for an address the server refuses: often a PC moved to another subnet. Compare the DHCP server with the expected one |
| 1003 | Warning | The address could not be renewed | The server or the relay does not answer; the PC keeps its address until the lease expires |
| 1005 | Warning | The address is already in use on the network | Conflict with another device: see `(Duplicate)` in the troubleshooting table |
| 1007 | Information | The PC configured its own address | The date the PC gave itself an address, useful to compare with a network change |

A 1003 event before the user's call shows that DHCP was already failing while the old lease still worked.

## Step 3 — Locate the fault: client, path or server

One question separates the three cases: **does another device on the same wall jack or the same VLAN get an address?**

| Test | Result | Conclusion |
|---|---|---|
| Plug a known good laptop into the same jack | It gets an address | The fault is on the user's PC: adapter, driver, third-party firewall or VPN client |
| Same test | It does not get an address either | The fault is on the path or the server: continue below |
| Other users in the same VLAN | Also without an address | Server or relay problem for the whole VLAN: **escalate now**, it is an outage |
| Other users in the same VLAN | They work | The jack or the switch port: wrong VLAN, port security, cable ([runbook 17](../17-VLAN-and-Trunk-Troubleshooting/README.md), [runbook 11](../11-Cisco-Switch-Baseline/PORT-SECURITY-AND-ERR-DISABLED.md), [runbook 08](../08-Network-Cabling-and-Termination/CABLE-TESTING.md)) |

When the DHCP server sits in another VLAN, the router or layer 3 switch must forward the broadcast with `ip helper-address`. A missing or wrong relay breaks DHCP for a whole VLAN at once. The [scope and relay guide](DHCP-SCOPE-AND-RELAY.md) shows how to check it.

## Step 4 — Read the DNS client settings

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object ServerAddresses
Get-DnsClient | Select-Object InterfaceAlias, ConnectionSpecificSuffix
Get-DnsClientGlobalSetting | Select-Object SuffixSearchList
```

**Expected result:** the internal DNS servers on the active adapter, and the internal domain as connection suffix or in the search list. Without a suffix, a short name such as `intranet` is not completed into `intranet.corp.example.com` and fails, while the full name works.

## Step 5 — Test resolution, then compare servers

```powershell
Resolve-DnsName intranet.corp.example.com
Resolve-DnsName intranet.corp.example.com -DnsOnly -NoHostsFile
Resolve-DnsName www.microsoft.com -Server 1.1.1.1 -DnsOnly
```

| First command | Second command | Third command | Conclusion |
|---|---|---|---|
| Works | Fails | — | The answer comes from the `hosts` file or the cache, not from DNS: check both below |
| Fails | Fails | Works | The configured DNS server does not answer or does not know the name: escalate to the DNS administrators with the server address |
| Fails | Fails | Fails | No DNS traffic leaves the PC: firewall, VPN or proxy filtering UDP and TCP port 53 |
| Works, wrong address | Works, wrong address | — | Stale record on the server: see step 7 |

`Resolve-DnsName` normally uses the `hosts` file and the resolver cache like any application. `-DnsOnly` uses only the DNS protocol and `-NoHostsFile` skips the `hosts` file, but the Microsoft reference does not say that either one skips the resolver cache. To prove that the answer comes from the server, read what the cache holds, clear it, then query again:

```powershell
Resolve-DnsName intranet.corp.example.com -CacheOnly
Clear-DnsClientCache
Resolve-DnsName intranet.corp.example.com -DnsOnly -NoHostsFile
```

An error on the first command only means that the name is not in the cache. If the first and the last command return different addresses, the cache held an old answer: write both in the ticket.

"Fails" covers different faults, so read the error before you escalate. The message follows the display language of Windows, but the code does not:

```powershell
try { Resolve-DnsName intranet.corp.example.com -DnsOnly -ErrorAction Stop }
catch { $_.FullyQualifiedErrorId }
```

| Start of the code | Meaning | Next step |
|---|---|---|
| `DNS_ERROR_RCODE_NAME_ERROR` | A DNS server answered: the name does not exist | Check the spelling and that the DNS servers are the internal ones, then ask for the record |
| `ERROR_TIMEOUT` | No DNS server answered in time | Check the lease and the gateway, then compare with a public resolver |
| `RECORD_DOES_NOT_EXIST` | With `-CacheOnly`: the name is not in the cache | Normal, not a fault |

> [!NOTE]
> Internal names exist only on the internal DNS servers. `Resolve-DnsName intranet.corp.example.com -Server 1.1.1.1` **must** fail: it is not a test of the internal service. Use a public name for the comparison with a public resolver.

## Step 6 — Clear the cache and check the hosts file

```powershell
Get-DnsClientCache | Where-Object Entry -like '*intranet*'
Get-Content -Path "$env:windir\System32\drivers\etc\hosts"
Clear-DnsClientCache
```

`Clear-DnsClientCache` does the same as `ipconfig /flushdns`. Failed lookups are cached too, so a name fixed on the server can keep failing on the PC until the cache is cleared.

A `hosts` file line that is not a comment (no `#` at the start) overrides DNS for that name. Lines added by an old project or by malware are a classic cause of "one site goes to the wrong server". Do not delete them on your own: copy them into the ticket and ask, because some software adds lines on purpose.

## Step 7 — Check the record on the server (administrators)

Domain workstations register their own name in DNS. When a PC changes address, an old record can stay behind.

On the workstation, register the name again (administrator prompt):

```cmd
ipconfig /registerdns
```

On the DNS server, or with RSAT:

```powershell
Get-DnsServerResourceRecord -ZoneName 'corp.example.com' -Name 'pc-042' -RRType A
```

**Expected result:** a single A record with the address shown by `ipconfig /all` on the PC. Two records, or one with an old address, point to aging and scavenging settings on the zone: that is a decision for the DNS administrators, not a record to delete from the help desk. The [DNS records guide](DNS-RECORDS-AND-DC-LOCATOR.md) explains the record types and how a PC finds its domain controller.

## Automated check

[`Get-DnsDhcpStatus.ps1`](Get-DnsDhcpStatus.ps1) runs the client checks of steps 1, 4, 5 and the `hosts` file check of step 6 in one command, without administrator rights:

```powershell
.\Get-DnsDhcpStatus.ps1 -InternalName intranet.corp.example.com
.\Get-DnsDhcpStatus.ps1 -InternalName intranet.corp.example.com -OutputPath "$env:USERPROFILE\Desktop\dns-dhcp.txt"
```

If the execution policy refuses the file, allow scripts for this window only: `Set-ExecutionPolicy -Scope Process RemoteSigned`. A copy downloaded with a browser stays blocked: read the script first, then run `Unblock-File .\Get-DnsDhcpStatus.ps1`.

| Part of the report | What it holds |
|---|---|
| **Active adapters** | Addresses with their state, gateway, DHCP server, lease dates, DNS servers and suffix |
| **Active lines of the hosts file** | Every line that is not a comment |
| **Name tests** | `Answered`, `NameNotFound`, `NoAnswer`, `NoAddress` (the name exists without an A record), `NotInCache`, or the code of another error |
| **Findings** | What the facts point to, and the step to read next |

It reads Windows objects instead of the text of `ipconfig`, so it works the same on a French Windows. It changes nothing: it does not renew the lease and does not clear the cache, so steps 2 and 6 stay manual decisions. It reads the cache before any query, because the next query could fill it.

> [!NOTE]
> The comparison test sends one public name to `1.1.1.1`. Where outside resolvers are not allowed, add `-PublicResolver ''`. The report contains internal names and addresses: attach it to the ticket, do not post it publicly.

---

## Verification

- [ ] `ipconfig /all` shows `DHCP Enabled: Yes`, an address in the expected subnet marked `(Preferred)`, the organization's DHCP server and the internal DNS servers
- [ ] `Resolve-DnsName <internal name> -DnsOnly -NoHostsFile` returns the expected address
- [ ] `Resolve-DnsName www.microsoft.com` works (public names through the internal DNS servers)
- [ ] The user opens the application that failed
- [ ] The ticket states the cause found and the step that fixed it

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `169.254.x.x` on one PC only | Adapter, driver, VPN or third-party firewall on that PC | Compare with a known good laptop on the same jack (step 3), update or reinstall the driver |
| `169.254.x.x` for a whole VLAN | DHCP server down, scope full, or relay missing after a network change | Escalate at once; see the [scope and relay guide](DHCP-SCOPE-AND-RELAY.md) |
| Address in an unexpected subnet, unknown DHCP server | A consumer router plugged into the network answers as a rogue DHCP server | Find the device with the DHCP server address and the switch MAC table, unplug it, renew the lease |
| `(Duplicate)` next to the address | Another device has the same address, often a static one inside the DHCP range | Escalate: the static device needs an exclusion or a reservation |
| Full name works, short name fails | Missing DNS suffix or search list | Check the DHCP option for the domain name, or the Group Policy that sets the suffix list |
| Internal names fail, public names work | Public or home router DNS servers on the adapter | Return the adapter to DHCP (rollback section), renew the lease |
| A site opens on the wrong server | `hosts` file entry, cached answer or stale record | Step 6, then step 7 |
| Works, then fails again after a while | Two DHCP servers or two records answering in turn | Collect the DHCP server address and the record list at each failure, escalate |

## Rollback

The repair commands of this runbook are safe: `/release` and `/renew` only request a new lease, clearing the cache only forces new queries, and `/registerdns` writes the current record again. Nothing to undo.

If a static address or static DNS servers were set, even as a test, return the adapter to DHCP and note the old values in the ticket first:

```cmd
netsh interface ipv4 show config name="Ethernet"
netsh interface ipv4 set address name="Ethernet" source=dhcp
netsh interface ipv4 set dnsservers name="Ethernet" source=dhcp
ipconfig /renew
```

## Information to give when escalating

```text
User / device / location      :
Wall jack / switch port       :
IPv4 address and subnet       :
DHCP server (ipconfig /all)   :
DNS servers (ipconfig /all)   :
Another device, same jack     : gets an address yes / no
Other users, same VLAN        : affected yes / no
Name tested and result        : Resolve-DnsName <name> -DnsOnly -NoHostsFile
Actions already done          :
```

## Related work

- Before: [04 Network Troubleshooting](../04-Network-Troubleshooting/README.md), the layer by layer method that leads here
- [DHCP scopes, leases and relay](DHCP-SCOPE-AND-RELAY.md): server-side checks for a whole VLAN without addresses
- [DNS records and the domain controller locator](DNS-RECORDS-AND-DC-LOCATOR.md): record types, reverse lookups and why a domain join needs DNS
- Next: [17 VLAN and Trunk Troubleshooting](../17-VLAN-and-Trunk-Troubleshooting/README.md), when the jack is in the wrong VLAN
- [05 Active Directory User Management](../05-Active-Directory-User-Management/README.md): sign-in problems that are really DNS problems

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Previous: 15 Microsoft 365 and Outlook Basics](../15-Microsoft-365-Outlook-Basics/README.md) · [Contents](../README.md#runbooks) · [Next: 17 VLAN and Trunk Troubleshooting (Cisco IOS) →](../17-VLAN-and-Trunk-Troubleshooting/README.md)
