# Provisioning Files: Which File Does the Phone Ask For?

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](PROVISIONING-FILES.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](PROVISIONING-FILES.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Cisco%20%7C%20Grandstream%20%7C%20Yealink-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The configuration file that an IP phone downloads: its name for three brands, the order of the requests, and the test of the server without a phone. |
| **Sender** | **bazeeza** |
| **Message** | Work out the exact file name from the MAC address, check that the server gives it, and tell a missing file from a server that cannot be reached. |
| **Receiver** | Field and help desk technicians who deploy IP phones, telecommunication students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Windows PowerShell 5.1 · examples use the documentation MAC addresses of RFC 9542 and example names |
| **Reference** | [Grandstream: SIP device provisioning guide](https://documentation.grandstream.com/knowledge-base/sip-device-provisioning-guide/) · [Cisco Unified CME: configuration files for phones](https://www.cisco.com/c/en/us/td/docs/voice_ip_comm/cucme/admin/configuration/manual/cmeadm/cmefiles.html) · [Cisco Unified CallManager 4.2: Cisco TFTP](https://www.cisco.com/en/US/docs/voice_ip_comm/cucm/admin/4_2_1/ccmsys/a02tftp.html) · [Yealink VP59 Auto Provisioning Guide (copy on ManualsLib)](https://www.manualslib.com/manual/1599211/Yealink-Vp59.html?page=27) · [Microsoft: Invoke-WebRequest](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/invoke-webrequest?view=powershell-5.1) · [RFC 9542: MAC addresses for documentation](https://www.rfc-editor.org/rfc/rfc9542.html) |

---

> [!NOTE]
> **Key points**
>
> - The name of the file is made from the MAC address of the phone, and each brand has its own form.
> - The upper and lower case matter: a Linux server treats `00005E0053AB.cfg` and `00005e0053ab.cfg` as two different files.
> - A phone that receives general settings but no extension has probably missed its own file and used a common one.
> - Test the server from a PC in the voice VLAN, and ask only for the header of the file: its content holds the SIP secret.
> - `404` means that the server answers but has no file with that name; a timeout means that the server cannot be reached.

## Objective

A new phone gets an address, finds its provisioning server, then stops: "Provisioning failed". The question is then always the same: **which file did it ask for, and does the server have it?** This guide answers it without opening the phone, and without guessing.

Back to the main runbook: [21 IP Phone Provisioning Checklist](README.md).

## Prerequisites

- [ ] The MAC address of the phone, from its label
- [ ] The brand and the model of the phone
- [ ] The address of the provisioning server and the protocol of the site (TFTP, HTTP or HTTPS)
- [ ] A PC with a network connection from which the provisioning server can be reached

---

## Step 1 — Write the MAC address correctly

The same address is written in several ways. Only the 12 hexadecimal digits count:

| Where you read it | Form |
|---|---|
| Label of most phones, Windows DHCP leases | `00-00-5E-00-53-AB` or `00:00:5E:00:53:AB` |
| Cisco switch (`show mac address-table`) | `0000.5e00.53ab` |
| File name on the provisioning server | `00005e0053ab` or `00005E0053AB`, without separators |

Typical reading errors on a label are `8` and `B`, or `0` and `D`. The letter `O` never appears: it is always a zero.

## Step 2 — Work out the file name

For the MAC address `00-00-5E-00-53-AB`:

| Brand | File of this phone | Case of the MAC address | If the phone does not find it |
|---|---|---|---|
| **Cisco** (CME, SCCP phones; also described for CUCM) | `SEP00005E0053AB.cnf.xml` | Upper case in Cisco's examples | It asks for a default file |
| **Grandstream** | `cfg00005e0053ab.xml` | Lower case in the vendor's example | It asks for a file named after the model, then `cfg.xml` |
| **Yealink** | `00005e0053ab.cfg` | Lower case, and the guide says that it is case-sensitive | It keeps only the settings of the common file |

A Yealink phone looks for **boot files** first. A boot file is a short list of the files to download:

```mermaid
flowchart TD
    A["Boot file of this phone<br/>00005e0053ab.boot"] -->|found| Z["Downloads the files<br/>listed in the boot file"]
    A -->|not found| B["Common boot file<br/>y000000000000.boot"]
    B -->|found| Z
    B -->|not found| C["Common CFG file of the model<br/>y0000000000XX.cfg"]
    C --> D["CFG file of this phone<br/>00005e0053ab.cfg"]
```

This explains a confusing fault: when a boot file exists, a phone downloads **only what the boot file lists**. A correct `00005e0053ab.cfg` that is not listed there is never read.

For any other brand, read the vendor's provisioning guide: do not guess the name from another brand.

[`Test-PhoneList.ps1`](Test-PhoneList.ps1) does steps 1 and 2 for a whole list of phones, and finds the duplicates:

```powershell
.\Test-PhoneList.ps1 -Path .\phones.csv
```

The CSV file needs three columns:

```text
Mac,Extension,Brand
00-00-5E-00-53-01,201,Yealink
0000.5e00.5302,202,Grandstream
```

**Expected result:** one line per phone, with its file name and the verdict `OK`.

## Step 3 — Find which server the phone uses

A phone can learn its server in several ways, and the first one that answers wins:

| Phone | Order given by the vendor |
|---|---|
| **Cisco** (CallManager 4.2 guide) | Address typed on the phone, then the DNS name `CiscoCM1`, then the *next server* field of the DHCP answer, then option 150, then the server name field, then option 66. The guide also says **not to use option 66 together with option 150** |
| **Yealink** (VP59 guide) | Zero Touch, then a PnP server, then DHCP (custom option, option 66, option 43), then the address stored in the phone |

An address typed on a Cisco phone therefore hides everything that DHCP sends. This is the usual reason why a **reused** phone keeps calling the server of its former site: reset it to factory settings before the deployment.

The DHCP options are set in [DHCP options for IP phones](DHCP-OPTIONS-FOR-PHONES.md).

## Step 4 — Ask the server for the file, like the phone does

With HTTP or HTTPS, ask for the **header** only. The answer says whether the file exists, without showing its content:

```powershell
$url = 'https://prov.corp.example.com/00005e0053ab.cfg'
try {
    (Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing).StatusCode
}
catch {
    # An error status such as 404 arrives here; without a status, the server did not answer
    if ($_.Exception.Response) { $_.Exception.Response.StatusCode.value__ } else { $_.Exception.Message }
}
```

| Answer | Meaning | Next step |
|---|---|---|
| `200` | The file is there | The problem is on the phone or inside the file: check the server log at the time of the last restart |
| `401` or `403` | The server refuses: it wants a user name, a certificate, or another source address | Compare with the provisioning settings of the phone |
| `404` | The server answers, but has no file with that exact name | Step 2: name, case and folder |
| Name not resolved | DNS | Option 6 of the voice scope, then [runbook 16](../16-DNS-and-DHCP-Troubleshooting/README.md) |
| Timeout | The server or the path is down, or a firewall blocks it | Test from the voice VLAN, then escalate to the network team |

Some servers refuse the `Head` method and answer `405`: they can be reached, but the test does not say whether the file exists.

With **TFTP**, there is no way to ask for the header only: a test downloads the whole file, with the SIP secret. Read the log of the TFTP server instead: it shows the name that the phone asked for.

> [!WARNING]
> Do not open the file, download it to your PC or attach it to a ticket: it contains the SIP secret of the extension. If a site gives these files to anyone who asks, tell the telephony team: a guessed MAC address is then enough to steal an extension.

**Expected result:** `200` for the file of the phone, from a PC in the voice VLAN.

---

## Verification

- [ ] The file name matches the brand, with the right upper and lower case
- [ ] The server answers `200` for that name, or its log shows a completed download
- [ ] After a restart, the phone shows its own extension, not only general settings
- [ ] No copy of a configuration file is left on your PC or in the ticket

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| The phone has the time zone and language of the site, but no extension | It received a common file, not its own | Step 2: name and case of its own file |
| The file is right, but the phone ignores its changes | A boot file (Yealink) does not list it, or the phone calls another server | Read the boot file; step 3 |
| `200` from your PC, but the phone fails | Your PC is in another VLAN, or the phone does not trust the certificate or has the wrong time | Test from the voice VLAN; check option 42 (NTP) |
| The reused phone shows the settings of another site | A server typed on the phone wins over DHCP | Reset to factory settings |
| Two phones show the same extension | The same file was copied for two MAC addresses | Run `Test-PhoneList.ps1` on the list; correct the assignment in the provisioning tool |

## Rollback

This guide only reads. A file renamed or reassigned on the server is put back by the telephony team; the phone takes the old settings at its next restart.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 21: IP Phone Provisioning Checklist](README.md) · [Contents](../README.md#runbooks) · [See also: DHCP options for IP phones](DHCP-OPTIONS-FOR-PHONES.md)
