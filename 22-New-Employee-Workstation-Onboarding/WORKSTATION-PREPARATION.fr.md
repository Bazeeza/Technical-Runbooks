# Préparer le poste de travail : Autopilot, PC réutilisé, LAPS et contrôle avant la remise

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](WORKSTATION-PREPARATION.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](WORKSTATION-PREPARATION.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-15%E2%80%9330%20min%20plus%20the%20installation-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Intune%20%7C%20Entra%20ID%20%7C%20AD-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | L'étape 4 du runbook 22 en détail : choisir comment préparer le PC, vérifier un appareil Autopilot, réutiliser le PC d'un ancien employé, vérifier le mot de passe de l'administrateur local et l'état final. |
| **Émetteur** | **bazeeza** |
| **Message** | Choisir d'abord la méthode de préparation, prouver qu'un appareil Autopilot a son profil avant la première journée, ne jamais remettre le profil d'une autre personne, et vérifier le PC avec la même liste chaque fois. |
| **Récepteur** | Techniciens du soutien technique et techniciens terrain qui préparent des postes de travail, étudiants en TI. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Windows PowerShell 5.1, module LAPS · le nom d'ordinateur `MTL-LT-0042` est un exemple fictif |
| **Référence** | [Microsoft Learn: Windows Autopilot registration overview](https://learn.microsoft.com/en-us/autopilot/registration-overview) · [Microsoft Learn: Add devices to Windows Autopilot](https://learn.microsoft.com/en-us/autopilot/add-devices) · [Microsoft Learn: Windows Autopilot profiles](https://learn.microsoft.com/en-us/autopilot/profiles) · [Microsoft Learn: Windows Autopilot requirements](https://learn.microsoft.com/en-us/autopilot/requirements) · [Microsoft Learn: Windows Autopilot Reset](https://learn.microsoft.com/en-us/autopilot/windows-autopilot-reset) · [Microsoft Learn: Windows LAPS overview](https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-overview) · [Microsoft Learn: Windows LAPS event log](https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-management-event-log) · [Microsoft Learn: Windows LAPS in Microsoft Entra ID](https://learn.microsoft.com/en-us/entra/identity/devices/howto-manage-local-admin-passwords) |

---

> [!NOTE]
> **Points clés**
>
> - Décider d'abord comment le PC est préparé : à la main sur l'établi, ou par Windows Autopilot à la première connexion.
> - Un appareil Autopilot est prêt quand son **Profile status** est **Assigned** et que sa **Date assigned** est remplie, pas quand il a seulement été importé.
> - Réinstaller ou réinitialiser le PC d'un ancien employé : Autopilot Reset supprime les fichiers personnels, les applications et les paramètres, mais ne prend pas en charge les appareils joints en mode hybride.
> - Un mot de passe d'administrateur local commun ouvre tous les PC à la fois : avec Windows LAPS, chaque PC a le sien, sauvegardé dans un annuaire.
> - Lancer `Get-WorkstationReadiness.ps1` en administrateur avant la remise, et corriger chaque ligne marquée `Fix`.

## Objectif

Un PC peut sembler prêt et échouer quand même le premier matin : un profil Autopilot jamais attribué, un PC joint en mode hybride qui ne peut pas être réinitialisé à distance, ou un disque qui n'est pas chiffré. Ce guide donne les vérifications qui trouvent ces cas sur l'établi. Il accompagne l'[étape 4 du runbook 22](README.fr.md#étape-4--préparer-le-poste-de-travail).

## Prérequis

- [ ] La demande d'accueil, avec l'équipement et les applications du rôle
- [ ] Une fenêtre d'administrateur sur le PC pour le contrôle final
- [ ] Pour Autopilot : l'accès au **centre d'administration Intune**, ou le nom de l'équipe qui y a accès
- [ ] Pour Windows LAPS : l'annuaire que l'organisation utilise, Active Directory ou Microsoft Entra ID

---

## Étape 1 — Choisir la méthode de préparation

```mermaid
flowchart TD
    A[Quel PC ?] -->|neuf, organisation sans Autopilot| B[Installation propre<br/>runbook 02]
    A -->|neuf, organisation avec Autopilot| C["Vérifier l'inscription<br/>et le profil, étape 2"]
    A -->|laissé par un ancien employé| D{Comment est-il joint ?}
    D -->|Microsoft Entra ID, géré par Intune| E[Autopilot Reset<br/>possible, étape 3]
    D -->|Active Directory ou hybride| F[Réinstallation<br/>ou effacement complet, étape 3]
    B --> G[LAPS et contrôle final,<br/>étapes 4 et 5]
    E --> G
    F --> G
    C --> H[Contrôle final après<br/>la première connexion]
```

Un PC Autopilot se configure à la première connexion de l'utilisateur : le contrôle final de l'étape 5 se fait donc **pendant** la séance du premier jour, pas sur l'établi.

**Résultat attendu :** une méthode est choisie et inscrite dans le billet.

## Étape 2 — Vérifier un appareil Autopilot

Dans le **centre d'administration Intune** : **Devices** › **Windows** › **Enrollment** › **Windows Autopilot** › **Devices**. Cherchez le numéro de série :

```powershell
(Get-CimInstance -ClassName Win32_BIOS).SerialNumber
```

| Ce que montre la liste | Signification | Que faire |
|---|---|---|
| Le numéro de série est absent | L'appareil n'est pas inscrit | Demander au fournisseur ou à l'équipe Intune de l'inscrire. Après une importation, sélectionner **Sync** et attendre plusieurs minutes |
| **Profile status** : `Unassigned` | Inscrit, mais aucun profil de déploiement ne le vise | Demander à l'équipe Intune d'ajouter l'appareil au groupe qui reçoit le profil |
| **Profile status** : `Assigning` | L'attribution est en cours | Attendre, puis actualiser. Microsoft ne donne pas de délai fixe |
| **Profile status** : `Assigned`, avec **Date assigned** remplie | Prêt | Ne pas démarrer le PC avant cet état |

**Quand les TI inscrivent elles-mêmes le PC.** Microsoft présente la collecte à la main de l'empreinte matérielle (hardware hash) comme une méthode pour les essais et les cas limités : normalement, c'est le fournisseur qui inscrit les appareils. Dans une fenêtre PowerShell d'administrateur sur le PC :

```powershell
# Allow scripts for this window only, then save the hardware hash to a CSV file
Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned
Install-Script -Name Get-WindowsAutopilotInfo
Get-WindowsAutopilotInfo -OutputFile AutopilotHWID.csv
```

Le commentaire signifie : autoriser les scripts pour cette fenêtre seulement, puis enregistrer l'empreinte matérielle dans un fichier CSV.

Sur un PC Windows 11 neuf qui affiche les premiers écrans de configuration, **Ctrl + Maj + D** ouvre la page de diagnostic : les journaux qu'on en exporte contiennent un fichier CSV avec l'empreinte.

> [!WARNING]
> Après le remplacement d'une carte mère, l'empreinte inscrite ne correspond plus au PC. Générez et téléversez-en une nouvelle avant de remettre le PC à un employé.

Quatre points à vérifier avant la première journée :

- **Licence.** L'utilisateur a besoin d'un abonnement qui comprend les services utilisés par Autopilot (Microsoft Entra ID P1 ou P2 et Intune, par exemple avec Microsoft 365 Business Premium, E3 ou E5), attribué à l'[étape 2 du runbook](README.fr.md#étape-2--créer-les-comptes-et-attribuer-la-licence).
- **Réseau.** Le PC doit résoudre les noms Internet et joindre les services sur les ports 80, 443 et 123 (UDP). Testez sur le réseau que l'employé utilisera, pas seulement sur l'établi.
- **Durée.** L'Enrollment Status Page (page d'état de l'inscription) montre l'installation des applications et des stratégies. Par défaut, elle signale une erreur après 60 minutes. Commencez tôt le premier matin.
- **Type de compte.** Le profil de déploiement décide si le premier utilisateur est **Administrator** ou **Standard** sur le PC. Pour un employé, la valeur attendue est **Standard**.

**Résultat attendu :** le numéro de série est dans la liste avec un profil attribué, et l'utilisateur a la licence.

## Étape 3 — Réutiliser le PC d'un ancien employé

1. Confirmez dans le billet de départ que les données de l'ancien employé ont été traitées comme le prévoit la procédure. C'est le dernier moment pour le faire.
2. Choisissez la méthode :

| Situation | Méthode | Résultat |
|---|---|---|
| Joint à Microsoft Entra ID et géré par Intune | **Autopilot Reset** : centre d'administration Intune › **Devices** › **All devices** › l'appareil › **Autopilot Reset** | Supprime les fichiers personnels, les applications et les paramètres. Garde la jonction à Entra, l'inscription à Intune et les informations du Wi-Fi. Le prochain utilisateur qui se connecte devient l'utilisateur principal |
| Joint en mode hybride | Effacement complet (wipe) depuis Intune, ou réinstallation | Autopilot Reset ne prend pas en charge les appareils joints en mode hybride |
| Active Directory seulement, ou non géré | [Runbook 02](../02-Windows-11-Clean-Installation/README.fr.md) | Installation propre |

3. Autopilot Reset a besoin de l'environnement de récupération Windows. Si la réinitialisation échoue, vérifiez-le sur le PC, en administrateur :

```powershell
reagentc.exe /info
# If the status is Disabled:
reagentc.exe /enable
```

Le commentaire signifie : si l'état est `Disabled` (désactivé).

4. Un PC qui **quitte** l'organisation (vendu, retourné au fournisseur) doit aussi être retiré d'Autopilot, sinon il demandera à son prochain propriétaire de se connecter à l'organisation. L'équipe Intune supprime l'appareil d'Intune d'abord, puis de **Windows Autopilot devices**, et sélectionne **Sync**.

**Résultat attendu :** il ne reste sur le PC aucun profil, fichier ni application de l'ancien employé.

## Étape 4 — Vérifier le mot de passe de l'administrateur local (Windows LAPS)

Si tous les PC ont le même mot de passe d'administrateur local, un seul mot de passe volé les ouvre tous. Windows LAPS donne à chaque PC son propre mot de passe, le change régulièrement et le sauvegarde dans l'annuaire. Il sauvegarde dans Active Directory **ou** dans Microsoft Entra ID, jamais dans les deux. Par défaut, il gère le compte d'administrateur local intégré, avec 14 caractères et un changement tous les 30 jours.

Sur le PC, en administrateur :

```powershell
# Apply the policy now instead of waiting for the hourly cycle
Invoke-LapsPolicyProcessing

# 10018: saved in Active Directory, 10029: saved in Microsoft Entra ID, 10005: the cycle failed
Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-LAPS/Operational'; Id = 10018, 10029, 10005 } -MaxEvents 5 |
    Format-Table TimeCreated, Id, Message -Wrap
```

Les commentaires signifient, dans l'ordre : appliquer la stratégie maintenant au lieu d'attendre le cycle, qui a lieu chaque heure ; 10018 : sauvegardé dans Active Directory, 10029 : sauvegardé dans Microsoft Entra ID, 10005 : le cycle a échoué.

Depuis le poste du technicien, prouvez que l'annuaire a le mot de passe **sans l'afficher** :

```powershell
# Active Directory: the dates are enough, do not add -AsPlainText
Get-LapsADPassword -Identity 'MTL-LT-0042' | Select-Object ComputerName, Account, PasswordUpdateTime, ExpirationTimestamp

# Microsoft Entra ID: without -IncludePasswords, only the dates are returned
Connect-MgGraph -Scopes 'Device.Read.All', 'DeviceLocalCredential.ReadBasic.All'
Get-LapsAADPassword -DeviceIds 'MTL-LT-0042'
```

Les commentaires signifient : pour Active Directory, les dates suffisent, n'ajoutez pas `-AsPlainText` ; pour Microsoft Entra ID, sans `-IncludePasswords`, seules les dates sont renvoyées.

Dans Microsoft Entra ID, un Helpdesk Administrator voit seulement les dates. Lire le mot de passe demande un rôle comme Cloud Device Administrator ou Intune Administrator.

> [!IMPORTANT]
> Quand un appareil est supprimé de Microsoft Entra ID, son mot de passe sauvegardé est perdu. Avant de supprimer un ancien objet appareil, assurez-vous que personne n'a plus besoin d'ouvrir ce PC.

Si le mot de passe a été lu ou utilisé sur l'établi, changez-le avant la remise : `Reset-LapsPassword`, sur le PC, en administrateur.

**Résultat attendu :** une date récente dans l'annuaire, ou une note dans le billet qui dit que l'organisation n'utilise pas Windows LAPS.

## Étape 5 — Lancer le contrôle final

[`Get-WorkstationReadiness.ps1`](Get-WorkstationReadiness.ps1) lit l'état du PC et ne change rien. Lancez-le en administrateur, après le dernier redémarrage :

```powershell
# Every check, with the naming rule of the site
.\Get-WorkstationReadiness.ps1 -NamePattern '^MTL-(LT|DT)-\d{4}$' | Format-Table -Wrap

# Only what is left to do
.\Get-WorkstationReadiness.ps1 -NamePattern '^MTL-(LT|DT)-\d{4}$' | Where-Object Status -ne 'OK'
```

Les commentaires signifient : toutes les vérifications, avec la règle de nommage du site ; seulement ce qui reste à faire.

Si la stratégie d'exécution refuse le fichier, autorisez les scripts pour cette fenêtre seulement : `Set-ExecutionPolicy -Scope Process RemoteSigned`.

| Vérification | Ce que signifie `Fix` ou `Review` |
|---|---|
| Name | Nom généré par Windows, ou différent de la règle de nommage |
| Join | Ni domaine, ni Microsoft Entra ID |
| Restart | Une installation attend un redémarrage |
| Disk space | Moins d'espace libre que `-MinimumFreeGB` (30 Go par défaut, une valeur de travail à adapter au site) |
| BitLocker | Protection désactivée, aucun mot de passe de récupération, ou chiffrement non terminé |
| Firewall | Pare-feu désactivé pour au moins un profil |
| Antivirus | Microsoft Defender désactivé, ou définitions de plus de 3 jours |
| Devices | Un périphérique avec un code d'erreur dans le Gestionnaire de périphériques |
| Administrators | Un compte inattendu dans le groupe local des administrateurs |
| Profiles | Un profil d'utilisateur sur le PC. Celui du technicien est normal, celui d'un ancien employé ne l'est pas |
| LAPS | Aucune sauvegarde du mot de passe dans le journal d'événements |

`NotRead` signifie que la valeur n'a pas pu être lue : BitLocker, par exemple, demande une fenêtre d'administrateur. Le script ne cherche pas les mises à jour et ne prouve pas que le mot de passe de récupération BitLocker est sauvegardé : [vérifiez la sauvegarde](../19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.fr.md#vérifier-que-le-mot-de-passe-de-récupération-est-sauvegardé).

**Résultat attendu :** aucune ligne `Fix`, et chaque ligne `Review` expliquée dans le billet.

---

## Vérification

- [ ] La méthode de préparation est inscrite dans le billet
- [ ] Autopilot : le profil est **Assigned**, et l'utilisateur a la licence
- [ ] PC réutilisé : il ne reste aucun profil ni fichier de l'ancien employé
- [ ] Windows LAPS : l'annuaire montre une date de mot de passe récente, si l'organisation l'utilise
- [ ] `Get-WorkstationReadiness.ps1` ne renvoie aucune ligne `Fix`

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Le PC affiche la configuration normale de Windows au lieu de la page de connexion de l'organisation | Appareil non inscrit, ou profil non attribué au moment du démarrage du PC | Vérifier le numéro de série et le **Profile status** (étape 2) |
| « Setup could not be completed. Please try again or contact your support person for help. » | Une application ou une stratégie a échoué ou a dépassé la limite de l'Enrollment Status Page (60 minutes par défaut) | Noter la phase qui a échoué, réessayer sur un autre réseau, puis escalader à l'équipe Intune |
| Autopilot Reset est refusé ou échoue | Appareil joint en mode hybride, ou environnement de récupération désactivé | Utiliser un effacement complet ou une réinstallation ; `reagentc.exe /info` |
| Événement 10005 dans le journal LAPS | Le cycle de la stratégie a échoué ; l'événement donne le code d'erreur | Vérifier que le PC joint l'annuaire, relancer `Invoke-LapsPolicyProcessing`, puis escalader avec le code |
| `Get-LapsADPassword` n'est pas reconnu | Le module Windows LAPS est inclus dans Windows avec la mise à jour du 11 avril 2023 ou une plus récente | Mettre à jour Windows sur le PC du technicien |

## Retour arrière

- **Autopilot Reset, l'effacement et la réinstallation** ne peuvent pas être défaits : les données sont perdues. C'est pourquoi le premier point de l'étape 3 passe avant tout le reste.
- **Un PC préparé pour la mauvaise personne :** corrigez le nom de l'utilisateur attribué dans l'inventaire, et dans Intune si l'appareil était attribué à un utilisateur.
- **Le contrôle final** ne change rien : il n'y a rien à défaire.

## Travaux liés

- [22 Accueil d'un nouvel employé et préparation de son poste de travail](README.fr.md) : la séquence complète
- [Demande d'accueil, accès et fiche](ONBOARDING-REQUEST-AND-RECORD.fr.md) : la demande, les groupes de rôle et la fiche
- [02 Installation propre de Windows 11](../02-Windows-11-Clean-Installation/README.fr.md) et sa [liste de vérification après l'installation](../02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.fr.md)
- [19 Procédure de récupération BitLocker](../19-BitLocker-Recovery/README.fr.md) : le mot de passe de récupération et sa sauvegarde

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 22 : Accueil d'un nouvel employé](README.fr.md) · [Sommaire](../README.fr.md#runbooks)
