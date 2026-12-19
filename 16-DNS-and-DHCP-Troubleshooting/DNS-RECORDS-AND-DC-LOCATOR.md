# DNS Records and the Domain Controller Locator

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](DNS-RECORDS-AND-DC-LOCATOR.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](DNS-RECORDS-AND-DC-LOCATOR.md)

![Level](https://img.shields.io/badge/Level-Beginner%20to%20Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Active%20Directory-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The DNS record types a technician meets every day, how to read them, and the records a Windows PC uses to find its domain controller. |
| **Sender** | **bazeeza** |
| **Message** | Ask for the right record type, read the answer and its time to live, and prove why a domain join or a domain sign-in fails when DNS is wrong. |
| **Receiver** | Help desk technicians, IT students, junior system administrators. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · PowerShell `Resolve-DnsName`, `nslookup`, `nltest` |
| **Reference** | [Microsoft: Locating Active Directory domain controllers](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/dc-locator) · [Troubleshooting DNS clients](https://learn.microsoft.com/en-us/windows-server/networking/dns/troubleshoot/troubleshoot-dns-client) · [Resolve-DnsName](https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname) · [nslookup](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/nslookup) · [Nltest](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/cc731935(v=ws.11)) |

---

> [!NOTE]
> **Key points**
>
> - Ask for a specific record type with `Resolve-DnsName -Type <type>` and read the value and its TTL.
> - `DNS name does not exist` is a clear answer from the server: the record is missing, the problem is not the network.
> - After a server move, some PCs keep the old answer for up to one TTL, and `Clear-DnsClientCache` empties the PC's own cache only.
> - A domain PC finds its domain controller through SRV records that exist only on the internal DNS servers: check `ipconfig /all` before touching the account.
> - For a domain problem, the `_ldap._tcp.dc._msdcs` SRV records should list the domain controllers and `nltest /dsgetdc` should succeed.
> - The ticket names the record (name and type), the value found and the value expected.

## Objective

"DNS does not work" is too vague to act on. A name can have several records of different types, each answer has a lifetime, and Active Directory depends on special records that users never see. This page gives the vocabulary and the commands to say exactly which record is missing or wrong, which is what the DNS administrators need in the ticket.

## Prerequisites

- [ ] A Windows workstation joined to the domain, or the PC that fails to join
- [ ] The internal domain name (the examples use `corp.example.com`) and the internal DNS server addresses, from `ipconfig /all`

---

## The record types to know

| Type | Holds | Typical question |
|---|---|---|
| **A** | An IPv4 address | "Which address is `intranet.corp.example.com`?" |
| **AAAA** | An IPv6 address | Same question in IPv6: Windows prefers IPv6 when both exist |
| **CNAME** | Another name (an alias) | "`portal` is an alias of which server?" |
| **PTR** | A name, for an address | Reverse lookup: "which name has `192.168.10.42`?" |
| **MX** | The mail servers of a domain, with a preference | Where e-mail for the domain is delivered |
| **TXT** | Free text | SPF, DKIM and DMARC policies (see [reading e-mail headers](../14-Phishing-Report-and-First-Response/READING-EMAIL-HEADERS.md)), domain ownership checks |
| **SRV** | A service: host name, port, priority and weight | "Which servers offer LDAP or Kerberos for this domain?" |
| **NS** / **SOA** | The servers responsible for a zone, and the zone's main settings | Who is authoritative for `corp.example.com` |

## Step 1 — Ask for a specific type and read the answer

```powershell
Resolve-DnsName intranet.corp.example.com -Type A
Resolve-DnsName portal.corp.example.com -Type CNAME
Resolve-DnsName corp.example.com -Type MX
```

| Column | What it tells you |
|---|---|
| **Name** | The name the record belongs to: with a CNAME, the answer continues with the A record of the target name |
| **Type** | The record type actually returned |
| **TTL** | How many seconds this answer may stay in caches |
| **Section** | `Answer` for the records asked, `Additional` for extra records the server added |
| **IPAddress** / **NameHost** / **NameExchange** | The address (A, AAAA), the name (CNAME, PTR) or the mail server (MX) |

**Expected result:** the record type you asked for, with the expected value. An error that says the name does not exist (`DNS name does not exist`) is a clear answer from the server: the record is missing, the problem is not the network.

## Step 2 — Reverse lookup

```powershell
Resolve-DnsName 192.168.10.42
```

When given an address, `Resolve-DnsName` asks for the **PTR** record in the reverse zone. A missing PTR record is common and usually harmless, but some tools and logs show addresses instead of names because of it. Two different names for the same address point to an old record that was not cleaned up.

## Step 3 — Why changes take time: the TTL

```powershell
Get-DnsClientCache | Where-Object Entry -like '*intranet*' |
    Select-Object Entry, Type, TimeToLive, Data
```

Every resolver that saw an answer keeps it until its TTL runs out: the PC, but also the DNS server that forwarded the question. After a server moves to a new address, some PCs keep the old answer for up to one TTL. `Clear-DnsClientCache` empties the PC's own cache only; the caches of the servers in between are the DNS administrators' side.

> [!TIP]
> Before a planned move, the DNS administrators can lower the TTL of the record well in advance. Then the change spreads in minutes instead of hours. Ask the question in the change review.

## Step 4 — How a PC finds its domain controller

A domain PC does not have the address of a domain controller written anywhere. At each start and sign-in, the **DC locator** asks DNS for SRV records published by the domain controllers themselves:

```mermaid
flowchart LR
    PC[Domain PC] -->|"SRV _ldap._tcp.dc._msdcs.corp.example.com"| DNS[Internal DNS server]
    DNS -->|"dc01 and dc02, port 389"| PC
    PC -->|"A record of dc01"| DNS
    PC -->|LDAP and Kerberos| DC[Domain controller dc01]
```

Check the same chain by hand:

```powershell
Resolve-DnsName -Type SRV _ldap._tcp.dc._msdcs.corp.example.com
Resolve-DnsName -Type SRV _kerberos._tcp.corp.example.com
```

```cmd
nltest /dsgetdc:corp.example.com
```

**Expected result:** the SRV records list the domain controllers with port 389 for LDAP and 88 for Kerberos, and `nltest` names the domain controller the PC would use, followed by `The command completed successfully`.

> [!WARNING]
> A domain PC that uses a public resolver or a home router as its DNS server cannot see these records: they exist only on the internal DNS servers. The symptoms look like an identity problem (domain join refused with "An Active Directory Domain Controller (AD DC) for the domain could not be contacted", slow sign-in, Group Policy not applied), but the fix is the DNS server address. Check `ipconfig /all` before touching the account.

## Step 5 — The same questions with nslookup

`nslookup` exists on every Windows version and on other systems, so its output appears in many tickets:

```cmd
nslookup intranet.corp.example.com
nslookup -type=srv _ldap._tcp.dc._msdcs.corp.example.com
nslookup -type=mx corp.example.com 1.1.1.1
```

Two differences with `Resolve-DnsName` matter during a diagnosis:

| Behaviour | Consequence |
|---|---|
| `nslookup` sends its own queries to the DNS server and ignores the `hosts` file and the Windows resolver cache | A name that works in `nslookup` but not in the browser points to the `hosts` file or the cache ([runbook step 6](README.md#step-6--clear-the-cache-and-check-the-hosts-file)) |
| At start, `nslookup` looks up the name of its own server with a PTR record | `Default Server: UnKnown` only means the DNS server has no PTR record; it is not an error |

---

## Verification

- [ ] The record type in question returns the expected value with `Resolve-DnsName -Type <type>`
- [ ] For a domain problem: the `_ldap._tcp.dc._msdcs` SRV records list the domain controllers and `nltest /dsgetdc` succeeds
- [ ] The ticket names the record (name and type), the value found and the value expected

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `DNS name does not exist` for an internal name | Record missing, or the query went to a public resolver | Check the DNS servers in `ipconfig /all`, then ask the DNS administrators for the record |
| Domain join refused, the domain controller cannot be contacted | The PC does not use the internal DNS servers | Set the adapter back to DHCP or to the internal DNS servers, retest the SRV query |
| Old address still returned after a server move | Cached answer within its TTL | `Clear-DnsClientCache` on the PC; wait for the TTL on the servers in between |
| Works in `nslookup`, fails in the application | `hosts` file entry or cached negative answer | [Runbook step 6](README.md#step-6--clear-the-cache-and-check-the-hosts-file) |
| SRV records list a domain controller that was removed | Old records left after a demotion | Escalate to the Active Directory administrators |

## Rollback

This page only reads DNS: there is nothing to undo. Clearing the client cache only forces new queries.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 16: DNS and DHCP Troubleshooting (Windows)](README.md) · [Contents](../README.md#runbooks) · [See also: DHCP scopes, leases and relay](DHCP-SCOPE-AND-RELAY.md)
