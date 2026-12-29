<h1 align="center">Technical Runbooks</h1>

<p align="center">
  <a href="README.fr.md"><img src="https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge" alt="Français"/></a>
  <a href="README.md"><img src="https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge" alt="English"/></a>
</p>

<p align="center">
  <b>Step-by-step IT procedures, written to be followed under pressure and reproduced by any technician.</b><br>
  Help desk · Workstations · Networking · Cabling · Wi-Fi · VoIP · Cisco switching · Linux servers · Backup · Active Directory · Microsoft 365 · Phishing response · Printing · Remote support · DNS and DHCP · VLANs and trunks · Event logs · BitLocker · Fiber optics · IP phone provisioning · Employee onboarding
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Runbooks-22-3fe0a0?style=flat-square" alt="22 runbooks"/>
  <img src="https://img.shields.io/badge/Languages-English%20%7C%20Fran%C3%A7ais-2b9dff?style=flat-square" alt="English and French"/>
  <img src="https://img.shields.io/badge/Platforms-Windows%20%7C%20Linux%20%7C%20Cisco-555?style=flat-square" alt="Windows, Linux, Cisco"/>
  <img src="https://img.shields.io/badge/Author-bazeeza-c792ea?style=flat-square" alt="Author: bazeeza"/>
  <br>
  <a href="https://github.com/Bazeeza/Technical-Runbooks/actions/workflows/markdown.yml"><img src="https://img.shields.io/github/actions/workflow/status/Bazeeza/Technical-Runbooks/markdown.yml?branch=main&style=flat-square&label=Markdown" alt="Markdown CI status"/></a>
  <a href="https://github.com/Bazeeza/Technical-Runbooks/actions/workflows/powershell.yml"><img src="https://img.shields.io/github/actions/workflow/status/Bazeeza/Technical-Runbooks/powershell.yml?branch=main&style=flat-square&label=PowerShell" alt="PowerShell CI status"/></a>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/Version-1.0.0-ffb454?style=flat-square" alt="Version 1.0.0"/></a>
</p>

