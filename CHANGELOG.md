# Changelog

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](CHANGELOG.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](CHANGELOG.md)

All notable changes to these runbooks are listed here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/): a new runbook is a minor version, a correction is a patch.

## [Unreleased]

### Added

- 22 New Employee Workstation Onboarding: `WORKSTATION-PREPARATION.md`, a guide to choose the preparation method, prove that an Autopilot device has its profile, reuse the PC of a former employee and check the Windows LAPS password without showing it.
- 22 New Employee Workstation Onboarding: `Get-WorkstationReadiness.ps1`, a read-only check of a PC before the handover (eleven checks), with 22 Pester tests on made-up data, and `Compare-RoleAccess.ps1`, an offline comparison of the groups of a user with those of their role, with 9 Pester tests.
- 22 New Employee Workstation Onboarding: why a temporary password can work in Windows and fail in Microsoft 365, the first opening of OneDrive with MFA, the end of the 14-day delay to register MFA, the change of job, a message to send before the first day, the expiration date that does not reach Microsoft 365, and the 30-day limits of a departure.
- 05 Active Directory User Management: contracts with an end date, and the delay before a disabled account is closed in Microsoft 365, with the revocation of its sessions.
- 02 Windows 11 Clean Installation, post-installation checklist: the Windows LAPS password and the readiness script.
- 21 IP Phone Provisioning Checklist: `PROVISIONING-FILES.md`, a guide to the configuration file that Cisco, Grandstream and Yealink phones ask for, the order in which they look for their server, and a server test that asks only for the header of the file.
- 21 IP Phone Provisioning Checklist: `MULTI-PHONE-DEPLOYMENT.md`, a guide to deploy a floor of phones: list, PoE budget by class, free addresses, port check, pilot phone and batches.
- 21 IP Phone Provisioning Checklist: `Test-PhonePortConfig.ps1`, an offline check of the switch ports of a saved configuration, with 22 Pester tests on made-up sample text, and `Test-PhoneList.ps1`, a check of a phone list that gives the file name of each phone, with 18 Pester tests.
- 21 IP Phone Provisioning Checklist: the move, replacement, reuse and withdrawal of a phone, with its 9-1-1 address and the SIP secret left in its memory.
- 10 VoIP / SIP Phone Troubleshooting, voice network guide: the PoE messages of the switch log, the order of the checks for one dark port or for all of them, and why a phone that sends no LLDP-MED never learns the voice VLAN.
- 11 Cisco Switch Baseline: an optional `lldp run` line for phones of brands other than Cisco.
- 22 New Employee Workstation Onboarding: licenses given by a group, and the limits of a Temporary Access Pass (shown once, 10 minutes to register a passwordless method with a single-use pass, roles, two error messages).
- 20 Fiber Optic Basics: `CONNECTOR-CLEANING.md`, a guide to recognize what is on an end face, clean a cord or a port with the right tool, and decide whether to replace or accept a connector.
- 20 Fiber Optic Basics: `OPTICAL-READINGS.md`, a guide to read the Tx and Rx power of both ends: the flags, how to turn the monitoring on, the `THRESHOLD_VIOLATION` messages and a decision table for the two fibers.
- 20 Fiber Optic Basics: `Compare-OpticalPower.ps1`, an offline comparison of the optical power of both ends from two text files, with 19 Pester tests on made-up sample text.
- 20 Fiber Optic Basics: ferrule sizes and connector colours, crossed and uncrossed cabling, the range of a visual fault locator, the `gbic-invalid` message, the maximum receive power and the attenuators of ER and ZR modules, safety glasses and the power meter check.
- 21 IP Phone Provisioning Checklist: the test of a DHCP option on one phone with a reservation, the order in which Windows applies options, the priority of option 150 over option 66, the file names of a Grandstream phone, LLDP off by default on a Catalyst 9300, and the `NonQual` status (also in runbook 10).
- 19 BitLocker Recovery Procedure: `RECOVERY-CAUSES.md`, a guide to find why a PC asked for its key: the error codes of the Windows 11 24H2 recovery screen, the startup events of the System log with the ID of the key used, the change to look for behind each reason, and how to renew the boot measurements.
- 19 BitLocker Recovery Procedure: `Get-BitLockerReport.ps1`, a read-only report of the protection status, the protector IDs, the backup event of each recovery password and the recoveries with their reason, with 22 Pester tests; it never reads a recovery password.
- 19 BitLocker Recovery Procedure: the search by key ID in Active Directory, the complete list of Entra roles, the hint shown when a drive has several keys, the updates that need a manual suspension, the recovery password rotation policy, a protection that does not resume without a network, and `repair-bde` for a damaged drive.
- 18 Windows Event Viewer for Help Desk: the startups with a BitLocker recovery key and their reason in `Get-EventTimeline.ps1` and in the common event IDs guide.
- 20 Fiber Optic Basics: `Get-FiberLossBudget.ps1`, an offline loss budget calculator with 17 Pester tests; the budget to use with a one, two or three cord reference; the power budgets of four common transceivers from the Cisco data sheets; the mode-conditioning cord exception.
- 15 Microsoft 365 and Outlook Basics: `OFFICE-ACTIVATION-ERROR-7ITA9.md`, a real case where Microsoft 365 Apps could not be activated with a school account on a personal PC moved from Windows Home to Education (error 7ita9, code 3399811147): the evidence in the device registration and MDM enrollment logs, the `Disable MDM Enrollment` policy that fixed it, its verification, rollback and limits, and the attempts that did not work.
- 18 Windows Event Viewer for Help Desk: `Get-EventTimeline.ps1`, a read-only timeline of a time window for the events of the common event IDs guide (restarts with the stop code and the power button field of event 41, planned restarts with the process of event 1074, program crashes grouped by faulting module, services, disks, network, Windows Update, BitLocker suspensions and failed recovery key backups, and with `-IncludeSecurity` the sign-in events), with findings and 27 Pester tests that never read the real logs; a print spooler query filtered on its source and the `PowerButtonTimestamp` field of event 41 in the common event IDs guide.
- 19 BitLocker Recovery Procedure: the backup, suspend and rotation event IDs of the BitLocker Management log in the key protectors guide; the PowerShell name of this log and the suspend and resume events in step 6; the checksum of each 6-digit block of the recovery key; custom key reader roles and administrative unit scope in Microsoft Entra ID.
- 03 Software Deployment: the exit codes of `winget list` (`0` when installed, `0x8A150014` when not), checked with winget 1.30.
- Pester tests for `Reset-PrintQueue.ps1` (runbook 06), `Export-WifiDiagnostics.ps1` (runbook 09), `Install-StandardApps.ps1` (runbook 03) and `Get-OutlookClientInfo.ps1` (runbook 15): every script of the repository now has tests. They replace the services, `netsh`, `winget`, the registry and the files with test data, so they never change the computer.
- 17 VLAN and Trunk Troubleshooting: `Compare-TrunkOutput.ps1`, an offline comparison of the `show interfaces trunk` output of both ends of a trunk that finds a native VLAN mismatch, the VLANs allowed on one end only and the block where a VLAN goes missing, with 19 Pester tests on made-up sample text; the `show vtp status` check before creating a VLAN; the Catalyst 9300 default DTP mode, the same VTP domain rule of DTP, Cisco's loop warning for a native VLAN mismatch, and the trunk defaults and VLAN list syntax.
- Pester tests for `Get-EmailHeaderSummary.ps1` (runbook 14) and `Test-RestoredFiles.ps1` (runbook 13), run on PowerShell 7 and Windows PowerShell 5.1 like the other tests.
- 16 DNS and DHCP Troubleshooting: `Get-DnsDhcpStatus.ps1`, a read-only report of the lease, the DNS settings, the `hosts` file and the name tests, with 21 Pester tests that never touch the real computer or the network; a table of the DHCP client event IDs; the error codes that tell a missing name from a silent server.
- 18 Windows Event Viewer, common event IDs: failed Wi-Fi connections (8002), DHCP client events, and how to look up any other ID with `Get-WinEvent -ListProvider`.
- Personal data workflow (`personal-data.yml`): fails on an e-mail address outside the public contact and the example domains, on a mesh VPN address, or on a private pattern from the optional `PRIVATE_PATTERNS` secret, in any tracked file; prints only the file and line.
- 04 Network Troubleshooting: section *Automated check* that runs steps 1 to 6 with `Test-NetworkHealth` from the Helpdesk Toolkit module.
- 03 Software Deployment: section *Automated check* that lists installed software from the 64-bit, 32-bit and per-user registry keys with `Get-InstalledSoftware` from the Helpdesk Toolkit module.
- 01 PC Boot Process, troubleshooting: section *Automated check* that checks the drive health and free space with `Get-DiskHealth` from the Helpdesk Toolkit module, and a matching line in the verification checklist.
- 04 Network Troubleshooting: the escalation section shows how to attach the network steps as one HTML file with `Export-HelpdeskReport` from the Helpdesk Toolkit module.
- Documentation style guide in English and French (`docs/STYLE.md`, `docs/STYLE.fr.md`): language buttons, "at a glance" table, repository tree, layout, translation and privacy rules.
- `scripts/Test-ReadmePair.ps1`: checks that each translated document has its twin and its language buttons, and that every relative link points to an existing file; run by the Markdown workflow.
- Pester tests for `Test-ReadmePair.ps1`, run on PowerShell 7 and Windows PowerShell 5.1 by the PowerShell workflow.
- README: language buttons, an "at a glance" table and the repository structure with a link to every folder README.
- French versions of the README, the runbook template, the contributing guide, this changelog and the archive README (`*.fr.md`). The copied study notes in `archive/` stay in English only.
- French versions of runbooks 01 (boot process and no-boot troubleshooting) and 02 (clean installation and post-installation checklist).
- French versions of runbook 03 (software deployment) and of the runbook 04 command cheat sheet.
- French versions of runbooks 04 (network troubleshooting) and 05 (Active Directory user management).
- French versions of runbooks 06 (printer troubleshooting and Group Policy deployment), 07 (Quick Assist, Remote Desktop with NLA and security checklist) and 10 (VoIP / SIP phones, SIP call flow and voice network readiness).
- French versions of runbooks 11 (Cisco switch baseline, port security and err-disabled ports) and 12 (Linux server hardening, Docker ports and the firewall).
- French versions of runbooks 08 (cabling and termination, cable testing, patch panels and labeling) and 09 (Wi-Fi troubleshooting and the wireless network report).
- French versions of runbook 13 (backup and restore, Windows backups, Linux backups with restic).
- French versions of runbooks 14 (phishing report, first response checklist, reading e-mail headers) and 15 (Microsoft 365 and Outlook, Outlook profiles and Cached Exchange Mode, shared mailboxes). Every runbook now has a French version.
- 16 DNS and DHCP Troubleshooting (Windows), in English and French: client lease and DNS settings, client / path / server isolation, `Resolve-DnsName` with `-DnsOnly -NoHostsFile`, resolver cache and `hosts` file, stale records; a guide to DHCP scopes, options, leases and the `ip helper-address` relay; a guide to DNS record types, TTL and the SRV records of the domain controller locator.
- 17 VLAN and Trunk Troubleshooting (Cisco IOS), in English and French: the VLAN followed from the access port to the SVI, the four blocks of `show interfaces trunk`, inactive VLANs, and the `allowed vlan add` warning; a guide to DTP modes, native VLAN mismatches and a static trunk.
- 18 Windows Event Viewer for Help Desk, in English and French: time window, Administrative Events, filters, `Get-WinEvent -FilterHashtable`, event XML fields and filtered exports with `wevtutil epl`; a guide to common event IDs for restarts, crashes, services, disks, network and sign-ins.
- 19 BitLocker Recovery Procedure, in English and French: caller verification, the key ID on the recovery screen, key locations in Microsoft Entra ID, Intune and AD DS, safe hand-over, common triggers and the BitLocker events; a guide to key protectors, key backup, `Suspend-BitLocker -RebootCount` and replacing a used recovery password.
- 20 Fiber Optic Basics, in English and French: eye safety, fiber, connector and transceiver types, optical power read from `show interfaces transceiver detail`, inspect-clean-inspect, duplex polarity and test tools; a guide to loss budgets with two worked examples, power meter measurements and estimates from the switch.
- 21 IP Phone Provisioning Checklist, in English and French: the boot sequence of a phone, PBX account and provisioning file, switch port with voice VLAN and PoE, voice DHCP scope, first boot, registration and call tests, inventory record; a guide to DHCP options 66, 150 and 42 on Windows DHCP and Cisco IOS.
- 22 New Employee Workstation Onboarding, in English and French: the approved request, accounts and license with a usage location, access through role groups, workstation and desk preparation, a first-day session where the user changes the password and registers MFA (with a Temporary Access Pass when the organization uses one), and the follow-up; a guide to the request fields, role groups and the onboarding record that the departure uses as its checklist.
- README index, connection diagram, structure and error report form list runbooks 16 to 21.
- README index, connection diagram, structure and error report form list runbook 22.
- *Previous · Contents · Next* links at the end of runbooks 01 to 22, and a link back to the runbook (with the sibling guide, when there are two) at the end of each companion guide, in both languages, as the style guide asks for a series. The contributing guide gives the rule for the next runbook.
- *Key points* box at the top of runbooks 01 to 22, in both languages: four to six sentences taken from each runbook (method, key decision, main warning, verification). The template and the style guide now include it.
- *Key points* box at the top of the 27 companion guides, in both languages, written with the same rule: only facts and commands already in each guide.

