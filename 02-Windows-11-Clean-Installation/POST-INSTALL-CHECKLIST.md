# Windows 11 Post-Installation Checklist

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](POST-INSTALL-CHECKLIST.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](POST-INSTALL-CHECKLIST.md)

![Level](https://img.shields.io/badge/Level-Beginner-3fe0a0?style=flat-square)
![Time](https://img.shields.io/badge/Time-30%E2%80%9345%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | Checks and settings to complete after installing Windows 11, before handing the workstation to a user. |
| **Sender** | **bazeeza** |
| **Message** | Deliver a workstation that is updated, secured, identified and verified, the same way every time. |
| **Receiver** | Help desk technicians. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing |
| **Reference** | [Windows Update](https://learn.microsoft.com/en-us/windows/deployment/update/) · [BitLocker](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/) · [Join a computer to a domain](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/deploy/join-a-computer-to-a-domain) |

---

> [!NOTE]
> **Key points**
>
> - Copy this list into the ticket and tick each item, so every workstation leaves the bench in the same known state.
> - Run Windows Update until nothing is left, then the manufacturer's drivers and firmware; Device Manager must show no device with a yellow warning sign.
> - Rename the PC according to the organization's naming convention before the domain join or the Entra ID / Intune join.
> - Save the BitLocker recovery key to AD / Entra ID, never only on the PC itself, and make the daily-use account a standard user, not a local administrator.
> - Finish with one more restart without error, then close the ticket only with the user's confirmation.

## Objective

A checklist removes "I forgot" from the job: every workstation leaves the bench in the same known state. Copy this list into the ticket and tick each item.

> All commands run in **PowerShell as administrator** unless noted otherwise.

The six sections, in order:

```mermaid
flowchart TD
    A["Step 1 - Updates and drivers"] --> B["Step 2 - Activation"]
    B --> C["Step 3 - Rename the PC"]
    C --> D{"Join"}
    D -->|"On-premises Active Directory"| E["Domain join with Add-Computer"]
    D -->|"Entra ID / Intune"| F["Access work or school, Connect"]
    E --> G["Record serial number and asset tag"]
    F --> G
    G --> H["Step 4 - Security: Defender, firewall, BitLocker, standard user"]
    H --> I["Step 5 - Applications and user setup"]
    I --> J["Step 6 - Final verification"]
    J --> K["Ticket updated, then closed with the user's confirmation"]
```

---

## 1. Updates and drivers

- [ ] **Windows Update**: Settings → Windows Update → *Check for updates*. Repeat until nothing is left (several restarts are normal).
- [ ] **Manufacturer drivers and firmware** with the vendor's tool: Dell Command | Update, Lenovo System Update / Commercial Vantage, HP Image Assistant / Support Assistant.
- [ ] **Device Manager** (`devmgmt.msc`): no device with a yellow warning sign.

```powershell
# List devices with a problem (empty result = all good)
Get-PnpDevice | Where-Object Status -ne 'OK' | Select-Object Class, FriendlyName, Status
```

## 2. Activation

- [ ] Settings → System → Activation shows **Windows is activated**.

```powershell
slmgr /xpr    # opens a window showing the activation status
```

## 3. Identity of the workstation

- [ ] Rename the PC according to the organization's naming convention (example: `MTL-LT-0042` = site, type, asset number).

```powershell
Rename-Computer -NewName "MTL-LT-0042" -Restart
```

- [ ] **Domain join** (on-premises Active Directory, Pro or Enterprise edition), after the rename:

```powershell
Add-Computer -DomainName "corp.example.com" -OUPath "OU=Workstations,DC=corp,DC=example,DC=com" -Credential (Get-Credential) -Restart
```

- [ ] Or **Entra ID / Intune**: Settings → Accounts → Access work or school → Connect.
- [ ] Record the serial number and asset tag in the inventory (GLPI or equivalent):

```powershell
Get-CimInstance Win32_BIOS | Select-Object SerialNumber
```

## 4. Security

- [ ] **Microsoft Defender** (or the organization's antivirus/EDR) active and up to date: Windows Security → Virus & threat protection.
- [ ] **Firewall** on for all profiles:

```powershell
Get-NetFirewallProfile | Select-Object Name, Enabled   # all must be True
```

- [ ] **BitLocker** enabled on the system drive, recovery key saved to AD / Entra ID (never only on the PC itself; [how to check the backup](../19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.md#check-that-the-recovery-password-is-backed-up)):

```powershell
manage-bde -status C:
```

- [ ] The daily-use account is a **standard user**, not a local administrator (principle of least privilege).
- [ ] The local administrator password is unique to this PC and saved in the directory, if the organization uses Windows LAPS ([how to check it](../22-New-Employee-Workstation-Onboarding/WORKSTATION-PREPARATION.md#step-4--check-the-local-administrator-password-windows-laps)).
- [ ] Remove unwanted pre-installed software (trial antivirus, games).

## 5. Applications and user setup

For a PC prepared for a new employee, the user items of this section (mailbox, MFA, printers) are done with the user during the first-day session of [runbook 22](../22-New-Employee-Workstation-Onboarding/README.md#step-6--run-the-first-day-session).

- [ ] Install the standard applications: see [runbook 03 — Software Deployment](../03-Software-Deployment/README.md).
- [ ] Printers, mapped drives and VPN as required by the user's department (printers deployed by Group Policy: see [runbook 06](../06-Printer-Troubleshooting/GPO-DEPLOYMENT.md)).
- [ ] Outlook opens the user's mailbox and MFA is registered: see [runbook 15 — Microsoft 365 and Outlook Basics](../15-Microsoft-365-Outlook-Basics/README.md).
- [ ] Restore the user's data from the backup, then let the user confirm their files are there (to prove the restore file by file, see [runbook 13 — Backup and Restore](../13-Backup-and-Restore/README.md#step-5--test-the-restore-mandatory)).
- [ ] Turn on the workstation's own backup (File History or the site's tool): see [Windows backups](../13-Backup-and-Restore/WINDOWS-BACKUP.md#option-a--file-history-workstation).

## 6. Final verification

- [ ] Restart once more: the PC starts without error
- [ ] [`Get-WorkstationReadiness.ps1`](../22-New-Employee-Workstation-Onboarding/Get-WorkstationReadiness.ps1), run as administrator, returns no `Fix` line: it reads again in one command the name, the join, BitLocker, the firewall, the antivirus and the devices ([how to read it](../22-New-Employee-Workstation-Onboarding/WORKSTATION-PREPARATION.md#step-5--run-the-final-check))
- [ ] Network, Internet and internal resources reachable (see [runbook 04](../04-Network-Troubleshooting/README.md))
- [ ] Sound, camera, Wi-Fi, Bluetooth, docking station tested
- [ ] Ticket updated with the work done, then closed with the user's confirmation

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 02: Windows 11 Clean Installation](README.md) · [Contents](../README.md#runbooks)
