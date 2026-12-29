# Active Directory User Account Management

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner%20to%20Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%20Server%20AD%20DS-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The most common help desk requests on Active Directory accounts: locked account, password reset, new employee, departure. |
| **Sender** | **bazeeza** |
| **Message** | Handle each request quickly with PowerShell or the graphical console, **after** verifying the caller's identity, and leave a trace in the ticket. |
| **Receiver** | Help desk technicians with delegated rights on user accounts. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · PowerShell (ActiveDirectory module) |
| **Reference** | [ActiveDirectory PowerShell module](https://learn.microsoft.com/en-us/powershell/module/activedirectory/) · [Event 4740: account locked out](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4740) · [Active Directory Recycle Bin](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/get-started/adac/active-directory-recycle-bin) |

---

> [!NOTE]
> **Key points**
>
> - Verify the caller's identity with the organization's method before any change to an account, and write in the ticket how it was verified.
> - If an account locks again after `Unlock-ADAccount`, find the source computer with event 4740 on the PDC emulator and remove the old saved password there.
> - Reset a password with `Read-Host -AsSecureString` and `ChangePasswordAtLogon`, and give the temporary password through a secure channel.
> - Create accounts only from an approved request, and give access through role groups with the minimum needed.
> - At a departure, disable first and delete later, and export the group memberships to a CSV file before removing them so a rollback stays possible.
> - Confirm the expected state with `Get-ADUser jdoe -Properties LockedOut, Enabled` and record the actions and groups changed in the ticket.

## Objective

"I can't log in" is the most frequent help desk call. Solving it takes minutes, but **resetting a password for the wrong person gives an attacker the account**: social engineering by phone is a classic attack. This runbook makes identity verification the mandatory first step, then gives the exact commands for each request.

## Prerequisites

- [ ] An account with **delegated rights** on the users' OU (not a Domain Admin account for daily tasks)
- [ ] **RSAT: Active Directory** tools installed on the technician's PC:

```powershell
# Windows 10/11, administrator PowerShell
Add-WindowsCapability -Online -Name Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0
Import-Module ActiveDirectory
```

- [ ] The organization's identity verification procedure and password policy

> In the examples, the user is `jdoe` and the domain is `corp.example.com`. Replace with real values.

The four cases follow the life of an account, and every change goes through step 0 first:

```mermaid
flowchart LR
    REQ[Approved request] --> C3[Case 3: create,<br/>add role groups]
    C3 --> ACT[Active account]
    ACT -->|too many wrong passwords| C1[Case 1: unlock,<br/>find the source]
    ACT -->|password forgotten| C2[Case 2: reset<br/>after step 0]
    C1 --> ACT
    C2 --> ACT
    ACT -->|employee leaves| C4[Case 4: disable, export<br/>and remove groups, move]
    C4 -->|after the retention period| DEL[Deleted]
```

---

## Step 0 — Verify the caller's identity (mandatory)

Before **any** change to an account:

1. **Never trust caller ID or the name given** alone.
2. Verify with the method defined by the organization, for example:
   - call back on the number registered in the directory, not the number given by the caller;
   - confirmation by the employee's manager;
   - in person with a photo ID card;
   - a code sent to an already registered MFA method.
3. Refuse and escalate to security if the caller pressures, cannot verify, or asks for an exception.
4. Write in the ticket **how** the identity was verified.

---

## Case 1 — Locked account

### Check the account state

```powershell
Get-ADUser jdoe -Properties LockedOut, Enabled, LastLogonDate, PasswordLastSet, PasswordExpired, BadLogonCount |
    Select-Object Name, Enabled, LockedOut, PasswordExpired, PasswordLastSet, LastLogonDate, BadLogonCount
```

| Value | Meaning |
|---|---|
| `LockedOut : True` | Too many wrong passwords: unlock (below) |
| `Enabled : False` | Account **disabled** on purpose (departure, leave): do not re-enable without approval |
| `PasswordExpired : True` | The password must be changed, not just unlocked |

### Unlock

```powershell
Unlock-ADAccount -Identity jdoe
```

### If the account locks again: find the source

Repeated lockouts usually come from an **old password saved somewhere**: phone mail app, mapped drive, Wi-Fi profile, scheduled task, second PC. The domain controller that holds the *PDC emulator* role records the event **4740** with the name of the source computer.

```powershell
$pdc = (Get-ADDomain).PDCEmulator
Get-WinEvent -ComputerName $pdc -FilterHashtable @{ LogName = 'Security'; Id = 4740 } -MaxEvents 50 |
    Where-Object { $_.Properties[0].Value -eq 'jdoe' } |
    Select-Object TimeCreated, @{ n = 'SourceComputer'; e = { $_.Properties[1].Value } }
```

Then remove or update the saved password on the source device.

The [common event IDs guide](../18-Windows-Event-Viewer-for-Help-Desk/COMMON-EVENT-IDS.md#sign-ins-and-accounts) of runbook 18 lists the related sign-in events (4624, 4625 with its status codes, 4767 unlock) and shows how to read their fields.

## Case 2 — Password reset

After step 0 only:

```powershell
Set-ADAccountPassword -Identity jdoe -Reset -NewPassword (Read-Host -AsSecureString 'Temporary password')
Set-ADUser -Identity jdoe -ChangePasswordAtLogon $true
Unlock-ADAccount -Identity jdoe
```

- `Read-Host -AsSecureString` keeps the password out of the screen, the command history and the logs.
- The temporary password follows the policy, is **unique**, and is given through a secure channel (never by email to the account being reset).
- `ChangePasswordAtLogon` makes sure only the user knows the final password.

> [!WARNING]
> If the reset is needed because the user typed the password on a phishing page, a reset alone is not enough: for an account synchronized to Microsoft 365, Microsoft recommends resetting it **twice** in Active Directory, then revoking the user's sessions and checking the mailbox rules. Follow [runbook 14, list C](../14-Phishing-Report-and-First-Response/FIRST-RESPONSE-CHECKLIST.md#list-c--typed-a-password-or-approved-an-unexpected-mfa-prompt).

## Case 3 — New employee

```powershell
$params = @{
    Name                  = 'Jane Doe'
    GivenName             = 'Jane'
    Surname               = 'Doe'
    SamAccountName        = 'jdoe'
    UserPrincipalName     = 'jdoe@corp.example.com'
    Path                  = 'OU=Users,OU=Montreal,DC=corp,DC=example,DC=com'
    Title                 = 'Accountant'
    Department            = 'Finance'
    AccountPassword       = (Read-Host -AsSecureString 'Temporary password')
    ChangePasswordAtLogon = $true
    Enabled               = $true
}
New-ADUser @params

# Access is given through groups, never directly to a user
Add-ADGroupMember -Identity 'GRP-Finance' -Members jdoe
Get-ADPrincipalGroupMembership jdoe | Select-Object Name
```

- Create the account **only** from an approved request (HR or manager).
- Use groups by role (`GRP-Finance`), so access is consistent and easy to remove.
- Grant the minimum needed: no administrator group "just in case".

For the whole onboarding (license, workstation, desk, first-day session with the MFA registration), follow [runbook 22](../22-New-Employee-Workstation-Onboarding/README.md); its [role groups](../22-New-Employee-Workstation-Onboarding/ONBOARDING-REQUEST-AND-RECORD.md#role-groups) give an example of groups by job.

- **Contract with an end date:** add `AccountExpirationDate`, with the day **after** the last working day, because the account expires at the start of the date given. This date is [not sent to Microsoft 365](../22-New-Employee-Workstation-Onboarding/ONBOARDING-REQUEST-AND-RECORD.md#the-request): case 4 is still needed on the last day.
- **Change of job:** compare the groups with the new role and remove those of the old one ([when the employee changes job](../22-New-Employee-Workstation-Onboarding/ONBOARDING-REQUEST-AND-RECORD.md#when-the-employee-changes-job)).

## Case 4 — Employee departure

Disable first, delete later: a disabled account can be restored if needed, a deleted one is much harder to recover.

If the arrival was recorded with runbook 22, its [onboarding record](../22-New-Employee-Workstation-Onboarding/ONBOARDING-REQUEST-AND-RECORD.md#using-the-record-at-the-departure) lists the accounts, groups, mailboxes, license and devices to undo.

```powershell
$date = Get-Date -Format 'yyyy-MM-dd'
Disable-ADAccount -Identity jdoe
Set-ADUser -Identity jdoe -Description "Disabled $date - ticket #12345"

# Record the group memberships first: this file is what makes a rollback possible
New-Item -ItemType Directory -Force C:\Temp | Out-Null
Get-ADPrincipalGroupMembership jdoe | Select-Object Name, DistinguishedName |
    Export-Csv "C:\Temp\jdoe-groups-$date.csv" -NoTypeInformation

# Then remove them (except Domain Users) and attach the CSV file to the ticket
Get-ADPrincipalGroupMembership jdoe | Where-Object Name -ne 'Domain Users' |
    ForEach-Object { Remove-ADGroupMember -Identity $_ -Members jdoe -Confirm:$false }

Move-ADObject -Identity (Get-ADUser jdoe).DistinguishedName -TargetPath 'OU=Disabled,DC=corp,DC=example,DC=com'
```

> [!IMPORTANT]
> **For an account synchronized to Microsoft 365**, disabling it in Active Directory reaches Microsoft Entra ID only at the next synchronization, every 30 minutes by default, and sessions that are already open continue. When the departure is urgent, ask the team that manages the synchronization for an immediate cycle, then revoke the sessions: `Revoke-MgUserSignInSession -UserId 'jdoe@corp.example.com'` ([runbook 14, list C](../14-Phishing-Report-and-First-Response/FIRST-RESPONSE-CHECKLIST.md#list-c--typed-a-password-or-approved-an-unexpected-mfa-prompt)). Even then, an application can stay open until its access token expires, 1 hour by default ([Microsoft Learn: revoke user access](https://learn.microsoft.com/en-us/entra/identity/users/users-revoke-access)).

Then follow the organization's process: mailbox, files, devices returned, deletion after the retention period. Remove the user's permissions on shared mailboxes the same day ([runbook 15](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.md#step-4--remove-access-when-it-is-no-longer-needed)).

---

## Graphical alternative (ADUC)

Everything above can also be done in **Active Directory Users and Computers** (`dsa.msc`): right-click the user → **Reset Password** (with *User must change password at next logon* and *Unlock the user's account* checked), **Disable Account**, **Add to a group**, **Move**. PowerShell is faster, repeatable, and its exact commands can be pasted into the ticket.

## Verification

- [ ] The user logs in successfully (or the departed account can no longer log in)
- [ ] `Get-ADUser jdoe -Properties LockedOut, Enabled` shows the expected state
- [ ] The ticket records: identity verification method, actions taken, groups changed

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `Get-ADUser` is not recognized | RSAT tools missing or module not loaded | Install the RSAT capability (prerequisites), then `Import-Module ActiveDirectory` |
| `Access is denied` on reset or unlock | The technician account has no delegated right on that OU | Escalate to the AD administrators; do not use a Domain Admin account to get around it |
| The account locks again a few minutes after the unlock | An old password saved on a phone, a mapped drive or another PC | Find the source computer with event 4740 (case 1), clear the saved password there |
| The new password is refused | It does not meet the password policy (length, complexity, history) | `Get-ADDefaultDomainPasswordPolicy` shows the rules; choose a compliant temporary password |
| The user still cannot log in on a laptop off site | The PC has not contacted a domain controller since the reset | Connect the PC to the office network or the VPN, then log in with the new password |
| A change does not appear on another domain controller | Replication between domain controllers takes time | Wait, or run the command against the same server with `-Server <DC>` |

## Rollback

| Action | How to undo it |
|---|---|
| Account disabled by mistake | `Enable-ADAccount -Identity jdoe`, then clear the description |
| Groups removed at a departure | Re-add them from the CSV file saved in case 4: `Import-Csv <file> \| Where-Object Name -ne 'Domain Users' \| ForEach-Object { Add-ADGroupMember -Identity $_.DistinguishedName -Members jdoe }` |
| Account moved to the *Disabled* OU | `Move-ADObject` back to the original OU (recorded in the ticket) |
| Account deleted | Only possible if the **AD Recycle Bin** was enabled **before** the deletion; the restored account gets its groups back: `Get-ADObject -Filter 'SamAccountName -eq "jdoe"' -IncludeDeletedObjects \| Restore-ADObject`; otherwise escalate (authoritative restore from backup) |
| Password reset | Cannot be undone: the old password is not stored. Give the user a new temporary password through a secure channel |

## Useful searches

```powershell
Search-ADAccount -LockedOut | Select-Object Name, SamAccountName               # all locked accounts
Search-ADAccount -AccountInactive -TimeSpan 90.00:00:00 -UsersOnly |           # inactive for 90+ days
    Select-Object Name, LastLogonDate
Search-ADAccount -PasswordNeverExpires -UsersOnly | Select-Object Name          # policy exceptions to review
```

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Previous: 04 Network Troubleshooting](../04-Network-Troubleshooting/README.md) · [Contents](../README.md#runbooks) · [Next: 06 Printer Troubleshooting →](../06-Printer-Troubleshooting/README.md)
