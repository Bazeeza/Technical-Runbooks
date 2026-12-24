# Find Why BitLocker Asked for the Key

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](RECOVERY-CAUSES.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](RECOVERY-CAUSES.md)

![Level](https://img.shields.io/badge/Level-Beginner%E2%80%93Intermediate-2b9dff?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20PowerShell-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The reason why a PC stopped at the BitLocker recovery screen, as written on the screen itself and in the System log. |
| **Sender** | **bazeeza** |
| **Message** | Read the error code on the recovery screen, find the startup events that name the reason and the key used, fix the cause, then renew the boot measurements when the screen keeps coming back. |
| **Receiver** | Help desk technicians, IT students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · BitLocker recovery screen, PowerShell `Get-WinEvent`, `manage-bde` |
| **Reference** | [BitLocker preboot recovery screen](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/preboot-recovery-screen) · [BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview) · [BitLocker recovery process](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-process) · [Suspend-BitLocker](https://learn.microsoft.com/en-us/powershell/module/bitlocker/suspend-bitlocker) |

---

> [!NOTE]
> **Key points**
>
> - On Windows 11 version 24H2 and later, press `Alt` on the recovery screen: it shows an error category and a code, which name the cause before Windows even starts.
> - After the start, the reasons are in the **System** log, not in the BitLocker Management log: look for the sources `Microsoft-Windows-BitLocker-Driver` and `Microsoft-Windows-BitLocker-API`.
> - Event 24652 proves that a recovery password was used and gives its ID: it is the key to replace.
> - A startup with the recovery password already renews the measurements of the TPM: a screen that comes back means that something still changes at every start.
> - If no cause is found, or if nobody made the change, treat it as a possible tampering and escalate to the security team.

## Objective

The [recovery procedure](README.md) gets the user working again. This guide answers the next question: **why** did the PC ask for the key? Microsoft recommends finding the root cause as soon as possible, for two reasons: the screen comes back if the cause stays, and an unexplained change of the boot files can be a sign of tampering.

Back to the main runbook: [19 BitLocker Recovery Procedure](README.md).

## Prerequisites

- [ ] For step 1: the PC still at the recovery screen, with Windows 11 version 24H2 or later
- [ ] For step 2: the PC started with the recovery key. No administrator rights are needed to read these events
- [ ] For step 4: administrator rights on the PC

---

## Decision flow

```mermaid
flowchart TD
    A["PC at the recovery screen"] --> B["Step 1: press Alt,<br/>note the category and the code"]
    B --> C["Give the key<br/>with the main runbook"]
    C --> D["Step 2: read the startup events<br/>of the System log"]
    D --> E{"Reason found<br/>and expected?"}
    E -->|Yes| F["Step 3: fix the cause"]
    E -->|"No, or nobody made the change"| G["Escalate to<br/>the security team"]
    F --> H{"Screen back at<br/>the next restart?"}
    H -->|No| I["Write the cause<br/>in the ticket"]
    H -->|Yes| J["Step 4: suspend, resume,<br/>restart"]
```

## Step 1 — Read the code on the recovery screen

Starting with Windows 11 version 24H2, the user can press the `Alt` key on the recovery screen to see more information about the error: a **category** and a **code**. Ask for it **before** the key is typed, because the screen is gone afterwards.

| Code | Cause | What to do |
|---|---|---|
| `E_FVE_PCR_MISMATCH` | The configuration of the device changed: a bootable media is inserted, or a firmware update was applied without updating the TPM protector | Remove the USB key or the disc and restart: this can be enough. Otherwise, recover with the key |
| `E_FVE_SECUREBOOT_DISABLED` | Secure Boot was turned off | Turn Secure Boot back on in the firmware ([runbook 01](../01-PC-Boot-Process-and-BIOS-UEFI/README.md)) and restart: this can be enough. Otherwise, recover with the key |
| `E_FVE_SECUREBOOT_CHANGED` | The Secure Boot configuration changed unexpectedly | Recover with the key, then ask who changed it |
| `E_FVE_BAD_CODE_ID`, `E_FVE_BAD_CODE_OPTION` | A boot application changed: the screen names it | Restore the boot configuration (BCD), or recover with the key |
| `E_FVE_BOOT_DEBUG_ENABLED` | Boot debugging is on | Remove the debugging option from the boot configuration after the recovery |
| `E_FVE_CI_DISABLED` | Driver signature enforcement is off | Recover with the key, then ask who turned it off |
| `E_FVE_DEVICE_LOCKEDOUT`, `E_FVE_DEVICE_LOCKOUT_MISMATCH` | Too many failed Windows sign-ins, or a lockout counter out of sync | Recover with the key, then reset the forgotten password. If the user did not try to sign in, escalate |
| `E_FVE_TPM_DISABLED`, `E_FVE_TPM_NOT_DETECTED`, `E_FVE_TPM_INVALIDATED`, `E_FVE_BAD_SRK`, `E_FVE_TPM_FAILURE`, `E_MATCHING_PCRS_TPM_FAILURE` | The TPM is off, missing, invalidated or failing | Check the TPM in the firmware settings; never clear it. If it is on and still fails, escalate as a hardware fault |
| `E_FVE_USER_REQUESTED_RECOVERY` | Someone opened the recovery screen with `Esc` | Restart the PC |
| `E_FVE_RECOVERY_ERROR_UNKNOWN` | Unknown error | Recover with the key, then step 2 |

The codes and causes come from Microsoft's page on the preboot recovery screen. Older versions of Windows do not show them: go to step 2.

**Expected result:** the code written in the ticket, next to the key ID.

## Step 2 — Read the startup events

When Windows starts, it writes in the **System** log what the boot manager met before. These are the events that the two BitLocker sources publish on Windows 11:

| Source `Microsoft-Windows-BitLocker-Driver` | Source `Microsoft-Windows-BitLocker-API` | Meaning |
|---|---|---|
| 24652 | | **A recovery password was used to start Windows**, with the ID of the protector |
| 24654 | | A recovery key (a file on a USB drive) was used to start Windows, with the ID of the protector |
| 24635 | 521 | The boot measurements of the TPM (PCRs) did not match |
| 24657 | 823 | Secure Boot was disabled |
| 24658 | 824 | The Secure Boot configuration changed unexpectedly |
| 24637, 24603 | 522 | A boot application changed (522 names it) |
| 24604 | 523 | A boot configuration setting changed (523 names it) |
| 24627 | 528 | Boot debugging is enabled |
| | 529 | Driver signature enforcement is disabled |
| 24633 | 525 | The TPM is disabled |
| | 526, 532 | The TPM is not accessible, not present or not recognized |
| | 530, 531 | The device was locked out after too many failed attempts, or its lockout state could not be validated |

```powershell
Get-WinEvent -FilterHashtable @{
    LogName      = 'System'
    ProviderName = 'Microsoft-Windows-BitLocker-Driver', 'Microsoft-Windows-BitLocker-API'
    StartTime    = (Get-Date).AddDays(-7)
} | Select-Object TimeCreated, Id, ProviderName, Message | Format-List
```

**Expected result:** a 24652 event at the time of the recovery, with a reason next to it. The protector ID of event 24652 is the ID of the key that was typed: it must be the key ID of the ticket, and it is the one to [replace](README.md#step-7--replace-the-key-that-was-used).

`No events were found` means that no startup of these 7 days needed the key: widen the window to the date of the recovery.

> [!TIP]
> [`Get-BitLockerReport.ps1`](Get-BitLockerReport.ps1) reads these events and puts the reason next to each recovery. See [Automated check](README.md#automated-check).

## Step 3 — Match the reason with a change

A reason says **what** changed, not **who** changed it. Look for the change just before the recovery:

| Reason | Usual change behind it |
|---|---|
| Boot measurements did not match | Firmware update without a suspension, USB key or disc at startup, start from the network (PXE), docking or undocking a laptop, new card or motherboard |
| Secure Boot disabled or changed | A setting changed in the firmware, a repair, a reset of the firmware to its default values |
| Boot application or boot setting changed | Repair of the boot files, second operating system, change made with `bcdedit` |
| TPM disabled, missing or failing | A firmware setting, a motherboard replacement, a hardware fault |
| Lockout | Wrong passwords or PINs typed too many times |

- **The change was planned:** undo it if it was a mistake, or keep it. For the next time, [suspend BitLocker first](KEY-PROTECTORS-AND-BACKUP.md#suspend-before-planned-firmware-work).
- **The user forgot the startup PIN:** the PIN must be reset while signed in to Windows, or the PC will ask for the key at every start: open **Manage BitLocker**, then **Change PIN** and **Reset a forgotten PIN** (administrator rights needed).
- **Nobody made the change:** stop here and escalate to the security team. Do not clean anything: the logs are the evidence.

**Expected result:** a reason, a change and the person or the tool that made it, written in the ticket.

## Step 4 — Renew the boot measurements when the screen comes back

When a recovery password unlocks the drive, Windows resets the measurements in the TPM to match the current configuration. This is why a single recovery after a firmware update is normal, and why the next start should not ask for the key.

If it still does after the cause was fixed, renew the measurements by hand. In a PowerShell run as administrator:

```powershell
Suspend-BitLocker -MountPoint C: -RebootCount 1
Resume-BitLocker -MountPoint C:
manage-bde -status C:
```

Then restart the PC while the key is still at hand.

**Expected result:** `Protection On`, and a restart without the recovery screen.

---

## Verification

- [ ] The ticket names the reason (code of the screen or event ID) and the change behind it
- [ ] The protector ID of event 24652 is the key ID of the ticket
- [ ] The PC restarts without the recovery screen, and `manage-bde -status C:` shows `Protection On`

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Nothing happens when the user presses `Alt` | Windows is older than version 24H2 | Step 2 after the start |
| No BitLocker event in the System log at the time of the recovery | The log was overwritten, or the time window is wrong | Compare with the oldest event of the log; widen the window |
| Event 24652 with no reason next to it | The boot manager logged no reason | Use the code of the screen, or the changes made before the recovery |
| The screen comes back after step 4 | The change happens at every start: USB key, dock, boot order | Unplug everything that is not needed, restart, then add the devices back one by one |
| The same reason on several PCs on the same day | A deployment changed the firmware or Secure Boot | Escalate to the team that manages the updates |

## Rollback

Steps 1 to 3 only read. In step 4, `Resume-BitLocker` turns the protection back on at once: the drive stays encrypted during the whole step. If the PC still asks for the key, the recovery password works as before.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 19: BitLocker Recovery Procedure](README.md) · [Contents](../README.md#runbooks) · [See also: Key protectors, backup and rotation](KEY-PROTECTORS-AND-BACKUP.md)
