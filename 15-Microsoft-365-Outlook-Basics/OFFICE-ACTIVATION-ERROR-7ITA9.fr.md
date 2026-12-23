# Erreur d'activation Office 7ita9 sur un PC personnel (code 3399811147)

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](OFFICE-ACTIVATION-ERROR-7ITA9.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](OFFICE-ACTIVATION-ERROR-7ITA9.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-15%E2%80%9330%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Microsoft%20365%20Apps-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Un cas réel : sur un PC personnel sous Windows 11 Éducation (livré avec Windows Famille), Microsoft 365 Apps ne s'activait pas avec un compte scolaire. La connexion fonctionnait, mais l'ouverture d'un document ou l'activation échouait avec `7ita9`, code `3399811147`. |
| **Émetteur** | **bazeeza** |
| **Message** | Convertir le code d'erreur, lire les journaux d'enregistrement de l'appareil et d'inscription MDM, comprendre pourquoi l'enregistrement était annulé, et bloquer l'inscription MDM sur un PC personnel pour que l'enregistrement reste en place. |
| **Récepteur** | Techniciens de soutien TI, et étudiants qui utilisent leur compte scolaire sur leur propre PC. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Windows PowerShell 5.1 |
| **Référence** | [Microsoft Learn: Mobile device enrollment](https://learn.microsoft.com/en-us/windows/client-management/mobile-device-enrollment) · [Microsoft Learn: What are Microsoft Entra registered devices?](https://learn.microsoft.com/en-us/entra/identity/devices/concept-device-registration) · [Microsoft Learn: Troubleshoot devices by using the dsregcmd command](https://learn.microsoft.com/en-us/entra/identity/devices/troubleshoot-device-dsregcmd) · [Microsoft Learn: Collect MDM logs](https://learn.microsoft.com/en-us/windows/client-management/mdm-collect-logs) |

Retour au [runbook 15, notions de base de Microsoft 365 et d'Outlook](README.fr.md).

---

> [!NOTE]
> **Points clés**
>
> - Le code `3399811147` vaut `0xCAA5004B` en hexadécimal : « Device information is missing ». Office ne peut pas obtenir de jeton parce que l'appareil n'est pas enregistré.
> - Une clé de produit avait fait passer Windows de l'édition Famille à l'édition Éducation. Éducation accepte la gestion par une organisation (MDM), Famille non.
> - Sous Éducation, l'ajout du compte scolaire tentait aussi une inscription MDM. L'inscription échouait, puis Windows annulait l'enregistrement de l'appareil qui venait de réussir.
> - La stratégie `Disable MDM Enrollment` (`DisableRegistration = 1`) fait enregistrer l'appareil sans l'inscrire, comme sous Windows Famille.
> - Vider les caches de connexion n'a soigné que des symptômes. La réponse était dans le journal d'inscription, avec plus d'un an d'échecs.

## Symptômes

- La connexion au compte scolaire dans Word fonctionnait, mais l'ouverture d'un document ou l'activation échouait avec :
  `Nous avons rencontré un problème. [7ita9]`, code `3399811147`.
- Dans **Paramètres** › **Comptes** › **Accès Professionnel ou Scolaire** › **Connecter** :
  `Device management could not be enabled`, code `-2145833241` (`0x80192ee7`).
- Le même compte fonctionnait sur d'autres PC.

## Cause

Trois faits mis bout à bout :

1. **L'édition de Windows avait changé.** Le PC était livré avec Windows **Famille**. Une clé de produit l'avait fait passer à Windows **Éducation**.
2. **Windows Éducation accepte d'être géré par une organisation (MDM).** Quand on ajoute un compte scolaire, il ne se contente pas d'enregistrer l'appareil : il tente aussi de l'inscrire à la gestion de l'école. Windows Famille ne peut pas être géré, donc il fait seulement l'enregistrement.
3. **L'inscription MDM échouait à chaque fois.** Le journal montrait des échecs depuis plus d'un an : soit `0x80192ee7` (serveur non joint), soit un refus du serveur (`DeviceNotSupported`, « Device Type Not Supported »). Après cet échec, Windows **annulait tout**, y compris l'enregistrement qui venait de réussir.

Sans appareil enregistré, Office ne pouvait pas obtenir de jeton auprès de l'école. Le journal le montrait par l'erreur `0xCAA5004B` (« Device information is missing »), l'erreur que désigne le code `3399811147`.

Les autres PC fonctionnaient très probablement parce qu'ils sont sous Windows Famille.

```mermaid
flowchart TD
    A["Ajout du compte scolaire"] --> R["Enregistrement de l'appareil réussi<br/>Join type: 5 (WORKPLACE)"]
    R --> E{"Édition de Windows"}
    E -->|Famille| OK["Enregistrement conservé<br/>Office obtient son jeton"]
    E -->|Éducation| M["Tentative d'inscription MDM"]
    M -->|"Échec : 0x80192ee7"| U["Annulation : WORKPLACE_UNJOIN"]
    U --> X["Aucun appareil enregistré<br/>0xCAA5004B, Word affiche 7ita9"]
    M -->|"Bloquée par DisableRegistration"| OK
    classDef good fill:#070d1c,stroke:#3fe0a0,color:#3fe0a0
    classDef bad fill:#070d1c,stroke:#ffb454,color:#ffb454
    class OK good
    class U,X bad
```

## Preuves

Le code `3399811147` en hexadécimal :

```powershell
'0x{0:X8}' -f 3399811147   # 0xCAA5004B : Device information is missing
```

L'appareil n'était pas enregistré :

```powershell
dsregcmd /status | Select-String 'WorkplaceJoined'   # WorkplaceJoined : NO
```

L'historique des inscriptions MDM : c'est ce journal qui a donné la réponse.

```powershell
Get-WinEvent -LogName 'Microsoft-Windows-DeviceManagement-Enterprise-Diagnostics-Provider/Enrollment' |
    Where-Object Id -in 9, 52, 71 |
    Format-Table TimeCreated, Id, Message -Wrap
```

La séquence d'un essai, dans `Microsoft-Windows-User Device Registration/Admin` :

- **Enregistrement réussi** : `Join type: 5 (WORKPLACE)`.
- **Échec MDM** : `0x80192ee7`.
- **Annulation** : `WORKPLACE_UNJOIN`.

L'édition actuelle, et l'édition d'origine :

```powershell
(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').EditionID
Get-ChildItem 'HKLM:\SYSTEM\Setup' | Where-Object PSChildName -like 'Source OS*' |
    ForEach-Object { (Get-ItemProperty $_.PSPath).EditionID }
```

## Correction

Activer la stratégie Windows **Disable MDM Enrollment** (Désactiver l'inscription MDM ; Configuration ordinateur › Modèles d'administration › Composants Windows › MDM). Windows enregistre alors l'appareil sans tenter de le faire gérer, comme sous Windows Famille.

La même stratégie dans le registre, depuis une fenêtre PowerShell **administrateur** :

```powershell
$key = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CurrentVersion\MDM'
New-Item -Path $key -Force | Out-Null
New-ItemProperty -Path $key -Name DisableRegistration -Value 1 -PropertyType DWord -Force
```

Ensuite :

1. **Paramètres** › **Comptes** › **Accès Professionnel ou Scolaire** › **Connecter**, puis entrer l'adresse scolaire.
2. Le message attendu est « Account added to this device ».
3. Ouvrir Word, se connecter dans **Fichier** › **Compte** et valider la vérification en deux étapes.

Le journal confirme que la stratégie a joué son rôle : `CanEnroll Error: MDM enrollment is not allowed. An external management agent or Group Policy has blocked MDM enrollment.` Cette fois, l'enregistrement reste en place.

**Résultat attendu :** le compte est ajouté, Office est activé et Word ouvre les documents.

## Vérification

```powershell
dsregcmd /status | Select-String 'WorkplaceJoined'   # WorkplaceJoined : YES
& "$env:ProgramFiles\Microsoft Office\root\Office16\vnextdiag.ps1" -action list   # "LicenseState": "Licensed"
```

## Retour arrière

Depuis une fenêtre PowerShell administrateur :

```powershell
Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CurrentVersion\MDM' -Name DisableRegistration
```

## Limites

- Cette correction vise un **PC personnel**. Elle empêche l'école de gérer l'appareil, ce qui est le but ici. Sur un PC fourni par une école ou un employeur, passer par son soutien TI.
- Si l'école exige un appareil géré pour accéder à ses services, ce réglage ne suffira pas.
- La correction de fond serait de revenir à Windows Famille, ce qui demande une réinstallation complète.

## Ce qui n'a pas marché

Ces essais ont été faits avant de trouver la cause. Ils n'ont rien réglé, mais ils ont permis d'écarter des pistes :

| Essai | Résultat |
|---|---|
| Vider le cache de connexion de Windows (`Microsoft.AAD.BrokerPlugin`), qui ne pouvait plus être déchiffré (`0x8009002C`) | Les erreurs de déchiffrement ont disparu, mais pas `7ita9` |
| Vider les caches `OneAuth`, `IdentityCache` et `TokenBroker\Cache` | Aucun effet |
| Réinitialiser la clé de registre `Identity` d'Office | Aucun effet |
| Contourner le composant de connexion de Windows (`DisableAADWAM`), ce que Microsoft déconseille | Ignoré par la version récente d'Office, puis retiré |
| Refuser la gestion (« Non, cette application uniquement ») | L'appareil restait non enregistré |

> [!WARNING]
> Ne jamais publier les sauvegardes de ces caches ou de cette clé de registre : elles contiennent des données de connexion.

## À retenir

- Lire **tous** les journaux, y compris l'historique : le journal `Enrollment` a montré que le problème durait depuis plus d'un an.
- Convertir un code d'erreur décimal en hexadécimal avant de le chercher (`3399811147` donne `0xCAA5004B`).
- Une clé de produit peut changer l'**édition** de Windows, et l'édition change la façon dont Windows traite les comptes d'organisation.
- Vider des caches au hasard soigne les symptômes, pas la cause.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 15 : notions de base de Microsoft 365 et d'Outlook](README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Voir aussi : Profils Outlook et mode Exchange mis en cache](OUTLOOK-PROFILE-AND-CACHE.fr.md)
