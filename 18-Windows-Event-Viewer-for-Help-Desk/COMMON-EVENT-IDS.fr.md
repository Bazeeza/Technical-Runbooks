# ID d'événements courants pour le soutien technique

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](COMMON-EVENT-IDS.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](COMMON-EVENT-IDS.md)

![Level](https://img.shields.io/badge/Level-Beginner%20to%20Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Windows%20Server-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Les ID d'événements qui se cachent derrière les symptômes que le soutien technique entend chaque semaine, regroupés par symptôme, avec le champ à lire pour chacun. |
| **Émetteur** | **bazeeza** |
| **Message** | Passer de « le PC a redémarré », « le programme se ferme », « je ne peux pas ouvrir de session » aux quelques événements qui prouvent ce qui s'est passé, et savoir lesquels sont normaux. |
| **Récepteur** | Techniciens du soutien technique, étudiants en TI. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Observateur d'événements, PowerShell `Get-WinEvent` |
| **Référence** | [Microsoft: Event ID 41, the system has rebooted without cleanly shutting down first](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/event-id-41-restart) · [4624: An account was successfully logged on](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4624) · [4625: An account failed to log on](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4625) · [4740: A user account was locked out](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4740) · [Get-WinEvent](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent) |

---

> [!NOTE]
> **Points clés**
>
> - Un ID d'événement seul est ambigu : le même numéro peut appartenir à deux sources avec deux significations ; il faut donc toujours vérifier aussi la source.
> - Pour un redémarrage, lire le journal System dans l'ordre chronologique : 1074 avant le redémarrage signifie que quelqu'un ou quelque chose l'a demandé, 41 et 6008 sans 1074 signifient que le redémarrage n'était pas planifié.
> - Seul `BugCheck` 1001 dans le journal System est un écran bleu : un `Windows Error Reporting` 1001 dans le journal Application est un rapport de plantage d'application.
> - Pour un plantage de programme, lire le module défaillant de l'événement 1000 : il indique si c'est le programme lui-même, un complément ou un pilote qui a échoué.
> - De nombreux événements 4625 pour de nombreux noms de comptes différents, ou provenant d'une source inconnue, ne sont pas normaux : copier les événements dans le billet et faire une escalade à l'équipe de sécurité.
> - Vérifier que l'événement cité dans le billet correspond au symptôme dans le temps et par sa signification, et que sa source est nommée avec son ID.

## Objectif

Le [runbook de l'Observateur d'événements](README.fr.md) explique comment trouver et filtrer les événements. Cette page indique **quels** événements chercher. Chaque tableau donne le journal, la source, l'ID d'événement et ce qu'il signifie pour le problème de l'utilisateur. Un ID d'événement seul est ambigu : le même numéro peut appartenir à deux sources avec deux significations ; il faut donc toujours vérifier aussi la source.

## Prérequis

- [ ] L'heure du symptôme et le journal à consulter (voir l'[étape 1 du runbook](README.fr.md#étape-1--définir-la-plage-horaire))
- [ ] Des droits d'administrateur pour les [événements d'ouverture de session](#ouvertures-de-session-et-comptes) du journal Security

---

## Redémarrages et arrêts

La réponse à « le PC a redémarré tout seul » se trouve dans le journal System. Lire les événements dans l'ordre chronologique autour du redémarrage :

| Source | ID | Niveau | Signification |
|---|---|---|---|
| `Microsoft-Windows-Kernel-Power` | 41 | Critical | Le système a redémarré **sans** arrêt propre : un blocage, un plantage, une coupure de courant ou le bouton d'alimentation maintenu enfoncé |
| `EventLog` | 6008 | Error | Au démarrage, Windows note que l'arrêt précédent était inattendu, avec son heure |
| `Microsoft-Windows-WER-SystemErrorReporting` (`BugCheck`) | 1001 | Error | L'ordinateur a redémarré après un écran bleu : le message donne le code d'arrêt et le fichier de vidage |
| `User32` | 1074 | Information | Un redémarrage ou un arrêt **planifié** : le message nomme le processus ou l'utilisateur qui l'a demandé, et la raison |
| `Microsoft-Windows-Kernel-General` | 13 / 12 | Information | Le système d'exploitation s'arrête / a démarré |
| `EventLog` | 6006 / 6005 | Information | Le service des journaux d'événements s'est arrêté (arrêt propre) / a démarré (démarrage) |

Comment lire le résultat :

- **1074 avant le redémarrage** : quelqu'un ou quelque chose l'a demandé. Le nom du processus montre souvent Windows Update ou un agent de gestion : c'est une question de stratégie, pas une panne.
- **41 et 6008, sans 1074** : le redémarrage n'était pas planifié. Dans les détails de l'événement 41, un `BugcheckCode` autre que 0 signale un écran bleu, également indiqué par un événement `BugCheck` 1001. Un `BugcheckCode` de 0 oriente vers un blocage, un problème d'alimentation ou une mise hors tension forcée ; l'article de Microsoft sur l'Event ID 41 explique comment les distinguer.
- **`PowerButtonTimestamp`**, dans les mêmes détails : selon cet article, une valeur autre que 0 veut dire que le PC a été redémarré en maintenant le bouton d'alimentation enfoncé. Une valeur de 0 peut vouloir dire que le courant a été coupé sur un PC qui ne répondait plus, ou un problème d'alimentation. Demander à l'utilisateur s'il a maintenu le bouton enfoncé, et inscrire la réponse dans le billet.

La même lecture sous forme d'arbre de décision :

```mermaid
flowchart TD
    A["Le PC a redémarré tout seul"] --> B{"1074 avant le redémarrage ?"}
    B -->|Oui| C["Redémarrage planifié : le message nomme<br/>le processus ou l'utilisateur"]
    C --> C1["Question de stratégie, pas une panne"]
    B -->|"Non : 41 et 6008"| D{"BugcheckCode dans<br/>les détails de l'événement 41 ?"}
    D -->|"Autre que 0"| E["Écran bleu, également indiqué<br/>par un événement BugCheck 1001"]
    D -->|"0"| F["Blocage, problème d'alimentation<br/>ou mise hors tension forcée"]
    F --> G["Article de Microsoft sur l'Event ID 41<br/>pour les distinguer"]
```

```powershell
Get-WinEvent -FilterHashtable @{
    LogName   = 'System'
    Id        = 41, 1001, 1074, 6008
    StartTime = (Get-Date).AddDays(-7)
} | Select-Object TimeCreated, Id, ProviderName, Message | Format-List
```

Le filtre sur la source est important ici : dans le journal **Application**, `Windows Error Reporting` écrit aussi des événements d'ID 1001, qui sont des rapports de plantage d'application, pas des écrans bleus.

### Le PC a demandé sa clé BitLocker

Après un démarrage avec la clé de récupération, le journal System indique quelle clé a été utilisée et pourquoi, avec la source `Microsoft-Windows-BitLocker-Driver` :

| ID | Niveau | Signification |
|---|---|---|
| 24652 / 24654 | Warning | Windows a démarré avec un mot de passe de récupération / un fichier de clé de récupération : le message donne l'ID du protecteur |
| 24635 | Error | Les mesures de démarrage du TPM ne correspondaient pas |
| 24637 | Error | Une application de démarrage a changé |
| 24657 / 24658 | Error | Secure Boot était désactivé / sa configuration a changé de façon inattendue |

Le [guide des causes de récupération](../19-BitLocker-Recovery/RECOVERY-CAUSES.fr.md) du runbook 19 donne la liste complète et ce qu'il faut faire pour chaque raison.

## Plantages et blocages de programmes

Journal Application :

| Source | ID | Niveau | Ce qu'il faut lire |
|---|---|---|---|
| `Application Error` | 1000 | Error | **Faulting application name**, **Faulting module name** et **Exception code** : le module indique si c'est le programme lui-même, un complément ou un pilote qui a échoué |
| `Application Hang` | 1002 | Error | Le programme a cessé de répondre et a été fermé |
| `Windows Error Reporting` | 1001 | Information | Le rapport de plantage envoyé après un événement 1000 ou 1002, avec le même nom de programme |

Plusieurs événements 1000 pour Outlook avec le même module tiers désignent un complément : démarrer Outlook en mode sans échec pour le confirmer ([guide des profils Outlook](../15-Microsoft-365-Outlook-Basics/OUTLOOK-PROFILE-AND-CACHE.fr.md)).

## Services

Journal System, source `Service Control Manager` :

| ID | Niveau | Signification |
|---|---|---|
| 7000 | Error | Un service n'a pas pu démarrer : le message donne le service et l'erreur |
| 7009 | Error | Un service n'a pas répondu à temps pendant son démarrage |
| 7031 | Error | Un service s'est arrêté de façon inattendue, et Windows a appliqué son action de récupération (redémarrage) |
| 7034 | Error | Un service s'est arrêté de façon inattendue |
| 7036 | Information | Un service est passé à l'état en cours d'exécution ou arrêté : normal, utile pour dater l'arrêt du spouleur d'impression ou d'un autre service |

Pour un problème d'impression, filtrer sur 7031, 7034 et 7036 avec les mots *Print Spooler* dans le message, puis continuer avec le [runbook 06](../06-Printer-Troubleshooting/README.fr.md).

La même chose dans PowerShell, avec la source dans le filtre. Le message contient le nom affiché du service, qui change avec la langue de Windows : la commande le lit d'abord sur le PC.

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
> Sans `ProviderName`, le filtre peut renvoyer des événements d'un autre composant. Sur un PC sous Windows 11, les 16 événements 7036 du journal System sur 30 jours venaient tous d'un pilote réseau (`VfpExt`), aucun du `Service Control Manager`.

## Disques et système de fichiers

Journal System. Ces événements annoncent un disque défaillant **avant** qu'il ne tombe complètement en panne : faire une escalade et prévoir une sauvegarde tout de suite ([runbook 13](../13-Backup-and-Restore/README.fr.md)).

| Source | ID | Niveau | Signification |
|---|---|---|---|
| `disk` | 7 | Error | Le périphérique a un bloc défectueux |
| `disk` | 51 | Warning | Une erreur a été détectée sur le périphérique pendant une opération de pagination |
| `disk` | 153 | Warning | Une opération d'entrée/sortie a été relancée |

Plusieurs de ces événements en quelques jours, sur le même numéro de disque, constituent un avertissement matériel. Vérifier l'état du disque avec `Get-DiskHealth` du module Helpdesk Toolkit (ce n'est pas une commande intégrée à Windows), comme le décrit le [guide de dépannage « le PC ne démarre pas »](../01-PC-Boot-Process-and-BIOS-UEFI/TROUBLESHOOTING.fr.md).

## Réseau

| Journal | Source | ID | Signification |
|---|---|---|---|
| System | `Tcpip` | 4199 | Conflit d'adresses IP : un autre appareil répond pour l'adresse du PC, avec son adresse MAC ([runbook 16](../16-DNS-and-DHCP-Troubleshooting/README.fr.md)) |
| System | `Microsoft-Windows-DNS-Client` | 1014 | Un nom n'a pas pu être résolu à temps par les serveurs DNS configurés ([runbook 16, étape 5](../16-DNS-and-DHCP-Troubleshooting/README.fr.md#étape-5--tester-la-résolution-puis-comparer-les-serveurs)) |
| `Microsoft-Windows-WLAN-AutoConfig/Operational` | `WLAN-AutoConfig` | 8001 / 8003 | Connexion à / déconnexion d'un réseau sans fil : l'événement de déconnexion donne une raison ([rapport de réseau sans fil](../09-WiFi-Troubleshooting/WLAN-REPORT.fr.md)) |
| `Microsoft-Windows-WLAN-AutoConfig/Operational` | `WLAN-AutoConfig` | 8002 | La connexion à un réseau sans fil a échoué : lire **Failure Reason** et **RSSI** dans le message ([runbook 09](../09-WiFi-Troubleshooting/README.fr.md)) |
| `Microsoft-Windows-Dhcp-Client/Admin` | `Microsoft-Windows-Dhcp-Client` | 1001 / 1002 / 1003 | Aucune adresse reçue / bail refusé par le serveur / bail non renouvelé ([runbook 16, étape 2](../16-DNS-and-DHCP-Troubleshooting/README.fr.md#étape-2--demander-un-nouveau-bail)) |
| System | `Microsoft-Windows-WindowsUpdateClient` | 19 / 20 | Une mise à jour s'est installée correctement / n'a pas pu s'installer, avec son numéro KB |

## Ouvertures de session et comptes

Journal Security, droits d'administrateur nécessaires. Dans un domaine, les ouvertures de session qui échouent et les verrouillages sont aussi enregistrés sur les contrôleurs de domaine, et c'est là qu'on trouve la source d'un verrouillage ([runbook 05](../05-Active-Directory-User-Management/README.fr.md)).

| ID | Signification | Ce qu'il faut lire |
|---|---|---|
| 4624 | Un compte a ouvert une session avec succès | **Logon Type** : `2` au clavier, `3` depuis le réseau (dossier partagé), `10` Bureau à distance |
| 4625 | Une ouverture de session a échoué | **Logon Type**, **Status** et **Sub Status** : `0xC000006A` mauvais mot de passe, `0xC0000064` le nom d'utilisateur n'existe pas, `0xC0000234` compte verrouillé |
| 4740 | Un compte a été verrouillé | **Caller Computer Name** : l'appareil qui a envoyé les mauvais mots de passe, souvent un téléphone ou un ancien lecteur mappé avec un mot de passe enregistré |
| 4767 | Un compte a été déverrouillé | Qui l'a déverrouillé |
| 4723 / 4724 | Un utilisateur a changé son mot de passe / un administrateur l'a réinitialisé | Qui et quand, utile après une [première intervention en cas d'hameçonnage](../14-Phishing-Report-and-First-Response/FIRST-RESPONSE-CHECKLIST.fr.md) |
| 1102 | Le journal d'audit a été effacé | Qui l'a effacé : sur un poste de travail, le traiter comme un événement de sécurité et faire une escalade |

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
> Lancer cette commande dans un PowerShell **en tant qu'administrateur**. Sans ces droits, `-FilterHashtable` répond `No events were found...` au lieu d'une erreur d'accès (constaté sous Windows 11 avec Windows PowerShell 5.1). Un technicien pourrait alors écrire dans le billet qu'il n'y a eu aucun échec. En cas de doute, `Get-WinEvent -LogName Security -MaxEvents 1` donne une vraie erreur `UnauthorizedAccessException` quand les droits manquent.

> [!NOTE]
> Quelques événements 4625 pour un utilisateur qui a mal tapé son mot de passe, c'est normal. De nombreux événements 4625 pour de nombreux noms de comptes différents, ou provenant d'une source inconnue, ne le sont pas : copier les événements dans le billet et faire une escalade à l'équipe de sécurité sans communiquer avec les titulaires des comptes concernés.

## Un ID absent de ces tableaux

La plupart des composants de Windows publient la liste de leurs événements. Interroger le PC lui-même avant de chercher sur le Web :

```powershell
(Get-WinEvent -ListProvider 'Microsoft-Windows-Dhcp-Client').Events |
    Where-Object Id -in 1001, 1002, 1003 |
    Format-List Id, @{ Name = 'Level'; Expression = { $_.Level.DisplayName } }, Description
```

Remplacer le nom du fournisseur par la **Source** de l'événement, telle que l'affiche `ProviderName` dans `Get-WinEvent`. Dans la description, `%1`, `%2`... sont les endroits où l'événement écrit ses valeurs.

> [!NOTE]
> Les sources plus anciennes, comme `EventLog` et `disk`, ne publient pas leurs définitions : une réponse vide ne veut pas dire que l'ID est erroné. Lire le message de l'événement, puis la documentation du fournisseur.
>
> Leurs textes sont tout de même sur le PC, dans le fichier de messages que le Registre indique pour chaque source : l'Observateur d'événements lit la description de ces événements dans ce fichier. Pour le trouver :
>
> ```powershell
> Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\EventLog\System\disk' -Name EventMessageFile
> ```
>
> Pour `disk`, le fichier est `IoLogMsg.dll` ; pour `Tcpip`, `netevent.dll`.

---

## Vérification

- [ ] L'événement cité dans le billet correspond au symptôme dans le **temps** et par sa **signification**, et sa source est nommée avec son ID
- [ ] Pour un redémarrage, le billet indique s'il était planifié (1074) ou non (41, 6008), et donne le code d'arrêt quand il y en a un
- [ ] Pour un plantage, le billet donne l'application défaillante et le module défaillant

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Événement 41 chaque fois que l'utilisateur éteint le PC, sans autre symptôme | L'arrêt ne se termine pas et le PC est éteint avec son bouton d'alimentation | Lire les détails de l'événement et l'article de Microsoft sur l'Event ID 41 avant de remplacer du matériel |
| Un événement 1001, mais aucun écran bleu signalé | Un `Windows Error Reporting` 1001 dans le journal Application : un rapport de plantage d'application | Vérifier la source : seul `BugCheck` 1001 dans le journal System est un écran bleu |
| Aucun événement 4625 sur le PC, et pourtant le compte se verrouille | Les échecs se produisent sur un autre appareil ou sur le contrôleur de domaine | Lire l'événement 4740 sur les contrôleurs de domaine pour trouver le **Caller Computer Name** |
| Événements WLAN absents | Le journal Wi-Fi se trouve sous *Applications and Services Logs*, pas dans System | Ouvrir `Microsoft-Windows-WLAN-AutoConfig/Operational` |

## Retour arrière

Cette page ne fait que lire les journaux : il n'y a rien à annuler.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 18 : L'Observateur d'événements de Windows pour le soutien technique](README.fr.md) · [Sommaire](../README.fr.md#runbooks)
