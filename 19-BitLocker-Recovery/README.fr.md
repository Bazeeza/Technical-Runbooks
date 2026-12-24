# Procédure de récupération BitLocker

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner%E2%80%93Intermediate-2b9dff?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Microsoft%20Entra%20%7C%20AD%20DS-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Déverrouiller un PC Windows bloqué sur l'écran bleu de récupération BitLocker, et comprendre pourquoi il a demandé la clé. |
| **Émetteur** | **bazeeza** |
| **Message** | Vérifier l'identité de l'appelant, trouver la bonne clé de 48 chiffres à partir de l'ID de clé affiché à l'écran, la transmettre de façon sécuritaire, puis trouver la cause pour que l'écran ne revienne pas et remplacer la clé utilisée. |
| **Récepteur** | Techniciens du soutien technique, étudiants en TI. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · écran de récupération BitLocker, centre d'administration Microsoft Entra, Utilisateurs et ordinateurs Active Directory, `manage-bde`, module PowerShell `BitLocker` |
| **Référence** | [BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview) · [BitLocker recovery process](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-process) · [BitLocker preboot recovery screen](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/preboot-recovery-screen) · [BitLocker FAQ](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/faq) · [Manage devices in the Microsoft Entra admin center](https://learn.microsoft.com/en-us/entra/identity/devices/manage-device-identities) · [Find your BitLocker recovery key](https://support.microsoft.com/en-us/windows/find-your-bitlocker-recovery-key-6b71ad27-0b89-ea08-f143-056f5ab347d6) · [manage-bde status](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-status) · [Get-BitLockerVolume](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume) |

---

> [!NOTE]
> **Points clés**
>
> - Vérifier l'identité de l'appelant avec la méthode exigée par votre organisation avant de chercher la clé, car une clé de récupération ouvre tous les fichiers du disque.
> - Utiliser la clé dont l'ID correspond à l'ID de clé lu sur l'écran de récupération, puisqu'un appareil réinstallé ou chiffré de nouveau a plusieurs clés.
> - Lire la clé à l'utilisateur vérifié au téléphone, groupe par groupe, jamais par courriel, clavardage ou texto, et inscrire seulement l'ID de clé dans le billet.
> - Ne jamais effacer le TPM, réinitialiser le PC ni réinstaller Windows pour passer l'écran de récupération : ces actions rendent les données du disque illisibles pour toujours.
> - Après le démarrage, trouver la cause avec `manage-bde -status C:` et ce qui a changé avant la récupération, pour que l'écran ne revienne pas.
> - Remplacer la clé utilisée, car une clé lue à voix haute n'est plus secrète.

## Objectif

BitLocker chiffre tout le disque système. À chaque démarrage, la puce TPM vérifie que le firmware, les paramètres de démarrage et les fichiers de démarrage sont ceux qu'elle a mesurés quand BitLocker a été activé, et seulement alors elle libère la clé. Quand un élément de cette chaîne a changé (une mise à jour du firmware, un nouvel ordre de démarrage, un TPM effacé, un disque déplacé dans un autre PC), Windows ne peut pas savoir si le changement est une mise à jour ou une attaque : il s'arrête donc et demande la **clé de récupération**. Ce runbook permet à l'utilisateur de reprendre le travail sans affaiblir la protection : la clé est donnée seulement à la bonne personne, pour le bon appareil, et la cause est consignée pour que cela ne se reproduise pas.

Le guide complémentaire [Protecteurs de clé, sauvegarde et remplacement](KEY-PROTECTORS-AND-BACKUP.fr.md) couvre l'autre moitié du travail : vérifier que la clé d'un PC est vraiment sauvegardée, suspendre BitLocker avant des travaux planifiés sur le firmware et remplacer une clé après son utilisation.

## Prérequis

- [ ] L'utilisateur au téléphone ou devant le PC, et la vérification d'identité exigée par la politique de votre organisation
- [ ] L'**ID de clé** affiché sur l'écran de récupération (le lire à l'écran, ne pas le deviner à partir du nom du PC)
- [ ] Un accès à l'endroit où l'organisation stocke les clés de récupération : un rôle autorisé à lire les clés BitLocker dans le centre d'administration Microsoft Entra ou le centre d'administration Intune, ou l'onglet **BitLocker Recovery** (Récupération BitLocker) dans Utilisateurs et ordinateurs Active Directory
- [ ] Des droits d'administrateur sur le PC pour les étapes 6 et 7 (une fois le PC démarré)

---

## Ce que dit l'écran de récupération

L'écran de récupération s'affiche avant le démarrage de Windows. Il demande la clé de récupération et affiche :

| Élément à l'écran | Utilisation |
|---|---|
| **Recovery key ID** (ID de la clé de récupération) | Indique quelle clé déverrouille ce disque. Un PC peut avoir plusieurs clés au cours de sa vie ; seule celle qui porte cet ID fonctionne |
| Indication de l'endroit où la clé peut être enregistrée | Par exemple l'adresse web d'un compte Microsoft, ou un texte défini par l'organisation (numéro du soutien technique) |

La **clé de récupération** elle-même est un mot de passe numérique de 48 chiffres, en 8 groupes de 6 chiffres. Elle se tape avec les touches de fonction F1 à F10 (F10 vaut 0), qui fonctionnent avant le démarrage de Windows sur tous les ordinateurs, ou avec les touches numériques : Microsoft précise que celles-ci ne fonctionnent pas sur tous les claviers à ce stade.

Deux autres faits aident à lire cet écran :

- **Plusieurs clés, une seule indication :** quand le disque a plusieurs clés, l'indication concerne la plus récente qui a été sauvegardée. Une clé jamais sauvegardée n'est pas indiquée quand une autre l'a été. Pour une clé enregistrée seulement dans Active Directory, il n'y a pas d'indication particulière : l'écran dit de communiquer avec le soutien technique, ou affiche le message défini par l'organisation.
- **Pourquoi il est apparu :** sous Windows 11 version 24H2 et suivantes, `Alt` affiche une catégorie et un code d'erreur. Demander le code avant la saisie de la clé ([guide des causes de récupération](RECOVERY-CAUSES.fr.md#étape-1--lire-le-code-à-lécran-de-récupération)).

## Arbre de décision

```mermaid
flowchart TD
    A[Écran de récupération affiché] --> B["Étape 1 : Vérifier l'appelant<br/>et noter l'ID de clé"]
    B --> C{"Étape 2 : Clé trouvée<br/>avec le même ID ?"}
    C -->|Oui| D["Étape 3 : Donner la clé de façon sécuritaire"]
    C -->|Non| E["Étape 4 : Chercher dans les autres<br/>emplacements de clés"]
    E -->|Trouvée| D
    E -->|Introuvable| F["Escalade : aucune clé,<br/>données illisibles"]
    D --> G["Étape 5 : Le PC démarre"]
    G --> H["Étape 6 : Trouver la cause"]
    H --> I["Étape 7 : Remplacer la clé utilisée"]
```

## Étape 1 — Vérifier l'appelant et noter l'ID de clé

Une clé de récupération ouvre tous les fichiers du disque. Avant de la chercher :

1. Vérifier l'identité de l'appelant avec la méthode exigée par votre organisation (rappel au numéro inscrit dans l'annuaire, confirmation du gestionnaire, billet ouvert depuis un portail authentifié). Un appelant pressé qui « a juste besoin du code » ressemble exactement à un fraudeur qui fait de l'ingénierie sociale.
2. Confirmer que le PC appartient à l'utilisateur ou à son équipe : le numéro d'inventaire ou le nom de l'appareil sur l'étiquette, quand l'utilisateur peut le lire.
3. Demander à l'utilisateur de lire l'**ID de clé** à l'écran, lentement. L'inscrire dans le billet.

**Résultat attendu :** un appelant vérifié, un nom d'appareil et un ID de clé dans le billet.

## Étape 2 — Trouver la clé qui porte le même ID

Utiliser l'emplacement qu'utilise votre organisation. Chercher par nom d'appareil, puis comparer l'**ID de clé** : un appareil réinstallé ou chiffré de nouveau a plusieurs clés, et seule celle dont l'ID correspond déverrouille le disque.

| Où la clé est stockée | Comment la trouver |
|---|---|
| **Microsoft Entra ID** (PC de travail joints ou inscrits à Entra) | Centre d'administration Microsoft Entra → **Entra ID** → **Devices** → **All devices** (Appareils → Tous les appareils) → l'appareil → **Show Recovery Key** (Afficher la clé de récupération). Vous devez être le propriétaire de l'appareil ou avoir un rôle autorisé à lire les clés, comme Helpdesk Administrator, Cloud Device Administrator, Intune Administrator, Security Administrator ou Security Reader. Les mêmes clés apparaissent dans le centre d'administration Intune, sous l'appareil → **Recovery keys** (Clés de récupération) |
| **Active Directory** (PC joints à un domaine local, avec la sauvegarde des clés dans AD DS activée) | Utilisateurs et ordinateurs Active Directory → l'objet ordinateur → **Properties** (Propriétés) → onglet **BitLocker Recovery** (la fonctionnalité BitLocker Recovery Password Viewer doit être installée sur le poste d'administration). Quand le nom de l'appareil est inconnu : clic droit sur le domaine → **Find BitLocker Recovery Password** (Rechercher un mot de passe de récupération BitLocker), puis taper les 8 premiers caractères de l'ID de clé. Par défaut, seuls les administrateurs du domaine peuvent lire ces clés |
| **Libre-service** (quand l'organisation le permet) | Depuis un autre appareil, l'utilisateur se connecte à `https://aka.ms/aadrecoverykey` avec son compte professionnel (ou ouvre l'onglet **Devices**, Appareils, de `https://myaccount.microsoft.com`) et ouvre **View BitLocker Keys** (Afficher les clés BitLocker) pour l'appareil |
| **Compte Microsoft** (PC personnels) | Depuis un autre appareil, l'utilisateur se connecte à `https://aka.ms/myrecoverykey` et lit la clé indiquée pour l'appareil |
| Copie imprimée ou fichier enregistré lors de l'activation de BitLocker | L'utilisateur ou la fiche d'inventaire de l'appareil |

Active Directory ne supprime jamais les anciens mots de passe de récupération d'un ordinateur : plusieurs entrées sous un même ordinateur sont normales. C'est l'ID qui décide laquelle utiliser ; la date de l'entrée indique seulement laquelle est la plus récente.

La consultation d'une clé est enregistrée dans les journaux d'audit de Microsoft Entra ID, dans la catégorie **KeyManagement**. C'est voulu : cela prouve qui a lu quelle clé, et quand.

Une organisation peut aussi donner ce droit avec un rôle personnalisé qui contient la permission `microsoft.directory/bitlockerKeys/key/read`, et le limiter aux appareils d'une **unité administrative**. Quand l'appareil est listé mais que **Show Recovery Key** est refusé, l'appareil est peut-être hors de la portée de votre rôle : faire une escalade plutôt que de demander un rôle plus large.

**Résultat attendu :** une clé de 48 chiffres dont l'ID correspond à l'ID affiché à l'écran. L'écran peut n'afficher que les premiers caractères de l'ID : ils doivent être identiques au début de l'ID de la clé.

## Étape 3 — Donner la clé de façon sécuritaire

- Lire la clé à l'utilisateur **vérifié** au téléphone, groupe par groupe, et le laisser la taper. Ne jamais l'envoyer par courriel, clavardage ou texto : ces copies restent dans les boîtes aux lettres et les sauvegardes.
- Ne pas coller la clé dans le billet. Inscrire seulement l'ID de clé et « clé donnée à l'utilisateur vérifié ».
- Si l'utilisateur fait une erreur de frappe, l'écran permet un nouvel essai : la relire, groupe par groupe.
- Chaque bloc de 6 chiffres contient une somme de contrôle : la console de récupération détecte une erreur de frappe dans un bloc et propose de la corriger. Un bloc signalé pendant la saisie est une erreur de frappe : relire ce bloc seulement. Une clé d'un autre appareil a des blocs valides et n'est refusée qu'à la fin (voir [Dépannage](#dépannage)).

**Résultat attendu :** l'utilisateur appuie sur Entrée et Windows démarre normalement.

## Étape 4 — La clé n'est pas là où on l'attendait

| Situation | Ce qu'il faut vérifier |
|---|---|
| L'appareil n'est pas dans la liste | Chercher par le nom de l'utilisateur et ses autres appareils ; le PC a peut-être été renommé ou inscrit de nouveau |
| L'appareil est dans la liste, mais sans clé ou sans ID correspondant | La clé est peut-être dans un autre emplacement (AD DS au lieu d'Entra ID, ou une copie imprimée). Vérifier chaque emplacement utilisé par l'organisation |
| Le PC a été réinstallé ou réimagé récemment | La nouvelle installation a créé une nouvelle clé ; l'ID correspondant se trouve peut-être dans l'enregistrement le plus récent de l'appareil |
| Aucun emplacement n'a la clé | Faire une escalade. Sans la clé, personne ne peut lire les données de ce disque : c'est le but du chiffrement |

> [!WARNING]
> Ne pas effacer le TPM, réinitialiser le PC ni réinstaller Windows pour « passer » l'écran de récupération. Ces actions ne déverrouillent rien : elles rendent les données du disque illisibles pour toujours. Seule une personne autorisée à décider que les données sont perdues (le gestionnaire de l'utilisateur, avec une sauvegarde) peut approuver une réinstallation.

## Étape 5 — Confirmer que le PC fonctionne

Une fois la clé acceptée, Windows démarre. Demander à l'utilisateur d'ouvrir une session et d'ouvrir un fichier. Une seule récupération après un changement connu est normale ; si l'écran revient au **prochain** redémarrage, la cause est toujours là : faire l'étape 6 avant que l'utilisateur redémarre de nouveau.

## Étape 6 — Trouver la cause

Sur le PC, dans un PowerShell ou une invite de commandes élevés :

```powershell
manage-bde -status C:
Get-BitLockerVolume -MountPoint C: | Select-Object MountPoint, VolumeStatus, ProtectionStatus, KeyProtector
```

**Résultat attendu :** `Protection On`, `Fully Encrypted`, et une liste de protecteurs de clé qui comprend `Tpm` (ou `TpmPin`) et `RecoveryPassword`.

Comparer ensuite avec ce qui a changé avant la récupération :

| Déclencheur courant | Ce qu'il faut demander ou vérifier |
|---|---|
| Mise à jour du firmware (BIOS / UEFI), ou paramètre du firmware modifié | Les mises à jour récentes dans l'outil de gestion des appareils ; l'ordre de démarrage, Secure Boot ou les paramètres du TPM modifiés dans le firmware ([runbook 01](../01-PC-Boot-Process-and-BIOS-UEFI/README.fr.md)) |
| Démarrage sur une clé USB ou par le réseau, ou station d'accueil qui ajoute un périphérique de démarrage | L'ordre de démarrage ; si une clé USB ou une station d'accueil était branchée au démarrage |
| TPM effacé ou remplacé, carte mère remplacée | Une réparation récente ; le TPM dans les paramètres du firmware |
| Trop d'essais de NIP erronés (PC avec un NIP de démarrage) | Le récit de l'utilisateur |
| Le disque a été déplacé dans un autre PC | La fiche d'inventaire de l'appareil |

Le journal **System** indique quand un mot de passe de récupération a servi à démarrer Windows (événement 24652 de la source `Microsoft-Windows-BitLocker-Driver`) et pourquoi le TPM n'a pas libéré la clé : le [guide des causes de récupération](RECOVERY-CAUSES.fr.md#étape-2--lire-les-événements-de-démarrage) donne la commande et la signification de chaque ID (le [runbook 18](../18-Windows-Event-Viewer-for-Help-Desk/README.fr.md) explique comment filtrer un journal autour d'une heure donnée).

Un deuxième journal enregistre les suspensions et les sauvegardes de clé : dans l'Observateur d'événements, **Applications and Services Logs → Microsoft → Windows → BitLocker-API → Management**. Dans PowerShell, ce journal s'appelle `Microsoft-Windows-BitLocker/BitLocker Management`. Les deux journaux peuvent se lire sans droits d'administrateur. Les événements 773 et 774 indiquent quand BitLocker a été suspendu puis a repris, par exemple par une mise à jour avant un changement de firmware : une suspension sans reprise explique un `ProtectionStatus` à `Off`. Les autres ID de ce journal sont dans le [guide complémentaire](KEY-PROTECTORS-AND-BACKUP.fr.md#lire-les-événements-de-sauvegarde-sur-le-pc).

```powershell
Get-WinEvent -FilterHashtable @{
    LogName   = 'Microsoft-Windows-BitLocker/BitLocker Management'
    Id        = 773, 774
    StartTime = (Get-Date).AddDays(-7)
} | Select-Object TimeCreated, Id, Message | Format-List
```

**Résultat attendu :** une cause inscrite dans le billet, ou « cause inconnue » avec les événements trouvés.

## Étape 7 — Remplacer la clé utilisée

Une clé lue à voix haute n'est plus secrète. Certaines organisations la remplacent automatiquement (une stratégie qui renouvelle le mot de passe de récupération après son utilisation) ; sinon, la remplacer à la main avec la procédure de [Protecteurs de clé, sauvegarde et remplacement](KEY-PROTECTORS-AND-BACKUP.fr.md#remplacer-un-mot-de-passe-de-récupération-après-utilisation), ou faire une escalade vers l'équipe autorisée à le faire.

## Vérification automatisée

[`Get-BitLockerReport.ps1`](Get-BitLockerReport.ps1) réunit dans un seul rapport les vérifications des étapes 6 et 7 et des deux guides complémentaires. Le lancer en tant qu'administrateur sur le PC, après le démarrage :

```powershell
.\Get-BitLockerReport.ps1
.\Get-BitLockerReport.ps1 -Days 7 -OutputPath "$env:USERPROFILE\Desktop\bitlocker.txt"
```

Si la stratégie d'exécution refuse le fichier, autoriser les scripts pour cette fenêtre seulement : `Set-ExecutionPolicy -Scope Process RemoteSigned`. Une copie téléchargée avec un navigateur reste bloquée : lire d'abord le script, puis lancer `Unblock-File .\Get-BitLockerReport.ps1`.

| Partie du rapport | Contenu |
|---|---|
| **Volumes** | État du chiffrement et de la protection de chaque volume |
| **Key protectors** | Type et ID de chaque protecteur et, pour chaque mot de passe de récupération, l'événement de sauvegarde qui nomme le même ID, avec son emplacement et sa date |
| **Startups with a recovery key** | Date, ID de la clé utilisée, et raison inscrite au même démarrage |
| **Suspensions, failed backups and rotations** | Les événements du journal BitLocker Management qui demandent de l'attention |
| **Not read** | Ce qui a échoué, et pourquoi |
| **Findings** | Ce que les faits indiquent : protection désactivée, aucun mot de passe de récupération, clé utilisée mais pas remplacée, récupération qui se répète |

Le script ne lit jamais un mot de passe de récupération : le rapport ne contient que les ID. Il ne change rien. Sans droits d'administrateur, il indique que les volumes n'ont pas été lus, et montre quand même les événements. `no backup event` ne prouve pas qu'une clé est absente, car le journal écrase ses événements les plus anciens : comparer l'ID avec l'emplacement des clés.

---

## Vérification

- [ ] L'appelant a été vérifié avant que la clé soit donnée, et le billet indique comment
- [ ] Le billet contient le nom de l'appareil et l'ID de clé, **pas** la clé
- [ ] Windows démarre sans l'écran de récupération au redémarrage suivant
- [ ] `manage-bde -status C:` affiche `Protection On`
- [ ] La clé utilisée a été remplacée, ou le renouvellement automatique a été confirmé, ou le remplacement a fait l'objet d'une escalade

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| La clé est refusée | Clé d'un autre appareil ou clé plus ancienne : l'ID ne correspond pas | Comparer l'ID de clé à l'écran avec le début de l'ID de la clé, caractère par caractère |
| L'écran de récupération revient à chaque démarrage | La cause est toujours présente : ordre de démarrage, périphérique USB, paramètre du firmware | Étape 6 ; retirer le périphérique USB ou la station d'accueil et redémarrer ; rétablir le paramètre du firmware ; puis [renouveler les mesures de démarrage](RECOVERY-CAUSES.fr.md#étape-4--renouveler-les-mesures-de-démarrage-quand-lécran-revient) |
| Récupération sur de nombreux PC le même jour | Une mise à jour du firmware a été déployée sans suspendre BitLocker | Faire une escalade vers l'équipe qui l'a déployée ; voir [suspendre avant des travaux planifiés](KEY-PROTECTORS-AND-BACKUP.fr.md#suspendre-la-protection-avant-des-travaux-planifiés-sur-le-firmware) |
| Le clavier ne fonctionne pas sur l'écran de récupération | L'écran de prédémarrage n'a pas de pilote pour ce clavier ou cette station d'accueil | Utiliser le clavier intégré du portable, ou un clavier USB filaire ; les touches de fonction F1 à F10 tapent aussi des chiffres |
| `ProtectionStatus` vaut `Off` après le démarrage | BitLocker a été suspendu (par une personne ou une mise à jour) et n'a pas encore repris | Si la protection est toujours désactivée après les redémarrages prévus, lancer `Resume-BitLocker -MountPoint C:` ([guide complémentaire](KEY-PROTECTORS-AND-BACKUP.fr.md#suspendre-la-protection-avant-des-travaux-planifiés-sur-le-firmware)) |

## Retour arrière

Taper une clé de récupération ne change ni les données ni la clé sur le disque. Cela renouvelle toutefois les mesures du TPM, pour qu'elles correspondent à la configuration actuelle du PC : c'est pourquoi le démarrage suivant ne devrait pas demander la clé. La seule autre modification de ce runbook est l'étape 7 (une nouvelle clé), dont le retour arrière est décrit dans le guide complémentaire. Une réinitialisation, un effacement du TPM ou une réinstallation **ne peut pas être annulé** et ne fait jamais partie de cette procédure.

## Informations à fournir lors d'une escalade

```text
Utilisateur / appareil / numéro d'inventaire :
Identité vérifiée par                        :
ID de clé affiché à l'écran                  :
Emplacements consultés                       : Entra ID / Intune / AD DS / compte Microsoft / copie imprimée
Clé trouvée et donnée                        : oui / non
Changement avant la récupération             :
La récupération revient au redémarrage       : oui / non
Actions déjà faites                          :
```

## Travaux liés

- [Protecteurs de clé, sauvegarde et remplacement](KEY-PROTECTORS-AND-BACKUP.fr.md) : vérifier la sauvegarde, suspendre avant des travaux planifiés, remplacer une clé utilisée
- [Trouver pourquoi BitLocker a demandé la clé](RECOVERY-CAUSES.fr.md) : lire le code de l'écran de récupération et les événements de démarrage, arrêter un écran qui revient toujours
- [01 Démarrage du PC et configuration du BIOS / UEFI](../01-PC-Boot-Process-and-BIOS-UEFI/README.fr.md) : Secure Boot, TPM et ordre de démarrage, les paramètres qui déclenchent le plus souvent la récupération
- [02 Liste de vérification après l'installation de Windows 11](../02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.fr.md) : l'endroit où le chiffrement est activé sur un nouveau poste de travail
- [13 Sauvegarde et restauration](../13-Backup-and-Restore/README.fr.md) : quand la clé est perdue, la sauvegarde est le seul moyen de retrouver les données
- [18 L'Observateur d'événements de Windows pour le soutien technique](../18-Windows-Event-Viewer-for-Help-Desk/README.fr.md) : lire les événements BitLocker autour de l'heure de la récupération

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Précédent : 18 L'Observateur d'événements de Windows pour le soutien technique](../18-Windows-Event-Viewer-for-Help-Desk/README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Suivant : 20 Notions de base sur la fibre optique →](../20-Fiber-Optic-Basics/README.fr.md)
