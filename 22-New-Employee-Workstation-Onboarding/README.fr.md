# Accueil d'un nouvel employé et préparation de son poste de travail

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner%20to%20Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-2%E2%80%934%20h%20spread%20over%20several%20days-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20AD%20%7C%20Microsoft%20365-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Rendre un nouvel employé prêt à travailler dès sa première journée : la demande approuvée, les comptes, la licence, les groupes d'accès, le poste de travail, le bureau et la première connexion avec l'utilisateur. |
| **Émetteur** | **bazeeza** |
| **Message** | Partir seulement d'une demande approuvée, tout préparer avant la première journée, donner les accès par groupes de rôle, inscrire la MFA avec l'utilisateur, et consigner ce qui a été remis pour que le départ puisse tout défaire. |
| **Récepteur** | Techniciens du soutien technique et techniciens terrain qui préparent l'arrivée des nouveaux employés, étudiants en TI. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Windows PowerShell 5.1, module ActiveDirectory, Microsoft Graph PowerShell · les exemples utilisent `contoso.com` et des utilisateurs fictifs |
| **Référence** | [Microsoft Learn: Add users and assign licenses](https://learn.microsoft.com/en-us/microsoft-365/admin/add-users/add-users) · [Microsoft Learn: Assign licenses with PowerShell](https://learn.microsoft.com/en-us/microsoft-365/enterprise/assign-licenses-to-user-accounts-with-microsoft-365-powershell) · [Microsoft Learn: New-ADUser](https://learn.microsoft.com/en-us/powershell/module/activedirectory/new-aduser) · [Microsoft Learn: Temporary Access Pass](https://learn.microsoft.com/en-us/entra/identity/authentication/howto-authentication-temporary-access-pass) · [Microsoft Learn: Overview of Windows Autopilot](https://learn.microsoft.com/en-us/autopilot/overview) · [Microsoft Learn: Redirect Windows known folders to OneDrive](https://learn.microsoft.com/en-us/sharepoint/redirect-known-folders) |

---

> [!NOTE]
> **Points clés**
>
> - Partir seulement d'une demande approuvée par les RH ou le gestionnaire, et demander le rôle plutôt que de copier les accès d'un collègue.
> - Créer les comptes et attribuer la licence plusieurs jours ouvrables avant la première journée, car la boîte aux lettres peut prendre un certain temps à être prête.
> - Donner les accès par groupes de rôle, jamais par droits directs, et aucun droit d'administrateur sans une demande distincte approuvée.
> - Remettre un poste de travail à jour, avec les applications standard, et BitLocker activé avec son mot de passe de récupération sauvegardé.
> - Le premier jour, vérifier l'identité avant de donner un mot de passe, et laisser l'utilisateur inscrire sa propre méthode MFA, jamais sur le téléphone d'un technicien.
> - Remplir la fiche d'accueil, car le départ s'en servira comme liste de contrôle.

## Objectif

La première impression qu'un nouvel employé a des TI, c'est son premier matin : si le compte n'est pas prêt, si la licence manque ou si le PC installe encore des mises à jour, il attend, et quelqu'un est tenté de prêter un mot de passe ou de donner des droits d'administrateur « juste pour aujourd'hui ». Ce runbook place le travail **avant** la première journée et dans un ordre fixe, pour que l'employé se connecte, inscrive sa MFA et commence à travailler dès la première heure, avec les accès dont son rôle a besoin, et rien de plus.

C'est une séquence : la plupart des étapes renvoient à un runbook qui existe déjà dans ce dépôt. Ce que ce runbook ajoute, c'est l'ordre, les vérifications entre les étapes et la séance du premier jour avec l'utilisateur.

Le guide complémentaire [Demande d'accueil, accès et fiche](ONBOARDING-REQUEST-AND-RECORD.fr.md) donne les informations à recueillir dans la demande, un exemple de groupes de rôle, et la fiche qui rend le départ facile à défaire.

## Prérequis

- [ ] Une **demande approuvée** par les RH ou le gestionnaire, avec la date d'entrée en fonction (voir les [champs de la demande](ONBOARDING-REQUEST-AND-RECORD.fr.md#la-demande))
- [ ] Des droits adaptés aux tâches : créer des utilisateurs dans Active Directory (ou User Administrator dans Microsoft 365), **License Administrator** ou **User Administrator** pour attribuer des licences, **Authentication Administrator** pour créer un Temporary Access Pass (passe d'accès temporaire ; la méthode elle-même est activée dans la politique par un Authentication Policy Administrator)
- [ ] Un poste de travail pris en stock, ou un neuf, et son numéro d'inventaire
- [ ] Pour un téléphone de bureau : les éléments du [runbook 21](../21-IP-Phone-Provisioning/README.fr.md#prérequis)

> [!NOTE]
> Les exemples utilisent `contoso.com`, le nom utilisé dans la documentation de Microsoft, et l'utilisateur fictif `jdoe`. N'envoyez jamais un mot de passe temporaire, un Temporary Access Pass ou un code de récupération par courriel, et ne le collez jamais dans le billet.

---

## La séquence

```mermaid
flowchart LR
    REQ[Demande approuvée] --> ID[Comptes<br/>et licence]
    ID --> ACC[Accès<br/>par groupes de rôle]
    ACC --> PC[Poste de travail<br/>préparé]
    PC --> DESK["Bureau : réseau,<br/>téléphone, imprimante"]
    DESK --> DAY[Séance du premier jour<br/>avec l'utilisateur]
    DAY --> REC[Fiche<br/>et suivi]
```

| Quand | Étape | Runbooks utilisés |
|---|---|---|
| Dès l'arrivée de la demande | [Étape 1 — Vérifier la demande](#étape-1--vérifier-la-demande) | — |
| Plusieurs jours ouvrables avant | [Étape 2 — Créer les comptes et attribuer la licence](#étape-2--créer-les-comptes-et-attribuer-la-licence) | [05](../05-Active-Directory-User-Management/README.fr.md#cas-3--nouvel-employé), [15](../15-Microsoft-365-Outlook-Basics/README.fr.md#étape-1--vérifier-le-compte-et-sa-licence) |
| Le même jour que l'étape 2 | [Étape 3 — Donner les accès par groupes de rôle](#étape-3--donner-les-accès-par-groupes-de-rôle) | [05](../05-Active-Directory-User-Management/README.fr.md#cas-3--nouvel-employé), [15](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.fr.md), [06](../06-Printer-Troubleshooting/GPO-DEPLOYMENT.fr.md) |
| Avant la première journée | [Étape 4 — Préparer le poste de travail](#étape-4--préparer-le-poste-de-travail) | [02](../02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.fr.md), [03](../03-Software-Deployment/README.fr.md), [19](../19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.fr.md#vérifier-que-le-mot-de-passe-de-récupération-est-sauvegardé) |
| La veille | [Étape 5 — Préparer le bureau](#étape-5--préparer-le-bureau) | [08](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.fr.md), [21](../21-IP-Phone-Provisioning/README.fr.md) |
| Le premier matin | [Étape 6 — Mener la séance du premier jour](#étape-6--mener-la-séance-du-premier-jour) | [15](../15-Microsoft-365-Outlook-Basics/README.fr.md#étape-2--vérifier-le-mot-de-passe-et-la-mfa), [14](../14-Phishing-Report-and-First-Response/README.fr.md#étape-2--le-signaler-de-la-bonne-façon) |
| À la fin de la première semaine | [Étape 7 — Consigner et faire le suivi](#étape-7--consigner-et-faire-le-suivi) | — |

## Étape 1 — Vérifier la demande

1. **Approuvée par qui ?** La demande vient des RH ou du gestionnaire de l'employé, par le système de billets. Une demande qui arrive seulement par courriel ou par téléphone est confirmée auprès du gestionnaire avant de créer quoi que ce soit : créer un compte, c'est donner accès à l'entreprise.
2. **Complète ?** Nom, date d'entrée en fonction, titre, service, gestionnaire, lieu de travail, équipement, et les accès dont le rôle a besoin. La liste complète, avec la raison d'être de chaque champ, se trouve dans [la demande](ONBOARDING-REQUEST-AND-RECORD.fr.md#la-demande).
3. **Accès par rôle, pas par copie.** Si la demande dit « mêmes accès qu'un collègue », demandez plutôt le rôle. Copier les groupes d'un collègue copie aussi tout ce qu'il a accumulé au fil des années.

**Résultat attendu :** un billet avec une demande approuvée et tous les champs remplis, ou une question renvoyée au gestionnaire.

## Étape 2 — Créer les comptes et attribuer la licence

**Active Directory.** Créez le compte comme dans le [runbook 05, cas 3](../05-Active-Directory-User-Management/README.fr.md#cas-3--nouvel-employé) : à partir de la demande approuvée, dans la bonne unité d'organisation, avec un mot de passe temporaire et **User must change password at next logon** (`-ChangePasswordAtLogon $true`). Si le compte est synchronisé vers Microsoft Entra ID, attendez qu'il apparaisse dans le centre d'administration Microsoft 365 avant de passer à l'étape suivante.

Par défaut, Microsoft Entra Connect synchronise toutes les 30 minutes ([Microsoft Learn: scheduler](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-sync-feature-scheduler)). Si le compte ne peut pas attendre, l'équipe qui gère la synchronisation peut lancer `Start-ADSyncSyncCycle -PolicyType Delta` sur le serveur de synchronisation.

> [!IMPORTANT]
> **Un mot de passe temporaire peut fonctionner dans Windows et échouer dans Microsoft 365.** Avec la synchronisation du hachage des mots de passe, un mot de passe marqué *User must change password at next logon* est envoyé à Microsoft Entra ID seulement si l'organisation a activé une fonction pour cela (`UserForcePasswordChangeOnLogonEnabled`). Sans elle, l'utilisateur ne peut pas se connecter à Microsoft 365 tant qu'il n'a pas changé le mot de passe sur un PC du domaine et que le nouveau n'est pas synchronisé, ce qui se fait toutes les 2 minutes ([Microsoft Learn: temporary passwords](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-password-hash-synchronization)). C'est pourquoi l'étape 6 commence par la connexion à Windows. Si la première connexion se fait dans le nuage (PC Autopilot, employé à distance), demandez à l'équipe des identités **avant** la première journée comment l'utilisateur se connectera.

**Compte infonuagique seulement.** Dans le **centre d'administration Microsoft 365** › **Users** › **Active users** › **Add a user**, l'assistant demande les informations de base (nom, nom d'utilisateur, paramètres du mot de passe), puis l'**emplacement** (location) et la **licence**, puis des paramètres facultatifs. Gardez l'option par défaut **Require this user to change their password when they first sign in**.

**Licence.** Pour un compte synchronisé, attribuez la licence dans **Users** › **Active users** › sélectionnez l'utilisateur › **Licenses and apps** › **Licenses**, puis **Save changes**. La même chose avec Microsoft Graph PowerShell :

```powershell
Connect-MgGraph -Scopes 'User.ReadWrite.All', 'Organization.Read.All'

# A license can only be assigned to a user who has a usage location (two-letter country code)
Update-MgUser -UserId 'jdoe@contoso.com' -UsageLocation 'CA'

# Licenses the organization owns: compare ConsumedUnits with the purchased units before assigning
Get-MgSubscribedSku -All | Select-Object SkuPartNumber, SkuId, ConsumedUnits, @{ Name = 'Purchased'; Expression = { $_.PrepaidUnits.Enabled } }

# Replace SPE_E3 (Microsoft 365 E3) with the SkuPartNumber the request asks for
$sku = Get-MgSubscribedSku -All | Where-Object SkuPartNumber -eq 'SPE_E3'
Set-MgUserLicense -UserId 'jdoe@contoso.com' -AddLicenses @{ SkuId = $sku.SkuId } -RemoveLicenses @()
```

Les commentaires signifient, dans l'ordre : une licence ne peut être attribuée qu'à un utilisateur qui a un emplacement d'utilisation (usage location, code de pays à deux lettres) ; les licences que possède l'organisation : comparer `ConsumedUnits` aux unités achetées avant d'attribuer ; remplacer `SPE_E3` (Microsoft 365 E3) par le `SkuPartNumber` demandé dans la demande.

**Licence donnée par un groupe.** Certaines organisations attribuent la licence à un groupe plutôt qu'à chaque utilisateur ([Microsoft Learn: Assign licenses to a group](https://learn.microsoft.com/en-us/entra/identity/users/licensing-groups-assign)). Dans ce cas, ajoutez l'utilisateur au groupe de licence et n'attribuez pas aussi la licence à la main. Deux points à vérifier :

- L'utilisateur doit être membre **direct** : un groupe placé dans le groupe de licence ne transmet pas la licence à ses membres.
- Un utilisateur sans emplacement d'utilisation prend celui du locataire (tenant). Indiquez-le sur le compte quand l'employé travaille dans un autre pays.

Vérifiez ensuite la licence et la boîte aux lettres avec le [runbook 15, étape 1](../15-Microsoft-365-Outlook-Basics/README.fr.md#étape-1--vérifier-le-compte-et-sa-licence). La boîte aux lettres peut prendre un certain temps à être prête après l'attribution de la licence : c'est une des raisons de faire cette étape plusieurs jours avant la première journée.

**Résultat attendu :** un compte activé, qui doit changer son mot de passe à la première connexion, qui a un emplacement d'utilisation et une licence, et qui a une boîte aux lettres.

## Étape 3 — Donner les accès par groupes de rôle

- **Des groupes, jamais des droits directs.** Ajoutez l'utilisateur aux groupes de son rôle (exemple dans les [groupes de rôle](ONBOARDING-REQUEST-AND-RECORD.fr.md#groupes-de-rôle)), comme dans le [runbook 05, cas 3](../05-Active-Directory-User-Management/README.fr.md#cas-3--nouvel-employé). Un droit donné directement à un utilisateur est invisible dans la liste des groupes et est oublié au départ.
- **Boîtes aux lettres partagées.** Ajoutez l'utilisateur au groupe de rôle de la boîte aux lettres s'il en existe un ; sinon, accordez la permission demandée (Full Access, Send As ou Send on Behalf) avec [Boîtes aux lettres partagées et permissions](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.fr.md#étape-1--accorder-full-access).
- **Imprimantes.** Si les imprimantes sont déployées par stratégie de groupe avec un ciblage au niveau de l'élément (item-level targeting) sur un groupe de service, l'appartenance au groupe suffit ([imprimantes par GPO](../06-Printer-Troubleshooting/GPO-DEPLOYMENT.fr.md#étape-3--cibler-les-bons-utilisateurs-facultatif)).
- **Aucun droit d'administrateur.** Un compte d'utilisateur standard ; les droits d'administrateur, si un rôle en a vraiment besoin, font l'objet d'une demande distincte avec sa propre approbation.

```powershell
# Check what the account received, to paste into the ticket
Get-ADPrincipalGroupMembership jdoe | Select-Object Name
```

Le commentaire signifie : vérifier ce que le compte a reçu, pour le coller dans le billet.

Quand les rôles sont décrits dans un fichier, [`Compare-RoleAccess.ps1`](Compare-RoleAccess.ps1) trouve pour vous les groupes manquants et les groupes en trop ([comment l'utiliser](ONBOARDING-REQUEST-AND-RECORD.fr.md#comparer-les-groupes-avec-le-rôle)). Il sert aussi plus tard, [quand l'employé change de poste](ONBOARDING-REQUEST-AND-RECORD.fr.md#quand-lemployé-change-de-poste).

**Résultat attendu :** la liste des groupes correspond au rôle indiqué dans la demande, plus `Domain Users` que tout compte possède, et à rien d'autre.

## Étape 4 — Préparer le poste de travail

| Situation | Que faire |
|---|---|
| PC neuf avec une image prise en charge, ou PC pris en stock à réinstaller | [Runbook 02](../02-Windows-11-Clean-Installation/README.fr.md) et sa [liste de vérification après l'installation](../02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.fr.md) |
| Organisation qui utilise **Windows Autopilot** | L'appareil est inscrit par les TI ou par le fournisseur ; la première connexion de l'utilisateur applique la configuration de l'entreprise. Vérifiez auprès de l'équipe qui gère Intune que l'appareil est inscrit et attribué avant la première journée |
| PC d'un ancien employé | Sauvegardez ou libérez les données de l'ancien utilisateur comme le prévoit la procédure de départ, puis réinstallez : ne remettez jamais un PC qui contient le profil d'une autre personne |

Dans tous les cas, avant que le PC quitte l'établi :

1. **Mises à jour installées** et PC redémarré jusqu'à ce que Windows Update n'ait plus rien à installer, pour que le premier matin ne soit pas consacré aux mises à jour.
2. **Applications standard** installées et vérifiées ([runbook 03](../03-Software-Deployment/README.fr.md#installer-un-ensemble-standard-dapplications-en-une-commande)), plus les applications que la demande liste pour le rôle.
3. **BitLocker activé**, avec le mot de passe de récupération **sauvegardé** dans Active Directory ou Microsoft Entra ID ([vérifier la sauvegarde](../19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.fr.md#vérifier-que-le-mot-de-passe-de-récupération-est-sauvegardé)). Une clé qui n'est pas sauvegardée transforme le premier écran de récupération en données perdues.
4. **Nom et domaine** selon la règle de nommage du site ([liste de vérification après l'installation, identité](../02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.fr.md#3-identité-du-poste)).
5. **Connexion de test** avec un compte de technicien ou de test : le réseau, les lecteurs réseau et les imprimantes par GPO apparaissent, puis fermez la session.
6. **Mot de passe de l'administrateur local** sauvegardé dans l'annuaire, si l'organisation utilise Windows LAPS ([le vérifier sans l'afficher](WORKSTATION-PREPARATION.fr.md#étape-4--vérifier-le-mot-de-passe-de-ladministrateur-local-windows-laps)).
7. **Contrôle final** avec [`Get-WorkstationReadiness.ps1`](Get-WorkstationReadiness.ps1), en administrateur : aucune ligne marquée `Fix` ([comment le lire](WORKSTATION-PREPARATION.fr.md#étape-5--lancer-le-contrôle-final)).

Le guide [Préparer le poste de travail](WORKSTATION-PREPARATION.fr.md) donne le détail des trois situations : comment prouver qu'un appareil Autopilot a son profil, et quelle réinitialisation choisir pour le PC d'un ancien employé.

**Résultat attendu :** un poste de travail à jour, chiffré, nommé, avec les applications standard, et son numéro d'inventaire consigné au nom du nouvel utilisateur.

## Étape 5 — Préparer le bureau

- **Prise réseau.** Repérez la prise du bureau sur le panneau de brassage et vérifiez que le port du commutateur est un port utilisateur dans le bon VLAN ([panneaux de brassage et étiquetage](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.fr.md), [configuration de base d'un commutateur Cisco](../11-Cisco-Switch-Baseline/README.fr.md)).
- **Téléphone de bureau.** Suivez le [runbook 21](../21-IP-Phone-Provisioning/README.fr.md) : poste, fichier de provisionnement, port, étendue voix, puis un test d'appel. Un téléphone laissé par un ancien employé est d'abord réinitialisé aux paramètres d'usine ([donner un téléphone à un autre utilisateur](../21-IP-Phone-Provisioning/README.fr.md#déplacer-remplacer-ou-retirer-un-téléphone)).
- **Équipement.** Écrans, station d'accueil, clavier, souris, casque d'écoute, tels que la demande les liste ; branchez-les et testez-les avec le PC.

**Résultat attendu :** le premier matin, l'utilisateur s'assoit à un bureau où tout est branché et fonctionne.

## Étape 6 — Mener la séance du premier jour

Prévoyez de 20 à 30 minutes avec l'utilisateur, en personne si possible. Pour un employé qui travaille à distance, faites-la par téléphone avec le [soutien à distance](../07-Remote-Support/README.fr.md), après la vérification d'identité que la procédure de l'organisation prévoit pour le personnel à distance.

1. **Vérifiez l'identité** selon la procédure de l'organisation (en personne avec le gestionnaire, ou une pièce d'identité avec photo), **avant** de donner un mot de passe. Inscrivez dans le billet comment l'identité a été vérifiée.
2. **Première connexion.** Donnez le mot de passe temporaire de vive voix ou dans une enveloppe scellée, jamais par courriel. L'utilisateur se connecte à Windows et **choisit son propre mot de passe** immédiatement.
3. **Inscrivez la MFA.** L'utilisateur ouvre [Security info](https://mysignins.microsoft.com/security-info) (Informations de sécurité) et ajoute ses méthodes (l'application Microsoft Authenticator, puis une deuxième méthode si la politique le permet). Si l'organisation utilise un **Temporary Access Pass** (la méthode doit être activée dans la politique Authentication methods), un Authentication Administrator le crée dans le **centre d'administration Microsoft Entra** › **Entra ID** › **Users** › sélectionnez l'utilisateur › **Authentication methods** › **Add authentication method**. Sa durée de vie est choisie à la création, entre le minimum et le maximum de la politique (1 heure par défaut), et il peut être limité à une seule utilisation si la politique ne l'impose pas déjà. Restez avec l'utilisateur jusqu'à la fin de l'inscription.
   - Ne comptez pas sur un délai : avec les paramètres de sécurité par défaut (security defaults) de Microsoft Entra ID, la période de grâce de 14 jours pour s'inscrire a été supprimée en juillet 2024 ([Microsoft Learn: security defaults](https://learn.microsoft.com/en-us/entra/fundamentals/security-defaults)). L'utilisateur a besoin de son téléphone dès le premier matin : dites-le dans le [message avant la première journée](ONBOARDING-REQUEST-AND-RECORD.fr.md#le-message-avant-la-première-journée).
   - La valeur est affichée **une seule fois**, à la création du passe : personne ne peut la relire ensuite. Si elle est perdue, créez un nouveau passe ; un utilisateur n'en a qu'un à la fois, et le nouveau remplace l'ancien.
   - Avec un passe à **usage unique**, une méthode sans mot de passe (clé de sécurité, connexion par téléphone) doit être inscrite **dans les 10 minutes** qui suivent la connexion. Ayez le téléphone ou la clé en main avant que l'utilisateur se connecte.
   - Un Authentication Administrator peut créer un passe pour un utilisateur standard, pas pour un administrateur : il faut alors un Privileged Authentication Administrator. Personne ne peut en créer un pour soi-même.
4. **Ouvrez les outils quotidiens** avec l'utilisateur : Outlook (la boîte aux lettres et les boîtes aux lettres partagées), Teams, OneDrive. Si l'organisation redirige les dossiers connus vers OneDrive, vérifiez que Bureau et Documents affichent l'état de synchronisation de OneDrive.
   - Le OneDrive est créé la première fois que l'utilisateur l'ouvre : ouvrez-le pendant la séance, pas avant.
   - Si l'organisation configure OneDrive automatiquement, la connexion automatique ne fonctionne pas pour un utilisateur qui doit utiliser la MFA ([Microsoft Learn: silent account configuration](https://learn.microsoft.com/en-us/sharepoint/use-silent-account-configuration)). Si la fenêtre **Set up OneDrive** apparaît, ce n'est pas une panne : l'utilisateur se connecte une fois, avec sa méthode MFA.
   - L'icône de la zone de notification donne le résultat : un nuage bleu signifie que OneDrive est connecté, un nuage gris barré que personne n'est connecté, un cercle rouge avec une croix blanche qu'un fichier ne peut pas être synchronisé ([Microsoft Support: OneDrive icons](https://support.microsoft.com/en-us/office/what-do-the-onedrive-icons-mean-11143026-8000-44f8-aaa9-67c985aa49b3)).
5. **Testez le bureau** : imprimer une page de test, faire un appel depuis le téléphone de bureau, et en recevoir un.
6. **Trois habitudes** à expliquer en deux minutes :
   - Signaler un courriel suspect avec le bouton **Report** dans Outlook ([runbook 14, étape 2](../14-Phishing-Report-and-First-Response/README.fr.md#étape-2--le-signaler-de-la-bonne-façon)), et ne jamais approuver une demande MFA qu'on n'a pas lancée soi-même.
   - Le soutien technique ne demande jamais son mot de passe ; une session à distance commence toujours avec son consentement ([soutien à distance](../07-Remote-Support/README.fr.md#étape-1--expliquer-ce-qui-va-se-passer-et-obtenir-le-consentement)).
   - Comment joindre le soutien technique : le portail ou le numéro utilisé sur le site.

> [!IMPORTANT]
> N'inscrivez pas la MFA **à la place** de l'utilisateur, et ne l'inscrivez pas sur le téléphone d'un technicien « pour gagner du temps » : la méthode doit appartenir à l'utilisateur dès le départ. Une méthode configurée par quelqu'un d'autre est une porte d'entrée dans le compte dont personne ne se souvient.

**Résultat attendu :** l'utilisateur a son propre mot de passe, au moins une méthode MFA qui lui appartient, et a ouvert lui-même son courriel, ses fichiers, son imprimante et son téléphone.

## Étape 7 — Consigner et faire le suivi

- Remplissez la [fiche d'accueil](ONBOARDING-REQUEST-AND-RECORD.fr.md#la-fiche-daccueil) : comptes, licence, groupes, boîtes aux lettres partagées, équipement et numéros d'inventaire. Le départ s'en servira comme liste de contrôle.
- Fermez le billet avec les vérifications de la section Vérification ci-dessous.
- À la fin de la première semaine, demandez à l'utilisateur (ou au gestionnaire) ce qui manque encore : un groupe ou une application oubliés coûtent moins cher à corriger la première semaine qu'après le premier mois.

---

## Vérification

- [ ] La demande est approuvée et jointe au billet
- [ ] Le compte est activé, a un emplacement d'utilisation et une licence, et la boîte aux lettres s'ouvre dans Outlook sur le web
- [ ] La liste des groupes correspond au rôle, sans aucun groupe d'administrateurs
- [ ] Le poste de travail est à jour, BitLocker est activé et son mot de passe de récupération est sauvegardé
- [ ] `Get-WorkstationReadiness.ps1` ne renvoie aucune ligne `Fix`
- [ ] L'utilisateur a changé le mot de passe temporaire et inscrit sa propre méthode MFA
- [ ] Le courriel, Teams, OneDrive, l'impression et le téléphone de bureau ont été testés avec l'utilisateur
- [ ] La fiche d'accueil est remplie

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| La licence ne peut pas être attribuée | Aucun emplacement d'utilisation sur le compte, ou plus aucune licence disponible | `Update-MgUser -UsageLocation` ; comparer `ConsumedUnits` aux unités achetées et demander l'achat d'une licence |
| Le compte n'apparaît pas dans le centre d'administration Microsoft 365 | La synchronisation n'a pas encore eu lieu, ou le compte est dans une unité d'organisation qui n'est pas synchronisée | Attendre la prochaine synchronisation ; vérifier l'OU avec l'équipe qui gère la synchronisation |
| Le mot de passe temporaire fonctionne dans Windows, mais Microsoft 365 répond « Your account or password is incorrect » | Le mot de passe temporaire n'a pas été synchronisé vers Microsoft Entra ID (étape 2) | L'utilisateur change le mot de passe sur un PC du domaine, attend quelques minutes et réessaie. Si l'échec continue, escalader à l'équipe qui gère la synchronisation |
| Outlook indique que la boîte aux lettres n'existe pas | Licence attribuée trop récemment, ou sans le plan de service Exchange | [Runbook 15, étape 1](../15-Microsoft-365-Outlook-Basics/README.fr.md#étape-1--vérifier-le-compte-et-sa-licence) |
| La MFA est demandée à l'utilisateur, mais il n'a encore aucune méthode | Normal à la première connexion quand la MFA est exigée | Inscrire la méthode ensemble (étape 6) ; avec un Temporary Access Pass si l'utilisateur ne peut pas terminer la première connexion |
| Le Temporary Access Pass est refusé | Expiré, déjà utilisé (usage unique), ou méthode non activée pour cet utilisateur dans la politique | En créer un nouveau ; vérifier la politique Authentication methods |
| « Temporary Access Pass sign in was blocked due to User Credential Policy » | L'utilisateur n'est pas visé par la politique, le passe est utilisable plusieurs fois alors que la politique impose l'usage unique, ou un passe à usage unique a déjà servi | Vérifier qui est visé par la politique, puis créer un passe conforme |
| « Temporary Access Pass cannot be added to an external guest user » | Le compte est un invité d'une autre organisation ; seuls les invités internes peuvent recevoir un passe | L'invité se connecte avec les méthodes de sa propre organisation |
| Bureau et Documents ne sont pas sauvegardés dans OneDrive | OneDrive n'est pas connecté, ou les dossiers sont déjà redirigés par une ancienne stratégie Windows Folder Redirection, ce qui empêche le déplacement vers OneDrive | Se connecter d'abord à OneDrive ; si les dossiers pointent vers un serveur de fichiers, escalader à l'équipe qui gère les stratégies de groupe ([Microsoft Learn: known folders](https://learn.microsoft.com/en-us/sharepoint/redirect-known-folders)) |
| Une imprimante manque | Le groupe du service n'est pas celui que cible la GPO, ou le PC n'a pas encore appliqué la stratégie | `gpupdate /force`, fermer la session puis la rouvrir ; [imprimantes par GPO](../06-Printer-Troubleshooting/GPO-DEPLOYMENT.fr.md#dépannage) |
| Le PC demande la clé de récupération BitLocker le premier matin | Une modification du firmware ou du démarrage après le chiffrement | [Runbook 19](../19-BitLocker-Recovery/README.fr.md) |

## Retour arrière

- **L'entrée en fonction est annulée ou reportée :** désactivez le compte et retirez ses groupes comme dans le [runbook 05, cas 4](../05-Active-Directory-User-Management/README.fr.md#cas-4--départ-dun-employé), retirez la licence pour la libérer, et remettez l'équipement en stock en mettant à jour sa fiche d'inventaire.
- **Un mauvais groupe a été donné :** retirez-le immédiatement avec `Remove-ADGroupMember`, et notez-le dans le billet.
- **La MFA a été inscrite sur le mauvais téléphone :** l'utilisateur la retire de Security info, ou un Authentication Administrator utilise **Require re-register MFA** ([runbook 15, étape 2](../15-Microsoft-365-Outlook-Basics/README.fr.md#étape-2--vérifier-le-mot-de-passe-et-la-mfa)).

## Informations à fournir lors d'une escalade

```text
Nouvel employé / nom d'utilisateur      :
Date d'entrée en fonction               :
Demande approuvée par                   :
Étape qui bloque                        : demande / compte / licence / groupes / poste / bureau / MFA
Message d'erreur (exact)                :
Licence (SkuPartNumber) / UsageLocation :
Numéro d'inventaire du poste            :
Actions déjà faites                     :
```

## Travaux liés

- [Demande d'accueil, accès et fiche](ONBOARDING-REQUEST-AND-RECORD.fr.md) : champs de la demande, groupes de rôle, la fiche d'accueil et son utilisation au départ
- [Préparer le poste de travail](WORKSTATION-PREPARATION.fr.md) : Autopilot, PC réutilisé, Windows LAPS et le contrôle final avec [`Get-WorkstationReadiness.ps1`](Get-WorkstationReadiness.ps1)
- [05 Gestion des comptes d'utilisateurs Active Directory](../05-Active-Directory-User-Management/README.fr.md) : créer le compte, et le désactiver au départ
- [02 Installation propre de Windows 11](../02-Windows-11-Clean-Installation/README.fr.md) et [03 Déploiement de logiciels](../03-Software-Deployment/README.fr.md) : le poste de travail
- [15 Notions de base de Microsoft 365 et d'Outlook](../15-Microsoft-365-Outlook-Basics/README.fr.md) : licence, boîte aux lettres, MFA et boîtes aux lettres partagées
- [19 Procédure de récupération BitLocker](../19-BitLocker-Recovery/README.fr.md) : le mot de passe de récupération sauvegardé avant de remettre le PC
- [21 Liste de contrôle pour le provisionnement d'un téléphone IP](../21-IP-Phone-Provisioning/README.fr.md) : le téléphone de bureau

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Précédent : 21 Liste de contrôle pour le provisionnement d'un téléphone IP](../21-IP-Phone-Provisioning/README.fr.md) · [Sommaire](../README.fr.md#runbooks)