### Changed

- Markdown workflow: `Test-ReadmePair.ps1` runs with `-RequireTwin`, so a new document without its French version fails the check.
- French versions: the fill-in forms of runbooks 04, 06, 09, 10, 13 and 14 have translated labels, like the other runbooks, following a new rule of the style guide.
- Runbooks 02, 03, 05 and 18 gain a diagram in both languages: installation steps, choice of installation method, account lifecycle, and the narrowing of an event log search.
- Seventeen companion guides gain a diagram in both languages, so every guide of runbooks 01 to 22 except the command cheat sheet now has one: post-installation checklist, Remote Desktop with NLA, cable testing, RJ45 termination, wireless report, port security, restic, Windows backups, e-mail headers, Outlook profiles, DHCP scope and relay, native VLAN mismatch, common event IDs, BitLocker key protectors, loss budget, DHCP option 150 and onboarding role groups.
- README: levels and area colours are plain text (the colour table gives the hex code used by the diagram) instead of emoji, which screen readers announce one by one and which render differently on each platform.

### Fixed

- 10 VoIP / SIP Phone Troubleshooting, voice network guide, said that the PoE states `off`, `faulty` and `power-deny` all mean that the device asked for too much power. Only `power-deny` points to the budget: each state now has its own meaning and checks.
- 21 IP Phone Provisioning Checklist, DHCP options guide, suggested that options 66 and 150 can be sent together. Cisco's CallManager guide advises against it: the guide now gives each brand its own option.
- 20 Fiber Optic Basics said that any speck of dust can block most of the light. Cisco gives figures by size: up to 1% for 1 µm, a complete block for 9 µm. The cleaning step also went to alcohol after one dry cleaning: Cisco repeats the dry cleaning first.
- 20 Fiber Optic Basics said that a link between modules of different speeds can come up at 1 Gb/s. Such a link stays down; a 10 Gb/s port runs at 1 Gb/s when both ends hold 1 Gb/s modules.
- 19 BitLocker Recovery Procedure sent the reader to the BitLocker Management log to see when a PC went into recovery. The events of a startup with a recovery key, and their reasons, are in the System log: step 6 now says so.
- 19 BitLocker Recovery Procedure said that every backup event names the ID of the recovery password. Events 829 and 846 (failed backup to the Microsoft account or to Microsoft Entra ID) give only an error code.
- 19 BitLocker Recovery Procedure said that typing a recovery key changes nothing. Microsoft states that the measurements in the TPM are reset to match the current configuration.
- 16 DNS and DHCP Troubleshooting and the runbook 04 cheat sheet said that `Resolve-DnsName -DnsOnly -NoHostsFile` skips the resolver cache. The Microsoft reference does not say so: the runbook now reads the cache with `-CacheOnly` and clears it before the test.
- 17 VLAN and Trunk Troubleshooting said that a port set to a VLAN that does not exist shows `(Inactive)`. The Catalyst 9300 VLAN guide states that this command creates the VLAN, except through interface templates, and that ports become inactive when their VLAN is deleted: the note now says so.
- `Get-EmailHeaderSummary.ps1` compared domains by their last two labels only, so a Reply-To in `fabrikam.co.uk` looked like the same domain as a From in `contoso.co.uk` and raised no red flag. It now keeps three labels under the common country second levels (`co.uk`, `com.au` and similar).
- 18 Windows Event Viewer for Help Desk: the failed sign-in query of the Security log returns `No events were found` from a console that is not elevated, instead of an access error, which reads like "no failed sign-in". The runbook and the common event IDs guide now warn about it and give a check that returns the real access error.
- `Reset-PrintQueue.ps1` showed `Pending files: 0` with `-WhatIf` from a console that is not elevated, because a standard user cannot list the spool folder. It now shows `Pending files: unknown` with a warning.

