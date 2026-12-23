# Office Activation Error 7ita9 on a Personal PC (Code 3399811147)

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](OFFICE-ACTIVATION-ERROR-7ITA9.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](OFFICE-ACTIVATION-ERROR-7ITA9.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-15%E2%80%9330%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Microsoft%20365%20Apps-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | A real case: on a personal PC running Windows 11 Education (shipped with Windows Home), Microsoft 365 Apps could not be activated with a school account. Sign-in worked, but opening a document or activating failed with `7ita9`, code `3399811147`. |
| **Sender** | **bazeeza** |
| **Message** | Convert the error code, read the device registration and MDM enrollment logs, understand why the device registration was rolled back, and block MDM enrollment on a personal PC so the registration stays in place. |
| **Receiver** | Help desk technicians, and students who use their school account on their own PC. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Windows PowerShell 5.1 |
| **Reference** | [Microsoft Learn: Mobile device enrollment](https://learn.microsoft.com/en-us/windows/client-management/mobile-device-enrollment) · [Microsoft Learn: What are Microsoft Entra registered devices?](https://learn.microsoft.com/en-us/entra/identity/devices/concept-device-registration) · [Microsoft Learn: Troubleshoot devices by using the dsregcmd command](https://learn.microsoft.com/en-us/entra/identity/devices/troubleshoot-device-dsregcmd) · [Microsoft Learn: Collect MDM logs](https://learn.microsoft.com/en-us/windows/client-management/mdm-collect-logs) |

Back to [15 Microsoft 365 and Outlook Basics](README.md).

---

> [!NOTE]
> **Key points**
>
> - Code `3399811147` is `0xCAA5004B` in hexadecimal: "Device information is missing". Office cannot get a token because the device is not registered.
> - A product key had changed the Windows edition from Home to Education. Education accepts management by an organization (MDM), Home does not.
> - On Education, adding the school account also tried an MDM enrollment. The enrollment failed, and Windows then rolled back the device registration that had just succeeded.
> - The `Disable MDM Enrollment` policy (`DisableRegistration = 1`) makes Windows register the device without enrolling it, as on Windows Home.
> - Clearing the sign-in caches only fixed symptoms. The answer was in the enrollment log, with more than a year of failures.

## Symptoms

- Signing in to the school account in Word worked, but opening a document or activating failed with:
  `Something went wrong. [7ita9]`, code `3399811147`.
- In **Settings** › **Accounts** › **Access work or school** › **Connect**:
  `Device management could not be enabled`, code `-2145833241` (`0x80192ee7`).
- The same account worked on other PCs.

## Cause

Three facts, end to end:

1. **The Windows edition had changed.** The PC shipped with Windows **Home**. A product key had changed it to Windows **Education**.
2. **Windows Education accepts management by an organization (MDM).** When a school account is added, it does not only register the device: it also tries to enroll it in the school's management. Windows Home cannot be managed, so it only registers the device.
3. **The MDM enrollment failed every time.** The log showed failures for more than a year: either `0x80192ee7` (server not reached) or a refusal from the server (`DeviceNotSupported`, "Device Type Not Supported"). After that failure, Windows **rolled everything back**, including the registration that had just succeeded.

Without a registered device, Office could not get a token from the school. The log showed it with error `0xCAA5004B` ("Device information is missing"), the error that code `3399811147` stands for.

The other PCs most likely worked because they run Windows Home.

```mermaid
flowchart TD
    A["Add the school account"] --> R["Device registration succeeds<br/>Join type: 5 (WORKPLACE)"]
    R --> E{"Windows edition"}
    E -->|Home| OK["Registration kept<br/>Office gets its token"]
    E -->|Education| M["MDM enrollment attempt"]
    M -->|"Fails: 0x80192ee7"| U["Rollback: WORKPLACE_UNJOIN"]
    U --> X["No registered device<br/>0xCAA5004B, Word shows 7ita9"]
    M -->|"Blocked by DisableRegistration"| OK
    classDef good fill:#070d1c,stroke:#3fe0a0,color:#3fe0a0
    classDef bad fill:#070d1c,stroke:#ffb454,color:#ffb454
    class OK good
    class U,X bad
```

## Evidence

Code `3399811147` in hexadecimal:

```powershell
'0x{0:X8}' -f 3399811147   # 0xCAA5004B : Device information is missing
```

The device was not registered:

```powershell
dsregcmd /status | Select-String 'WorkplaceJoined'   # WorkplaceJoined : NO
```

The history of MDM enrollments: this log gave the answer.

```powershell
Get-WinEvent -LogName 'Microsoft-Windows-DeviceManagement-Enterprise-Diagnostics-Provider/Enrollment' |
    Where-Object Id -in 9, 52, 71 |
    Format-Table TimeCreated, Id, Message -Wrap
```

The sequence of one attempt, in `Microsoft-Windows-User Device Registration/Admin`:

- **Registration succeeded**: `Join type: 5 (WORKPLACE)`.
- **MDM failure**: `0x80192ee7`.
- **Rollback**: `WORKPLACE_UNJOIN`.

The current edition, and the original edition:

```powershell
(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').EditionID
Get-ChildItem 'HKLM:\SYSTEM\Setup' | Where-Object PSChildName -like 'Source OS*' |
    ForEach-Object { (Get-ItemProperty $_.PSPath).EditionID }
```

## Fix

Turn on the Windows policy **Disable MDM Enrollment** (Computer Configuration › Administrative Templates › Windows Components › MDM). Windows then registers the device without trying to have it managed, as on Windows Home.

The same policy in the registry, from an **elevated** PowerShell window:

```powershell
$key = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CurrentVersion\MDM'
New-Item -Path $key -Force | Out-Null
New-ItemProperty -Path $key -Name DisableRegistration -Value 1 -PropertyType DWord -Force
```

Then:

1. **Settings** › **Accounts** › **Access work or school** › **Connect**, and enter the school address.
2. The expected message is "Account added to this device".
3. Open Word, sign in under **File** › **Account** and complete the two-step verification.

The log confirms that the policy did its job: `CanEnroll Error: MDM enrollment is not allowed. An external management agent or Group Policy has blocked MDM enrollment.` This time, the registration stays in place.

**Expected result:** the account is added, Office is activated and Word opens documents.

## Verification

```powershell
dsregcmd /status | Select-String 'WorkplaceJoined'   # WorkplaceJoined : YES
& "$env:ProgramFiles\Microsoft Office\root\Office16\vnextdiag.ps1" -action list   # "LicenseState": "Licensed"
```

## Rollback

From an elevated PowerShell window:

```powershell
Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CurrentVersion\MDM' -Name DisableRegistration
```

## Limits

- This fix is for a **personal PC**. It stops the school from managing the device, which is the goal here. On a PC provided by a school or an employer, go through its IT support.
- If the school requires a managed device to reach its services, this setting will not be enough.
- The root fix would be to go back to Windows Home, which needs a full reinstallation.

## What did not work

These attempts were made before the cause was found. They fixed nothing, but they ruled out other leads:

| Attempt | Result |
|---|---|
| Clear the Windows sign-in cache (`Microsoft.AAD.BrokerPlugin`), which could no longer be decrypted (`0x8009002C`) | The decryption errors went away, but not `7ita9` |
| Clear the `OneAuth`, `IdentityCache` and `TokenBroker\Cache` caches | No effect |
| Reset the Office `Identity` registry key | No effect |
| Bypass the Windows sign-in component (`DisableAADWAM`), which Microsoft advises against | Ignored by the recent version of Office, then removed |
| Refuse management ("No, sign in to this app only") | The device stayed unregistered |

> [!WARNING]
> Never publish the backups of these caches or of this registry key: they contain sign-in data.

## Lessons

- Read **all** the logs, history included: the `Enrollment` log showed that the problem had lasted for more than a year.
- Convert a decimal error code to hexadecimal before searching for it (`3399811147` gives `0xCAA5004B`).
- A product key can change the Windows **edition**, and the edition changes how Windows handles organization accounts.
- Clearing caches at random treats symptoms, not the cause.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 15: Microsoft 365 and Outlook Basics](README.md) · [Contents](../README.md#runbooks) · [See also: Outlook profiles and Cached Exchange Mode](OUTLOOK-PROFILE-AND-CACHE.md)
