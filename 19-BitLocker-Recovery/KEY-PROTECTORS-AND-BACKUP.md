# Key Protectors, Backup and Rotation

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](KEY-PROTECTORS-AND-BACKUP.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](KEY-PROTECTORS-AND-BACKUP.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20PowerShell-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The key protectors of a BitLocker drive: which ones exist, where the recovery password is backed up, and how to keep the recovery screen away during planned work. |
| **Sender** | **bazeeza** |
| **Message** | List the protectors of a drive, prove that its recovery password is backed up, suspend protection for a planned firmware change, and replace a recovery password that has been read out loud. |
| **Receiver** | Help desk technicians with administrator rights on workstations, IT students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · `manage-bde`, PowerShell `BitLocker` module |
| **Reference** | [manage-bde protectors](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-protectors) · [repair-bde](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/repair-bde) · [Suspend-BitLocker](https://learn.microsoft.com/en-us/powershell/module/bitlocker/suspend-bitlocker) · [Add-BitLockerKeyProtector](https://learn.microsoft.com/en-us/powershell/module/bitlocker/add-bitlockerkeyprotector) · [Remove-BitLockerKeyProtector](https://learn.microsoft.com/en-us/powershell/module/bitlocker/remove-bitlockerkeyprotector) · [BackupToAAD-BitLockerKeyProtector](https://learn.microsoft.com/en-us/powershell/module/bitlocker/backuptoaad-bitlockerkeyprotector) · [Backup-BitLockerKeyProtector](https://learn.microsoft.com/en-us/powershell/module/bitlocker/backup-bitlockerkeyprotector) · [Configure BitLocker](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/configure) · [Rotate BitLocker recovery keys with Intune](https://learn.microsoft.com/en-us/intune/device-configuration/endpoint-security/encrypt-bitlocker-windows#rotate-bitlocker-recovery-keys) · [BitLocker FAQ](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/faq) · [BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview) |

---

> [!NOTE]
> **Key points**
>
> - The recovery procedure works only if the key was backed up before the problem: check that every `RecoveryPassword` ID of the drive is found in the key location of the organization.
> - `manage-bde -protectors -get` prints the full 48-digit password on the screen: never paste its output in a ticket, copy the ID only.
> - Before a manual firmware change, run `Suspend-BitLocker -MountPoint C: -RebootCount 1` with the smallest number the work needs, so the TPM checks are skipped for the next restarts.
> - After the work, `manage-bde -status C:` must show `Protection On`; if not, run `Resume-BitLocker -MountPoint C:`.
> - Replace a recovery password read over the phone, unless a policy already rotates it after use.
> - Add and back up the new password before removing the old one, because a removed recovery password cannot be undone.

## Objective

The [recovery procedure](README.md) works only if the key was backed up **before** the problem, and the best recovery is the one that never happens. This guide covers the work done while the PC still starts: check the backup, suspend protection before planned changes, and replace a key that is no longer secret. All commands need an **elevated** PowerShell (Run as administrator).

Back to the main runbook: [19 BitLocker Recovery Procedure](README.md).

## Prerequisites

- [ ] Administrator rights on the PC, in an elevated PowerShell
- [ ] Read access to the key location of the organization (Microsoft Entra ID, Intune or AD DS), to confirm each backup
- [ ] For a key replacement: a ticket that says why the key is replaced

---

## What a key protector is

The data on the drive is encrypted with one key. That key is itself locked by one or more **key protectors**: each protector is a different way to unlock the same drive.

| Protector type (PowerShell name) | How it unlocks | Typical use |
|---|---|---|
| `Tpm` | The TPM releases the key at startup if the boot chain is unchanged | Default on business laptops and desktops |
| `TpmPin` | The TPM plus a PIN typed at startup | Higher-security devices |
| `RecoveryPassword` | The 48-digit numerical password typed on the recovery screen | The help desk way back in |
| `ExternalKey` | A key file on a USB drive | Rare on managed PCs |

A drive can have several `RecoveryPassword` protectors, each with its own **ID**. That ID is what the recovery screen shows, and what the help desk searches for.

## List the protectors of a drive

```powershell
manage-bde -protectors -get C:
```

**Expected result:** one block per protector, with its type and its `ID` between braces.

The same list in PowerShell, without printing the passwords themselves:

```powershell
(Get-BitLockerVolume -MountPoint C:).KeyProtector |
    Select-Object KeyProtectorId, KeyProtectorType
```

> [!WARNING]
> `manage-bde -protectors -get` and the `RecoveryPassword` property of `Get-BitLockerVolume` print the full 48-digit password on the screen. Do not run them while sharing the screen with the user, and never paste their output in a ticket: copy the **ID** only.

## Check that the recovery password is backed up

1. Note the ID of the `RecoveryPassword` protector from the previous step.
2. Open the device in the key location of the organization ([where keys are stored](README.md#step-2--find-the-key-that-matches-the-id)) and look for a key with the **same ID**.
3. If it is missing, back it up from the PC:

```powershell
$rp = (Get-BitLockerVolume -MountPoint C:).KeyProtector |
    Where-Object KeyProtectorType -eq 'RecoveryPassword'

# PCs joined to Microsoft Entra ID
BackupToAAD-BitLockerKeyProtector -MountPoint C: -KeyProtectorId $rp[0].KeyProtectorId

# PCs joined to an Active Directory domain that back up keys to AD DS
Backup-BitLockerKeyProtector -MountPoint C: -KeyProtectorId $rp[0].KeyProtectorId
```

Run only the line that matches how the PC is joined. If the drive has several recovery passwords, repeat for each ID that is missing.

**Expected result:** after a refresh, the key with that ID appears under the device in the admin center or on the **BitLocker Recovery** tab of the computer object.

### Read the backup events on the PC

The PC records each backup attempt in the **BitLocker Management** log (**Applications and Services Logs → Microsoft → Windows → BitLocker-API → Management** in Event Viewer). This log can be read without administrator rights. The source `Microsoft-Windows-BitLocker-API` publishes these events on Windows 11:

| ID | Level | Meaning |
|---|---|---|
| 845 / 846 | Information / Error | Recovery information backed up to Microsoft Entra ID / backup to Microsoft Entra ID failed |
| 784 / 785 | Information / Error | Recovery information backed up to AD DS / backup to AD DS failed |
| 828 / 829 | Information / Error | Recovery information backed up to the Microsoft account / backup to the Microsoft account failed |
| 773 / 774 | Warning / Information | BitLocker was suspended / resumed for a volume |
| 855 / 857 / 858 | Information / Information / Error | Recovery password rotation started / done / failed |

```powershell
Get-WinEvent -FilterHashtable @{
    LogName   = 'Microsoft-Windows-BitLocker/BitLocker Management'
    Id        = 773, 774, 784, 785, 828, 829, 845, 846, 855, 857, 858
    StartTime = (Get-Date).AddDays(-30)
} | Select-Object TimeCreated, Id, LevelDisplayName, Message | Format-List
```

The message of a successful backup (845, 784 or 828) gives the **protector GUID**, which is the ID of the recovery password: compare it with the ID listed in the previous step. A failed backup to AD DS (785) also names it, but 846 and 829 give only an error code: they do not say which key failed. A failed backup (846, 785 or 829) explains a key that is missing from the key location. To read the full list on a PC, use the method of the [common event IDs guide](../18-Windows-Event-Viewer-for-Help-Desk/COMMON-EVENT-IDS.md#an-id-that-is-not-in-these-tables) with the source `Microsoft-Windows-BitLocker-API`.

## Suspend before planned firmware work

A firmware (BIOS / UEFI) update or a change of boot settings is exactly what makes the TPM refuse to release the key. Suspending protection leaves the drive **encrypted**, but stores the key in clear on the drive until protection resumes, so the TPM checks are skipped for the next restarts.

```powershell
Suspend-BitLocker -MountPoint C: -RebootCount 1
```

`-RebootCount` is the number of restarts after which protection resumes by itself, from 0 to 15; `0` means "until someone runs `Resume-BitLocker`". Use the smallest number the work needs: a firmware update that restarts twice needs `2`.

Not every update needs this step. According to Microsoft's BitLocker FAQ:

| Update or change | Suspend by hand first? |
|---|---|
| Windows quality and feature updates | No |
| TPM firmware update that uses the Windows API | No: BitLocker is suspended automatically |
| TPM firmware update that clears the TPM outside of the Windows API | Yes |
| Third-party tool that changes the UEFI / BIOS configuration | Yes |
| Manual change of the Secure Boot databases | Yes, if BitLocker uses Secure Boot for integrity validation |
| UEFI / BIOS firmware installed without the Windows update mechanism | Yes, if BitLocker does **not** use Secure Boot for integrity validation |

`manage-bde -protectors -get C:` answers the condition of the last two lines: the TPM protector shows `Uses Secure Boot for integrity validation` when it applies. When in doubt, suspend: the drive stays encrypted.

After the work, check that protection is back:

```powershell
manage-bde -status C:
# If it still says Protection Off after the planned restarts:
Resume-BitLocker -MountPoint C:
```

**Expected result:** `Protection Status: Protection On`.

> [!NOTE]
> Firmware updates delivered by a device management tool or by the manufacturer's update utility often suspend BitLocker themselves. A manual firmware change in the setup screens, or a boot from a USB key, does not: those are the cases where this step is needed.

## Replace a recovery password after use

A recovery password read over the phone is known to at least two people. Replace it so that the old one no longer unlocks the drive. Some organizations do this automatically with a policy that rotates the recovery password after it has been used; check that first, and do this by hand only when it is not the case.

### Check whether a policy does it

The policy is **Configure recovery password rotation**. It exists for devices joined to Microsoft Entra ID only, and works only when the backup of the recovery password is set to **required**:

| Value | Effect |
|---|---|
| `0` | No automatic rotation |
| `1` (default) | Rotation after use on Microsoft Entra joined devices |
| `2` | Rotation after use on Microsoft Entra joined **and** hybrid joined devices |

A PC joined only to an on-premises domain has no automatic rotation. On the PC, event 857 of the [BitLocker Management log](#read-the-backup-events-on-the-pc) proves that a rotation was done.

With Intune, a rotation can also be started from the admin center: **Devices** → **All devices** → the device → **BitLocker key rotation**. The same policy must be enabled on the device, and the role must include the remote task that rotates BitLocker keys, as the built-in Help Desk Operator role does.

### Replace it by hand

The order matters: **add and back up the new password before removing the old one**, so the drive is never left without a backed-up way back in.

```mermaid
flowchart TD
    A["Recovery password read over the phone"] --> P{"Policy rotates it<br/>after use?"}
    P -->|Yes| AUTO["Replaced by the policy"]
    P -->|No| S1["Step 1 - Note the ID<br/>of the old password"]
    S1 --> S2["Step 2 - Add a new<br/>recovery password"]
    S2 --> S3["Step 3 - Back up the new one"]
    S3 --> S4["Step 4 - Confirm the new ID<br/>in the admin center"]
    S4 --> S5["Step 5 - Remove each old ID"]
```

```powershell
# 1. Note the ID of the old recovery password
$old = (Get-BitLockerVolume -MountPoint C:).KeyProtector |
    Where-Object KeyProtectorType -eq 'RecoveryPassword'
$old | Select-Object KeyProtectorId

# 2. Add a new recovery password (Windows generates it)
Add-BitLockerKeyProtector -MountPoint C: -RecoveryPasswordProtector

# 3. Find the new one and back it up (use the line that matches the join type)
$new = (Get-BitLockerVolume -MountPoint C:).KeyProtector |
    Where-Object { $_.KeyProtectorType -eq 'RecoveryPassword' -and
                   $old.KeyProtectorId -notcontains $_.KeyProtectorId }
BackupToAAD-BitLockerKeyProtector -MountPoint C: -KeyProtectorId $new.KeyProtectorId
# Backup-BitLockerKeyProtector -MountPoint C: -KeyProtectorId $new.KeyProtectorId
```

4. Confirm in the admin center that the **new** ID is listed under the device.
5. Only then remove the old ones: run the command once for **each** ID listed in step 1 (a drive can have more than one old recovery password):

```powershell
Remove-BitLockerKeyProtector -MountPoint C: -KeyProtectorId '{old-ID-from-step-1}'
```

**Expected result:** `manage-bde -protectors -get C:` lists a single `Numerical Password` with the new ID, and that ID is in the key location.

## When the drive is damaged

A recovery password unlocks a healthy drive. When the drive itself is damaged and Windows or the recovery screen no longer starts, `repair-bde` can still save the data that is readable, by decrypting it to **another** drive. It is a last resort, for when there is no backup: escalate first, because each attempt reads a failing drive.

```cmd
repair-bde E: F: -rp <48-digit-recovery-password> -lf C:\Temp\repair-bde.log
```

Here `E:` is the damaged drive, connected to a working PC, `F:` is an empty drive at least as large, and the log goes to an existing folder of the working PC.

> [!WARNING]
> `repair-bde` deletes and overwrites **everything** on the output drive (`F:` in the example). Check the two letters twice before pressing Enter, and never write the log to that drive.

- The recovery password (`-rp`) or the recovery key file (`-rk`) is always needed: without it, the data stays unreadable.
- If the BitLocker metadata of the drive is damaged too, a **key package** is also needed (`-kp`). It is not created automatically, works only for its own drive, and is useless without the recovery password.
- The tool cannot repair a drive that failed during its encryption or its decryption.

---

## Verification

- [ ] Every `RecoveryPassword` ID of the drive is found in the key location of the organization
- [ ] After planned work, `manage-bde -status C:` shows `Protection On`
- [ ] After a replacement, the old ID is gone from the drive and the new ID is backed up
- [ ] No ticket, chat or e-mail contains a 48-digit password

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `BackupToAAD-BitLockerKeyProtector` fails | The PC is not joined to Microsoft Entra ID, or has no connection to it | Check the join state with `dsregcmd /status`; use the AD DS backup if the PC is domain-joined |
| `Backup-BitLockerKeyProtector` fails | Key backup to AD DS is not allowed by policy, or no domain controller is reachable | Escalate to the team that manages the BitLocker policy; check the network with [runbook 04](../04-Network-Troubleshooting/README.md) |
| Protection stays `Off` after the planned restarts | Suspended with `-RebootCount 0`, or more restarts were planned than happened | `Resume-BitLocker -MountPoint C:` |
| Protection does not resume on a PC joined to Microsoft Entra ID | When the key backup is required, Windows waits up to 60 seconds for a network connection at the restart; protection does not resume if the key cannot be backed up | Connect the PC to the network, preferably by cable, then `Resume-BitLocker -MountPoint C:` |
| The recovery screen appeared even though BitLocker was suspended | The restart count ran out before the firmware change, or the change was made at a later restart | Recover with the [main runbook](README.md), then suspend with a higher count next time |

## Rollback

- **Suspend:** `Resume-BitLocker -MountPoint C:` turns protection back on at once.
- **Added recovery password:** remove it with `Remove-BitLockerKeyProtector` and its ID, as long as another backed-up recovery password remains.
- **Removed recovery password:** cannot be undone. That is why it is removed last, after the new one is confirmed in the key location.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 19: BitLocker Recovery Procedure](README.md) · [Contents](../README.md#runbooks) · [See also: Find why BitLocker asked for the key](RECOVERY-CAUSES.md)
