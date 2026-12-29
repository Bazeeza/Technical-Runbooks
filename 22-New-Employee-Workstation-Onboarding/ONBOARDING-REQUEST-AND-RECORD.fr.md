# Demande d'accueil, accès et fiche

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](ONBOARDING-REQUEST-AND-RECORD.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](ONBOARDING-REQUEST-AND-RECORD.md)

![Level](https://img.shields.io/badge/Level-Beginner-3fe0a0?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-AD%20%7C%20Microsoft%20365-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Les trois documents autour d'un accueil : la demande qui le déclenche, les groupes de rôle qui définissent les accès, et la fiche qui liste ce qui a été remis. |
| **Émetteur** | **bazeeza** |
| **Message** | Recueillir les bonnes informations une seule fois, donner les accès selon le rôle, et noter chaque compte, groupe, licence et appareil, pour que le départ retire exactement ce que l'arrivée a ajouté. |
| **Récepteur** | Techniciens de soutien, chefs d'équipe qui rédigent les demandes d'accueil, étudiants en TI. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Windows PowerShell 5.1, module ActiveDirectory · les noms de groupes et les utilisateurs sont des exemples fictifs |
| **Référence** | [Microsoft Learn: New-ADUser](https://learn.microsoft.com/en-us/powershell/module/activedirectory/new-aduser) · [Microsoft Learn: Add users and assign licenses](https://learn.microsoft.com/en-us/microsoft-365/admin/add-users/add-users) · [Microsoft Learn: Assign licenses with PowerShell](https://learn.microsoft.com/en-us/microsoft-365/enterprise/assign-licenses-to-user-accounts-with-microsoft-365-powershell) |

---

> [!NOTE]
> **Points clés**
>
> - La demande est rédigée par les RH ou le gestionnaire, et approuvée avant la création de tout compte, avec une réponse à chaque champ du tableau.
> - Demander le rôle, pas une personne à copier : « Mêmes accès qu'Alex » copie tous les groupes qu'Alex a accumulés au fil des ans.
> - L'utilisateur ne reçoit des droits qu'à travers les groupes de rôle : deux personnes qui occupent le même poste reçoivent les mêmes accès, et le départ les retire en retirant les groupes.
> - Remplir la fiche d'accueil et la joindre au billet, sans mot de passe, ni passe d'accès temporaire, ni clé de récupération.
> - Chaque ligne de la fiche est une chose que le départ doit défaire.
> - Vérifier que les groupes accordés correspondent aux groupes de rôle de la demande, et que `Get-ADPrincipalGroupMembership` n'affiche aucun autre groupe.

## Objectif

La plupart des retards d'accueil viennent d'une demande à laquelle il manque une réponse, et la plupart des accès oubliés au départ viennent d'une arrivée qui n'a jamais été consignée. Ce guide donne les champs à demander, une façon de traduire un poste en liste de groupes, et une fiche à remplir. Il accompagne le [runbook 22](README.fr.md).

## La demande

La demande est rédigée par les RH ou le gestionnaire, et approuvée avant la création de tout compte. Chaque champ a sa raison d'être :

| Champ | Exemple | Pourquoi il est nécessaire |
|---|---|---|
| Nom complet, tel qu'il apparaîtra | Jane Doe | Le nom d'affichage, le nom d'utilisateur et l'adresse de courriel suivent la règle de nommage du site |
| Date d'entrée en fonction | 2027-01-11 | Tout est prêt la veille ; le compte peut rester désactivé jusqu'à cette date |
| Titre et service | Comptable, Finances | Titre affiché dans le carnet d'adresses ; le service détermine les groupes de rôle |
| Gestionnaire | Sam Lee | Approuve la demande et les accès, reçoit les informations du compte |
| Lieu de travail | Siège social, 3e étage, bureau 3-14 | Unité d'organisation, imprimantes, prise réseau et téléphone |
| Type d'emploi et date de fin | Contrat jusqu'au 2027-06-30 | Un compte qui a une date de fin peut être configuré pour expirer (`-AccountExpirationDate`). Le compte expire au début de la date donnée : indiquez le lendemain du dernier jour de travail |
| Matériel | Ordinateur portable, station d'accueil, deux écrans, casque d'écoute, téléphone de bureau | Préparé et testé avant le premier jour |
| Rôle ou accès nécessaires | Équipe des finances : application comptable, dossier partagé Finances, boîte aux lettres partagée `finance@` | Traduits en groupes de rôle, jamais copiés d'un collègue |
| Licence | Le type de licence qu'utilise le rôle | Attribuée à l'avance, pour que la boîte aux lettres soit prête |
| Approuvé par | Nom et date dans le billet | Preuve que l'accès a été demandé par une personne autorisée à le demander |

> [!TIP]
> Demandez le **rôle**, pas une personne à copier. « Mêmes accès qu'Alex » copie tous les groupes qu'Alex a accumulés au fil des ans, y compris ceux d'un ancien poste.

> [!WARNING]
> **La date d'expiration d'Active Directory ne se rend pas à Microsoft 365.** Avec la synchronisation du hachage des mots de passe, un compte expiré dans Active Directory reste actif dans Microsoft Entra ID : le courriel et les fichiers restent donc ouverts ([Microsoft Learn: account expiration](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-password-hash-synchronization)). Microsoft recommande de désactiver les comptes expirés avec un script planifié. Dans tous les cas, ouvrez un billet de départ pour la date de fin dès le début du contrat.

```powershell
# Accounts that expire in the next 30 days, to plan the departures
Search-ADAccount -AccountExpiring -TimeSpan 30.00:00:00 -UsersOnly | Select-Object Name, SamAccountName, AccountExpirationDate

# Expired accounts that are still enabled: disable them with runbook 05, case 4
Search-ADAccount -AccountExpired -UsersOnly | Where-Object Enabled | Select-Object Name, SamAccountName, AccountExpirationDate
```

Les commentaires signifient : les comptes qui expirent dans les 30 prochains jours, pour planifier les départs ; les comptes expirés qui sont encore activés, à désactiver avec le runbook 05, cas 4.

## Groupes de rôle

Un groupe de rôle regroupe tous les accès dont un poste a besoin. L'utilisateur est ajouté à un ou deux groupes de rôle, et ce sont les groupes de rôle qui reçoivent les droits (dossiers, applications, imprimantes, boîtes aux lettres partagées). Exemple pour un petit bureau :

| Groupe de rôle | Donne accès à | Membres |
|---|---|---|
| `GRP-Finance` | Dossier partagé Finances, application comptable, imprimante des Finances (ciblage par GPO) | Employés des Finances |
| `GRP-Finance-Mailbox` | Full Access et Send As sur la boîte aux lettres partagée `finance@` | Employés des Finances qui répondent à cette boîte aux lettres |
| `GRP-Reception` | Dossier partagé de la réception, boîte aux lettres partagée `info@`, imprimante du hall d'entrée | Employés de la réception |
| `GRP-AllStaff` | Intranet de l'entreprise, imprimantes communes | Tous les employés |

L'utilisateur ne reçoit des droits qu'à travers les groupes de rôle, comme dans les commandes ci-dessous pour un employé des Finances :

```mermaid
flowchart LR
    U[Nouvel employé des Finances] --> G1[GRP-Finance]
    U --> G2[GRP-AllStaff]
    G1 --> R1[Dossier partagé Finances]
    G1 --> R2[Application comptable]
    G1 --> R3["Imprimante des Finances (ciblage par GPO)"]
    G2 --> R4["Intranet de l'entreprise"]
    G2 --> R5[Imprimantes communes]
```

> [!NOTE]
> Un groupe qui reçoit des permissions sur une boîte aux lettres partagée dans Exchange Online doit être un groupe de sécurité à extension messagerie. Full Access accordé à un groupe n'ajoute pas la boîte aux lettres dans Outlook automatiquement (pas de mappage automatique) : chaque membre l'ajoute une fois, comme dans [Boîtes aux lettres partagées et permissions](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.fr.md#étape-1--accorder-full-access).

```powershell
# Give the access of the role
Add-ADGroupMember -Identity 'GRP-Finance' -Members jdoe
Add-ADGroupMember -Identity 'GRP-AllStaff' -Members jdoe

# Who is already in the role group, to compare with the request
Get-ADGroupMember -Identity 'GRP-Finance' | Select-Object Name, SamAccountName
```

Les commentaires signifient : donner les accès du rôle ; qui fait déjà partie du groupe de rôle, pour comparer avec la demande.

Pourquoi des groupes et non des droits directs :

- **Cohérent** : deux personnes qui occupent le même poste reçoivent les mêmes accès.
- **Visible** : `Get-ADPrincipalGroupMembership` liste tout ce qu'un utilisateur possède ; un droit accordé directement sur un dossier n'y apparaît pas.
- **Révocable** : au départ, retirer les groupes retire les accès, comme dans le [runbook 05, cas 4](../05-Active-Directory-User-Management/README.fr.md#cas-4--départ-dun-employé).

## Comparer les groupes avec le rôle

[`Compare-RoleAccess.ps1`](Compare-RoleAccess.ps1) compare les groupes d'un utilisateur avec ceux de son rôle. Il a besoin d'un fichier qui décrit les rôles, tenu par l'équipe qui gère les comptes :

```text
Role,Group
Finance,GRP-Finance
Finance,GRP-Finance-Mailbox
Reception,GRP-Reception
AllStaff,GRP-AllStaff
```

```powershell
# Export the groups of the user, then compare them with the role in the request
Get-ADPrincipalGroupMembership jdoe | Select-Object Name | Export-Csv .\jdoe.csv -NoTypeInformation -Encoding UTF8
.\Compare-RoleAccess.ps1 -RolePath .\roles.csv -Role Finance, AllStaff -GroupPath .\jdoe.csv
```

Le commentaire signifie : exporter les groupes de l'utilisateur, puis les comparer avec le rôle de la demande.

| Statut | Signification | Que faire |
|---|---|---|
| `OK` | Le rôle donne ce groupe et l'utilisateur l'a | Rien |
| `Missing` | Le rôle donne ce groupe et l'utilisateur ne l'a pas | Ajouter l'utilisateur au groupe |
| `Extra` | Aucun rôle de l'utilisateur ne donne ce groupe | Le retirer, ou trouver son approbation. `GivenBy` montre quel autre rôle le donne |

Une ligne où `Privileged` vaut `True` est un groupe d'administration d'Active Directory : traitez-la en premier. Le script lit deux fichiers et ne change rien. Il voit seulement les appartenances directes, pas un groupe reçu par un autre groupe.

## Quand l'employé change de poste

Un changement de poste, c'est une arrivée et un départ le même jour. Les nouveaux accès sont toujours demandés, parce que l'employé en a besoin. Les anciens sont souvent oubliés, parce qu'ils ne manquent à personne : après quelques changements, un seul compte peut ouvrir les dossiers de plusieurs services.

1. **Partez d'une demande approuvée**, comme pour une arrivée : nouveau rôle, date, nouveau gestionnaire. Demandez à l'ancien gestionnaire jusqu'à quand les anciens accès sont nécessaires, si une passation est prévue.
2. **Comparez** les groupes actuels avec le **nouveau** rôle. Les groupes `Extra` sont ceux du poste précédent :

```powershell
.\Compare-RoleAccess.ps1 -RolePath .\roles.csv -Role Reception, AllStaff -GroupPath .\jdoe.csv | Where-Object Status -ne 'OK'
```

3. **Ajoutez** les groupes `Missing`, puis **retirez** les groupes `Extra` à la date convenue. Gardez `jdoe.csv` dans le billet : il rend un retour arrière possible.
4. **Mettez le compte à jour** : titre, service et gestionnaire, et l'unité d'organisation si les règles du site en dépendent.
5. **Vérifiez ce qui ne suit pas les groupes** : les permissions données directement sur une boîte aux lettres partagée, la licence, les applications de l'ancien rôle, le téléphone de bureau.
6. **Mettez à jour la fiche d'accueil**, pour que le départ définitif commence avec la bonne liste. L'utilisateur ferme sa session et la rouvre pour recevoir les nouveaux groupes.

```powershell
Set-ADUser -Identity jdoe -Title 'Receptionist' -Department 'Reception' -Manager 'slee'
```

**Résultat attendu :** une deuxième comparaison, avec une nouvelle exportation, n'affiche que `OK`.

## Le message avant la première journée

L'employé n'a pas encore de boîte aux lettres de l'entreprise : le message passe donc par le gestionnaire ou les RH. Il dit quoi apporter et ce qui va se passer, et il ne contient aucun mot de passe. Le nom d'utilisateur n'y est pas non plus : il est donné à la séance, après la vérification d'identité.

```text
Objet : Votre première journée - poste de travail et comptes

Bonjour,

Votre poste de travail sera prêt pour votre première journée, le <DATE>.
Un technicien vous rencontrera à <HEURE>, à <LIEU>, pendant 20 à 30 minutes.

Veuillez apporter :
- une pièce d'identité avec photo ;
- votre téléphone cellulaire, chargé : il servira à protéger votre compte.

Le technicien vous donnera votre mot de passe en personne. Le soutien technique
ne demande jamais un mot de passe par courriel, par texto ou par téléphone.

Questions avant cette journée : <TÉLÉPHONE OU PORTAIL DU SOUTIEN TECHNIQUE>
```

> [!TIP]
> Si l'employé n'a pas de téléphone intelligent ou ne veut pas utiliser son téléphone personnel pour le travail, il faut le savoir **avant** la première journée : le gestionnaire et l'équipe des identités peuvent alors prévoir une autre méthode permise par la politique, comme une clé de sécurité.

## La fiche d'accueil

Remplissez-la à l'étape 7 du [runbook 22](README.fr.md#étape-7--consigner-et-faire-le-suivi) et joignez-la au billet. N'y inscrivez ni mot de passe, ni passe d'accès temporaire (Temporary Access Pass), ni clé de récupération.

```text
FICHE D'ACCUEIL
Utilisateur / nom d'utilisateur                   : Jane Doe / jdoe
Date d'entrée en fonction                         : 2027-01-11
Billet de demande / approuvé par                  : #12345 / Sam Lee, 2027-01-04
Compte créé dans                                  : Active Directory, synchronisé / infonuagique seulement
Unité d'organisation                              : OU=Users,OU=HeadOffice,DC=contoso,DC=com
Expiration du compte                              : jamais / 2027-07-01
Licence (SkuPartNumber)                           :
Emplacement d'utilisation                         : CA
Groupes de rôle                                   : GRP-Finance, GRP-Finance-Mailbox, GRP-AllStaff
Boîtes aux lettres partagées et permission        : finance@ (Full Access, Send As, par GRP-Finance-Mailbox)
Applications installées pour le rôle              :
Poste de travail : modèle / inventaire / nom      :
Mot de passe de récupération BitLocker sauvegardé : oui (AD / Entra ID)
Mot de passe admin local sauvegardé (LAPS)        : oui (AD / Entra ID) / non utilisé ici
Méthode de préparation                            : installation propre / Autopilot / Autopilot Reset
Contrôle final : date / lignes à corriger         : 2027-01-08 / aucune
Bureau : prise / port du commutateur / poste      :
Autre matériel et numéros d'inventaire            :
Identité vérifiée le premier jour par             :
MFA inscrite par l'utilisateur                    : oui / type de méthode
Suivi de la première semaine fait le              :
```

## Utiliser la fiche au départ

Chaque ligne de la fiche est une chose que le départ doit défaire :

| Ligne de la fiche d'accueil | Au départ | Où |
|---|---|---|
| Compte | Désactivé d'abord, supprimé après la période de conservation | [Runbook 05, cas 4](../05-Active-Directory-User-Management/README.fr.md#cas-4--départ-dun-employé) |
| Groupes de rôle | Exportés en CSV, puis retirés | [Runbook 05, cas 4](../05-Active-Directory-User-Management/README.fr.md#cas-4--départ-dun-employé) |
| Boîtes aux lettres partagées | Permissions retirées le jour même | [Boîtes aux lettres partagées, étape 4](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.fr.md#étape-4--retirer-laccès-quand-il-nest-plus-nécessaire) |
| Licence | Retirée une fois la boîte aux lettres traitée (convertie en boîte aux lettres partagée ou conservée selon les règles de rétention), pour qu'elle soit libre pour le prochain employé. Une boîte aux lettres sans licence est supprimée après une période de grâce | Centre d'administration Microsoft 365 › **Users** › **Active users** › l'utilisateur › **Licenses and apps** |
| Fichiers OneDrive | Un autre employé reçoit l'accès avant la suppression du compte | Voir les délais ci-dessous |
| Poste de travail et matériel | Retournés, vérifiés d'après les numéros d'inventaire, données traitées selon la procédure de départ, puis réinstallés ou réinitialisés. Un PC qui quitte l'organisation est aussi retiré d'Autopilot | [Réutiliser le PC d'un ancien employé](WORKSTATION-PREPARATION.fr.md#étape-3--réutiliser-le-pc-dun-ancien-employé), [runbook 02](../02-Windows-11-Clean-Installation/README.fr.md) |
| Téléphone de bureau et poste | Poste désactivé ou réattribué par l'équipe téléphonie, téléphone réinitialisé | [Runbook 21, retour arrière](../21-IP-Phone-Provisioning/README.fr.md#retour-arrière) |

Trois actions lancent un compte à rebours. Sans stratégie de rétention ni conservation, les données sont perdues à la fin :

| Action | Ce que Microsoft garde par défaut |
|---|---|
| Licence retirée | Courriel, contacts et calendrier pendant 30 jours, puis suppression définitive |
| Compte supprimé | Contenu de la boîte aux lettres et de OneDrive pendant 30 jours ; le compte peut être restauré pendant ce temps |
| Appareil supprimé de Microsoft Entra ID | Rien : le mot de passe d'administrateur local sauvegardé par Windows LAPS est perdu immédiatement |

Bloquer la connexion ne lance aucun compte à rebours. C'est pourquoi l'ordre est le suivant : bloquer d'abord, sauvegarder ou transmettre les données, retirer ensuite la licence, et supprimer le compte en dernier ([Microsoft Learn: remove a former employee](https://learn.microsoft.com/en-us/microsoft-365/admin/add-users/remove-former-employee), [OneDrive retention](https://learn.microsoft.com/en-us/sharepoint/retention-and-deletion)).

---

## Vérification

- [ ] La demande contient tous les champs du tableau, et l'approbation se trouve dans le billet
- [ ] Les groupes accordés correspondent aux groupes de rôle de la demande, et `Get-ADPrincipalGroupMembership` n'affiche aucun autre groupe
- [ ] La fiche d'accueil est jointe au billet et ne contient aucun mot de passe, aucun passe ni aucune clé

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Le gestionnaire ne sait pas dire quels groupes sont nécessaires | Aucun groupe de rôle n'est encore défini pour cette équipe | Demander ce que la personne doit ouvrir le premier jour ; créer ou documenter le groupe de rôle avec le chef d'équipe, plutôt qu'un droit direct ponctuel |
| Un nouvel employé a plus d'accès que ses collègues qui occupent le même poste | Groupes copiés d'un autre utilisateur | Comparer avec `Get-ADGroupMember` sur le groupe de rôle ; retirer les groupes en trop et le noter dans le billet |
| Un employé ouvre encore les dossiers d'un ancien service | Les groupes de l'ancien rôle n'ont pas été retirés au changement de poste | [Comparer les groupes avec le rôle actuel](#comparer-les-groupes-avec-le-rôle) et retirer les groupes `Extra` |
| Un départ laisse des accès derrière lui | Accès accordé en dehors des groupes, ou non inscrit dans la fiche | Vérifier la fiche et les permissions du dossier ; déplacer le droit vers un groupe de rôle pour la prochaine personne |

## Retour arrière

La fiche et la demande sont des documents : il n'y a rien à défaire. Un groupe ajouté par erreur est retiré avec `Remove-ADGroupMember -Identity '<group>' -Members jdoe`, et le changement est noté dans le billet.

## Travaux liés

- [22 Accueil d'un nouvel employé et préparation de son poste de travail](README.fr.md) : la séquence complète
- [05 Gestion des comptes d'utilisateurs Active Directory](../05-Active-Directory-User-Management/README.fr.md) : créer, désactiver, groupes
- [Boîtes aux lettres partagées et permissions de boîte aux lettres](../15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.fr.md) : accorder et retirer l'accès à une boîte aux lettres

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 22 : Accueil d'un nouvel employé](README.fr.md) · [Sommaire](../README.fr.md#runbooks)
