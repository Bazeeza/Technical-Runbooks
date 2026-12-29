# Preparing the Workstation: Autopilot, Reused PC, LAPS and Handover Check

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](WORKSTATION-PREPARATION.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](WORKSTATION-PREPARATION.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-15%E2%80%9330%20min%20plus%20the%20installation-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Intune%20%7C%20Entra%20ID%20%7C%20AD-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | Step 4 of runbook 22 in detail: choosing how to prepare the PC, checking an Autopilot device, reusing the PC of a former employee, checking the local administrator password and the final state. |
| **Sender** | **bazeeza** |
| **Message** | Choose the preparation method first, prove that an Autopilot device has its profile before the first day, never hand over the profile of another person, and check the PC with the same list every time. |
| **Receiver** | Help desk and field technicians who prepare workstations, IT students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Windows PowerShell 5.1, LAPS module · the computer name `MTL-LT-0042` is a fictional example |
| **Reference** | [Microsoft Learn: Windows Autopilot registration overview](https://learn.microsoft.com/en-us/autopilot/registration-overview) · [Microsoft Learn: Add devices to Windows Autopilot](https://learn.microsoft.com/en-us/autopilot/add-devices) · [Microsoft Learn: Windows Autopilot profiles](https://learn.microsoft.com/en-us/autopilot/profiles) · [Microsoft Learn: Windows Autopilot requirements](https://learn.microsoft.com/en-us/autopilot/requirements) · [Microsoft Learn: Windows Autopilot Reset](https://learn.microsoft.com/en-us/autopilot/windows-autopilot-reset) · [Microsoft Learn: Windows LAPS overview](https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-overview) · [Microsoft Learn: Windows LAPS event log](https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-management-event-log) · [Microsoft Learn: Windows LAPS in Microsoft Entra ID](https://learn.microsoft.com/en-us/entra/identity/devices/howto-manage-local-admin-passwords) |

---

> [!NOTE]
> **Key points**
>
> - Decide first how the PC is prepared: by hand on the bench, or by Windows Autopilot at the first sign-in.
> - An Autopilot device is ready when its **Profile status** is **Assigned** and its **Date assigned** is filled in, not when it has only been imported.
> - Reinstall or reset the PC of a former employee: Autopilot Reset removes personal files, apps and settings, but does not support hybrid joined devices.
> - A shared local administrator password opens every PC at once: with Windows LAPS, each PC has its own, saved in one directory.
> - Run `Get-WorkstationReadiness.ps1` as administrator before the handover, and correct every line marked `Fix`.

## Objective

A PC can look ready and still fail on the first morning: an Autopilot profile that was never assigned, a hybrid joined PC that cannot be reset remotely, or a drive that is not encrypted. This guide gives the checks that find these cases on the bench. It goes with [step 4 of runbook 22](README.md#step-4--prepare-the-workstation).

## Prerequisites

- [ ] The onboarding request, with the equipment and the applications of the role
- [ ] An administrator window on the PC for the final check
- [ ] For Autopilot: access to the **Intune admin center**, or the name of the team that has it
- [ ] For Windows LAPS: the directory that the organization uses, Active Directory or Microsoft Entra ID

---

## Step 1 — Choose the preparation method

```mermaid
flowchart TD
    A[Which PC?] -->|new, organization without Autopilot| B[Clean installation<br/>runbook 02]
    A -->|new, organization with Autopilot| C[Check the registration<br/>and the profile, step 2]
    A -->|left by a former employee| D{How is it joined?}
    D -->|Microsoft Entra ID, managed by Intune| E[Autopilot Reset<br/>possible, step 3]
    D -->|Active Directory or hybrid| F[Reinstall<br/>or full wipe, step 3]
    B --> G[LAPS and final check,<br/>steps 4 and 5]
    E --> G
    F --> G
    C --> H[Final check after<br/>the first sign-in]
```

An Autopilot PC is configured at the first sign-in of the user, so the final check of step 5 is done **during** the first-day session, not on the bench.

**Expected result:** one method is chosen and written in the ticket.

## Step 2 — Check an Autopilot device

In the **Intune admin center**: **Devices** › **Windows** › **Enrollment** › **Windows Autopilot** › **Devices**. Search for the serial number:

```powershell
(Get-CimInstance -ClassName Win32_BIOS).SerialNumber
```

| What the list shows | Meaning | What to do |
|---|---|---|
| The serial number is absent | The device is not registered | Ask the vendor or the Intune team to register it. After an import, select **Sync** and wait several minutes |
| **Profile status**: `Unassigned` | Registered, but no deployment profile targets it | Ask the Intune team to add the device to the group that receives the profile |
| **Profile status**: `Assigning` | The assignment is in progress | Wait, then refresh. Microsoft gives no fixed time |
| **Profile status**: `Assigned`, with **Date assigned** filled in | Ready | Do not start the PC before this state |

**When IT registers the PC itself.** Microsoft presents the collection of the hardware hash by hand as a method for tests and limited cases: normally the vendor registers the devices. In an administrator PowerShell window on the PC:

```powershell
# Allow scripts for this window only, then save the hardware hash to a CSV file
Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned
Install-Script -Name Get-WindowsAutopilotInfo
Get-WindowsAutopilotInfo -OutputFile AutopilotHWID.csv
```

On a new Windows 11 PC that shows the first setup screens, **Ctrl + Shift + D** opens the diagnostics page: the logs exported from it contain a CSV file with the hash.

> [!WARNING]
> After a motherboard replacement, the registered hash no longer matches the PC. Generate and upload a new one before the PC goes to an employee.

Four points to check before the first day:

- **License.** The user needs a subscription that includes the services used by Autopilot (Microsoft Entra ID P1 or P2 and Intune, for example with Microsoft 365 Business Premium, E3 or E5), assigned in [step 2 of the runbook](README.md#step-2--create-the-accounts-and-assign-the-license).
- **Network.** The PC must resolve Internet names and reach the services on ports 80, 443 and 123 (UDP). Test on the network that the employee will use, not only on the bench.
- **Time.** The Enrollment Status Page shows the installation of the applications and policies. By default, it reports an error after 60 minutes. Start early on the first morning.
- **Type of account.** The deployment profile decides whether the first user is an **Administrator** or a **Standard** user of the PC. For an employee, the expected value is **Standard**.

**Expected result:** the serial number is in the list with a profile assigned, and the user has the license.

## Step 3 — Reuse the PC of a former employee

1. Confirm in the departure ticket that the data of the former employee was handled as the procedure says. This is the last moment to do it.
2. Choose the method:

| Situation | Method | Result |
|---|---|---|
| Joined to Microsoft Entra ID and managed by Intune | **Autopilot Reset**: Intune admin center › **Devices** › **All devices** › the device › **Autopilot Reset** | Removes personal files, apps and settings. Keeps the Entra join, the Intune enrollment and the Wi-Fi details. The next user who signs in becomes the primary user |
| Hybrid joined | Full wipe from Intune, or reinstallation | Autopilot Reset does not support hybrid joined devices |
| Active Directory only, or not managed | [Runbook 02](../02-Windows-11-Clean-Installation/README.md) | Clean installation |

3. Autopilot Reset needs the Windows recovery environment. If the reset fails, check it on the PC, as administrator:

```powershell
reagentc.exe /info
# If the status is Disabled:
reagentc.exe /enable
```

4. A PC that **leaves** the organization (sold, returned to the vendor) must also be removed from Autopilot, or it will ask its next owner to sign in to the organization. The Intune team deletes the device from Intune first, then from **Windows Autopilot devices**, and selects **Sync**.

**Expected result:** no profile, file or application of the former employee is left on the PC.

## Step 4 — Check the local administrator password (Windows LAPS)

If every PC has the same local administrator password, one stolen password opens all of them. Windows LAPS gives each PC its own password, changes it regularly and saves it in the directory. It saves to Active Directory **or** to Microsoft Entra ID, never both. By default it manages the built-in local administrator account, with 14 characters and a change every 30 days.

On the PC, as administrator:

```powershell
# Apply the policy now instead of waiting for the hourly cycle
Invoke-LapsPolicyProcessing

# 10018: saved in Active Directory, 10029: saved in Microsoft Entra ID, 10005: the cycle failed
Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-LAPS/Operational'; Id = 10018, 10029, 10005 } -MaxEvents 5 |
    Format-Table TimeCreated, Id, Message -Wrap
```

From the workstation of the technician, prove that the directory has the password **without showing it**:

```powershell
# Active Directory: the dates are enough, do not add -AsPlainText
Get-LapsADPassword -Identity 'MTL-LT-0042' | Select-Object ComputerName, Account, PasswordUpdateTime, ExpirationTimestamp

# Microsoft Entra ID: without -IncludePasswords, only the dates are returned
Connect-MgGraph -Scopes 'Device.Read.All', 'DeviceLocalCredential.ReadBasic.All'
Get-LapsAADPassword -DeviceIds 'MTL-LT-0042'
```

In Microsoft Entra ID, a Helpdesk Administrator sees only the dates. Reading the password needs a role such as Cloud Device Administrator or Intune Administrator.

> [!IMPORTANT]
> When a device is deleted from Microsoft Entra ID, its saved password is lost. Before you delete an old device object, make sure that nobody needs to open that PC any more.

If the password was read or used on the bench, change it before the handover: `Reset-LapsPassword`, on the PC, as administrator.

**Expected result:** a recent date in the directory, or a note in the ticket that the organization does not use Windows LAPS.

## Step 5 — Run the final check

[`Get-WorkstationReadiness.ps1`](Get-WorkstationReadiness.ps1) reads the state of the PC and changes nothing. Run it as administrator, after the last restart:

```powershell
# Every check, with the naming rule of the site
.\Get-WorkstationReadiness.ps1 -NamePattern '^MTL-(LT|DT)-\d{4}$' | Format-Table -Wrap

# Only what is left to do
.\Get-WorkstationReadiness.ps1 -NamePattern '^MTL-(LT|DT)-\d{4}$' | Where-Object Status -ne 'OK'
```

If the execution policy refuses the file, allow scripts for this window only: `Set-ExecutionPolicy -Scope Process RemoteSigned`.

| Check | `Fix` or `Review` means |
|---|---|
| Name | Name generated by Windows, or different from the naming rule |
| Join | Neither a domain nor Microsoft Entra ID |
| Restart | An installation waits for a restart |
| Disk space | Less free space than `-MinimumFreeGB` (30 GB by default, a working value to adapt to the site) |
| BitLocker | Protection off, no recovery password, or encryption not finished |
| Firewall | Off for at least one profile |
| Antivirus | Microsoft Defender off, or definitions more than 3 days old |
| Devices | A device with an error code in Device Manager |
| Administrators | An account that is not expected in the local Administrators group |
| Profiles | A user profile on the PC. The one of the technician is normal, the one of a former employee is not |
| LAPS | No password backup in the event log |

`NotRead` means that the value could not be read: BitLocker, for example, needs an administrator window. The script does not search for updates and does not prove that the BitLocker recovery password is backed up: [check the backup](../19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.md#check-that-the-recovery-password-is-backed-up).

**Expected result:** no `Fix` line, and every `Review` line explained in the ticket.

---

## Verification

- [ ] The preparation method is written in the ticket
- [ ] Autopilot: the profile is **Assigned**, and the user has the license
- [ ] Reused PC: no profile or file of the former employee is left
- [ ] Windows LAPS: the directory shows a recent password date, if the organization uses it
- [ ] `Get-WorkstationReadiness.ps1` returns no `Fix` line

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| The PC shows the normal Windows setup instead of the sign-in page of the organization | Device not registered, or profile not assigned when the PC started | Check the serial number and the **Profile status** (step 2) |
| "Setup could not be completed. Please try again or contact your support person for help." | An application or a policy failed or took longer than the limit of the Enrollment Status Page (60 minutes by default) | Note which phase failed, try again on another network, then escalate to the Intune team |
| Autopilot Reset is refused or fails | Hybrid joined device, or recovery environment disabled | Use a full wipe or a reinstallation; `reagentc.exe /info` |
| Event 10005 in the LAPS log | The policy cycle failed; the event gives the error code | Check that the PC reaches the directory, run `Invoke-LapsPolicyProcessing` again, then escalate with the code |
| `Get-LapsADPassword` is not recognized | The Windows LAPS module is included in Windows with the update of April 11, 2023 or later | Update Windows on the technician's PC |

## Rollback

- **Autopilot Reset, wipe and reinstallation** cannot be undone: the data is gone. This is why the first point of step 3 comes before everything else.
- **A PC prepared for the wrong person:** correct the name of the assigned user in the inventory, and in Intune when the device was assigned to a user.
- **The final check** changes nothing: nothing to undo.

## Related work

- [22 New Employee Workstation Onboarding](README.md): the full sequence
- [Onboarding request, access and record](ONBOARDING-REQUEST-AND-RECORD.md): the request, the role groups and the record
- [02 Windows 11 Clean Installation](../02-Windows-11-Clean-Installation/README.md) and its [post-installation checklist](../02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.md)
- [19 BitLocker Recovery Procedure](../19-BitLocker-Recovery/README.md): the recovery password and its backup

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 22: New Employee Workstation Onboarding](README.md) · [Contents](../README.md#runbooks)
