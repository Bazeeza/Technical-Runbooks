# Windows Event Viewer for Help Desk

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner-3fe0a0?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Windows%20Server-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | Finding, in the Windows event logs, the events that explain what a user reports: a crash, a restart, a failed sign-in, a service that stopped. |
| **Sender** | **bazeeza** |
| **Message** | Start from the time of the symptom, filter the right log by level and event ID, read the event's details, and attach only the useful events to the ticket. |
| **Receiver** | Help desk technicians, IT students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · Event Viewer (`eventvwr.msc`), PowerShell `Get-WinEvent`, `wevtutil` |
| **Reference** | [Get-WinEvent](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent) · [Creating Get-WinEvent queries with FilterHashtable](https://learn.microsoft.com/en-us/powershell/scripting/samples/creating-get-winevent-queries-with-filterhashtable) · [StandardEventLevel](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.eventing.reader.standardeventlevel) · [wevtutil](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/wevtutil) |

---

> [!NOTE]
> **Key points**
>
> - Start from the time of the symptom and turn it into a time window, otherwise the useful event is lost in the noise.
> - Look at **Custom Views → Administrative Events** first, then filter one log by level and event ID, or use `Get-WinEvent -FilterHashtable` from a terminal.
> - Always note the source and the event ID together, because the same ID can mean different things for two different sources.
> - Read the **Details** tab in XML view for the fields the message does not print, such as `BugcheckCode` on a Kernel-Power 41 event.
> - Paste the useful events as text in the ticket and export only the filtered log, attached to the ticket only, never to an outside e-mail or a public forum.
> - Never use **Clear Log**: it deletes the evidence, and clearing the Security log is itself recorded as audit event 1102.

## Objective

Users describe what they saw ("the PC restarted by itself", "Outlook closes"), not what happened. Windows writes what happened in its event logs, with the exact time, the component and often the cause. A technician who can go from the user's sentence to the right event in a few minutes turns a vague ticket into a precise one. This runbook only **reads** the logs: it changes nothing on the workstation.

## Prerequisites

- [ ] Access to the workstation (on site or with [remote support](../07-Remote-Support/README.md))
- [ ] The **time** of the symptom, as precise as possible, and whether it happened once or repeats
- [ ] Administrator rights only for the **Security** log: the Application and System logs can be read by a standard user

---

## What an event contains

| Field | Meaning |
|---|---|
| **Log** | Where the event is written: **Application** (programs), **System** (Windows, drivers, services), **Security** (sign-ins and audit, admin only), and the many logs under *Applications and Services Logs* (Wi-Fi, printing, DHCP client...) |
| **Level** | Critical, Error, Warning, Information or Verbose |
| **Date and Time** | Local time of the PC, to the second |
| **Source** (provider) | The component that wrote the event, for example `Kernel-Power` or `Application Error` |
| **Event ID** | A number that means the same thing every time for a given source: the key to search for |
| **Task Category** / **Keywords** | Extra classification; in the Security log, `Audit Success` or `Audit Failure` |
| **General** / **Details** | The message in plain text, and the same event as structured data (XML) with every field |

The same event ID can mean different things for two different sources: always note the **source and the ID together**.

| Level | Number used in filters |
|---|---|
| Critical | 1 |
| Error | 2 |
| Warning | 3 |
| Information | 4 |
| Verbose | 5 |

The procedure narrows the search at each step, from every log to the few events that go in the ticket:

```mermaid
flowchart LR
    T[Step 1<br/>time window] --> A[Step 2<br/>Administrative Events]
    A --> F[Step 3<br/>filter one log]
    F --> P[Step 4<br/>Get-WinEvent]
    P --> D[Step 5<br/>event details]
    D --> E[Step 6<br/>filtered export<br/>in the ticket]
```

Step 4 does the work of steps 2 and 3 from a terminal: faster over a remote session, and its text can be pasted into the ticket.

## Step 1 — Set the time window

Ask when the problem happened and turn the answer into a window: "this morning around 9:30" becomes 9:00 to 10:00 today. Most logs hold thousands of events; without a time window, the useful one is lost in the noise. A Warning that appears every day at the same time on every PC is rarely the cause of a problem that started yesterday.

## Step 2 — Look at Administrative Events first

```cmd
eventvwr.msc
```

In Event Viewer, open **Custom Views → Administrative Events**. This built-in view gathers the Critical, Error and Warning events of all the administrative logs in one list. Sort by **Date and Time** and go to the time window of step 1.

**Expected result:** a short list of Critical and Error events around the time of the symptom, each with its source and event ID.

## Step 3 — Filter one log

When the area is known (a restart: **System**; a program crash: **Application**), select the log, then **Filter Current Log...** in the right pane:

| Filter field | Use |
|---|---|
| **Logged** | The time window, or a custom range |
| **Event level** | Critical and Error first, then Warning |
| **Event sources** | One component, for example `Kernel-Power` |
| **Includes/Excludes Event IDs** | One or more IDs separated by commas, for example `41,1074,6008` |

The filter does not change the log. Save a filter that you use often with **Create Custom View...**: it then appears under *Custom Views* on that PC.

## Step 4 — Do the same with PowerShell

`Get-WinEvent` reads the same logs from a terminal, which is faster over a remote session and gives text you can paste into the ticket:

```powershell
# Critical and Error events of the System log in the last 24 hours
Get-WinEvent -FilterHashtable @{
    LogName   = 'System'
    Level     = 1, 2
    StartTime = (Get-Date).AddHours(-24)
} | Select-Object TimeCreated, Id, ProviderName, LevelDisplayName, Message |
    Format-Table -Wrap

# Restarts and shutdowns of the last 7 days
Get-WinEvent -FilterHashtable @{
    LogName   = 'System'
    Id        = 41, 1074, 6008
    StartTime = (Get-Date).AddDays(-7)
} | Select-Object TimeCreated, Id, ProviderName, Message | Format-List
```

`-FilterHashtable` asks the event log service to filter before sending the events, which is much faster than reading the whole log and filtering with `Where-Object`. When no event matches, `Get-WinEvent` returns the error `No events were found that match the specified selection criteria`: it is an answer, not a failure of the command.

To list the logs that exist on the PC and how many events they hold:

```powershell
Get-WinEvent -ListLog * -ErrorAction SilentlyContinue |
    Where-Object RecordCount -gt 0 |
    Sort-Object LogName | Select-Object LogName, RecordCount
```

## Step 5 — Read the event's details

In Event Viewer, the **General** tab shows the message. The **Details** tab, in **XML View**, shows every field, including those that the message does not print (codes, file versions, process IDs).

In PowerShell, the same fields are in the XML of the event:

```powershell
$evt = Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 41 } -MaxEvents 1
([xml]$evt.ToXml()).Event.EventData.Data | Format-Table Name, '#text'
```

**Expected result:** a table of named fields. For example, a Kernel-Power 41 event has a `BugcheckCode` field: a value other than 0 means a blue screen (stop error) happened before the restart. The [common event IDs guide](COMMON-EVENT-IDS.md) lists what to read for the events a help desk meets most often.

## Step 6 — Put the evidence in the ticket

Paste the useful events as text (time, source, ID, message) rather than a screenshot of the whole window. When the next level needs the full log, export only the filtered part:

- **Event Viewer:** with the filter applied, **Save Filtered Log File As...**, format `.evtx`;
- **Command line**, for example the Critical and Error events of the System log (the target folder must already exist, `wevtutil` does not create it):

```cmd
wevtutil epl System C:\Temp\System-errors.evtx /q:"*[System[(Level=1 or Level=2)]]"
```

> [!NOTE]
> Event logs contain user names, computer names and sometimes addresses and file paths. Attach exports to the ticket only, never to an e-mail outside the organization or a public forum post.

## Automated check

[`Get-EventTimeline.ps1`](Get-EventTimeline.ps1) runs steps 1 to 5 in one command for the events of the [common event IDs guide](COMMON-EVENT-IDS.md): restarts, program crashes, services, disks, network and Windows Update. It also reads the [startups with a BitLocker recovery key](COMMON-EVENT-IDS.md#the-pc-asked-for-its-bitlocker-key), the BitLocker suspensions and the failed recovery key backups of the [runbook 19 companion guide](../19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.md#read-the-backup-events-on-the-pc). It needs no administrator rights, except for the sign-in events:

```powershell
.\Get-EventTimeline.ps1
.\Get-EventTimeline.ps1 -Start '2026-01-05 09:00' -End '2026-01-05 10:00' -OutputPath "$env:USERPROFILE\Desktop\events.txt"
# In a PowerShell run as administrator, with the sign-in events of the Security log
.\Get-EventTimeline.ps1 -Start (Get-Date).AddDays(-7) -IncludeSecurity
```

Without `-Start` and `-End`, the window is the last 24 hours. If the execution policy refuses the file, allow scripts for this window only: `Set-ExecutionPolicy -Scope Process RemoteSigned`. A copy downloaded with a browser stays blocked: read the script first, then run `Unblock-File .\Get-EventTimeline.ps1`.

| Part of the report | What it holds |
|---|---|
| **Timeline** | Every matching event in time order: time, log, source, ID, meaning, and the fields to read (stop code of event 41, process of event 1074, faulting module of event 1000, service name, DNS name, update title, account and status of a failed sign-in) |
| **Program crashes by program and module** | How many 1000 events for each program and faulting module |
| **Not read** | The queries that failed, and why, for example the Security log without administrator rights |
| **Findings** | What the events point to, and the guide or runbook to read next |

Each query names the source and the IDs together, so a 1001 crash report of the Application log is never shown as a blue screen. A window with no event is reported as an answer, not as an error. Without administrator rights, the script reports that the Security log was not read instead of reporting no failed sign-in (see [Troubleshooting](#troubleshooting)). It only reads the logs: it changes nothing and never clears a log. By default it reads at most 500 events per query (`-MaxEvents`), and says so when a query reaches this limit.

> [!NOTE]
> The report contains computer names, account names and file paths: attach it to the ticket, do not post it publicly. It covers the events of the guide only: for an event that is not in it, use steps 2 and 3.

---

## Verification

- [ ] The ticket names at least one event that matches the symptom in time: log, source, event ID, time and message
- [ ] For a restart: the events of the [restart table](COMMON-EVENT-IDS.md#restarts-and-shutdowns) around that time are listed
- [ ] Any export attached to the ticket covers only the needed log and time window

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `Get-WinEvent` returns `No events were found...` | The filter matches nothing: wrong log, ID or time window | Widen the window, check the log name with `-ListLog` |
| Access denied on the Security log | Reading the Security log needs administrator rights | Run the console or PowerShell as administrator, or escalate |
| `Get-WinEvent -FilterHashtable` on the Security log returns `No events were found...` | Without administrator rights, `-FilterHashtable` gives this answer instead of an access error (seen on Windows 11 with Windows PowerShell 5.1): it does not prove that there was no event | Run `Get-WinEvent -LogName Security -MaxEvents 1`: an `UnauthorizedAccessException` error confirms the missing rights. Run PowerShell as administrator and query again |
| Hundreds of Warnings, nothing obvious | Window too wide, or normal background warnings | Narrow to the minutes around the symptom, filter on Critical and Error first |
| The log is empty or starts recently | The log reached its maximum size and overwrote the oldest events, or it was cleared | Note it in the ticket; the log size is a policy setting for the administrators |
| The message says the description cannot be found | The software that wrote the event is not installed on the PC reading the export | Read the **Details** tab, or open the export on a PC with the same software |

## Rollback

Reading, filtering and exporting change nothing: there is nothing to undo.

> [!WARNING]
> Never use **Clear Log** to "clean up" a workstation. It deletes the evidence that the next technician or the security team may need, and clearing the Security log is itself recorded as an audit event (ID 1102), which is treated as a sign of tampering.

## Information to give when escalating

```text
User / device                 :
Time of the symptom           :
Event(s) found                : log / source / ID / time / message
Repeats? since when?          :
Export attached               : log, filter, time window
Actions already done          :
```

## Related work

- [Common event IDs for the help desk](COMMON-EVENT-IDS.md): restarts, crashes, services, disks, network and sign-ins
- [01 PC Boot Process, troubleshooting](../01-PC-Boot-Process-and-BIOS-UEFI/TROUBLESHOOTING.md): when the PC no longer starts at all
- [05 Active Directory User Management](../05-Active-Directory-User-Management/README.md): find the source of an account lockout
- [09 Wi-Fi Troubleshooting](../09-WiFi-Troubleshooting/WLAN-REPORT.md): the wireless report is built from the WLAN event log
- [16 DNS and DHCP Troubleshooting](../16-DNS-and-DHCP-Troubleshooting/README.md): DHCP client and DNS client events

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Previous: 17 VLAN and Trunk Troubleshooting (Cisco IOS)](../17-VLAN-and-Trunk-Troubleshooting/README.md) · [Contents](../README.md#runbooks) · [Next: 19 BitLocker Recovery Procedure →](../19-BitLocker-Recovery/README.md)
