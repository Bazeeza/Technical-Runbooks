# Common Event IDs for the Help Desk

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](COMMON-EVENT-IDS.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](COMMON-EVENT-IDS.md)

![Level](https://img.shields.io/badge/Level-Beginner%20to%20Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Windows%20Server-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The event IDs behind the symptoms a help desk hears every week, grouped by symptom, with the field to read in each. |
| **Sender** | **bazeeza** |
| **Message** | Go from "the PC restarted", "the program closes", "I cannot sign in" to the few events that prove what happened, and know which ones are normal. |
| **Receiver** | Help desk technicians, IT students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Event Viewer, PowerShell `Get-WinEvent` |
| **Reference** | [Microsoft: Event ID 41, the system has rebooted without cleanly shutting down first](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/event-id-41-restart) · [4624: An account was successfully logged on](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4624) · [4625: An account failed to log on](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4625) · [4740: A user account was locked out](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4740) · [Get-WinEvent](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent) |

---

> [!NOTE]
> **Key points**
>
> - An event ID alone is ambiguous: the same number can belong to two sources with two meanings, so always match the source too.
> - For a restart, read the System log in time order: 1074 before the restart means someone or something asked for it, 41 and 6008 with no 1074 mean the restart was not planned.
> - Only `BugCheck` 1001 in the System log is a blue screen: a `Windows Error Reporting` 1001 in the Application log is an application crash report.
> - For a program crash, read the faulting module of event 1000: it tells whether the program itself or an add-in or a driver failed.
> - Many 4625 events for many different account names, or from an unknown source, are not normal: copy the events into the ticket and escalate to the security team.
> - Verify that the event quoted in the ticket matches the symptom in time and in meaning, and that its source is named with its ID.

## Objective

The [Event Viewer runbook](README.md) explains how to find and filter events. This page says **which** events to look for. Each table gives the log, the source, the event ID and what it means for the user's problem. An event ID alone is ambiguous: the same number can belong to two sources with two meanings, so always match the source too.

## Prerequisites

- [ ] The time of the symptom and the log to search (see [step 1 of the runbook](README.md#step-1--set-the-time-window))
- [ ] Administrator rights for the [sign-in events](#sign-ins-and-accounts) of the Security log

---

## Restarts and shutdowns

"The PC restarted by itself" is answered by the System log. Read the events in time order around the restart:

| Source | ID | Level | Meaning |
|---|---|---|---|
| `Microsoft-Windows-Kernel-Power` | 41 | Critical | The system restarted **without** a clean shutdown: a freeze, a crash, a power loss or a power button held down |
| `EventLog` | 6008 | Error | At startup, Windows notes that the previous shutdown was unexpected, with its time |
| `Microsoft-Windows-WER-SystemErrorReporting` (`BugCheck`) | 1001 | Error | The computer restarted after a blue screen: the message gives the stop code and the dump file |
| `User32` | 1074 | Information | A **planned** restart or shutdown: the message names the process or the user who asked for it, and the reason |
| `Microsoft-Windows-Kernel-General` | 13 / 12 | Information | The operating system is shutting down / has started |
| `EventLog` | 6006 / 6005 | Information | The event log service stopped (clean shutdown) / started (boot) |

How to read the result:

- **1074 before the restart**: someone or something asked for it. The process name often shows Windows Update or a management agent: it is a policy question, not a fault.
- **41 and 6008, no 1074**: the restart was not planned. In the details of event 41, a `BugcheckCode` other than 0 means a blue screen, also shown by a `BugCheck` 1001 event. A `BugcheckCode` of 0 points to a freeze, a power problem or a forced power off; Microsoft's Event ID 41 article explains how to tell them apart.
- **`PowerButtonTimestamp`**, in the same details: according to that article, a value other than 0 means that the PC was restarted by pressing and holding the power button. A value of 0 can mean that the power was cut on a PC that no longer answered, or a power supply problem. Ask the user whether they held the button down, and write the answer in the ticket.

The same reading as a decision flow:

```mermaid
flowchart TD
    A["The PC restarted by itself"] --> B{"1074 before the restart?"}
    B -->|Yes| C["Planned restart: the message names<br/>the process or the user"]
    C --> C1["Policy question, not a fault"]
    B -->|"No: 41 and 6008"| D{"BugcheckCode in<br/>the details of event 41?"}
    D -->|"Other than 0"| E["Blue screen, also shown<br/>by a BugCheck 1001 event"]
    D -->|"0"| F["Freeze, power problem<br/>or forced power off"]
    F --> G["Microsoft's Event ID 41 article<br/>to tell them apart"]
```

```powershell
Get-WinEvent -FilterHashtable @{
    LogName   = 'System'
    Id        = 41, 1001, 1074, 6008
    StartTime = (Get-Date).AddDays(-7)
} | Select-Object TimeCreated, Id, ProviderName, Message | Format-List
```

The source filter matters here: in the **Application** log, `Windows Error Reporting` also writes events with ID 1001, which are application crash reports, not blue screens.

### The PC asked for its BitLocker key

After a start with the recovery key, the System log says which key was used and why, with the source `Microsoft-Windows-BitLocker-Driver`:

| ID | Level | Meaning |
|---|---|---|
| 24652 / 24654 | Warning | Windows started with a recovery password / a recovery key file: the message gives the ID of the protector |
| 24635 | Error | The boot measurements of the TPM did not match |
| 24637 | Error | A boot application changed |
| 24657 / 24658 | Error | Secure Boot was disabled / its configuration changed unexpectedly |

The [recovery causes guide](../19-BitLocker-Recovery/RECOVERY-CAUSES.md) of runbook 19 gives the full list and what to do for each reason.

## Program crashes and freezes

Application log:

| Source | ID | Level | What to read |
|---|---|---|---|
| `Application Error` | 1000 | Error | **Faulting application name**, **Faulting module name** and **Exception code**: the module tells whether the program itself or an add-in or a driver failed |
| `Application Hang` | 1002 | Error | The program stopped responding and was closed |
| `Windows Error Reporting` | 1001 | Information | The crash report sent after a 1000 or 1002 event, with the same program name |

Several 1000 events for Outlook with the same third-party module point to an add-in: start Outlook in safe mode to confirm it ([Outlook profiles guide](../15-Microsoft-365-Outlook-Basics/OUTLOOK-PROFILE-AND-CACHE.md)).

## Services

System log, source `Service Control Manager`:

| ID | Level | Meaning |
|---|---|---|
| 7000 | Error | A service failed to start: the message gives the service and the error |
| 7009 | Error | A service did not answer in time during its start |
| 7031 | Error | A service stopped unexpectedly, and Windows applied its recovery action (restart) |
| 7034 | Error | A service stopped unexpectedly |
| 7036 | Information | A service entered the running or stopped state: normal, useful to date when the print spooler or another service stopped |

For a printing problem, filter on 7031, 7034 and 7036 with the word *Print Spooler* in the message, then continue with [runbook 06](../06-Printer-Troubleshooting/README.md).

The same in PowerShell, with the source in the filter. The message holds the display name of the service, which changes with the language of Windows: the command reads it from the PC first.

```powershell
# Display name of the print spooler in the language of this Windows
$name = (Get-Service -Name Spooler).DisplayName
Get-WinEvent -FilterHashtable @{
    LogName      = 'System'
    ProviderName = 'Service Control Manager'
    Id           = 7031, 7034, 7036
    StartTime    = (Get-Date).AddDays(-1)
} | Where-Object Message -like "*$name*" |
    Select-Object TimeCreated, Id, Message | Format-List
```

> [!NOTE]
> Without `ProviderName`, the filter can return events of another component. On one Windows 11 PC, the 16 events 7036 of the System log over 30 days all came from a network driver (`VfpExt`), none from the `Service Control Manager`.

## Disks and file system

System log. These events announce a failing drive **before** it fails completely: escalate and plan a backup at once ([runbook 13](../13-Backup-and-Restore/README.md)).

| Source | ID | Level | Meaning |
|---|---|---|---|
| `disk` | 7 | Error | The device has a bad block |
| `disk` | 51 | Warning | An error was detected on the device during a paging operation |
| `disk` | 153 | Warning | An input/output operation was retried |

Several of these in a few days, on the same disk number, is a hardware warning. Check the drive health with `Get-DiskHealth` from the Helpdesk Toolkit module (not a built-in Windows command), as described in the [no-boot troubleshooting guide](../01-PC-Boot-Process-and-BIOS-UEFI/TROUBLESHOOTING.md).

## Network

| Log | Source | ID | Meaning |
|---|---|---|---|
| System | `Tcpip` | 4199 | IP address conflict: another device answers for the PC's address, with its MAC address ([runbook 16](../16-DNS-and-DHCP-Troubleshooting/README.md)) |
| System | `Microsoft-Windows-DNS-Client` | 1014 | A name could not be resolved in time by the configured DNS servers ([runbook 16, step 5](../16-DNS-and-DHCP-Troubleshooting/README.md#step-5--test-resolution-then-compare-servers)) |
| `Microsoft-Windows-WLAN-AutoConfig/Operational` | `WLAN-AutoConfig` | 8001 / 8003 | Connected to / disconnected from a wireless network: the disconnection event gives a reason ([wireless report](../09-WiFi-Troubleshooting/WLAN-REPORT.md)) |
| `Microsoft-Windows-WLAN-AutoConfig/Operational` | `WLAN-AutoConfig` | 8002 | The connection to a wireless network failed: read **Failure Reason** and **RSSI** in the message ([runbook 09](../09-WiFi-Troubleshooting/README.md)) |
| `Microsoft-Windows-Dhcp-Client/Admin` | `Microsoft-Windows-Dhcp-Client` | 1001 / 1002 / 1003 | No address received / lease denied by the server / lease not renewed ([runbook 16, step 2](../16-DNS-and-DHCP-Troubleshooting/README.md#step-2--request-a-new-lease)) |
| System | `Microsoft-Windows-WindowsUpdateClient` | 19 / 20 | An update installed successfully / failed to install, with its KB number |

## Sign-ins and accounts

Security log, administrator rights needed. On a domain, failed sign-ins and lockouts are also recorded on the domain controllers, which is where the source of a lockout is found ([runbook 05](../05-Active-Directory-User-Management/README.md)).

| ID | Meaning | What to read |
|---|---|---|
| 4624 | An account signed in successfully | **Logon Type**: `2` at the keyboard, `3` from the network (shared folder), `10` Remote Desktop |
| 4625 | A sign-in failed | **Logon Type**, **Status** and **Sub Status**: `0xC000006A` wrong password, `0xC0000064` user name does not exist, `0xC0000234` account locked |
| 4740 | An account was locked out | **Caller Computer Name**: the device that sent the bad passwords, often a phone or an old mapped drive with a saved password |
| 4767 | An account was unlocked | Who unlocked it |
| 4723 / 4724 | A user changed their password / an administrator reset it | Who and when, useful after a [phishing first response](../14-Phishing-Report-and-First-Response/FIRST-RESPONSE-CHECKLIST.md) |
| 1102 | The audit log was cleared | Who cleared it: on a workstation, treat it as a security event and escalate |

```powershell
# Failed sign-ins of the last 24 hours on this PC, with the account and the status
Get-WinEvent -FilterHashtable @{
    LogName   = 'Security'
    Id        = 4625
    StartTime = (Get-Date).AddHours(-24)
} | ForEach-Object {
    $data = ([xml]$_.ToXml()).Event.EventData.Data
    [pscustomobject]@{
        Time      = $_.TimeCreated
        Account   = ($data | Where-Object Name -eq 'TargetUserName').'#text'
        LogonType = ($data | Where-Object Name -eq 'LogonType').'#text'
        Status    = ($data | Where-Object Name -eq 'Status').'#text'
        SubStatus = ($data | Where-Object Name -eq 'SubStatus').'#text'
    }
} | Format-Table -AutoSize
```

> [!WARNING]
> Run this command in a PowerShell **run as administrator**. Without these rights, `-FilterHashtable` answers `No events were found...` instead of an access error (seen on Windows 11 with Windows PowerShell 5.1). A technician could then write in the ticket that there was no failure. When in doubt, `Get-WinEvent -LogName Security -MaxEvents 1` gives a real `UnauthorizedAccessException` error when the rights are missing.

> [!NOTE]
> A handful of 4625 events for one user who mistyped a password is normal. Many 4625 events for many different account names, or from an unknown source, is not: copy the events into the ticket and escalate to the security team without contacting the accounts concerned.

## An ID that is not in these tables

Most Windows components publish the list of their events. Ask the PC itself before you search the web:

```powershell
(Get-WinEvent -ListProvider 'Microsoft-Windows-Dhcp-Client').Events |
    Where-Object Id -in 1001, 1002, 1003 |
    Format-List Id, @{ Name = 'Level'; Expression = { $_.Level.DisplayName } }, Description
```

Replace the provider name with the **Source** of the event, as shown by `ProviderName` in `Get-WinEvent`. In the description, `%1`, `%2`... are the places where the event writes its values.

> [!NOTE]
> Older sources such as `EventLog` and `disk` do not publish their definitions: an empty answer does not mean that the ID is wrong. Read the message of the event, then the vendor's documentation.
>
> Their texts are still on the PC, in the message file that the registry names for each source: Event Viewer reads the description of these events from that file. To find it:
>
> ```powershell
> Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\EventLog\System\disk' -Name EventMessageFile
> ```
>
> For `disk`, the file is `IoLogMsg.dll`; for `Tcpip`, `netevent.dll`.

---

## Verification

- [ ] The event quoted in the ticket matches the symptom in **time** and in **meaning**, and its source is named with its ID
- [ ] For a restart, the ticket says whether it was planned (1074) or not (41, 6008), and gives the stop code when there is one
- [ ] For a crash, the ticket gives the faulting application and the faulting module

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Event 41 every time the user shuts down, no other symptom | The shutdown does not complete and the PC is turned off by its power button | Read the event's details and Microsoft's Event ID 41 article before replacing hardware |
| A 1001 event, but no blue screen reported | A `Windows Error Reporting` 1001 in the Application log: an application crash report | Check the source: only `BugCheck` 1001 in the System log is a blue screen |
| No 4625 event on the PC, yet the account locks | The failures happen on another device or on the domain controller | Read 4740 on the domain controllers for the **Caller Computer Name** |
| WLAN events missing | The Wi-Fi log is under *Applications and Services Logs*, not in System | Open `Microsoft-Windows-WLAN-AutoConfig/Operational` |

## Rollback

This page only reads the logs: there is nothing to undo.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 18: Windows Event Viewer for Help Desk](README.md) · [Contents](../README.md#runbooks)