| Item | Details |
|---|---|
| Goal | Give any technician step-by-step IT procedures that can be followed under pressure and give the same result every time |
| Technologies | Windows 11, Windows Server and Active Directory, PowerShell, BitLocker with Microsoft Entra ID and Intune, Microsoft 365 and Exchange Online, Cisco IOS, fiber optics and SFP transceivers, DHCP options for IP phones, Linux (OpenSSH, ufw, fail2ban, restic), Asterisk/FreePBX, Markdown, GitHub Actions |
| Level | Beginner to Intermediate (given for each runbook in the [index](#runbooks)) |
| Contents | 22 runbooks with companion guides, PowerShell scripts and configuration files, a runbook [template](TEMPLATE.md), a [style guide](docs/STYLE.md) and automatic quality checks |
| Status | Maintained: version 1.0.0 released on 2026-11-02, later changes in the [changelog](CHANGELOG.md) |
| Start here | [04 Network Troubleshooting](04-Network-Troubleshooting/README.md), the runbook most of the others connect to |

> **En bref (français) :** procédures TI pas à pas, rédigées en anglais selon un gabarit unique (objectif, prérequis, étapes avec résultat attendu, vérification, dépannage, sources officielles). Chaque modification est vérifiée automatiquement (markdownlint, liens, PSScriptAnalyzer). Les anciennes notes d'étude copiées de sources externes sont rangées dans [`archive/`](archive/README.md), avec leur source.

> [!NOTE]
> Every runbook and companion guide has a French version (`X.fr.md` next to `X.md`) with the same sections, commands and links. The English original stays the reference, and code blocks are never translated. Use the **Français** button at the top of any page to switch.

---

## Runbooks

| # | Runbook | What you will be able to do | Level | Time |
|---|---|---|---|---|
| 01 | [**PC Boot Process and BIOS / UEFI**](01-PC-Boot-Process-and-BIOS-UEFI/README.md) | Explain every boot stage, enter the firmware, set the boot order, check Secure Boot and TPM | Beginner | 20 min |
| | ↳ [Troubleshooting: the PC does not start](01-PC-Boot-Process-and-BIOS-UEFI/TROUBLESHOOTING.md) | Locate the failing stage with a decision tree, repair with WinRE | Beginner–Intermediate | 15–60 min |
| 02 | [**Windows 11 Clean Installation**](02-Windows-11-Clean-Installation/README.md) | Check compatibility, create the USB key, install on GPT/UEFI | Beginner | 60–90 min |
| | ↳ [Post-installation checklist](02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.md) | Deliver an updated, secured, named and verified workstation | Beginner | 30–45 min |
| 03 | [**Software Deployment (winget and MSI)**](03-Software-Deployment/README.md) | Install, verify, update and remove software silently, read exit codes | Beginner–Intermediate | 15 min |
| | ↳ [`Install-StandardApps.ps1`](03-Software-Deployment/Install-StandardApps.ps1) | Install a standard application list with verification and logging | Intermediate | 5 min |
| 04 | [**Network Troubleshooting**](04-Network-Troubleshooting/README.md) | Diagnose "no Internet" layer by layer, from the cable to the port | Beginner–Intermediate | 10–30 min |
| | ↳ [Command cheat sheet](04-Network-Troubleshooting/COMMAND-CHEATSHEET.md) | Equivalent commands on Windows, Linux and Cisco IOS | Beginner | — |
| 05 | [**Active Directory User Management**](05-Active-Directory-User-Management/README.md) | Unlock, reset, create and disable accounts safely, find lockout sources | Beginner–Intermediate | 5–20 min |
| 06 | [**Printer Troubleshooting**](06-Printer-Troubleshooting/README.md) | Find the failing link from the device to the spooler, test ports 9100/631, fix the port or driver | Beginner–Intermediate | 10–30 min |
| | ↳ [`Reset-PrintQueue.ps1`](06-Printer-Troubleshooting/Reset-PrintQueue.ps1) | Clear a stuck queue: stop the spooler, empty the spool folder, restart and verify | Beginner | 2 min |
| | ↳ [Deploying printers with Group Policy](06-Printer-Troubleshooting/GPO-DEPLOYMENT.md) | Connect a shared printer for a department at logon, with targeting and clean removal | Intermediate | 20 min |
| 07 | [**Remote Support with Quick Assist**](07-Remote-Support/README.md) | Choose the right remote tool, connect with consent, work and close the session safely | Beginner | 5 min |
| | ↳ [Remote Desktop with NLA](07-Remote-Support/RDP.md) | Enable RDP on port 3389 with NLA, limit accounts and source addresses | Intermediate | 15 min |
| | ↳ [Security checklist](07-Remote-Support/SECURITY-CHECKLIST.md) | Apply the same consent and record rules to every session, react to a scam | Beginner | 2 min |
| 08 | [**Network Cabling and Termination**](08-Network-Cabling-and-Termination/README.md) | Crimp an RJ45 cable to T568A or T568B, choose Cat 5e, 6 or 6A, work safely | Beginner | 10–15 min |
| | ↳ [Cable testing and wire map faults](08-Network-Cabling-and-Termination/CABLE-TESTING.md) | Test every cable, read opens, shorts, crossed and split pairs, and fix them | Beginner–Intermediate | 2–10 min |
| | ↳ [Patch panels and labeling](08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.md) | Punch down a panel or keystone jack and label both ends with a TIA-606 identifier | Beginner | 5 min per port |
| 09 | [**Wi-Fi Troubleshooting**](09-WiFi-Troubleshooting/README.md) | Read band, channel and signal with `netsh wlan`, tell coverage from interference from a PC fault | Beginner–Intermediate | 10–30 min |
| | ↳ [`Export-WifiDiagnostics.ps1`](09-WiFi-Troubleshooting/Export-WifiDiagnostics.ps1) | Save every Wi-Fi diagnostic output in one folder for the ticket, read-only | Beginner | 1 min |
| | ↳ [Reading the wireless network report](09-WiFi-Troubleshooting/WLAN-REPORT.md) | Turn three days of Wi-Fi history into dated disconnections with a reason | Intermediate | 10 min |
| 10 | [**VoIP / SIP Phone Troubleshooting**](10-VoIP-SIP-Phone-Troubleshooting/README.md) | Walk the chain PoE → voice VLAN → registration → SIP → RTP, fix one-way audio caused by NAT and SIP ALG | Intermediate | 10–30 min |
| | ↳ [Reading a SIP call](10-VoIP-SIP-Phone-Troubleshooting/SIP-CALL-FLOW.md) | Follow a registration and a call, read the SDP and the SIP response codes | Intermediate | 15 min |
| | ↳ [Voice network readiness](10-VoIP-SIP-Phone-Troubleshooting/VOICE-NETWORK-READINESS.md) | Size codec bandwidth, check DSCP EF 46, the voice VLAN and the PoE budget | Intermediate | 20 min |
| 11 | [**Cisco Switch Baseline**](11-Cisco-Switch-Baseline/README.md) | Configure an access switch securely: SSH v2 only, VLANs, port security, portfast, black hole VLAN, restricted trunk | Intermediate | 30–45 min |
| | ↳ [`access-switch-baseline.cfg`](11-Cisco-Switch-Baseline/access-switch-baseline.cfg) | The complete baseline configuration, commented section by section | Intermediate | — |
| | ↳ [Port security and err-disabled ports](11-Cisco-Switch-Baseline/PORT-SECURITY-AND-ERR-DISABLED.md) | Find why a user port is blocked, identify the device and recover the port safely | Intermediate | 5–15 min |
| 12 | [**Linux Server Hardening Basics**](12-Linux-Server-Hardening/README.md) | Log in with SSH keys only, block root and passwords, set ufw to deny incoming, ban guessers with fail2ban, patch automatically | Intermediate | 45–60 min |
| | ↳ [`10-hardening.conf`](12-Linux-Server-Hardening/10-hardening.conf) and [`jail.local`](12-Linux-Server-Hardening/jail.local) | The SSH server drop-in and the fail2ban jail, commented line by line | Intermediate | — |
| | ↳ [Docker ports and the firewall](12-Linux-Server-Hardening/DOCKER-PORT-BINDING.md) | See why a published container port bypasses ufw, bind it to 127.0.0.1 behind a reverse proxy | Intermediate | 10–15 min |
| 13 | [**Backup and Restore**](13-Backup-and-Restore/README.md) | Set RPO and RTO, apply the 3-2-1 rule, automate backups and run a recorded restore test | Intermediate | 60 min + 30 min per test |
| | ↳ [Windows backups](13-Backup-and-Restore/WINDOWS-BACKUP.md) | File History, Windows Server Backup (`wbadmin`) and robocopy, with restores to a separate folder | Intermediate | 20–40 min |
| | ↳ [Linux backups with restic](13-Backup-and-Restore/RESTIC-LINUX.md) | Encrypted snapshots on a systemd timer, retention, repository checks and restores | Intermediate | 30–45 min |
| | ↳ [`Test-RestoredFiles.ps1`](13-Backup-and-Restore/Test-RestoredFiles.ps1) | Prove a restore: compare every file with the original by SHA-256, save a CSV report | Beginner | 2 min |
| 14 | [**Phishing Report and First Response**](14-Phishing-Report-and-First-Response/README.md) | Recognize a phishing e-mail, have it reported with the Outlook **Report** button, contain according to what the user did, escalate and record | Beginner | 10–30 min |
| | ↳ [First response checklist](14-Phishing-Report-and-First-Response/FIRST-RESPONSE-CHECKLIST.md) | Reset the password, revoke sessions, review MFA methods, find forwarding rules, isolate the device | Beginner | 5–30 min |
| | ↳ [Reading e-mail headers](14-Phishing-Report-and-First-Response/READING-EMAIL-HEADERS.md) and [`Get-EmailHeaderSummary.ps1`](14-Phishing-Report-and-First-Response/Get-EmailHeaderSummary.ps1) | Read From, Reply-To, Return-Path, SPF, DKIM, DMARC and the Received chain, with a read-only summary script | Intermediate | 10 min |
| 15 | [**Microsoft 365 and Outlook Basics**](15-Microsoft-365-Outlook-Basics/README.md) | Check sign-in, license, mailbox and MFA in order, then the Outlook client, then shared mailbox access | Beginner | 10–45 min |
| | ↳ [Outlook profiles and Cached Exchange Mode](15-Microsoft-365-Outlook-Basics/OUTLOOK-PROFILE-AND-CACHE.md) | Start in safe mode, create a clean profile, set the offline period, rebuild an `.ost` file safely | Beginner | 15–45 min |
| | ↳ [Shared mailboxes and permissions](15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.md) | Grant, verify and remove Full Access, Send As and Send on Behalf, control auto-mapping | Intermediate | 10–20 min |
| | ↳ [Office activation error 7ita9 on a personal PC](15-Microsoft-365-Outlook-Basics/OFFICE-ACTIVATION-ERROR-7ITA9.md) | Convert the error code, read the enrollment log, block MDM enrollment so the device registration stays | Intermediate | 15–30 min |
| | ↳ [`Get-OutlookClientInfo.ps1`](15-Microsoft-365-Outlook-Basics/Get-OutlookClientInfo.ps1) | Report the Outlook clients, profiles, data files and free space for the ticket, read-only | Beginner | 1 min |
| 16 | [**DNS and DHCP Troubleshooting (Windows)**](16-DNS-and-DHCP-Troubleshooting/README.md) | Read the lease and the DNS settings, tell a client fault from a path or server fault, test resolution with `Resolve-DnsName` | Beginner–Intermediate | 10–30 min |
| | ↳ [DHCP scopes, leases and relay](16-DNS-and-DHCP-Troubleshooting/DHCP-SCOPE-AND-RELAY.md) | Check the service, a full scope, the scope options, one client's lease and the `ip helper-address` relay | Intermediate | 10–20 min |
| | ↳ [DNS records and the domain controller locator](16-DNS-and-DHCP-Troubleshooting/DNS-RECORDS-AND-DC-LOCATOR.md) | Ask for the right record type, read the TTL, check the SRV records a domain PC needs | Beginner–Intermediate | 10 min |
| | ↳ [`Get-DnsDhcpStatus.ps1`](16-DNS-and-DHCP-Troubleshooting/Get-DnsDhcpStatus.ps1) | Report the lease, the DNS settings, the `hosts` file and the name tests for the ticket, read-only | Beginner | 1 min |
| 17 | [**VLAN and Trunk Troubleshooting (Cisco IOS)**](17-VLAN-and-Trunk-Troubleshooting/README.md) | Follow a VLAN from the access port to the gateway, find the missing link, fix it without cutting the trunk | Intermediate | 10–30 min |
| | ↳ [Trunk negotiation and the native VLAN](17-VLAN-and-Trunk-Troubleshooting/TRUNK-NEGOTIATION-AND-NATIVE-VLAN.md) | Predict the DTP result, fix a native VLAN mismatch, configure a static trunk | Intermediate | 10–20 min |
| | ↳ [`Compare-TrunkOutput.ps1`](17-VLAN-and-Trunk-Troubleshooting/Compare-TrunkOutput.ps1) | Compare the `show interfaces trunk` output of both ends and find where a VLAN goes missing, offline | Intermediate | 1 min |
| 18 | [**Windows Event Viewer for Help Desk**](18-Windows-Event-Viewer-for-Help-Desk/README.md) | Go from the time of the symptom to the right event, filter with `Get-WinEvent`, attach only the useful events to the ticket | Beginner | 10–20 min |
| | ↳ [Common event IDs for the help desk](18-Windows-Event-Viewer-for-Help-Desk/COMMON-EVENT-IDS.md) | Tell a planned restart from a crash, read application crashes, service, disk, network and sign-in events | Beginner–Intermediate | 5–15 min |
| | ↳ [`Get-EventTimeline.ps1`](18-Windows-Event-Viewer-for-Help-Desk/Get-EventTimeline.ps1) | List the restart, crash, service, disk, network and update events of a time window with what they point to, read-only | Beginner | 1 min |
| 19 | [**BitLocker Recovery Procedure**](19-BitLocker-Recovery/README.md) | Verify the caller, find the key that matches the key ID on the screen, give it safely, find the cause and replace the used key | Beginner–Intermediate | 10–20 min |
| | ↳ [Key protectors, backup and rotation](19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.md) | List the protectors of a drive, prove the key is backed up, suspend before firmware work, replace a recovery password | Intermediate | 10–15 min |
| | ↳ [Find why BitLocker asked for the key](19-BitLocker-Recovery/RECOVERY-CAUSES.md) | Read the error code of the recovery screen and the startup events, link them to a change, stop a screen that keeps coming back | Beginner–Intermediate | 5–15 min |
| | ↳ [`Get-BitLockerReport.ps1`](19-BitLocker-Recovery/Get-BitLockerReport.ps1) | Report the protection status, the protector IDs, the backup evidence and the recoveries with their reason, read-only and without any password | Beginner–Intermediate | 1 min |
| 20 | [**Fiber Optic Basics: Connectors, Testing and Cleaning**](20-Fiber-Optic-Basics/README.md) | Recognize fiber, connector and transceiver types, read optical power on the switch, inspect and clean, fix polarity | Beginner–Intermediate | 15–45 min |
| | ↳ [Connector inspection and cleaning](20-Fiber-Optic-Basics/CONNECTOR-CLEANING.md) | Recognize what is on an end face, clean a cord or a port with the right tool, decide when to replace | Beginner–Intermediate | 5 min per connector |
| | ↳ [Optical readings on the switch](20-Fiber-Optic-Basics/OPTICAL-READINGS.md) | Read the Tx and Rx power of both ends against their thresholds, date a fault with the logs, find which fiber has the problem | Intermediate | 5–15 min |
| | ↳ [`Compare-OpticalPower.ps1`](20-Fiber-Optic-Basics/Compare-OpticalPower.ps1) | Compare the optical power of both ends from two text files and get the loss and a verdict for each fiber, offline | Intermediate | 1 min |
| | ↳ [Loss budget and testing](20-Fiber-Optic-Basics/LOSS-BUDGET-AND-TESTING.md) | Calculate the loss a link may have, measure it with a light source and power meter, estimate it from the switch | Intermediate | 15–30 min |
| | ↳ [`Get-FiberLossBudget.ps1`](20-Fiber-Optic-Basics/Get-FiberLossBudget.ps1) | Calculate the loss budget for the reference method used, compare a measurement and the transceivers with it, offline | Intermediate | 1 min |
| 21 | [**IP Phone Provisioning Checklist**](21-IP-Phone-Provisioning/README.md) | Prepare the PBX account, provisioning file, switch port and voice DHCP scope, follow the first boot, test calls and record the phone | Intermediate | 15–30 min per phone |
| | ↳ [DHCP options for IP phones](21-IP-Phone-Provisioning/DHCP-OPTIONS-FOR-PHONES.md) | Read and set options 66, 150 and 42 on Windows DHCP and Cisco IOS, prove a phone received them | Intermediate | 10–20 min |
| | ↳ [Provisioning files](21-IP-Phone-Provisioning/PROVISIONING-FILES.md) | Work out the file that a Cisco, Grandstream or Yealink phone asks for, test the server without showing the SIP secret | Intermediate | 5–15 min |
| | ↳ [Deploying several IP phones](21-IP-Phone-Provisioning/MULTI-PHONE-DEPLOYMENT.md) | Check the list, the PoE budget and the voice scope, prove a pilot phone, connect the others in batches | Intermediate | — |
| | ↳ [`Test-PhonePortConfig.ps1`](21-IP-Phone-Provisioning/Test-PhonePortConfig.ps1) | Check from a saved configuration that switch ports are ready for a phone and a PC, offline | Intermediate | 1 min |
| | ↳ [`Test-PhoneList.ps1`](21-IP-Phone-Provisioning/Test-PhoneList.ps1) | Find the typing errors and duplicates of a phone list, get the file name of each phone, offline | Beginner | 1 min |
| 22 | [**New Employee Workstation Onboarding**](22-New-Employee-Workstation-Onboarding/README.md) | Check the request, create the accounts and license, give access by role groups, prepare the PC and the desk, register MFA with the user on the first day | Beginner–Intermediate | 2–4 h over several days |
| | ↳ [Onboarding request, access and record](22-New-Employee-Workstation-Onboarding/ONBOARDING-REQUEST-AND-RECORD.md) | Collect the request fields, turn a job into role groups, handle a change of job, fill in the record the departure will undo | Beginner | 10–15 min |
| | ↳ [Preparing the workstation](22-New-Employee-Workstation-Onboarding/WORKSTATION-PREPARATION.md) | Prove that an Autopilot device has its profile, reuse the PC of a former employee, check the Windows LAPS password without showing it | Intermediate | 15–30 min plus the installation |
| | ↳ [`Get-WorkstationReadiness.ps1`](22-New-Employee-Workstation-Onboarding/Get-WorkstationReadiness.ps1) | Check in one command the name, join, BitLocker, firewall, antivirus, administrators and profiles of a PC before the handover, read-only | Beginner–Intermediate | 1 min |
| | ↳ [`Compare-RoleAccess.ps1`](22-New-Employee-Workstation-Onboarding/Compare-RoleAccess.ps1) | Find the missing and extra groups of a user for their role, offline | Beginner | 1 min |

**Levels** match the badge at the top of each document. **Beginner**: first-line help desk, no administrator rights beyond the workstation. **Beginner–Intermediate**: the first steps are first-line, the later ones need admin rights or deeper knowledge. **Intermediate**: server, network device or tenant administration.

---

## How the runbooks connect

```mermaid
flowchart LR
    R01[01 Boot and firmware] --> R02[02 Windows 11 install]
    R02 --> R03[03 Software deployment]
    R02 --> R04[04 Network troubleshooting]
    R02 --> R05[05 Active Directory]
    R04 -.->|user cannot log in| R05
    R04 -.->|printer unreachable| R06[06 Printer troubleshooting]
    R05 -->|printers by GPO| R06
    R07[07 Remote support] -.->|used to run| R04
    R07 -.-> R06
    R08[08 Cabling and termination] -->|physical layer| R04
    R09[09 Wi-Fi troubleshooting] -->|link is up| R04
    R07 -.-> R09
    R11[11 Cisco switch baseline] -->|access ports and VLANs| R04
    R08 -->|PoE and jacks| R10[10 VoIP and SIP phones]
    R11 -->|voice VLAN and PoE| R10
    R09 -.->|softphone on Wi-Fi| R10
    R12[12 Linux server hardening] -->|backup account and SSH keys| R13[13 Backup and restore]
    R13 -->|user data back| R02
    R07 -.->|admin access to servers| R12
    R15[15 Microsoft 365 and Outlook] -->|account, MFA, mailbox| R14[14 Phishing first response]
    R05 -->|synced password reset| R14
    R07 -.->|scam call, same reflexes| R14
    R02 --> R15
    R04 -.->|Outlook offline| R15
    R04 -->|no lease or no name| R16[16 DNS and DHCP]
    R04 -->|gateway unreachable| R17[17 VLAN and trunk]
    R11 -->|trunk and VLAN design| R17
    R17 -.->|port in the wrong VLAN| R16
    R16 -.->|domain controller not found| R05
    R18[18 Event Viewer] -.->|restart, crash, service| R01
    R18 -.->|lockout source| R05
    R07 -.->|used to run| R18
    R01 -.->|firmware change| R19[19 BitLocker recovery]
    R19 -.->|key lost, data only in backup| R13
    R18 -.->|BitLocker events| R19
    R08 -->|fiber uplinks| R20[20 Fiber optic basics]
    R20 -->|uplink up| R17
    R11 -->|voice ports| R21[21 IP phone provisioning]
    R16 -->|voice scope options| R21
    R21 -.->|phone stops working| R10
    R02 -->|workstation ready| R22[22 New employee onboarding]
    R05 -->|account and role groups| R22
    R15 -->|license and MFA| R22
    R19 -.->|recovery key backed up| R22
    R21 -->|desk phone| R22

    classDef workstation fill:#070d1c,stroke:#3fe0a0,color:#3fe0a0
    classDef network fill:#070d1c,stroke:#2b9dff,color:#2b9dff
    classDef server fill:#070d1c,stroke:#ffb454,color:#ffb454
    classDef identity fill:#070d1c,stroke:#c792ea,color:#c792ea
    class R01,R02,R03,R06,R07,R18,R22 workstation
    class R04,R08,R09,R10,R11,R16,R17,R20,R21 network
    class R12,R13 server
    class R05,R14,R15,R19 identity
```

| Colour | Area | Runbooks |
|---|---|---|
| Green `#3fe0a0` | Workstation and user support | 01, 02, 03, 06, 07, 18, 22 |
| Blue `#2b9dff` | Network, cabling and telephony | 04, 08, 09, 10, 11, 16, 17, 20, 21 |
| Orange `#ffb454` | Servers and data protection | 12, 13 |
| Purple `#c792ea` | Identity, e-mail and security | 05, 14, 15, 19 |

A new workstation follows the chain from left to right: firmware settings, operating system, applications, network check, user account. Printers come last, often deployed by Group Policy, and remote support is the way most of these procedures are carried out from the help desk. Cabling and Wi-Fi sit underneath the network runbook: when step 1 of runbook 04 finds no link, they are the next stop. The switch baseline defines the access ports and VLANs that every wired device, including the IP phones of runbook 10, depends on. On the server side, runbook 12 hardens a Linux server before it hosts anything, and runbook 13 makes sure every machine in the chain, workstation or server, has a backup that has really been restored. On the user side, runbook 15 covers the Microsoft 365 account, MFA and Outlook that every new workstation needs, and runbook 14 reuses the same admin centers when a password has been stolen by a phishing e-mail. Runbooks 16 and 17 go one level deeper than runbook 04 when it stops at DHCP, DNS or the gateway, and runbook 18 is the evidence step that any of the others can call on: the event logs say when and why a PC restarted, a program crashed or an account was locked. Runbook 19 takes over when a firmware change makes the PC ask for its BitLocker key, runbook 20 goes below the copper cabling to the fiber uplinks, and runbook 21 prepares a new IP phone before it ever reaches runbook 10. Runbook 22 puts the whole chain together for a person who arrives: it starts from an approved request, calls runbooks 05, 15, 02, 03, 19 and 21 in order, and ends with a session with the user on the first day.

---

## The runbook standard

Every runbook follows the same [template](TEMPLATE.md), so a technician always knows where to look:

| Section | Purpose |
|---|---|
| **Header table** | Referent, Sender, Message, Receiver, Channel, Code, Reference: what the document is, who wrote it, for whom, and which official sources back it |
| **Objective** | The problem solved and the expected end state |
| **Prerequisites** | What must be ready **before** starting (rights, tools, backups) |
| **Procedure** | Numbered steps with the exact command, **why** it is done, and the expected result |
| **Verification** | How to prove the job is done |
| **Troubleshooting** | Symptom → likely cause → fix |
| **Rollback** | How to undo each change, or why it cannot be undone |
| *Escalation block* (optional) | The facts the next support level needs, ready to paste into the ticket |

Writing principles:

1. **Reproducible**: another technician gets the same result without asking questions.
2. **Safe**: risky steps carry a warning, data protection and rollback come first.
3. **Explained**: each command says *why*, not only *how*.
4. **Sourced**: commands are checked against official vendor documentation.

---

## Repository structure

```text
Technical-Runbooks/
├── 01-PC-Boot-Process-and-BIOS-UEFI/        boot stages, firmware settings, no-boot troubleshooting
├── 02-Windows-11-Clean-Installation/        clean install on GPT/UEFI, post-installation checklist
├── 03-Software-Deployment/                  winget and MSI, Install-StandardApps.ps1
├── 04-Network-Troubleshooting/              layer-by-layer diagnosis, command cheat sheet
├── 05-Active-Directory-User-Management/     unlock, reset, create and disable accounts
├── 06-Printer-Troubleshooting/              spooler and ports, Reset-PrintQueue.ps1, printers by GPO
├── 07-Remote-Support/                       Quick Assist, Remote Desktop with NLA, security checklist
├── 08-Network-Cabling-and-Termination/      T568A/T568B, cable testing, patch panels, pinout diagram
├── 09-WiFi-Troubleshooting/                 netsh wlan, Export-WifiDiagnostics.ps1, wireless report
├── 10-VoIP-SIP-Phone-Troubleshooting/       PoE, voice VLAN, SIP call flow, voice readiness
├── 11-Cisco-Switch-Baseline/                access switch baseline, port security and err-disabled
├── 12-Linux-Server-Hardening/               SSH keys, ufw, fail2ban, Docker ports and the firewall
├── 13-Backup-and-Restore/                   3-2-1, Windows and restic backups, Test-RestoredFiles.ps1
├── 14-Phishing-Report-and-First-Response/   report, contain, read headers, Get-EmailHeaderSummary.ps1
├── 15-Microsoft-365-Outlook-Basics/         account checks, Outlook profiles, shared mailboxes
├── 16-DNS-and-DHCP-Troubleshooting/         lease and DNS client checks, Get-DnsDhcpStatus.ps1, DHCP relay, DNS records
├── 17-VLAN-and-Trunk-Troubleshooting/       access port to gateway, trunk negotiation, native VLAN, Compare-TrunkOutput.ps1
├── 18-Windows-Event-Viewer-for-Help-Desk/   filtering with Get-WinEvent, common event IDs, Get-EventTimeline.ps1
├── 19-BitLocker-Recovery/                   recovery key by key ID, key protectors, recovery causes, Get-BitLockerReport.ps1
├── 20-Fiber-Optic-Basics/                   fiber and connector types, cleaning, optical readings, polarity, loss budget, Compare-OpticalPower.ps1, Get-FiberLossBudget.ps1
├── 21-IP-Phone-Provisioning/                phone boot sequence, provisioning checklist, DHCP options, provisioning files, several phones, Test-PhonePortConfig.ps1, Test-PhoneList.ps1
├── 22-New-Employee-Workstation-Onboarding/  request, accounts and license, role groups, workstation preparation, first-day session, Get-WorkstationReadiness.ps1, Compare-RoleAccess.ps1
├── archive/                                 early study notes from external sources, credited
├── docs/                                    documentation style guide (English and French)
├── scripts/                                 Test-ReadmePair.ps1 and the Pester tests of the scripts (tests/)
├── .github/                                 CI workflows, issue form, Dependabot
├── .markdownlint-cli2.jsonc                 markdownlint rules
├── PSScriptAnalyzerSettings.psd1            PowerShell analysis rules
├── TEMPLATE.md                              the runbook template (TEMPLATE.fr.md in French)
├── CONTRIBUTING.md                          writing rules, script rules and local checks
├── CHANGELOG.md                             version history
├── README.md                                English version (this file)
└── README.fr.md                             French version
```

Every translated `.md` file has its `.fr.md` twin in the same folder: the 22 runbooks and their companion guides, plus `TEMPLATE.fr.md`, `CONTRIBUTING.fr.md`, `CHANGELOG.fr.md`, `docs/STYLE.fr.md` and `archive/README.fr.md`.

| Folder | README |
|---|---|
| `01-PC-Boot-Process-and-BIOS-UEFI/` | [README.md](01-PC-Boot-Process-and-BIOS-UEFI/README.md) |
| `02-Windows-11-Clean-Installation/` | [README.md](02-Windows-11-Clean-Installation/README.md) |
| `03-Software-Deployment/` | [README.md](03-Software-Deployment/README.md) |
| `04-Network-Troubleshooting/` | [README.md](04-Network-Troubleshooting/README.md) |
| `05-Active-Directory-User-Management/` | [README.md](05-Active-Directory-User-Management/README.md) |
| `06-Printer-Troubleshooting/` | [README.md](06-Printer-Troubleshooting/README.md) |
| `07-Remote-Support/` | [README.md](07-Remote-Support/README.md) |
| `08-Network-Cabling-and-Termination/` | [README.md](08-Network-Cabling-and-Termination/README.md) |
| `09-WiFi-Troubleshooting/` | [README.md](09-WiFi-Troubleshooting/README.md) |
| `10-VoIP-SIP-Phone-Troubleshooting/` | [README.md](10-VoIP-SIP-Phone-Troubleshooting/README.md) |
| `11-Cisco-Switch-Baseline/` | [README.md](11-Cisco-Switch-Baseline/README.md) |
| `12-Linux-Server-Hardening/` | [README.md](12-Linux-Server-Hardening/README.md) |
| `13-Backup-and-Restore/` | [README.md](13-Backup-and-Restore/README.md) |
| `14-Phishing-Report-and-First-Response/` | [README.md](14-Phishing-Report-and-First-Response/README.md) |
| `15-Microsoft-365-Outlook-Basics/` | [README.md](15-Microsoft-365-Outlook-Basics/README.md) |
| `16-DNS-and-DHCP-Troubleshooting/` | [README.md](16-DNS-and-DHCP-Troubleshooting/README.md) |
| `17-VLAN-and-Trunk-Troubleshooting/` | [README.md](17-VLAN-and-Trunk-Troubleshooting/README.md) |
| `18-Windows-Event-Viewer-for-Help-Desk/` | [README.md](18-Windows-Event-Viewer-for-Help-Desk/README.md) |
| `19-BitLocker-Recovery/` | [README.md](19-BitLocker-Recovery/README.md) |
| `20-Fiber-Optic-Basics/` | [README.md](20-Fiber-Optic-Basics/README.md) |
| `21-IP-Phone-Provisioning/` | [README.md](21-IP-Phone-Provisioning/README.md) |
| `22-New-Employee-Workstation-Onboarding/` | [README.md](22-New-Employee-Workstation-Onboarding/README.md) |
| `archive/` | [README.md](archive/README.md) |

---

## Quality checks

Every push and pull request is checked automatically by GitHub Actions, and external links are checked once a week:

| Check | What it catches |
|---|---|
| **markdownlint** | Skipped heading levels, code blocks without a language, trailing spaces, several top-level titles ([rules](.markdownlint-cli2.jsonc)) |
| **lychee** (offline) | Relative links that point to a missing file |
| **lychee** (weekly, online) | Vendor documentation links that moved or disappeared ([workflow](.github/workflows/external-links.yml)) |
| **PSScriptAnalyzer** | PowerShell errors and warnings, such as unapproved verbs or unused variables ([settings](PSScriptAnalyzerSettings.psd1)) |
| **Windows PowerShell 5.1** | Scripts that would not parse in the default shell of Windows 11 |
| **Test-ReadmePair** | Documents without their French twin (`-RequireTwin`, since every document outside `archive/` is translated), documents without their language buttons, and relative links to a missing file ([script](scripts/Test-ReadmePair.ps1), [style guide](docs/STYLE.md)) |
| **Pester** | Regressions in the repository scripts, tested on PowerShell 7 and Windows PowerShell 5.1 ([Test-ReadmePair](scripts/tests/Test-ReadmePair.Tests.ps1), [Get-DnsDhcpStatus](scripts/tests/Get-DnsDhcpStatus.Tests.ps1), [Compare-TrunkOutput](scripts/tests/Compare-TrunkOutput.Tests.ps1), [Get-EventTimeline](scripts/tests/Get-EventTimeline.Tests.ps1), [Get-BitLockerReport](scripts/tests/Get-BitLockerReport.Tests.ps1), [Get-FiberLossBudget](scripts/tests/Get-FiberLossBudget.Tests.ps1), [Compare-OpticalPower](scripts/tests/Compare-OpticalPower.Tests.ps1), [Test-PhonePortConfig](scripts/tests/Test-PhonePortConfig.Tests.ps1), [Test-PhoneList](scripts/tests/Test-PhoneList.Tests.ps1), [Get-WorkstationReadiness](scripts/tests/Get-WorkstationReadiness.Tests.ps1), [Compare-RoleAccess](scripts/tests/Compare-RoleAccess.Tests.ps1), [Get-EmailHeaderSummary](scripts/tests/Get-EmailHeaderSummary.Tests.ps1), [Test-RestoredFiles](scripts/tests/Test-RestoredFiles.Tests.ps1), [Reset-PrintQueue](scripts/tests/Reset-PrintQueue.Tests.ps1), [Export-WifiDiagnostics](scripts/tests/Export-WifiDiagnostics.Tests.ps1), [Install-StandardApps](scripts/tests/Install-StandardApps.Tests.ps1), [Get-OutlookClientInfo](scripts/tests/Get-OutlookClientInfo.Tests.ps1)); the tests that need Windows classes or drive letters are skipped on Linux |
| **Personal data** | E-mail addresses outside the public contact and the example domains (`example.*`, `contoso`), mesh VPN addresses (`100.64/10`), and optional private patterns kept in a repository secret; only the file and line are printed ([workflow](.github/workflows/personal-data.yml)) |

## Contributing

Found a wrong command or a broken step? Use the **[Report an error in a runbook](https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml)** form, or read the [contributing guide](CONTRIBUTING.md) before opening a pull request. Changes are listed in the [changelog](CHANGELOG.md).

> [!NOTE]
> The [`archive/`](archive/README.md) folder holds early study notes copied from external sources (TryHackMe, an awareness leaflet, a forum post). They are kept with their source credited and are not part of the runbook series.

---

## Related work

- [**Projets-Runbooks**](https://github.com/Bazeeza/Projets-Runbooks): lab runbooks in French (Cisco networks, Zabbix monitoring, CIS hardening scripts, AWS services, MeshCentral)

<p align="center"><sub>Written by <b>bazeeza</b> · Network and telecommunication technician · Montréal, QC · <a href="mailto:info@bazeeza.ca">info@bazeeza.ca</a></sub></p>
