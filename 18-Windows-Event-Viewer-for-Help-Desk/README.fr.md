# L'Observateur d'événements de Windows pour le soutien technique

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner-3fe0a0?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Windows%20Server-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Trouver, dans les journaux d'événements de Windows, les événements qui expliquent ce que signale un utilisateur : un plantage, un redémarrage, une ouverture de session qui échoue, un service qui s'est arrêté. |
| **Émetteur** | **bazeeza** |
| **Message** | Partir de l'heure du symptôme, filtrer le bon journal par niveau et par ID d'événement, lire les détails de l'événement et joindre au billet seulement les événements utiles. |
| **Récepteur** | Techniciens du soutien technique, étudiants en TI. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Observateur d'événements (`eventvwr.msc`), PowerShell `Get-WinEvent`, `wevtutil` |
| **Référence** | [Get-WinEvent](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent) · [Creating Get-WinEvent queries with FilterHashtable](https://learn.microsoft.com/en-us/powershell/scripting/samples/creating-get-winevent-queries-with-filterhashtable) · [StandardEventLevel](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.eventing.reader.standardeventlevel) · [wevtutil](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/wevtutil) |

---

> [!NOTE]
> **Points clés**
>
> - Partir de l'heure du symptôme et la transformer en plage horaire, sinon l'événement utile se perd dans le bruit.
> - Consulter d'abord **Custom Views → Administrative Events**, puis filtrer un journal par niveau et par ID d'événement, ou utiliser `Get-WinEvent -FilterHashtable` depuis un terminal.
> - Toujours noter la source et l'ID d'événement ensemble, car le même ID peut vouloir dire deux choses différentes pour deux sources différentes.
> - Lire l'onglet **Details** en affichage XML pour les champs que le message n'affiche pas, comme `BugcheckCode` sur un événement Kernel-Power 41.
> - Coller les événements utiles sous forme de texte dans le billet et exporter seulement le journal filtré, joint au billet seulement, jamais à un courriel externe ni à un forum public.
> - Ne jamais utiliser **Clear Log** : cela supprime les preuves, et l'effacement du journal Security est lui-même enregistré comme l'événement d'audit 1102.

## Objectif

Les utilisateurs décrivent ce qu'ils ont vu (« le PC a redémarré tout seul », « Outlook se ferme »), pas ce qui s'est passé. Windows écrit ce qui s'est passé dans ses journaux d'événements, avec l'heure exacte, le composant et souvent la cause. Un technicien capable de passer de la phrase de l'utilisateur au bon événement en quelques minutes transforme un billet vague en billet précis. Ce runbook ne fait que **lire** les journaux : il ne change rien sur le poste de travail.

## Prérequis

- [ ] Un accès au poste de travail (sur place ou par [soutien à distance](../07-Remote-Support/README.fr.md))
- [ ] L'**heure** du symptôme, la plus précise possible, et s'il s'est produit une seule fois ou s'il se répète
- [ ] Des droits d'administrateur seulement pour le journal **Security** : un utilisateur standard peut lire les journaux Application et System

---

## Contenu d'un événement

| Champ | Signification |
|---|---|
| **Log** | L'endroit où l'événement est écrit : **Application** (programmes), **System** (Windows, pilotes, services), **Security** (ouvertures de session et audit, administrateurs seulement), et les nombreux journaux sous *Applications and Services Logs* (Journaux des applications et des services) : Wi-Fi, impression, client DHCP... |
| **Level** | Critical (Critique), Error (Erreur), Warning (Avertissement), Information ou Verbose (Commentaires) |
| **Date and Time** | Heure locale du PC, à la seconde près |
| **Source** (fournisseur) | Le composant qui a écrit l'événement, par exemple `Kernel-Power` ou `Application Error` |
| **Event ID** | Un numéro qui veut toujours dire la même chose pour une source donnée : la clé à rechercher |
| **Task Category** / **Keywords** | Classement supplémentaire ; dans le journal Security, `Audit Success` ou `Audit Failure` |
| **General** / **Details** | Le message en texte clair, et le même événement sous forme de données structurées (XML) avec tous ses champs |

Le même ID d'événement peut vouloir dire deux choses différentes pour deux sources différentes : toujours noter **la source et l'ID ensemble**.

| Niveau | Numéro utilisé dans les filtres |
|---|---|
| Critical (Critique) | 1 |
| Error (Erreur) | 2 |
| Warning (Avertissement) | 3 |
| Information | 4 |
| Verbose (Commentaires) | 5 |

La procédure resserre la recherche à chaque étape, de tous les journaux jusqu'aux quelques événements qui vont dans le billet :

```mermaid
flowchart LR
    T[Étape 1<br/>plage horaire] --> A[Étape 2<br/>Administrative Events]
    A --> F[Étape 3<br/>filtrer un journal]
    F --> P[Étape 4<br/>Get-WinEvent]
    P --> D[Étape 5<br/>détails de l'événement]
    D --> E[Étape 6<br/>exportation filtrée<br/>dans le billet]
```

L'étape 4 fait le travail des étapes 2 et 3 depuis un terminal : c'est plus rapide dans une session à distance, et son texte peut être collé dans le billet.

## Étape 1 — Définir la plage horaire

Demander quand le problème s'est produit et transformer la réponse en plage horaire : « ce matin vers 9 h 30 » devient de 9 h à 10 h aujourd'hui. La plupart des journaux contiennent des milliers d'événements ; sans plage horaire, l'événement utile se perd dans le bruit. Un Warning qui apparaît chaque jour à la même heure sur tous les PC est rarement la cause d'un problème qui a commencé hier.

## Étape 2 — Consulter d'abord les événements d'administration

```cmd
eventvwr.msc
```

Dans l'Observateur d'événements, ouvrir **Custom Views → Administrative Events** (Affichages personnalisés → Événements d'administration). Cette vue intégrée rassemble dans une seule liste les événements Critical, Error et Warning de tous les journaux d'administration. Trier par **Date and Time** et aller à la plage horaire de l'étape 1.

**Résultat attendu :** une courte liste d'événements Critical et Error autour de l'heure du symptôme, chacun avec sa source et son ID d'événement.

## Étape 3 — Filtrer un journal

Quand le domaine est connu (un redémarrage : **System** ; le plantage d'un programme : **Application**), sélectionner le journal, puis **Filter Current Log...** (Filtrer le journal actuel) dans le volet de droite :

| Champ du filtre | Utilisation |
|---|---|
| **Logged** | La plage horaire, ou une plage personnalisée |
| **Event level** | Critical et Error d'abord, puis Warning |
| **Event sources** | Un seul composant, par exemple `Kernel-Power` |
| **Includes/Excludes Event IDs** | Un ou plusieurs ID séparés par des virgules, par exemple `41,1074,6008` |

Le filtre ne modifie pas le journal. Enregistrer un filtre souvent utilisé avec **Create Custom View...** (Créer un affichage personnalisé) : il apparaît ensuite sous *Custom Views* sur ce PC.

## Étape 4 — Faire la même chose avec PowerShell

`Get-WinEvent` lit les mêmes journaux depuis un terminal, ce qui est plus rapide dans une session à distance et donne du texte à coller dans le billet :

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

`-FilterHashtable` demande au service des journaux d'événements de filtrer avant d'envoyer les événements, ce qui est beaucoup plus rapide que de lire tout le journal et de filtrer avec `Where-Object`. Quand aucun événement ne correspond, `Get-WinEvent` renvoie l'erreur `No events were found that match the specified selection criteria` : c'est une réponse, pas un échec de la commande.

Pour lister les journaux présents sur le PC et le nombre d'événements qu'ils contiennent :

```powershell
Get-WinEvent -ListLog * -ErrorAction SilentlyContinue |
    Where-Object RecordCount -gt 0 |
    Sort-Object LogName | Select-Object LogName, RecordCount
```

## Étape 5 — Lire les détails de l'événement

Dans l'Observateur d'événements, l'onglet **General** (Général) affiche le message. L'onglet **Details** (Détails), en **XML View** (Affichage XML), affiche tous les champs, y compris ceux que le message n'affiche pas (codes, versions de fichiers, ID de processus).

Dans PowerShell, les mêmes champs se trouvent dans le XML de l'événement :

```powershell
$evt = Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 41 } -MaxEvents 1
([xml]$evt.ToXml()).Event.EventData.Data | Format-Table Name, '#text'
```

**Résultat attendu :** un tableau de champs nommés. Par exemple, un événement Kernel-Power 41 a un champ `BugcheckCode` : une valeur autre que 0 veut dire qu'un écran bleu (erreur d'arrêt) s'est produit avant le redémarrage. Le [guide des ID d'événements courants](COMMON-EVENT-IDS.fr.md) indique ce qu'il faut lire pour les événements que le soutien technique rencontre le plus souvent.

## Étape 6 — Joindre les preuves au billet

Coller les événements utiles sous forme de texte (heure, source, ID, message) plutôt qu'une capture d'écran de toute la fenêtre. Quand le niveau suivant a besoin du journal complet, exporter seulement la partie filtrée :

- **Observateur d'événements :** avec le filtre appliqué, **Save Filtered Log File As...** (Enregistrer le fichier journal filtré sous), format `.evtx` ;
- **Ligne de commande**, par exemple les événements Critical et Error du journal System (le dossier de destination doit déjà exister, `wevtutil` ne le crée pas) :

```cmd
wevtutil epl System C:\Temp\System-errors.evtx /q:"*[System[(Level=1 or Level=2)]]"
```

> [!NOTE]
> Les journaux d'événements contiennent des noms d'utilisateurs, des noms d'ordinateurs et parfois des adresses et des chemins de fichiers. Joindre les exportations au billet seulement, jamais à un courriel envoyé à l'extérieur de l'organisation ni à un message sur un forum public.

## Vérification automatisée

[`Get-EventTimeline.ps1`](Get-EventTimeline.ps1) lance en une seule commande les étapes 1 à 5 pour les événements du [guide des ID d'événements courants](COMMON-EVENT-IDS.fr.md) : redémarrages, plantages de programmes, services, disques, réseau et Windows Update. Il lit aussi les [démarrages avec une clé de récupération BitLocker](COMMON-EVENT-IDS.fr.md#le-pc-a-demandé-sa-clé-bitlocker), les suspensions de BitLocker et les sauvegardes de clé de récupération en échec du [guide complémentaire du runbook 19](../19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.fr.md#lire-les-événements-de-sauvegarde-sur-le-pc). Il n'a pas besoin de droits d'administrateur, sauf pour les événements d'ouverture de session :

```powershell
.\Get-EventTimeline.ps1
.\Get-EventTimeline.ps1 -Start '2026-01-05 09:00' -End '2026-01-05 10:00' -OutputPath "$env:USERPROFILE\Desktop\events.txt"
# In a PowerShell run as administrator, with the sign-in events of the Security log
.\Get-EventTimeline.ps1 -Start (Get-Date).AddDays(-7) -IncludeSecurity
```

Sans `-Start` ni `-End`, la plage couvre les dernières 24 heures. Si la stratégie d'exécution refuse le fichier, autoriser les scripts pour cette fenêtre seulement : `Set-ExecutionPolicy -Scope Process RemoteSigned`. Une copie téléchargée avec un navigateur reste bloquée : lire d'abord le script, puis lancer `Unblock-File .\Get-EventTimeline.ps1`.

| Partie du rapport | Contenu |
|---|---|
| **Timeline** | Chaque événement trouvé, dans l'ordre chronologique : heure, journal, source, ID, signification, et les champs à lire (code d'arrêt de l'événement 41, processus de l'événement 1074, module en défaut de l'événement 1000, nom du service, nom DNS, titre de la mise à jour, compte et statut d'une ouverture de session qui a échoué) |
| **Program crashes by program and module** | Le nombre d'événements 1000 pour chaque programme et chaque module en défaut |
| **Not read** | Les requêtes qui ont échoué, et pourquoi, par exemple le journal Security sans droits d'administrateur |
| **Findings** | Ce que les événements indiquent, et le guide ou le runbook à lire ensuite |

Chaque requête nomme la source et les ID ensemble : un rapport de plantage 1001 du journal Application n'est donc jamais présenté comme un écran bleu. Une plage sans événement est présentée comme une réponse, pas comme une erreur. Sans droits d'administrateur, le script indique que le journal Security n'a pas été lu, au lieu d'annoncer qu'aucune ouverture de session n'a échoué (voir [Dépannage](#dépannage)). Il ne fait que lire les journaux : il ne change rien et n'efface jamais un journal. Par défaut, il lit au plus 500 événements par requête (`-MaxEvents`), et le signale quand une requête atteint cette limite.

> [!NOTE]
> Le rapport contient des noms d'ordinateurs, des noms de comptes et des chemins de fichiers : le joindre au billet, ne pas le publier. Il ne couvre que les événements du guide : pour un événement qui n'y figure pas, utiliser les étapes 2 et 3.

---

## Vérification

- [ ] Le billet nomme au moins un événement qui correspond au symptôme dans le temps : journal, source, ID d'événement, heure et message
- [ ] Pour un redémarrage : les événements du [tableau des redémarrages](COMMON-EVENT-IDS.fr.md#redémarrages-et-arrêts) autour de cette heure sont listés
- [ ] Toute exportation jointe au billet couvre seulement le journal et la plage horaire nécessaires

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| `Get-WinEvent` renvoie `No events were found...` | Le filtre ne correspond à rien : mauvais journal, mauvais ID ou mauvaise plage horaire | Élargir la plage, vérifier le nom du journal avec `-ListLog` |
| Accès refusé au journal Security | La lecture du journal Security exige des droits d'administrateur | Lancer la console ou PowerShell en tant qu'administrateur, ou faire une escalade |
| `Get-WinEvent -FilterHashtable` sur le journal Security renvoie `No events were found...` | Sans droits d'administrateur, `-FilterHashtable` donne cette réponse au lieu d'une erreur d'accès (constaté sous Windows 11 avec Windows PowerShell 5.1) : elle ne prouve pas qu'il n'y a eu aucun événement | Lancer `Get-WinEvent -LogName Security -MaxEvents 1` : une erreur `UnauthorizedAccessException` confirme le manque de droits. Lancer PowerShell en tant qu'administrateur et refaire la requête |
| Des centaines de Warning, rien d'évident | Plage trop large, ou avertissements de fond normaux | Réduire aux minutes qui entourent le symptôme, filtrer d'abord sur Critical et Error |
| Le journal est vide ou commence depuis peu | Le journal a atteint sa taille maximale et a écrasé les événements les plus anciens, ou il a été effacé | Le noter dans le billet ; la taille du journal est un paramètre de stratégie qui relève des administrateurs |
| Le message indique que la description est introuvable | Le logiciel qui a écrit l'événement n'est pas installé sur le PC qui lit l'exportation | Lire l'onglet **Details**, ou ouvrir l'exportation sur un PC où le même logiciel est installé |

## Retour arrière

Lire, filtrer et exporter ne change rien : il n'y a rien à annuler.

> [!WARNING]
> Ne jamais utiliser **Clear Log** (Effacer le journal) pour « nettoyer » un poste de travail. Cela supprime les preuves dont le technicien suivant ou l'équipe de sécurité peut avoir besoin, et l'effacement du journal Security est lui-même enregistré comme un événement d'audit (ID 1102), considéré comme un signe de falsification.

## Informations à fournir lors d'une escalade

```text
Utilisateur / appareil        :
Heure du symptôme             :
Événement(s) trouvé(s)        : journal / source / ID / heure / message
Se répète ? depuis quand ?    :
Exportation jointe            : journal, filtre, plage horaire
Actions déjà faites           :
```

## Travaux liés

- [ID d'événements courants pour le soutien technique](COMMON-EVENT-IDS.fr.md) : redémarrages, plantages, services, disques, réseau et ouvertures de session
- [01 Dépannage : le PC ne démarre pas](../01-PC-Boot-Process-and-BIOS-UEFI/TROUBLESHOOTING.fr.md) : quand le PC ne démarre plus du tout
- [05 Gestion des comptes d'utilisateurs Active Directory](../05-Active-Directory-User-Management/README.fr.md) : trouver la source d'un verrouillage de compte
- [09 Lire le rapport de réseau sans fil de Windows](../09-WiFi-Troubleshooting/WLAN-REPORT.fr.md) : le rapport sans fil est construit à partir du journal d'événements WLAN
- [16 Dépannage DNS et DHCP](../16-DNS-and-DHCP-Troubleshooting/README.fr.md) : événements du client DHCP et du client DNS

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Précédent : 17 Dépannage des VLAN et des liaisons trunk (Cisco IOS)](../17-VLAN-and-Trunk-Troubleshooting/README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Suivant : 19 Procédure de récupération BitLocker →](../19-BitLocker-Recovery/README.fr.md)
