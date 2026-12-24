# BitLocker Recovery Procedure

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner%E2%80%93Intermediate-2b9dff?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Microsoft%20Entra%20%7C%20AD%20DS-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | Unlocking a Windows PC that stops at the blue BitLocker recovery screen, and understanding why it asked for the key. |
| **Sender** | **bazeeza** |
| **Message** | Verify the caller, find the right 48-digit key from the key ID shown on the screen, give it safely, then find the cause so the screen does not come back and replace the key that was used. |
| **Receiver** | Help desk technicians, IT students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · BitLocker recovery screen, Microsoft Entra admin center, Active Directory Users and Computers, `manage-bde`, PowerShell `BitLocker` module |
| **Reference** | [BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview) · [BitLocker recovery process](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-process) · [BitLocker preboot recovery screen](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/preboot-recovery-screen) · [BitLocker FAQ](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/faq) · [Manage devices in the Microsoft Entra admin center](https://learn.microsoft.com/en-us/entra/identity/devices/manage-device-identities) · [Find your BitLocker recovery key](https://support.microsoft.com/en-us/windows/find-your-bitlocker-recovery-key-6b71ad27-0b89-ea08-f143-056f5ab347d6) · [manage-bde status](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-status) · [Get-BitLockerVolume](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume) |

---

> [!NOTE]
> **Key points**
>
> - Verify the caller's identity with the method your organization requires before searching for the key, because a recovery key opens every file on the drive.
> - Use the key whose ID matches the key ID read from the recovery screen, since a device that was reinstalled or re-encrypted has several keys.
> - Read the key to the verified user over the phone, group by group, never by e-mail, chat or text message, and write only the key ID in the ticket.
> - Never clear the TPM, reset the PC or reinstall Windows to get past the recovery screen: those actions make the data on the drive permanently unreadable.
> - After the start, find the cause with `manage-bde -status C:` and what changed before the recovery, so the screen does not come back.
> - Replace the key that was used, because a key read out loud is no longer secret.

## Objective

BitLocker encrypts the whole system drive. At every start, the TPM chip checks that the firmware, the boot settings and the boot files are the ones it measured when BitLocker was turned on, and only then releases the key. When something in that chain changed (a firmware update, a new boot order, a cleared TPM, a disk moved to another PC), Windows cannot know whether the change is an update or an attack, so it stops and asks for the **recovery key**. This runbook gets the user working again without weakening the protection: the key is given only to the right person, for the right device, and the cause is recorded so it does not happen again.

The companion guide [Key protectors, backup and rotation](KEY-PROTECTORS-AND-BACKUP.md) covers the other half of the job: checking that a PC's key is really backed up, suspending BitLocker before planned firmware work, and replacing a key after it has been used.

## Prerequisites

- [ ] The user on the phone or in front of the PC, and the identity verification required by your organization's policy
- [ ] The **key ID** shown on the recovery screen (read it from the screen, do not guess it from the PC name)
- [ ] Access to where the organization stores recovery keys: a role allowed to read BitLocker keys in the Microsoft Entra admin center or the Intune admin center, or the **BitLocker Recovery** tab in Active Directory Users and Computers
- [ ] Administrator rights on the PC for steps 6 and 7 (after the PC has started)

---

## What the recovery screen tells you

The recovery screen is shown before Windows starts. It asks for the recovery key and shows:

| Item on the screen | Use |
|---|---|
| **Recovery key ID** | Identifies which key unlocks this drive. A PC can have several keys over its life; only the one with this ID works |
| Hint where the key may be saved | For example a Microsoft account web address, or text set by the organization (help desk number) |

The **recovery key** itself is a 48-digit numerical password, in 8 groups of 6 digits. It is typed with the function keys F1 to F10 (F10 means 0), which work before Windows starts on all computers, or with the number keys: Microsoft notes that these do not work on every keyboard at this stage.

Two more facts help to read this screen:

- **Several keys, one hint:** when the drive has several keys, the hint is for the most recent one that was backed up. A key that was never backed up is not hinted when another one was. For a key saved in Active Directory only, there is no specific hint: the screen says to contact the help desk, or shows the message set by the organization.
- **Why it appeared:** on Windows 11 version 24H2 and later, `Alt` shows an error category and a code. Ask for the code before the key is typed ([recovery causes guide](RECOVERY-CAUSES.md#step-1--read-the-code-on-the-recovery-screen)).

## Decision flow

```mermaid
flowchart TD
    A[Recovery screen shown] --> B[Step 1: Verify the caller<br/>and note the key ID]
    B --> C{Step 2: Key found<br/>with the same ID?}
    C -->|Yes| D[Step 3: Give the key safely]
    C -->|No| E[Step 4: Search the other<br/>key locations]
    E -->|Found| D
    E -->|Not found| F[Escalate: no key,<br/>data cannot be read]
    D --> G[Step 5: PC starts]
    G --> H[Step 6: Find the cause]
    H --> I[Step 7: Replace the used key]
```

## Step 1 — Verify the caller and note the key ID

A recovery key opens every file on the drive. Before searching for it:

1. Verify the caller's identity with the method your organization requires (callback to the number in the directory, manager confirmation, ticket from an authenticated portal). A caller who is in a hurry and "just needs the code" is exactly what a social engineer sounds like.
2. Confirm that the PC belongs to the user or to their team: the asset tag or device name on the label, when the user can read it.
3. Ask the user to read the **key ID** from the screen, slowly. Write it in the ticket.

**Expected result:** a verified caller, a device name and a key ID in the ticket.

## Step 2 — Find the key that matches the ID

Use the location your organization uses. Search by device name, then compare the **key ID**: a device that was reinstalled or re-encrypted has several keys, and only the one with the matching ID unlocks the drive.

| Where the key is stored | How to find it |
|---|---|
| **Microsoft Entra ID** (work PCs joined or registered to Entra) | Microsoft Entra admin center → **Entra ID** → **Devices** → **All devices** → the device → **Show Recovery Key**. You must be the owner of the device or hold a role allowed to read keys, such as Helpdesk Administrator, Cloud Device Administrator, Intune Administrator, Security Administrator or Security Reader. The same keys appear in the Intune admin center under the device → **Recovery keys** |
| **Active Directory** (PCs joined to an on-premises domain, with key backup to AD DS enabled) | Active Directory Users and Computers → the computer object → **Properties** → **BitLocker Recovery** tab (the BitLocker Recovery Password Viewer feature must be installed on the admin workstation). When the device name is unknown: right-click the domain → **Find BitLocker Recovery Password**, then type the first 8 characters of the key ID. By default, only the domain administrators can read these keys |
| **Self-service** (when the organization allows it) | From another device, the user signs in at `https://aka.ms/aadrecoverykey` with their work account (or opens the **Devices** tab of `https://myaccount.microsoft.com`) and opens **View BitLocker Keys** for the device |
| **Microsoft account** (personal PCs) | From another device, the user signs in at `https://aka.ms/myrecoverykey` and reads the key listed for the device |
| Printed copy or file saved when BitLocker was turned on | The user or the asset record |

Active Directory never deletes the old recovery passwords of a computer: several entries under one computer are normal. The ID decides which one to use; the date of the entry only tells which is the latest.

Viewing a key is recorded in the audit logs of Microsoft Entra ID, in the **KeyManagement** category. That is expected: it proves who read which key, and when.

An organization can also give this right with a custom role that holds the permission `microsoft.directory/bitlockerKeys/key/read`, and limit it to the devices of an **administrative unit**. When the device is listed but **Show Recovery Key** is refused, the device may be outside the scope of your role: escalate instead of asking for a wider role.

**Expected result:** a 48-digit key whose ID matches the ID on the screen. The screen may show only the first characters of the ID: they must be identical to the start of the key's ID.

## Step 3 — Give the key safely

- Read the key to the **verified** user over the phone, group by group, and let them type it. Never send it by e-mail, chat or text message: those copies stay in mailboxes and backups.
- Do not paste the key in the ticket. Write only the key ID and "key given to the verified user".
- If the user types it wrong, the screen allows a new attempt: read it again, group by group.
- Each 6-digit block holds a checksum: the recovery console detects a typing error in a block and offers to correct it. A block flagged while it is typed is a typing error: read that block again only. A key from another device has valid blocks and is refused only at the end (see [Troubleshooting](#troubleshooting)).

**Expected result:** the user presses Enter and Windows starts normally.

## Step 4 — The key is not where you expected

| Situation | What to check |
|---|---|
| The device is not listed | Search by the user's name and their other devices; the PC may have been renamed or re-enrolled |
| The device is listed, but no key or no matching ID | The key may be in another location (AD DS instead of Entra ID, or a printed copy). Check every location the organization uses |
| The PC was reinstalled or re-imaged recently | The new installation created a new key; the matching ID may be on the device's newest record |
| No location has the key | Escalate. Without the key, nobody can read the data on that drive: that is the purpose of encryption |

> [!WARNING]
> Do not clear the TPM, reset the PC or reinstall Windows to "get past" the recovery screen. Those actions do not unlock anything: they make the data on the drive permanently unreadable. Only a person allowed to decide that the data is lost (the user's manager, with a backup) can approve a reinstall.

## Step 5 — Confirm the PC is working

After the key is accepted, Windows starts. Ask the user to sign in and open a file. A single recovery after a known change is normal; if the screen comes back at the **next** restart, the cause is still there: do step 6 before the user restarts again.

## Step 6 — Find the cause

On the PC, in an elevated PowerShell or Command Prompt:

```powershell
manage-bde -status C:
Get-BitLockerVolume -MountPoint C: | Select-Object MountPoint, VolumeStatus, ProtectionStatus, KeyProtector
```

**Expected result:** `Protection On`, `Fully Encrypted`, and a list of key protectors that includes `Tpm` (or `TpmPin`) and `RecoveryPassword`.

Then compare with what changed before the recovery:

| Common trigger | What to ask or check |
|---|---|
| Firmware (BIOS / UEFI) update, or a firmware setting changed | Recent updates in the device management tool; boot order, Secure Boot or TPM settings changed in the firmware ([runbook 01](../01-PC-Boot-Process-and-BIOS-UEFI/README.md)) |
| Started from a USB key or the network, or a dock that adds a boot device | Boot order; whether a USB key or a dock was connected at start |
| TPM cleared or replaced, motherboard replaced | Recent repair; the TPM in the firmware settings |
| Too many wrong PIN attempts (PCs with a startup PIN) | The user's account of what happened |
| The drive was moved to another PC | The asset record |

The **System** log shows when a recovery password was used to start Windows (event 24652 of the source `Microsoft-Windows-BitLocker-Driver`) and why the TPM did not release the key: the [recovery causes guide](RECOVERY-CAUSES.md#step-2--read-the-startup-events) gives the command and the meaning of each ID ([runbook 18](../18-Windows-Event-Viewer-for-Help-Desk/README.md) explains how to filter a log around a time).

A second log records the suspensions and the key backups: in Event Viewer, **Applications and Services Logs → Microsoft → Windows → BitLocker-API → Management**. In PowerShell, the name of this log is `Microsoft-Windows-BitLocker/BitLocker Management`. Both logs can be read without administrator rights. Events 773 and 774 show when BitLocker was suspended and resumed, for example by an update before a firmware change: a suspension with no resume explains `ProtectionStatus` `Off`. The other IDs of this log are in the [companion guide](KEY-PROTECTORS-AND-BACKUP.md#read-the-backup-events-on-the-pc).

```powershell
Get-WinEvent -FilterHashtable @{
    LogName   = 'Microsoft-Windows-BitLocker/BitLocker Management'
    Id        = 773, 774
    StartTime = (Get-Date).AddDays(-7)
} | Select-Object TimeCreated, Id, Message | Format-List
```

**Expected result:** a cause written in the ticket, or "cause unknown" with the events found.

## Step 7 — Replace the key that was used

A key that was read out loud is no longer secret. Some organizations replace it automatically (a policy that rotates the recovery password after use); otherwise, replace it by hand with the procedure in [Key protectors, backup and rotation](KEY-PROTECTORS-AND-BACKUP.md#replace-a-recovery-password-after-use), or escalate to the team allowed to do it.

## Automated check

[`Get-BitLockerReport.ps1`](Get-BitLockerReport.ps1) gathers the checks of steps 6 and 7 and of the two companion guides in one report. Run it as administrator on the PC, after the start:

```powershell
.\Get-BitLockerReport.ps1
.\Get-BitLockerReport.ps1 -Days 7 -OutputPath "$env:USERPROFILE\Desktop\bitlocker.txt"
```

If the execution policy refuses the file, allow scripts for this window only: `Set-ExecutionPolicy -Scope Process RemoteSigned`. A copy downloaded with a browser stays blocked: read the script first, then run `Unblock-File .\Get-BitLockerReport.ps1`.

| Part of the report | What it holds |
|---|---|
| **Volumes** | Encryption and protection status of each volume |
| **Key protectors** | Type and ID of each protector and, for each recovery password, the backup event that names the same ID, with its place and date |
| **Startups with a recovery key** | Date, ID of the key used, and the reason logged at the same startup |
| **Suspensions, failed backups and rotations** | The events of the BitLocker Management log that need attention |
| **Not read** | What failed, and why |
| **Findings** | What the facts point to: protection off, no recovery password, key used but not replaced, recovery that repeats |

The script never reads a recovery password: the report holds the IDs only. It changes nothing. Without administrator rights, it reports that the volumes were not read, and still shows the events. `no backup event` does not prove that a key is missing, because the log overwrites its oldest events: compare the ID with the key location.

---

## Verification

- [ ] The caller was verified before the key was given, and the ticket says how
- [ ] The ticket holds the device name and the key ID, **not** the key
- [ ] Windows starts without the recovery screen at the next restart
- [ ] `manage-bde -status C:` shows `Protection On`
- [ ] The used key was replaced, or the automatic rotation was confirmed, or the replacement was escalated

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| The key is refused | Key from another device or an older key: the ID does not match | Compare the key ID on the screen with the start of the key's ID, character by character |
| The recovery screen comes back at every start | The cause is still present: boot order, a USB device, a firmware setting | Step 6; remove the USB device or dock and restart; restore the firmware setting; then [renew the boot measurements](RECOVERY-CAUSES.md#step-4--renew-the-boot-measurements-when-the-screen-comes-back) |
| Recovery on many PCs on the same day | A firmware update was deployed without suspending BitLocker | Escalate to the team that deployed it; see [suspend before planned work](KEY-PROTECTORS-AND-BACKUP.md#suspend-before-planned-firmware-work) |
| The keyboard does not work on the recovery screen | The pre-boot screen has no driver for that keyboard or dock | Use the laptop's built-in keyboard, or a wired USB keyboard; the function keys F1 to F10 also type digits |
| `ProtectionStatus` is `Off` after the start | BitLocker was suspended (by a person or an update) and has not resumed yet | If protection is still off after the planned restarts, run `Resume-BitLocker -MountPoint C:` ([companion guide](KEY-PROTECTORS-AND-BACKUP.md#suspend-before-planned-firmware-work)) |

## Rollback

Typing a recovery key does not change the data or the key on the drive. It does renew the measurements of the TPM, so that they match the current configuration of the PC: this is why the next start should not ask for the key. The only other change in this runbook is step 7 (a new key), whose rollback is described in the companion guide. A reset, a TPM clear or a reinstall **cannot be undone** and is never part of this procedure.

## Information to give when escalating

```text
User / device name / asset tag  :
Caller verified by              :
Key ID shown on the screen      :
Locations searched              : Entra ID / Intune / AD DS / Microsoft account / printed
Key found and given             : yes / no
Change before the recovery      :
Recovery repeats at restart     : yes / no
Actions already done            :
```

## Related work

- [Key protectors, backup and rotation](KEY-PROTECTORS-AND-BACKUP.md): check the backup, suspend before planned work, replace a used key
- [Find why BitLocker asked for the key](RECOVERY-CAUSES.md): read the code of the recovery screen and the startup events, stop a screen that keeps coming back
- [01 PC Boot Process and BIOS / UEFI](../01-PC-Boot-Process-and-BIOS-UEFI/README.md): Secure Boot, TPM and boot order, the settings that most often trigger recovery
- [02 Windows 11 post-installation checklist](../02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.md): where encryption is turned on for a new workstation
- [13 Backup and Restore](../13-Backup-and-Restore/README.md): when the key is lost, the backup is the only way back to the data
- [18 Windows Event Viewer for Help Desk](../18-Windows-Event-Viewer-for-Help-Desk/README.md): read the BitLocker events around the time of the recovery

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Previous: 18 Windows Event Viewer for Help Desk](../18-Windows-Event-Viewer-for-Help-Desk/README.md) · [Contents](../README.md#runbooks) · [Next: 20 Fiber Optic Basics →](../20-Fiber-Optic-Basics/README.md)
