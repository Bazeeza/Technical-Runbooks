# New Employee Workstation Onboarding

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner%20to%20Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-2%E2%80%934%20h%20spread%20over%20several%20days-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20AD%20%7C%20Microsoft%20365-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | Getting a new employee ready to work on their first day: the approved request, the accounts, the license, the access groups, the workstation, the desk and the first sign-in with the user. |
| **Sender** | **bazeeza** |
| **Message** | Start only from an approved request, prepare everything before the first day, give access through role groups, register MFA together with the user, and record what was handed over so the departure can undo it. |
| **Receiver** | Help desk and field technicians who prepare new employees, IT students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Windows PowerShell 5.1, ActiveDirectory module, Microsoft Graph PowerShell · examples use `contoso.com` and fictional users |
| **Reference** | [Microsoft Learn: Add users and assign licenses](https://learn.microsoft.com/en-us/microsoft-365/admin/add-users/add-users) · [Microsoft Learn: Assign licenses with PowerShell](https://learn.microsoft.com/en-us/microsoft-365/enterprise/assign-licenses-to-user-accounts-with-microsoft-365-powershell) · [Microsoft Learn: New-ADUser](https://learn.microsoft.com/en-us/powershell/module/activedirectory/new-aduser) · [Microsoft Learn: Temporary Access Pass](https://learn.microsoft.com/en-us/entra/identity/authentication/howto-authentication-temporary-access-pass) · [Microsoft Learn: Overview of Windows Autopilot](https://learn.microsoft.com/en-us/autopilot/overview) · [Microsoft Learn: Redirect Windows known folders to OneDrive](https://learn.microsoft.com/en-us/sharepoint/redirect-known-folders) |

---

> [!NOTE]
> **Key points**
>
> - Start only from an approved request from HR or the manager, and ask for the role instead of copying a colleague's access.
> - Create the accounts and assign the license several working days before the first day, because the mailbox can take some time to be ready.
> - Give access through role groups, never direct rights, and no administrator rights without a separate approved request.
> - Hand over a workstation that is updated, has the standard applications, and has BitLocker on with its recovery password backed up.
> - On the first day, check the identity before giving any password, and let the user register their own MFA method, never on a technician's phone.
> - Fill in the onboarding record, because the departure will use it as its checklist.

## Objective

A new employee's first impression of IT is their first morning: if the account is not ready, the license is missing or the PC is still installing updates, they wait, and someone is tempted to lend a password or give administrator rights "for today". This runbook puts the work **before** the first day and in a fixed order, so the employee signs in, registers MFA and starts working in the first hour, with the access their role needs and nothing more.

It is a sequence: most steps call a runbook that already exists in this repository. What this runbook adds is the order, the checks between the steps, and the first-day session with the user.

The companion guide [Onboarding request, access and record](ONBOARDING-REQUEST-AND-RECORD.md) gives the information to collect in the request, an example of role groups, and the record that makes the departure easy to undo.

## Prerequisites

- [ ] An **approved request** from HR or the manager, with the start date (see the [request fields](ONBOARDING-REQUEST-AND-RECORD.md#the-request))
- [ ] Rights that match the tasks: create users in Active Directory (or User Administrator in Microsoft 365), **License Administrator** or **User Administrator** to assign licenses, **Authentication Administrator** to create a Temporary Access Pass (the method itself is enabled in the policy by an Authentication Policy Administrator)
- [ ] A workstation from stock, or a new one, and its asset number
- [ ] For a desk phone: the items of [runbook 21](../21-IP-Phone-Provisioning/README.md#prerequisites)

> [!NOTE]
> Examples use `contoso.com`, Microsoft's documentation name, and the fictional user `jdoe`. Never send a temporary password, a Temporary Access Pass or a recovery code by e-mail, and never paste one in the ticket.

---

## The sequence

```mermaid
flowchart LR
    REQ[Approved request] --> ID[Accounts<br/>and license]
    ID --> ACC[Access<br/>by role groups]
    ACC --> PC[Workstation<br/>prepared]
    PC --> DESK[Desk: network,<br/>phone, printer]
    DESK --> DAY[First-day session<br/>with the user]
    DAY --> REC[Record<br/>and follow-up]
```

| When | Step | Runbooks used |
|---|---|---|
| As soon as the request arrives | [Step 1 — Check the request](#step-1--check-the-request) | — |
| Several working days before | [Step 2 — Create the accounts and assign the license](#step-2--create-the-accounts-and-assign-the-license) | [05](../05-Active-Directory-User-Management/README.md#case-3--new-employee), [15](../15-Microsoft-365-Outlook-Basics/README.md#step-1--check-the-account-and-its-license) |
| Same day as step 2 | [Step 3 — Give access through role groups](#step-3--give-access-through-role-groups) | [05](../05-Active-Directory-User-Management/README.md#case-3--new-employee), [15](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.md), [06](../06-Printer-Troubleshooting/GPO-DEPLOYMENT.md) |
| Before the first day | [Step 4 — Prepare the workstation](#step-4--prepare-the-workstation) | [02](../02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.md), [03](../03-Software-Deployment/README.md), [19](../19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.md#check-that-the-recovery-password-is-backed-up) |
| The day before | [Step 5 — Prepare the desk](#step-5--prepare-the-desk) | [08](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.md), [21](../21-IP-Phone-Provisioning/README.md) |
| First morning | [Step 6 — Run the first-day session](#step-6--run-the-first-day-session) | [15](../15-Microsoft-365-Outlook-Basics/README.md#step-2--check-password-and-mfa), [14](../14-Phishing-Report-and-First-Response/README.md#step-2--report-it-the-right-way) |
| End of the first week | [Step 7 — Record and follow up](#step-7--record-and-follow-up) | — |

## Step 1 — Check the request

1. **Approved by whom?** The request comes from HR or the employee's manager, through the ticketing system. A request that arrives only by e-mail or by phone is confirmed with the manager before anything is created: creating an account is giving access to the company.
2. **Complete?** Name, start date, title, department, manager, work location, equipment, and the access the role needs. The full list, with why each field matters, is in [the request](ONBOARDING-REQUEST-AND-RECORD.md#the-request).
3. **Access by role, not by copy.** If the request says "same access as a colleague", ask for the role instead. Copying a colleague's groups also copies everything they collected over the years.

**Expected result:** a ticket with an approved request and every field filled in, or a question sent back to the manager.

## Step 2 — Create the accounts and assign the license

**Active Directory.** Create the account as in [runbook 05, case 3](../05-Active-Directory-User-Management/README.md#case-3--new-employee): from the approved request, in the right organizational unit, with a temporary password and **User must change password at next logon** (`-ChangePasswordAtLogon $true`). If the account is synchronized to Microsoft Entra ID, wait until it appears in the Microsoft 365 admin center before the next step.

By default, Microsoft Entra Connect synchronizes every 30 minutes ([Microsoft Learn: scheduler](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-sync-feature-scheduler)). If the account cannot wait, the team that manages the synchronization can run `Start-ADSyncSyncCycle -PolicyType Delta` on the synchronization server.

> [!IMPORTANT]
> **A temporary password may work in Windows and fail in Microsoft 365.** With password hash synchronization, a password marked *User must change password at next logon* is sent to Microsoft Entra ID only if the organization turned on a feature for it (`UserForcePasswordChangeOnLogonEnabled`). Without it, the user cannot sign in to Microsoft 365 until they have changed the password on a PC of the domain and the new one is synchronized, a process that runs every 2 minutes ([Microsoft Learn: temporary passwords](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-password-hash-synchronization)). This is why step 6 starts with the Windows sign-in. If the first sign-in is in the cloud (Autopilot PC, remote employee), ask the identity team **before** the first day how the user will sign in.

**Cloud-only account.** In the **Microsoft 365 admin center** › **Users** › **Active users** › **Add a user**, the wizard asks for the basics (name, user name, password settings), then the **location** and the **license**, then optional settings. Keep the default **Require this user to change their password when they first sign in**.

**License.** For a synchronized account, assign the license in **Users** › **Active users** › select the user › **Licenses and apps** › **Licenses**, then **Save changes**. The same with Microsoft Graph PowerShell:

```powershell
Connect-MgGraph -Scopes 'User.ReadWrite.All', 'Organization.Read.All'

# A license can only be assigned to a user who has a usage location (two-letter country code)
Update-MgUser -UserId 'jdoe@contoso.com' -UsageLocation 'CA'

# Licenses the organization owns: compare ConsumedUnits with the purchased units before assigning
Get-MgSubscribedSku -All | Select-Object SkuPartNumber, SkuId, ConsumedUnits, @{ Name = 'Purchased'; Expression = { $_.PrepaidUnits.Enabled } }

# Replace SPE_E3 (Microsoft 365 E3) with the SkuPartNumber the request asks for
$sku = Get-MgSubscribedSku -All | Where-Object SkuPartNumber -eq 'SPE_E3'
Set-MgUserLicense -UserId 'jdoe@contoso.com' -AddLicenses @{ SkuId = $sku.SkuId } -RemoveLicenses @()
```

**License given by a group.** Some organizations assign the license to a group instead of to each user ([Microsoft Learn: Assign licenses to a group](https://learn.microsoft.com/en-us/entra/identity/users/licensing-groups-assign)). In that case, add the user to the license group and do not assign the license by hand as well. Two points to check:

- The user must be a **direct** member: a group placed inside the license group does not pass the license to its members.
- A user without a usage location takes the location of the tenant. Set it on the account when the employee works in another country.

Then check the license and the mailbox with [runbook 15, step 1](../15-Microsoft-365-Outlook-Basics/README.md#step-1--check-the-account-and-its-license). The mailbox can take some time to be ready after the license: this is one reason to do this step several days before the first day.

**Expected result:** an account that is enabled, must change its password at the first sign-in, has a usage location and a license, and has a mailbox.

## Step 3 — Give access through role groups

- **Groups, never direct rights.** Add the user to the groups of their role (example in [role groups](ONBOARDING-REQUEST-AND-RECORD.md#role-groups)), as in [runbook 05, case 3](../05-Active-Directory-User-Management/README.md#case-3--new-employee). A right given directly to a user is invisible in the group list and is forgotten at the departure.
- **Shared mailboxes.** Add the user to the mailbox role group when one exists; otherwise grant the permission the request asks for (Full Access, Send As or Send on Behalf) with [shared mailboxes and permissions](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.md#step-1--grant-full-access).
- **Printers.** If printers are deployed by Group Policy with item-level targeting on a department group, the group membership is enough ([printers by GPO](../06-Printer-Troubleshooting/GPO-DEPLOYMENT.md#step-3--target-the-right-users-optional)).
- **No administrator rights.** A standard user account; administrator rights, if a role truly needs them, are a separate request with their own approval.

```powershell
# Check what the account received, to paste into the ticket
Get-ADPrincipalGroupMembership jdoe | Select-Object Name
```

When the roles are described in a file, [`Compare-RoleAccess.ps1`](Compare-RoleAccess.ps1) finds the missing and extra groups for you ([how to use it](ONBOARDING-REQUEST-AND-RECORD.md#compare-the-groups-with-the-role)). It also serves later, [when the employee changes job](ONBOARDING-REQUEST-AND-RECORD.md#when-the-employee-changes-job).

**Expected result:** the group list matches the role in the request, plus `Domain Users` that every account has, and nothing else.

## Step 4 — Prepare the workstation

| Situation | What to do |
|---|---|
| New PC with a supported image, or a PC from stock to reinstall | [Runbook 02](../02-Windows-11-Clean-Installation/README.md) and its [post-installation checklist](../02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.md) |
| Organization that uses **Windows Autopilot** | The device is registered by IT or the vendor; the user's first sign-in applies the company configuration. Check with the team that manages Intune that the device is registered and assigned before the first day |
| PC from a former employee | Back up or release the former user's data as the departure procedure says, then reinstall: never hand over a PC with another person's profile on it |

In every case, before the PC leaves the bench:

1. **Updates installed** and the PC restarted until Windows Update has nothing left to install, so the first morning is not spent updating.
2. **Standard applications** installed and verified ([runbook 03](../03-Software-Deployment/README.md#install-a-standard-set-of-applications-in-one-command)), plus the applications the request lists for the role.
3. **BitLocker on**, with the recovery password **backed up** to Active Directory or Microsoft Entra ID ([check the backup](../19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.md#check-that-the-recovery-password-is-backed-up)). A key that is not backed up turns the first recovery screen into lost data.
4. **Name and domain** as the site's naming rule says ([post-installation checklist, identity](../02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.md#3-identity-of-the-workstation)).
5. **Test sign-in** with a technician or test account: network, mapped drives and printers by GPO come up, then sign out.
6. **Local administrator password** saved in the directory, if the organization uses Windows LAPS ([check it without showing it](WORKSTATION-PREPARATION.md#step-4--check-the-local-administrator-password-windows-laps)).
7. **Final check** with [`Get-WorkstationReadiness.ps1`](Get-WorkstationReadiness.ps1), as administrator: no line marked `Fix` ([how to read it](WORKSTATION-PREPARATION.md#step-5--run-the-final-check)).

The guide [Preparing the workstation](WORKSTATION-PREPARATION.md) gives the details of the three situations: how to prove that an Autopilot device has its profile, and which reset to choose for the PC of a former employee.

**Expected result:** an updated, encrypted, named workstation with the standard applications, its asset number recorded against the new user.

## Step 5 — Prepare the desk

- **Network jack.** Find the jack of the desk on the patch panel and check that the switch port is a user port in the right VLAN ([patch panels and labeling](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.md), [Cisco switch baseline](../11-Cisco-Switch-Baseline/README.md)).
- **Desk phone.** Follow [runbook 21](../21-IP-Phone-Provisioning/README.md): extension, provisioning file, port, voice scope, then a call test. A phone left by a former employee is reset to factory settings first ([give a phone to another user](../21-IP-Phone-Provisioning/README.md#move-replace-or-withdraw-a-phone)).
- **Equipment.** Screens, dock, keyboard, mouse, headset, as the request lists them; connect and test them with the PC.

**Expected result:** on the first morning, the user sits at a desk where everything is plugged in and works.

## Step 6 — Run the first-day session

Plan 20 to 30 minutes with the user, in person when possible. For an employee who works remotely, run it by phone with [remote support](../07-Remote-Support/README.md), after the identity check the organization's procedure gives for remote staff.

1. **Check the identity** as the organization's procedure says (in person with the manager, or a photo ID), **before** giving any password. Write in the ticket how identity was checked.
2. **First sign-in.** Give the temporary password orally or in a sealed envelope, never by e-mail. The user signs in to Windows and **chooses their own password** at once.
3. **Register MFA.** The user opens [Security info](https://mysignins.microsoft.com/security-info) and adds their methods (the Microsoft Authenticator app, then a second method if the policy allows it). If the organization uses a **Temporary Access Pass** (the method must be enabled in the Authentication methods policy), an Authentication Administrator creates it in the **Microsoft Entra admin center** › **Entra ID** › **Users** › select the user › **Authentication methods** › **Add authentication method**. Its lifetime is chosen when it is created, between the minimum and maximum of the policy (1 hour by default), and it can be limited to a single use unless the policy already requires it. Stay with the user until the registration is finished.
   - Do not count on a delay: with the security defaults of Microsoft Entra ID, the 14-day grace period to register was removed in July 2024 ([Microsoft Learn: security defaults](https://learn.microsoft.com/en-us/entra/fundamentals/security-defaults)). The user needs their phone on the first morning: say so in the [message before the first day](ONBOARDING-REQUEST-AND-RECORD.md#the-message-before-the-first-day).
   - The value is shown **only once**, when the pass is created: nobody can read it again later. If it is lost, create a new pass; a user has only one at a time, and the new one replaces the old one.
   - With a **single-use** pass, a passwordless method (security key, phone sign-in) must be registered **within 10 minutes** of the sign-in. Have the phone or the key in hand before the user signs in.
   - An Authentication Administrator can create a pass for a standard user, not for an administrator: that needs a Privileged Authentication Administrator. Nobody can create one for themselves.
4. **Open the daily tools** with the user: Outlook (the mailbox and the shared mailboxes), Teams, OneDrive. If the organization redirects known folders to OneDrive, check that Desktop and Documents show the OneDrive sync status.
   - OneDrive is created the first time the user opens it: open it during the session, not before.
   - If the organization configures OneDrive automatically, the automatic sign-in does not work for a user who must use MFA ([Microsoft Learn: silent account configuration](https://learn.microsoft.com/en-us/sharepoint/use-silent-account-configuration)). If the **Set up OneDrive** window appears, it is not a fault: the user signs in once, with their MFA method.
   - The icon in the notification area tells the result: a blue cloud means that OneDrive is signed in, a gray cloud with a line through it that nobody is signed in, a red circle with a white cross that a file cannot be synchronized ([Microsoft Support: OneDrive icons](https://support.microsoft.com/en-us/office/what-do-the-onedrive-icons-mean-11143026-8000-44f8-aaa9-67c985aa49b3)).
5. **Test the desk**: print a test page, make a call from the desk phone, and receive one.
6. **Three habits** to explain in two minutes:
   - Report a suspicious e-mail with the **Report** button in Outlook ([runbook 14, step 2](../14-Phishing-Report-and-First-Response/README.md#step-2--report-it-the-right-way)), and never approve an MFA request they did not start.
   - The help desk never asks for their password; a remote session always starts with their consent ([remote support](../07-Remote-Support/README.md#step-1--explain-what-will-happen-and-get-consent)).
   - How to reach the help desk: the portal or the number the site uses.

> [!IMPORTANT]
> Do not register MFA **for** the user on their behalf, and do not register it on a technician's phone "to save time": the method must belong to the user from the start. A method set up by someone else is a way into the account that nobody remembers.

**Expected result:** the user has their own password, at least one MFA method of their own, and has opened their mail, files, printer and phone themselves.

## Step 7 — Record and follow up

- Fill in the [onboarding record](ONBOARDING-REQUEST-AND-RECORD.md#the-onboarding-record): accounts, license, groups, shared mailboxes, equipment and asset numbers. The departure will use it as its checklist.
- Close the ticket with the checks of the verification section below.
- At the end of the first week, ask the user (or the manager) what is still missing: a forgotten group or application is cheaper to fix in the first week than after the first month.

---

## Verification

- [ ] The request is approved and attached to the ticket
- [ ] The account is enabled, has a usage location and a license, and the mailbox opens in Outlook on the web
- [ ] The group list matches the role, with no administrator group
- [ ] The workstation is updated, BitLocker is on and its recovery password is backed up
- [ ] `Get-WorkstationReadiness.ps1` returns no `Fix` line
- [ ] The user changed the temporary password and registered their own MFA method
- [ ] Mail, Teams, OneDrive, printing and the desk phone were tested with the user
- [ ] The onboarding record is filled in

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| The license cannot be assigned | No usage location on the account, or no license left | `Update-MgUser -UsageLocation`; compare `ConsumedUnits` with the purchased units and ask for a license purchase |
| The account is not in the Microsoft 365 admin center | The synchronization has not run yet, or the account is in an organizational unit that is not synchronized | Wait for the next synchronization; check the OU with the team that manages the synchronization |
| The temporary password works in Windows, but Microsoft 365 answers "Your account or password is incorrect" | The temporary password was not synchronized to Microsoft Entra ID (step 2) | The user changes the password on a PC of the domain, waits a few minutes and tries again. If it still fails, escalate to the team that manages the synchronization |
| Outlook says the mailbox does not exist | License assigned too recently, or without the Exchange service plan | [Runbook 15, step 1](../15-Microsoft-365-Outlook-Basics/README.md#step-1--check-the-account-and-its-license) |
| The user is asked for MFA but has no method yet | Expected at the first sign-in when MFA is required | Register the method together (step 6); with a Temporary Access Pass if the user cannot complete the first sign-in |
| The Temporary Access Pass is refused | Expired, already used (one-time), or the method is not enabled for this user in the policy | Create a new one; check the Authentication methods policy |
| "Temporary Access Pass sign in was blocked due to User Credential Policy" | The user is not in the scope of the policy, the pass can be used several times while the policy requires a single use, or a single-use pass was already used | Check the scope of the policy, then create a pass that follows it |
| "Temporary Access Pass cannot be added to an external guest user" | The account is a guest from another organization; only internal guests can receive a pass | The guest signs in with the methods of their own organization |
| Desktop and Documents are not saved in OneDrive | OneDrive is not signed in, or the folders are already redirected by an older Windows Folder Redirection policy, which prevents the move to OneDrive | Sign in to OneDrive first; if the folders point to a file server, escalate to the team that manages Group Policy ([Microsoft Learn: known folders](https://learn.microsoft.com/en-us/sharepoint/redirect-known-folders)) |
| A printer is missing | The department group is not the one targeted by the GPO, or the PC has not applied the policy yet | `gpupdate /force`, sign out and in; [printers by GPO](../06-Printer-Troubleshooting/GPO-DEPLOYMENT.md#troubleshooting) |
| The PC asks for the BitLocker recovery key on the first morning | A firmware or boot change after the encryption | [Runbook 19](../19-BitLocker-Recovery/README.md) |

## Rollback

- **The start is cancelled or postponed:** disable the account and remove its groups as in [runbook 05, case 4](../05-Active-Directory-User-Management/README.md#case-4--employee-departure), remove the license so it is free again, and return the equipment to stock with its asset record updated.
- **A wrong group was given:** remove it at once with `Remove-ADGroupMember`, and note it in the ticket.
- **MFA was registered on the wrong phone:** the user removes it from Security info, or an Authentication Administrator uses **Require re-register MFA** ([runbook 15, step 2](../15-Microsoft-365-Outlook-Basics/README.md#step-2--check-password-and-mfa)).

## Information to give when escalating

```text
New employee / user name              :
Start date                            :
Request approved by                   :
Step that blocks                      : request / account / license / groups / workstation / desk / MFA
Error message (exact)                 :
License (SkuPartNumber) and usage loc.:
Workstation asset number              :
Actions already done                  :
```

## Related work

- [Onboarding request, access and record](ONBOARDING-REQUEST-AND-RECORD.md): request fields, role groups, the onboarding record and its use at the departure
- [Preparing the workstation](WORKSTATION-PREPARATION.md): Autopilot, reused PC, Windows LAPS and the final check with [`Get-WorkstationReadiness.ps1`](Get-WorkstationReadiness.ps1)
- [05 Active Directory User Management](../05-Active-Directory-User-Management/README.md): create the account, and disable it at the departure
- [02 Windows 11 Clean Installation](../02-Windows-11-Clean-Installation/README.md) and [03 Software Deployment](../03-Software-Deployment/README.md): the workstation
- [15 Microsoft 365 and Outlook Basics](../15-Microsoft-365-Outlook-Basics/README.md): license, mailbox, MFA and shared mailboxes
- [19 BitLocker Recovery Procedure](../19-BitLocker-Recovery/README.md): the recovery password backed up before the PC is handed over
- [21 IP Phone Provisioning Checklist](../21-IP-Phone-Provisioning/README.md): the desk phone

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Previous: 21 IP Phone Provisioning Checklist](../21-IP-Phone-Provisioning/README.md) · [Contents](../README.md#runbooks)
