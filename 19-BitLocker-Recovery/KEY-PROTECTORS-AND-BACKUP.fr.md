# Protecteurs de clé, sauvegarde et remplacement

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](KEY-PROTECTORS-AND-BACKUP.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](KEY-PROTECTORS-AND-BACKUP.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20PowerShell-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Les protecteurs de clé d'un disque BitLocker : lesquels existent, où le mot de passe de récupération est sauvegardé, et comment éviter l'écran de récupération pendant des travaux planifiés. |
| **Émetteur** | **bazeeza** |
| **Message** | Lister les protecteurs d'un disque, prouver que son mot de passe de récupération est sauvegardé, suspendre la protection pour un changement de firmware planifié et remplacer un mot de passe de récupération qui a été lu à voix haute. |
| **Récepteur** | Techniciens du soutien technique avec des droits d'administrateur sur les postes de travail, étudiants en TI. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · `manage-bde`, module PowerShell `BitLocker` |
| **Référence** | [manage-bde protectors](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-protectors) · [repair-bde](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/repair-bde) · [Suspend-BitLocker](https://learn.microsoft.com/en-us/powershell/module/bitlocker/suspend-bitlocker) · [Add-BitLockerKeyProtector](https://learn.microsoft.com/en-us/powershell/module/bitlocker/add-bitlockerkeyprotector) · [Remove-BitLockerKeyProtector](https://learn.microsoft.com/en-us/powershell/module/bitlocker/remove-bitlockerkeyprotector) · [BackupToAAD-BitLockerKeyProtector](https://learn.microsoft.com/en-us/powershell/module/bitlocker/backuptoaad-bitlockerkeyprotector) · [Backup-BitLockerKeyProtector](https://learn.microsoft.com/en-us/powershell/module/bitlocker/backup-bitlockerkeyprotector) · [Configure BitLocker](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/configure) · [Rotate BitLocker recovery keys with Intune](https://learn.microsoft.com/en-us/intune/device-configuration/endpoint-security/encrypt-bitlocker-windows#rotate-bitlocker-recovery-keys) · [BitLocker FAQ](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/faq) · [BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview) |

---

> [!NOTE]
> **Points clés**
>
> - La procédure de récupération ne fonctionne que si la clé a été sauvegardée avant le problème : vérifier que chaque ID `RecoveryPassword` du disque se trouve dans l'emplacement des clés de l'organisation.
> - `manage-bde -protectors -get` affiche à l'écran le mot de passe complet de 48 chiffres : ne jamais coller sa sortie dans un billet, copier seulement l'ID.
> - Avant un changement manuel du firmware, exécuter `Suspend-BitLocker -MountPoint C: -RebootCount 1` avec le plus petit nombre dont les travaux ont besoin, pour que les vérifications du TPM soient sautées pour les prochains redémarrages.
> - Après les travaux, `manage-bde -status C:` doit afficher `Protection On` ; sinon, exécuter `Resume-BitLocker -MountPoint C:`.
> - Remplacer un mot de passe de récupération lu au téléphone, sauf si une stratégie le renouvelle déjà après son utilisation.
> - Ajouter et sauvegarder le nouveau mot de passe avant de retirer l'ancien, car un mot de passe de récupération retiré ne peut pas être annulé.

## Objectif

La [procédure de récupération](README.fr.md) ne fonctionne que si la clé a été sauvegardée **avant** le problème, et la meilleure récupération est celle qui n'arrive jamais. Ce guide couvre le travail fait pendant que le PC démarre encore : vérifier la sauvegarde, suspendre la protection avant des changements planifiés et remplacer une clé qui n'est plus secrète. Toutes les commandes exigent un PowerShell **élevé** (**Run as administrator**, Exécuter en tant qu'administrateur).

Retour au runbook principal : [19 Procédure de récupération BitLocker](README.fr.md).

## Prérequis

- [ ] Des droits d'administrateur sur le PC, dans un PowerShell élevé
- [ ] Un accès en lecture à l'emplacement des clés de l'organisation (Microsoft Entra ID, Intune ou AD DS), pour confirmer chaque sauvegarde
- [ ] Pour un remplacement de clé : un billet qui indique pourquoi la clé est remplacée

---

## Ce qu'est un protecteur de clé

Les données du disque sont chiffrées avec une seule clé. Cette clé est elle-même verrouillée par un ou plusieurs **protecteurs de clé** : chaque protecteur est une façon différente de déverrouiller le même disque.

| Type de protecteur (nom PowerShell) | Comment il déverrouille | Utilisation typique |
|---|---|---|
| `Tpm` | Le TPM libère la clé au démarrage si la chaîne de démarrage n'a pas changé | Par défaut sur les portables et les ordinateurs de bureau d'entreprise |
| `TpmPin` | Le TPM plus un NIP tapé au démarrage | Appareils à sécurité plus élevée |
| `RecoveryPassword` | Le mot de passe numérique de 48 chiffres tapé sur l'écran de récupération | La porte de secours du soutien technique |
| `ExternalKey` | Un fichier de clé sur une clé USB | Rare sur les PC gérés |

Un disque peut avoir plusieurs protecteurs `RecoveryPassword`, chacun avec son propre **ID**. C'est cet ID que l'écran de récupération affiche, et que le soutien technique recherche.

## Lister les protecteurs d'un disque

```powershell
manage-bde -protectors -get C:
```

**Résultat attendu :** un bloc par protecteur, avec son type et son `ID` entre accolades.

La même liste dans PowerShell, sans afficher les mots de passe eux-mêmes :

```powershell
(Get-BitLockerVolume -MountPoint C:).KeyProtector |
    Select-Object KeyProtectorId, KeyProtectorType
```

> [!WARNING]
> `manage-bde -protectors -get` et la propriété `RecoveryPassword` de `Get-BitLockerVolume` affichent à l'écran le mot de passe complet de 48 chiffres. Ne pas les exécuter pendant un partage d'écran avec l'utilisateur, et ne jamais coller leur sortie dans un billet : copier seulement l'**ID**.

## Vérifier que le mot de passe de récupération est sauvegardé

1. Noter l'ID du protecteur `RecoveryPassword` obtenu à l'étape précédente.
2. Ouvrir l'appareil dans l'emplacement des clés de l'organisation ([où les clés sont stockées](README.fr.md#étape-2--trouver-la-clé-qui-porte-le-même-id)) et chercher une clé avec le **même ID**.
3. Si elle est absente, la sauvegarder depuis le PC :

```powershell
$rp = (Get-BitLockerVolume -MountPoint C:).KeyProtector |
    Where-Object KeyProtectorType -eq 'RecoveryPassword'

# PCs joined to Microsoft Entra ID
BackupToAAD-BitLockerKeyProtector -MountPoint C: -KeyProtectorId $rp[0].KeyProtectorId

# PCs joined to an Active Directory domain that back up keys to AD DS
Backup-BitLockerKeyProtector -MountPoint C: -KeyProtectorId $rp[0].KeyProtectorId
```

Les commentaires signifient : PC joints à Microsoft Entra ID ; PC joints à un domaine Active Directory qui sauvegardent les clés dans AD DS.

Exécuter seulement la ligne qui correspond au type de jonction du PC. Si le disque a plusieurs mots de passe de récupération, répéter pour chaque ID manquant.

**Résultat attendu :** après une actualisation, la clé portant cet ID apparaît sous l'appareil dans le centre d'administration ou dans l'onglet **BitLocker Recovery** de l'objet ordinateur.

### Lire les événements de sauvegarde sur le PC

Le PC enregistre chaque tentative de sauvegarde dans le journal **BitLocker Management** (**Applications and Services Logs → Microsoft → Windows → BitLocker-API → Management** dans l'Observateur d'événements). Ce journal peut se lire sans droits d'administrateur. La source `Microsoft-Windows-BitLocker-API` publie ces événements sous Windows 11 :

| ID | Niveau | Signification |
|---|---|---|
| 845 / 846 | Information / Error | Informations de récupération sauvegardées dans Microsoft Entra ID / échec de la sauvegarde dans Microsoft Entra ID |
| 784 / 785 | Information / Error | Informations de récupération sauvegardées dans AD DS / échec de la sauvegarde dans AD DS |
| 828 / 829 | Information / Error | Informations de récupération sauvegardées dans le compte Microsoft / échec de la sauvegarde dans le compte Microsoft |
| 773 / 774 | Warning / Information | BitLocker a été suspendu / a repris pour un volume |
| 855 / 857 / 858 | Information / Information / Error | Rotation du mot de passe de récupération commencée / terminée / en échec |

```powershell
Get-WinEvent -FilterHashtable @{
    LogName   = 'Microsoft-Windows-BitLocker/BitLocker Management'
    Id        = 773, 774, 784, 785, 828, 829, 845, 846, 855, 857, 858
    StartTime = (Get-Date).AddDays(-30)
} | Select-Object TimeCreated, Id, LevelDisplayName, Message | Format-List
```

Le message d'une sauvegarde réussie (845, 784 ou 828) donne le **GUID du protecteur**, qui est l'ID du mot de passe de récupération : le comparer à l'ID relevé à l'étape précédente. Un échec de sauvegarde dans AD DS (785) le nomme aussi, mais 846 et 829 ne donnent qu'un code d'erreur : ils ne disent pas quelle clé a échoué. Une sauvegarde en échec (846, 785 ou 829) explique une clé absente de l'emplacement des clés. Pour lire la liste complète sur un PC, utiliser la méthode du [guide des ID d'événements courants](../18-Windows-Event-Viewer-for-Help-Desk/COMMON-EVENT-IDS.fr.md#un-id-absent-de-ces-tableaux) avec la source `Microsoft-Windows-BitLocker-API`.

## Suspendre la protection avant des travaux planifiés sur le firmware

Une mise à jour du firmware (BIOS / UEFI) ou un changement des paramètres de démarrage est exactement ce qui pousse le TPM à refuser de libérer la clé. Suspendre la protection laisse le disque **chiffré**, mais stocke la clé en clair sur le disque jusqu'à la reprise de la protection : les vérifications du TPM sont donc sautées pour les prochains redémarrages.

```powershell
Suspend-BitLocker -MountPoint C: -RebootCount 1
```

`-RebootCount` est le nombre de redémarrages après lequel la protection reprend d'elle-même, de 0 à 15 ; `0` veut dire « jusqu'à ce que quelqu'un exécute `Resume-BitLocker` ». Utiliser le plus petit nombre dont les travaux ont besoin : une mise à jour du firmware qui redémarre deux fois a besoin de `2`.

Toutes les mises à jour n'ont pas besoin de cette étape. Selon la FAQ BitLocker de Microsoft :

| Mise à jour ou changement | Suspendre d'abord à la main ? |
|---|---|
| Mises à jour de qualité et de fonctionnalités de Windows | Non |
| Mise à jour du firmware du TPM qui utilise l'API de Windows | Non : BitLocker est suspendu automatiquement |
| Mise à jour du firmware du TPM qui efface le TPM sans passer par l'API de Windows | Oui |
| Outil tiers qui modifie la configuration UEFI / BIOS | Oui |
| Changement manuel des bases de données Secure Boot | Oui, si BitLocker utilise Secure Boot pour valider l'intégrité |
| Firmware UEFI / BIOS installé sans le mécanisme de mise à jour de Windows | Oui, si BitLocker n'utilise **pas** Secure Boot pour valider l'intégrité |

`manage-bde -protectors -get C:` répond à la condition des deux dernières lignes : le protecteur TPM affiche `Uses Secure Boot for integrity validation` quand c'est le cas. En cas de doute, suspendre : le disque reste chiffré.

Après les travaux, vérifier que la protection est revenue :

```powershell
manage-bde -status C:
# If it still says Protection Off after the planned restarts:
Resume-BitLocker -MountPoint C:
```

Le commentaire signifie : s'il affiche encore Protection Off après les redémarrages prévus.

**Résultat attendu :** `Protection Status: Protection On`.

> [!NOTE]
> Les mises à jour du firmware livrées par un outil de gestion des appareils ou par l'utilitaire de mise à jour du fabricant suspendent souvent BitLocker d'elles-mêmes. Un changement manuel du firmware dans les écrans de configuration, ou un démarrage sur une clé USB, ne le fait pas : ce sont les cas où cette étape est nécessaire.

## Remplacer un mot de passe de récupération après utilisation

Un mot de passe de récupération lu au téléphone est connu d'au moins deux personnes. Le remplacer pour que l'ancien ne déverrouille plus le disque. Certaines organisations le font automatiquement avec une stratégie qui renouvelle le mot de passe de récupération après son utilisation ; le vérifier d'abord, et faire ce remplacement à la main seulement quand ce n'est pas le cas.

### Vérifier si une stratégie le fait

La stratégie s'appelle **Configure recovery password rotation**. Elle existe seulement pour les appareils joints à Microsoft Entra ID, et ne fonctionne que si la sauvegarde du mot de passe de récupération est **exigée** :

| Valeur | Effet |
|---|---|
| `0` | Aucun renouvellement automatique |
| `1` (par défaut) | Renouvellement après utilisation sur les appareils joints à Microsoft Entra ID |
| `2` | Renouvellement après utilisation sur les appareils joints à Microsoft Entra ID **et** sur les appareils à jonction hybride |

Un PC joint seulement à un domaine local n'a pas de renouvellement automatique. Sur le PC, l'événement 857 du [journal BitLocker Management](#lire-les-événements-de-sauvegarde-sur-le-pc) prouve qu'un renouvellement a été fait.

Avec Intune, un renouvellement peut aussi être lancé depuis le centre d'administration : **Devices** → **All devices** (Appareils → Tous les appareils) → l'appareil → **BitLocker key rotation** (Rotation des clés BitLocker). La même stratégie doit être activée sur l'appareil, et le rôle doit comprendre la tâche à distance qui renouvelle les clés BitLocker, comme le rôle intégré Help Desk Operator.

### Le remplacer à la main

L'ordre est important : **ajouter et sauvegarder le nouveau mot de passe avant de retirer l'ancien**, pour que le disque ne reste jamais sans porte de secours sauvegardée.

```mermaid
flowchart TD
    A["Mot de passe de récupération lu au téléphone"] --> P{"Une stratégie le renouvelle<br/>après utilisation ?"}
    P -->|Oui| AUTO["Remplacé par la stratégie"]
    P -->|Non| S1["Étape 1 - Noter l'ID<br/>de l'ancien mot de passe"]
    S1 --> S2["Étape 2 - Ajouter un nouveau<br/>mot de passe de récupération"]
    S2 --> S3["Étape 3 - Sauvegarder le nouveau"]
    S3 --> S4["Étape 4 - Confirmer le nouvel ID<br/>dans le centre d'administration"]
    S4 --> S5["Étape 5 - Retirer chaque ancien ID"]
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

Les commentaires signifient : 1. noter l'ID de l'ancien mot de passe de récupération ; 2. ajouter un nouveau mot de passe de récupération (Windows le génère) ; 3. trouver le nouveau et le sauvegarder (utiliser la ligne qui correspond au type de jonction). La dernière ligne, en commentaire, est la variante AD DS.

4. Confirmer dans le centre d'administration que le **nouvel** ID figure sous l'appareil.
5. Seulement alors, retirer les anciens : lancer la commande une fois pour **chaque** ID listé à l'étape 1 (un disque peut avoir plus d'un ancien mot de passe de récupération) :

```powershell
Remove-BitLockerKeyProtector -MountPoint C: -KeyProtectorId '{old-ID-from-step-1}'
```

**Résultat attendu :** `manage-bde -protectors -get C:` liste un seul `Numerical Password` avec le nouvel ID, et cet ID se trouve dans l'emplacement des clés.

## Quand le disque est endommagé

Un mot de passe de récupération déverrouille un disque sain. Quand le disque lui-même est endommagé et que Windows ou l'écran de récupération ne démarre plus, `repair-bde` peut encore sauver les données lisibles, en les déchiffrant vers un **autre** disque. C'est un dernier recours, quand il n'y a pas de sauvegarde : faire d'abord une escalade, car chaque essai lit un disque en train de tomber en panne.

```cmd
repair-bde E: F: -rp <48-digit-recovery-password> -lf C:\Temp\repair-bde.log
```

Ici, `E:` est le disque endommagé, branché à un PC qui fonctionne, `F:` est un disque vide au moins aussi grand, et le journal va dans un dossier existant du PC qui fonctionne.

> [!WARNING]
> `repair-bde` efface et écrase **tout** le contenu du disque de sortie (`F:` dans l'exemple). Vérifier deux fois les deux lettres avant d'appuyer sur Entrée, et ne jamais écrire le journal sur ce disque.

- Le mot de passe de récupération (`-rp`) ou le fichier de clé de récupération (`-rk`) est toujours nécessaire : sans lui, les données restent illisibles.
- Si les métadonnées BitLocker du disque sont aussi endommagées, un **key package** (jeu de clés) est également nécessaire (`-kp`). Il n'est pas créé automatiquement, ne fonctionne que pour son propre disque et ne sert à rien sans le mot de passe de récupération.
- L'outil ne peut pas réparer un disque tombé en panne pendant son chiffrement ou son déchiffrement.

---

## Vérification

- [ ] Chaque ID `RecoveryPassword` du disque se trouve dans l'emplacement des clés de l'organisation
- [ ] Après des travaux planifiés, `manage-bde -status C:` affiche `Protection On`
- [ ] Après un remplacement, l'ancien ID n'est plus sur le disque et le nouvel ID est sauvegardé
- [ ] Aucun billet, clavardage ni courriel ne contient un mot de passe de 48 chiffres

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| `BackupToAAD-BitLockerKeyProtector` échoue | Le PC n'est pas joint à Microsoft Entra ID, ou n'a pas de connexion vers celui-ci | Vérifier l'état de jonction avec `dsregcmd /status` ; utiliser la sauvegarde dans AD DS si le PC est joint à un domaine |
| `Backup-BitLockerKeyProtector` échoue | La sauvegarde des clés dans AD DS n'est pas permise par la stratégie, ou aucun contrôleur de domaine n'est joignable | Faire une escalade vers l'équipe qui gère la stratégie BitLocker ; vérifier le réseau avec le [runbook 04](../04-Network-Troubleshooting/README.fr.md) |
| La protection reste `Off` après les redémarrages prévus | Suspendue avec `-RebootCount 0`, ou plus de redémarrages ont été prévus qu'il n'y en a eu | `Resume-BitLocker -MountPoint C:` |
| La protection ne reprend pas sur un PC joint à Microsoft Entra ID | Quand la sauvegarde de la clé est exigée, Windows attend une connexion réseau jusqu'à 60 secondes au redémarrage ; la protection ne reprend pas si la clé ne peut pas être sauvegardée | Connecter le PC au réseau, de préférence par câble, puis `Resume-BitLocker -MountPoint C:` |
| L'écran de récupération est apparu alors que BitLocker était suspendu | Le nombre de redémarrages a été épuisé avant le changement du firmware, ou le changement a été fait lors d'un redémarrage ultérieur | Récupérer avec le [runbook principal](README.fr.md), puis suspendre avec un nombre plus élevé la prochaine fois |

## Retour arrière

- **Suspension :** `Resume-BitLocker -MountPoint C:` réactive la protection immédiatement.
- **Mot de passe de récupération ajouté :** le retirer avec `Remove-BitLockerKeyProtector` et son ID, tant qu'un autre mot de passe de récupération sauvegardé reste sur le disque.
- **Mot de passe de récupération retiré :** ne peut pas être annulé. C'est pourquoi il est retiré en dernier, une fois le nouveau confirmé dans l'emplacement des clés.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 19 : Procédure de récupération BitLocker](README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Voir aussi : Trouver pourquoi BitLocker a demandé la clé](RECOVERY-CAUSES.fr.md)