## [1.0.0] - 2026-11-02

First complete release: 15 runbooks that all follow the same template, with automatic checks on every change.

### Added

- 06 Printer Troubleshooting: queue, Print Spooler, network ports 9100/631/515, port and driver checks, with `Reset-PrintQueue.ps1` and a guide to deploy printers with Group Policy Preferences.
- 07 Remote Support: consent-first Quick Assist procedure, Remote Desktop with Network Level Authentication, and a remote support security checklist.
- 08 Network Cabling and Termination: T568A/T568B colour codes with a pinout diagram, straight-through vs crossover, Cat 5e/6/6A limits, RJ45 crimping, a cable testing guide with wire map faults, and a patch panel and TIA-606 labeling guide.
- 09 Wi-Fi Troubleshooting: 2.4/5/6 GHz bands and channels, `netsh wlan show interfaces` and `show networks mode=bssid`, signal thresholds, profile and WPA3 fixes, with `Export-WifiDiagnostics.ps1` and a guide to the wireless network report.
- 10 VoIP / SIP Phone Troubleshooting: the PoE → voice VLAN → registration → SIP → RTP chain, Asterisk/FreePBX checks, one-way audio caused by NAT, SIP ALG and RTP ports (UDP 10000–20000), with a SIP call flow guide (SDP, response codes) and a voice network readiness guide (codec bandwidth, DSCP EF 46, voice VLAN, PoE).
- 11 Cisco Switch Baseline: a complete, commented access switch configuration (type 9 secrets, banner, SSH version 2 only, management VLAN and ACL, port security, portfast and BPDU guard, black hole VLAN, restricted trunk with an unused native VLAN), with a port security and err-disabled recovery guide.
- 12 Linux Server Hardening Basics: Ed25519 SSH keys, an `sshd_config.d` drop-in (`PasswordAuthentication no`, `PermitRootLogin no`, `AllowUsers`), ufw with default deny and `limit` on SSH, a fail2ban jail with incremental bans, unattended security upgrades, and a guide explaining why Docker published ports bypass ufw and how to bind them to `127.0.0.1`.
- 13 Backup and Restore: RPO and RTO inventory, the 3-2-1 rule, a mandatory and recorded restore test, a Windows guide (File History, `wbadmin`, robocopy and its exit codes), a Linux guide (restic with a systemd timer, retention and `restic check`, rsync as a mirror), and `Test-RestoredFiles.ps1` to compare a restored folder with the original by SHA-256.
- 14 Phishing Report and First Response: recognize, report with the built-in Outlook **Report** button, contain according to what the user did, escalate and record; a first response checklist (password reset, `Revoke-MgUserSignInSession`, MFA method review, forwarding and `Get-InboxRule -IncludeHidden` checks, device isolation), a guide to reading SPF, DKIM, DMARC, compauth and the Received chain, and `Get-EmailHeaderSummary.ps1` with a fictional sample.
- 15 Microsoft 365 and Outlook Basics: account checks in order (sign-in, license with `Get-MgUserLicenseDetail`, mailbox, MFA with an identity check before any reset), a guide to Outlook profiles, Cached Exchange Mode and `.ost` rebuilds, a guide to shared mailboxes (Full Access, Send As, Send on Behalf, auto-mapping), and `Get-OutlookClientInfo.ps1`.
- Continuous integration: markdownlint, relative link check, PSScriptAnalyzer, and a Windows PowerShell 5.1 parse check of every script.
- Weekly external link check of the vendor documentation references (`external-links.yml`), kept out of pull requests.
- `CONTRIBUTING.md` with the writing rules, the script rules and the local checks.
- Issue form **Report an error in a runbook**.
- This changelog.

