# Trouver pourquoi BitLocker a demandé la clé

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](RECOVERY-CAUSES.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](RECOVERY-CAUSES.md)

![Level](https://img.shields.io/badge/Level-Beginner%E2%80%93Intermediate-2b9dff?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20PowerShell-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | La raison pour laquelle un PC s'est arrêté sur l'écran de récupération BitLocker, telle qu'elle est écrite sur l'écran lui-même et dans le journal System. |
| **Émetteur** | **bazeeza** |
| **Message** | Lire le code d'erreur de l'écran de récupération, trouver les événements de démarrage qui nomment la raison et la clé utilisée, corriger la cause, puis renouveler les mesures de démarrage quand l'écran revient toujours. |
| **Récepteur** | Techniciens du soutien technique, étudiants en TI. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · écran de récupération BitLocker, PowerShell `Get-WinEvent`, `manage-bde` |
| **Référence** | [BitLocker preboot recovery screen](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/preboot-recovery-screen) · [BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview) · [BitLocker recovery process](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-process) · [Suspend-BitLocker](https://learn.microsoft.com/en-us/powershell/module/bitlocker/suspend-bitlocker) |

---

> [!NOTE]
> **Points clés**
>
> - Sous Windows 11 version 24H2 et suivantes, appuyer sur `Alt` à l'écran de récupération : il affiche une catégorie et un code d'erreur, qui nomment la cause avant même le démarrage de Windows.
> - Après le démarrage, les raisons sont dans le journal **System**, pas dans le journal BitLocker Management : chercher les sources `Microsoft-Windows-BitLocker-Driver` et `Microsoft-Windows-BitLocker-API`.
> - L'événement 24652 prouve qu'un mot de passe de récupération a été utilisé et donne son ID : c'est la clé à remplacer.
> - Un démarrage avec le mot de passe de récupération renouvelle déjà les mesures du TPM : un écran qui revient veut dire que quelque chose change encore à chaque démarrage.
> - Si aucune cause n'est trouvée, ou si personne n'a fait le changement, le traiter comme une altération possible et faire une escalade à l'équipe de sécurité.

## Objectif

La [procédure de récupération](README.fr.md) permet à l'utilisateur de reprendre le travail. Ce guide répond à la question suivante : **pourquoi** le PC a-t-il demandé la clé ? Microsoft recommande de trouver la cause le plus tôt possible, pour deux raisons : l'écran revient si la cause reste, et un changement inexpliqué des fichiers de démarrage peut être le signe d'une altération.

Retour au runbook principal : [19 Procédure de récupération BitLocker](README.fr.md).

## Prérequis

- [ ] Pour l'étape 1 : le PC encore à l'écran de récupération, sous Windows 11 version 24H2 ou suivante
- [ ] Pour l'étape 2 : le PC démarré avec la clé de récupération. Aucun droit d'administrateur n'est nécessaire pour lire ces événements
- [ ] Pour l'étape 4 : des droits d'administrateur sur le PC

---

## Arbre de décision

```mermaid
flowchart TD
    A["PC à l'écran de récupération"] --> B["Étape 1 : appuyer sur Alt,<br/>noter la catégorie et le code"]
    B --> C["Donner la clé<br/>avec le runbook principal"]
    C --> D["Étape 2 : lire les événements<br/>de démarrage du journal System"]
    D --> E{"Raison trouvée<br/>et attendue ?"}
    E -->|Oui| F["Étape 3 : corriger la cause"]
    E -->|"Non, ou personne n'a fait le changement"| G["Escalade à<br/>l'équipe de sécurité"]
    F --> H{"L'écran revient au<br/>prochain redémarrage ?"}
    H -->|Non| I["Inscrire la cause<br/>dans le billet"]
    H -->|Oui| J["Étape 4 : suspendre, reprendre,<br/>redémarrer"]
```

## Étape 1 — Lire le code à l'écran de récupération

À partir de Windows 11 version 24H2, l'utilisateur peut appuyer sur la touche `Alt` à l'écran de récupération pour voir plus d'informations sur l'erreur : une **catégorie** et un **code**. Le demander **avant** la saisie de la clé, car l'écran disparaît ensuite.

| Code | Cause | Ce qu'il faut faire |
|---|---|---|
| `E_FVE_PCR_MISMATCH` | La configuration de l'appareil a changé : un support amorçable est inséré, ou une mise à jour du firmware a été appliquée sans mettre à jour le protecteur TPM | Retirer la clé USB ou le disque et redémarrer : cela peut suffire. Sinon, récupérer avec la clé |
| `E_FVE_SECUREBOOT_DISABLED` | Secure Boot a été désactivé | Réactiver Secure Boot dans le firmware ([runbook 01](../01-PC-Boot-Process-and-BIOS-UEFI/README.fr.md)) et redémarrer : cela peut suffire. Sinon, récupérer avec la clé |
| `E_FVE_SECUREBOOT_CHANGED` | La configuration de Secure Boot a changé de façon inattendue | Récupérer avec la clé, puis demander qui l'a changée |
| `E_FVE_BAD_CODE_ID`, `E_FVE_BAD_CODE_OPTION` | Une application de démarrage a changé : l'écran la nomme | Restaurer la configuration de démarrage (BCD), ou récupérer avec la clé |
| `E_FVE_BOOT_DEBUG_ENABLED` | Le débogage du démarrage est activé | Retirer l'option de débogage de la configuration de démarrage après la récupération |
| `E_FVE_CI_DISABLED` | La vérification de la signature des pilotes est désactivée | Récupérer avec la clé, puis demander qui l'a désactivée |
| `E_FVE_DEVICE_LOCKEDOUT`, `E_FVE_DEVICE_LOCKOUT_MISMATCH` | Trop d'ouvertures de session Windows en échec, ou un compteur de verrouillage désynchronisé | Récupérer avec la clé, puis réinitialiser le mot de passe oublié. Si l'utilisateur n'a pas essayé d'ouvrir une session, faire une escalade |
| `E_FVE_TPM_DISABLED`, `E_FVE_TPM_NOT_DETECTED`, `E_FVE_TPM_INVALIDATED`, `E_FVE_BAD_SRK`, `E_FVE_TPM_FAILURE`, `E_MATCHING_PCRS_TPM_FAILURE` | Le TPM est désactivé, absent, invalidé ou en panne | Vérifier le TPM dans les paramètres du firmware ; ne jamais l'effacer. S'il est activé et échoue encore, faire une escalade comme panne matérielle |
| `E_FVE_USER_REQUESTED_RECOVERY` | Quelqu'un a ouvert l'écran de récupération avec `Esc` (Échap) | Redémarrer le PC |
| `E_FVE_RECOVERY_ERROR_UNKNOWN` | Erreur inconnue | Récupérer avec la clé, puis étape 2 |

Les codes et les causes viennent de la page de Microsoft sur l'écran de récupération avant démarrage. Les versions plus anciennes de Windows ne les affichent pas : passer à l'étape 2.

**Résultat attendu :** le code inscrit dans le billet, à côté de l'ID de clé.

## Étape 2 — Lire les événements de démarrage

Quand Windows démarre, il écrit dans le journal **System** ce que le gestionnaire de démarrage a rencontré avant lui. Voici les événements que les deux sources BitLocker publient sous Windows 11 :

| Source `Microsoft-Windows-BitLocker-Driver` | Source `Microsoft-Windows-BitLocker-API` | Signification |
|---|---|---|
| 24652 | | **Un mot de passe de récupération a servi à démarrer Windows**, avec l'ID du protecteur |
| 24654 | | Une clé de récupération (un fichier sur une clé USB) a servi à démarrer Windows, avec l'ID du protecteur |
| 24635 | 521 | Les mesures de démarrage du TPM (PCR) ne correspondaient pas |
| 24657 | 823 | Secure Boot était désactivé |
| 24658 | 824 | La configuration de Secure Boot a changé de façon inattendue |
| 24637, 24603 | 522 | Une application de démarrage a changé (522 la nomme) |
| 24604 | 523 | Un paramètre de la configuration de démarrage a changé (523 le nomme) |
| 24627 | 528 | Le débogage du démarrage est activé |
| | 529 | La vérification de la signature des pilotes est désactivée |
| 24633 | 525 | Le TPM est désactivé |
| | 526, 532 | Le TPM est inaccessible, absent ou non reconnu |
| | 530, 531 | L'appareil a été verrouillé après trop d'essais en échec, ou son état de verrouillage n'a pas pu être validé |

```powershell
Get-WinEvent -FilterHashtable @{
    LogName      = 'System'
    ProviderName = 'Microsoft-Windows-BitLocker-Driver', 'Microsoft-Windows-BitLocker-API'
    StartTime    = (Get-Date).AddDays(-7)
} | Select-Object TimeCreated, Id, ProviderName, Message | Format-List
```

**Résultat attendu :** un événement 24652 à l'heure de la récupération, avec une raison à côté. L'ID de protecteur de l'événement 24652 est l'ID de la clé qui a été tapée : il doit être l'ID de clé du billet, et c'est la clé à [remplacer](README.fr.md#étape-7--remplacer-la-clé-utilisée).

`No events were found` veut dire qu'aucun démarrage de ces 7 jours n'a eu besoin de la clé : élargir la plage jusqu'à la date de la récupération.

> [!TIP]
> [`Get-BitLockerReport.ps1`](Get-BitLockerReport.ps1) lit ces événements et place la raison à côté de chaque récupération. Voir [Vérification automatisée](README.fr.md#vérification-automatisée).

## Étape 3 — Relier la raison à un changement

Une raison dit **ce qui** a changé, pas **qui** l'a changé. Chercher le changement juste avant la récupération :

| Raison | Changement habituel derrière elle |
|---|---|
| Les mesures de démarrage ne correspondaient pas | Mise à jour du firmware sans suspension, clé USB ou disque au démarrage, démarrage par le réseau (PXE), portable branché à sa station d'accueil ou retiré, nouvelle carte ou carte mère |
| Secure Boot désactivé ou modifié | Un paramètre changé dans le firmware, une réparation, un retour du firmware à ses valeurs par défaut |
| Application ou paramètre de démarrage modifié | Réparation des fichiers de démarrage, deuxième système d'exploitation, changement fait avec `bcdedit` |
| TPM désactivé, absent ou en panne | Un paramètre du firmware, un remplacement de carte mère, une panne matérielle |
| Verrouillage | Mots de passe ou NIP erronés tapés trop de fois |

- **Le changement était planifié :** l'annuler si c'était une erreur, ou le garder. La prochaine fois, [suspendre d'abord BitLocker](KEY-PROTECTORS-AND-BACKUP.fr.md#suspendre-la-protection-avant-des-travaux-planifiés-sur-le-firmware).
- **L'utilisateur a oublié le NIP de démarrage :** il faut réinitialiser le NIP pendant qu'une session Windows est ouverte, sinon le PC demandera la clé à chaque démarrage : ouvrir **Manage BitLocker** (Gérer BitLocker), puis **Change PIN** (Modifier le code PIN) et **Reset a forgotten PIN** (Réinitialiser un code PIN oublié), avec des droits d'administrateur.
- **Personne n'a fait le changement :** s'arrêter ici et faire une escalade à l'équipe de sécurité. Ne rien nettoyer : les journaux sont la preuve.

**Résultat attendu :** une raison, un changement et la personne ou l'outil qui l'a fait, inscrits dans le billet.

## Étape 4 — Renouveler les mesures de démarrage quand l'écran revient

Quand un mot de passe de récupération déverrouille le disque, Windows réinitialise les mesures dans le TPM pour qu'elles correspondent à la configuration actuelle. C'est pourquoi une seule récupération après une mise à jour du firmware est normale, et pourquoi le démarrage suivant ne devrait pas demander la clé.

S'il la demande encore après la correction de la cause, renouveler les mesures à la main. Dans un PowerShell lancé en tant qu'administrateur :

```powershell
Suspend-BitLocker -MountPoint C: -RebootCount 1
Resume-BitLocker -MountPoint C:
manage-bde -status C:
```

Redémarrer ensuite le PC pendant que la clé est encore à portée de main.

**Résultat attendu :** `Protection On`, et un redémarrage sans l'écran de récupération.

---

## Vérification

- [ ] Le billet nomme la raison (code de l'écran ou ID d'événement) et le changement derrière elle
- [ ] L'ID de protecteur de l'événement 24652 est l'ID de clé du billet
- [ ] Le PC redémarre sans l'écran de récupération, et `manage-bde -status C:` affiche `Protection On`

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Rien ne se passe quand l'utilisateur appuie sur `Alt` | Windows est plus ancien que la version 24H2 | Étape 2 après le démarrage |
| Aucun événement BitLocker dans le journal System à l'heure de la récupération | Le journal a été écrasé, ou la plage horaire est mauvaise | Comparer avec l'événement le plus ancien du journal ; élargir la plage |
| Un événement 24652 sans raison à côté | Le gestionnaire de démarrage n'a inscrit aucune raison | Utiliser le code de l'écran, ou les changements faits avant la récupération |
| L'écran revient après l'étape 4 | Le changement se produit à chaque démarrage : clé USB, station d'accueil, ordre de démarrage | Débrancher tout ce qui n'est pas nécessaire, redémarrer, puis rebrancher les appareils un par un |
| La même raison sur plusieurs PC le même jour | Un déploiement a changé le firmware ou Secure Boot | Faire une escalade à l'équipe qui gère les mises à jour |

## Retour arrière

Les étapes 1 à 3 ne font que lire. À l'étape 4, `Resume-BitLocker` réactive la protection immédiatement : le disque reste chiffré pendant toute l'étape. Si le PC demande encore la clé, le mot de passe de récupération fonctionne comme avant.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 19 : Procédure de récupération BitLocker](README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Voir aussi : Protecteurs de clé, sauvegarde et remplacement](KEY-PROTECTORS-AND-BACKUP.fr.md)
