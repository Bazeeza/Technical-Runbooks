# Onboarding Request, Access and Record

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](ONBOARDING-REQUEST-AND-RECORD.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](ONBOARDING-REQUEST-AND-RECORD.md)

![Level](https://img.shields.io/badge/Level-Beginner-3fe0a0?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-AD%20%7C%20Microsoft%20365-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The three documents around an onboarding: the request that starts it, the role groups that define the access, and the record that lists what was handed over. |
| **Sender** | **bazeeza** |
| **Message** | Collect the right information once, give access by role, and write down every account, group, license and device, so the departure removes exactly what the arrival added. |
| **Receiver** | Help desk technicians, team leads who write onboarding requests, IT students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Windows PowerShell 5.1, ActiveDirectory module · group names and users are fictional examples |
| **Reference** | [Microsoft Learn: New-ADUser](https://learn.microsoft.com/en-us/powershell/module/activedirectory/new-aduser) · [Microsoft Learn: Add users and assign licenses](https://learn.microsoft.com/en-us/microsoft-365/admin/add-users/add-users) · [Microsoft Learn: Assign licenses with PowerShell](https://learn.microsoft.com/en-us/microsoft-365/enterprise/assign-licenses-to-user-accounts-with-microsoft-365-powershell) |

---

> [!NOTE]
> **Key points**
>
> - The request is written by HR or the manager and approved before any account is created, with every field of the table answered.
> - Ask for the role, not for a person to copy: "Same access as Alex" copies every group Alex collected over the years.
> - The user receives rights only through the role groups, so two people in the same job get the same access and the departure removes it by removing the groups.
> - Fill in the onboarding record and attach it to the ticket, without passwords, Temporary Access Passes or recovery keys.
> - Every line of the record is something the departure has to undo.
> - Verify that the groups given match the role groups of the request, and that `Get-ADPrincipalGroupMembership` shows no other group.

## Objective

Most onboarding delays come from a request that is missing one answer, and most forgotten accesses at a departure come from an arrival that was never written down. This guide gives the fields to ask for, a way to turn a job into a list of groups, and a record to fill in. It goes with [runbook 22](README.md).

## The request

The request is written by HR or the manager and approved before any account is created. Each field has a reason:

| Field | Example | Why it is needed |
|---|---|---|
| Full name, as it will appear | Jane Doe | Display name, user name and e-mail address follow the site's naming rule |
| Start date | 2027-01-11 | Everything is ready the day before; the account can stay disabled until that date |
| Title and department | Accountant, Finance | Title shown in the address book; the department chooses the role groups |
| Manager | Sam Lee | Approves the request and the access, receives the account information |
| Work location | Head office, floor 3, desk 3-14 | Organizational unit, printers, network jack and phone |
| Employment type and end date | Contract until 2027-06-30 | An account with an end date can be set to expire (`-AccountExpirationDate`). The account expires at the start of the date given, so give the day after the last working day |
| Equipment | Laptop, dock, two screens, headset, desk phone | Prepared and tested before the first day |
| Role or access needed | Finance team: accounting application, Finance shared folder, `finance@` shared mailbox | Turned into role groups, never copied from a colleague |
| License | The license type the role uses | Assigned in advance, so the mailbox is ready |
| Approved by | Name and date in the ticket | Proof that the access was requested by someone who may request it |

> [!TIP]
> Ask for the **role**, not for a person to copy. "Same access as Alex" copies every group Alex collected over the years, including the ones from a previous job.

> [!WARNING]
> **The expiration date of Active Directory does not reach Microsoft 365.** With password hash synchronization, an account that has expired in Active Directory stays active in Microsoft Entra ID, so mail and files stay open ([Microsoft Learn: account expiration](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-password-hash-synchronization)). Microsoft recommends disabling the expired accounts with a scheduled script. In every case, open a departure ticket for the end date when the contract starts.

```powershell
# Accounts that expire in the next 30 days, to plan the departures
Search-ADAccount -AccountExpiring -TimeSpan 30.00:00:00 -UsersOnly | Select-Object Name, SamAccountName, AccountExpirationDate

# Expired accounts that are still enabled: disable them with runbook 05, case 4
Search-ADAccount -AccountExpired -UsersOnly | Where-Object Enabled | Select-Object Name, SamAccountName, AccountExpirationDate
```

## Role groups

A role group gathers every access one job needs. The user is added to one or two role groups, and the role groups are the ones that receive the rights (folders, applications, printers, shared mailboxes). Example for a small office:

| Role group | Gives access to | Members |
|---|---|---|
| `GRP-Finance` | Finance shared folder, accounting application, Finance printer (GPO targeting) | Finance employees |
| `GRP-Finance-Mailbox` | Full Access and Send As on the `finance@` shared mailbox | Finance employees who answer that mailbox |
| `GRP-Reception` | Reception shared folder, `info@` shared mailbox, lobby printer | Reception employees |
| `GRP-AllStaff` | Company intranet, common printers | Every employee |

The user receives rights only through the role groups, as in the commands below for a Finance employee:

```mermaid
flowchart LR
    U[New Finance employee] --> G1[GRP-Finance]
    U --> G2[GRP-AllStaff]
    G1 --> R1[Finance shared folder]
    G1 --> R2[Accounting application]
    G1 --> R3["Finance printer (GPO targeting)"]
    G2 --> R4[Company intranet]
    G2 --> R5[Common printers]
```

> [!NOTE]
> A group that receives shared mailbox permissions in Exchange Online must be a mail-enabled security group. Full Access given to a group does not add the mailbox to Outlook by itself (no auto-mapping): each member adds it once, as in [shared mailboxes and permissions](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.md#step-1--grant-full-access).

```powershell
# Give the access of the role
Add-ADGroupMember -Identity 'GRP-Finance' -Members jdoe
Add-ADGroupMember -Identity 'GRP-AllStaff' -Members jdoe

# Who is already in the role group, to compare with the request
Get-ADGroupMember -Identity 'GRP-Finance' | Select-Object Name, SamAccountName
```

Why groups and not direct rights:

- **Consistent**: two people in the same job get the same access.
- **Visible**: `Get-ADPrincipalGroupMembership` lists everything a user has; a right given directly on a folder does not appear there.
- **Removable**: at the departure, removing the groups removes the access, as in [runbook 05, case 4](../05-Active-Directory-User-Management/README.md#case-4--employee-departure).

## Compare the groups with the role

[`Compare-RoleAccess.ps1`](Compare-RoleAccess.ps1) compares the groups of a user with those of their role. It needs a file that describes the roles, kept by the team that manages the accounts:

```text
Role,Group
Finance,GRP-Finance
Finance,GRP-Finance-Mailbox
Reception,GRP-Reception
AllStaff,GRP-AllStaff
```

```powershell
# Export the groups of the user, then compare them with the role in the request
Get-ADPrincipalGroupMembership jdoe | Select-Object Name | Export-Csv .\jdoe.csv -NoTypeInformation -Encoding UTF8
.\Compare-RoleAccess.ps1 -RolePath .\roles.csv -Role Finance, AllStaff -GroupPath .\jdoe.csv
```

| Status | Meaning | What to do |
|---|---|---|
| `OK` | The role gives this group and the user has it | Nothing |
| `Missing` | The role gives this group and the user does not have it | Add the user to the group |
| `Extra` | No role of the user gives this group | Remove it, or find its approval. `GivenBy` shows which other role gives it |

A line with `Privileged` at `True` is an administration group of Active Directory: treat it first. The script reads two files and changes nothing. It sees direct memberships only, not a group received through another group.

## When the employee changes job

A change of job is an arrival and a departure on the same day. The new access is always requested, because the employee needs it. The old access is often forgotten, because nobody misses it: after a few moves, one account can open the folders of several departments.

1. **Start from an approved request**, as for an arrival: new role, date, new manager. Ask the former manager until when the old access is needed, if a handover is planned.
2. **Compare** the current groups with the **new** role. The `Extra` groups are those of the previous job:

```powershell
.\Compare-RoleAccess.ps1 -RolePath .\roles.csv -Role Reception, AllStaff -GroupPath .\jdoe.csv | Where-Object Status -ne 'OK'
```

3. **Add** the `Missing` groups, then **remove** the `Extra` groups on the agreed date. Keep `jdoe.csv` in the ticket: it makes a rollback possible.
4. **Update the account**: title, department and manager, and the organizational unit if the rules of the site depend on it.
5. **Check what does not follow the groups**: permissions given directly on a shared mailbox, the license, the applications of the old role, the desk phone.
6. **Update the onboarding record**, so the final departure starts from the right list. The user signs out and in again to receive the new groups.

```powershell
Set-ADUser -Identity jdoe -Title 'Receptionist' -Department 'Reception' -Manager 'slee'
```

**Expected result:** a second comparison, with a new export, shows only `OK`.

## The message before the first day

The employee has no company mailbox yet, so the message goes through the manager or HR. It says what to bring and what will happen, and it contains no password. The user name is not in it either: it is given at the session, after the identity check.

```text
Subject: Your first day - workstation and accounts

Hello,

Your workstation will be ready on your first day, <DATE>.
A technician will meet you at <TIME>, at <PLACE>, for 20 to 30 minutes.

Please bring:
- a photo ID card;
- your mobile phone, charged: you will use it to protect your account.

The technician will give you your password in person. The help desk never asks
for a password by e-mail, by text message or by phone.

Questions before that day: <HELP DESK PHONE OR PORTAL>
```

> [!TIP]
> If the employee has no smartphone or does not want to use a personal one for work, find out **before** the first day: the manager and the identity team can then plan another method that the policy allows, such as a security key.

## The onboarding record

Fill it in at step 7 of [runbook 22](README.md#step-7--record-and-follow-up) and attach it to the ticket. Do not write passwords, Temporary Access Passes or recovery keys in it.

```text
ONBOARDING RECORD
User / user name                      : Jane Doe / jdoe
Start date                            : 2027-01-11
Request ticket / approved by          : #12345 / Sam Lee, 2027-01-04
Account created in                    : Active Directory, synchronized / cloud only
Organizational unit                   : OU=Users,OU=HeadOffice,DC=contoso,DC=com
Account expires                       : never / 2027-07-01
License (SkuPartNumber)               :
Usage location                        : CA
Role groups                           : GRP-Finance, GRP-Finance-Mailbox, GRP-AllStaff
Shared mailboxes and permission       : finance@ (Full Access, Send As, through GRP-Finance-Mailbox)
Applications installed for the role   :
Workstation: model / asset / name     :
BitLocker recovery password backed up : yes (AD / Entra ID)
Local admin password saved (LAPS)     : yes (AD / Entra ID) / not used here
Preparation method                    : clean install / Autopilot / Autopilot Reset
Readiness check: date / lines to fix  : 2027-01-08 / none
Desk: jack / switch port / extension  :
Other equipment and asset numbers     :
Identity checked on the first day by  :
MFA registered by the user            : yes / method type
First-week follow-up done on          :
```

## Using the record at the departure

Every line of the record is something the departure has to undo:

| Onboarding record line | At the departure | Where |
|---|---|---|
| Account | Disabled first, deleted after the retention period | [Runbook 05, case 4](../05-Active-Directory-User-Management/README.md#case-4--employee-departure) |
| Role groups | Exported to CSV, then removed | [Runbook 05, case 4](../05-Active-Directory-User-Management/README.md#case-4--employee-departure) |
| Shared mailboxes | Permissions removed the same day | [Shared mailboxes, step 4](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.md#step-4--remove-access-when-it-is-no-longer-needed) |
| License | Removed once the mailbox is handled (converted to a shared mailbox or kept as the retention rules say), so it is free for the next employee. A mailbox without a license is deleted after a grace period | Microsoft 365 admin center › **Users** › **Active users** › the user › **Licenses and apps** |
| OneDrive files | Another employee receives access before the account is deleted | See the deadlines below |
| Workstation and equipment | Returned, checked against the asset numbers, data handled as the departure procedure says, then reinstalled or reset. A PC that leaves the organization is also removed from Autopilot | [Reuse the PC of a former employee](WORKSTATION-PREPARATION.md#step-3--reuse-the-pc-of-a-former-employee), [runbook 02](../02-Windows-11-Clean-Installation/README.md) |
| Desk phone and extension | Extension disabled or reassigned by the telephony team, phone reset | [Runbook 21, rollback](../21-IP-Phone-Provisioning/README.md#rollback) |

Three actions start a countdown. Without a retention policy or a hold, the data is lost at the end:

| Action | What Microsoft keeps by default |
|---|---|
| License removed | E-mail, contacts and calendar for 30 days, then deleted permanently |
| Account deleted | Mailbox and OneDrive content for 30 days; the account can be restored during this time |
| Device deleted from Microsoft Entra ID | Nothing: the local administrator password saved by Windows LAPS is lost at once |

Blocking the sign-in starts no countdown. This is why the order is: block first, save or hand over the data, then remove the license, and delete the account last ([Microsoft Learn: remove a former employee](https://learn.microsoft.com/en-us/microsoft-365/admin/add-users/remove-former-employee), [OneDrive retention](https://learn.microsoft.com/en-us/sharepoint/retention-and-deletion)).

---

## Verification

- [ ] The request has every field of the table, and the approval is in the ticket
- [ ] The groups given match the role groups of the request, and `Get-ADPrincipalGroupMembership` shows no other group
- [ ] The onboarding record is attached to the ticket and contains no password, pass or key

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| The manager cannot say which groups are needed | No role groups defined for that team yet | Ask what the person must open on day one; create or document the role group with the team lead, not a one-off direct right |
| A new employee has more access than colleagues in the same job | Groups copied from another user | Compare with `Get-ADGroupMember` on the role group; remove the extra groups and note it in the ticket |
| An employee still opens the folders of a previous department | The groups of the old role were not removed at the change of job | [Compare the groups with the current role](#compare-the-groups-with-the-role) and remove the `Extra` ones |
| A departure leaves access behind | Access given outside the groups, or not written in the record | Check the record and the folder permissions; move the right to a role group for the next person |

## Rollback

The record and the request are documents: nothing to undo. A group added by mistake is removed with `Remove-ADGroupMember -Identity '<group>' -Members jdoe`, and the change is noted in the ticket.

## Related work

- [22 New Employee Workstation Onboarding](README.md): the full sequence
- [05 Active Directory User Management](../05-Active-Directory-User-Management/README.md): create, disable, groups
- [Shared mailboxes and permissions](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.md): grant and remove mailbox access

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 22: New Employee Workstation Onboarding](README.md) · [Contents](../README.md#runbooks)