### Changed

- Release review of runbooks 01 to 05, so the first five match the template like the later ones:
  - 01 Boot and BIOS / UEFI: procedure numbered Step 1 to 4, BitLocker suspend prerequisite, troubleshooting and rollback sections; the no-boot guide gains a verification checklist.
  - 02 Windows 11 Clean Installation: verification commands (UEFI, GPT, Secure Boot, activation) and a rollback section that explains why only the backup can undo a clean install.
  - 03 Software Deployment: rollback for winget, bad upgrades (previous version and `winget pin`) and MSI, and three more troubleshooting rows.
  - 04 Network Troubleshooting: warning that a network reset can erase a static IP configuration, verification, troubleshooting and rollback sections; the cheat sheet gains its badges and a built-in Windows capture with `pktmon`.
  - 05 Active Directory User Management: group memberships exported to CSV before a departure, troubleshooting and rollback sections (including AD Recycle Bin restores).
- README: index levels now match each document's badge (with a legend), the connection diagram is coloured by area, and the standard table lists the Rollback section.
- `TEMPLATE.md`: optional escalation block and related work list, and what to write when a step cannot be undone.
- "Last reviewed" badge on every document reviewed for this release.
- 04 Network Troubleshooting: printing ports added to the common port list, with links to runbooks 06 and 07; the physical layer step links to runbooks 08 and 09; the port check links to runbook 10, and the cheat sheet gains Cisco switchport, trunk, err-disabled and PoE commands with a link to runbook 11; it also gains a TCP port test and a container port command, with a link to runbook 12.
- 02 Windows 11 Clean Installation: the post-installation checklist links to the restore test and to File History.
- 05 Active Directory User Management and the 07 remote support security checklist link to the phishing first response (runbook 14); account departures link to removing shared mailbox permissions (runbook 15).
- README index, connection diagram and error report form list runbooks 06 to 15.
- Copied study notes (`LAN.md`, `ABC-Cybersecurity.md`, `RoadMAP.md`) moved to [`archive/`](archive/README.md), each with a note that credits its source. They are no longer presented as original runbooks.

### Removed

- Empty `Software Vulnerabilities.md` placeholder.
- A list of personal lab servers from the archived roadmap notes.

## [0.1.0] - 2026-10-20

### Added

- Runbook template (`TEMPLATE.md`) with header table, Objective, Prerequisites, Procedure, Verification, Troubleshooting and Rollback.
- 01 PC Boot Process and BIOS / UEFI, with a no-boot troubleshooting decision tree.
- 02 Windows 11 Clean Installation, with a post-installation checklist.
- 03 Software Deployment (winget and MSI), with `Install-StandardApps.ps1`.
- 04 Network Troubleshooting, with a Windows / Linux / Cisco IOS command cheat sheet.
- 05 Active Directory User Management.
- README with the runbook index and the writing standard.
