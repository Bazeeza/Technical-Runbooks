# Options DHCP pour les téléphones IP

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](DHCP-OPTIONS-FOR-PHONES.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](DHCP-OPTIONS-FOR-PHONES.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%20Server%20DHCP%20%7C%20Cisco%20IOS-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Les options DHCP qui indiquent à un téléphone IP où se trouve son serveur de provisionnement et quelle heure il est : 66, 150 et 42. |
| **Émetteur** | **bazeeza** |
| **Message** | Lire les options que fournit une étendue voix, définir les options du serveur de provisionnement et de NTP sur un serveur DHCP Windows ou dans un pool DHCP Cisco IOS, et prouver qu'un téléphone les a reçues. |
| **Récepteur** | Administrateurs réseau et systèmes, techniciens qui préparent un site pour des téléphones IP, étudiants en télécommunications. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · module PowerShell `DhcpServer`, serveur DHCP de Cisco IOS · les exemples utilisent des noms de documentation et des adresses privées |
| **Référence** | [RFC 2132: DHCP options (42, 66, 67)](https://datatracker.ietf.org/doc/html/rfc2132) · [RFC 5859: TFTP server address option (150)](https://datatracker.ietf.org/doc/html/rfc5859) · [Set-DhcpServerv4OptionValue](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/set-dhcpserverv4optionvalue) · [Add-DhcpServerv4OptionDefinition](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/add-dhcpserverv4optiondefinition) · [Add-DhcpServerv4Reservation](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/add-dhcpserverv4reservation) · [Microsoft: Introduction to DHCP policies](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/dn425039(v=ws.11)) · [Cisco Unified CME: network parameters, DHCP option 150](https://www.cisco.com/c/en/us/td/docs/voice_ip_comm/cucme/admin/configuration/manual/cmeadm/cmenetwk.html) |

---

> [!NOTE]
> **Points clés**
>
> - Un téléphone sorti de l'usine apprend l'adresse de son serveur de provisionnement par DHCP : quand cette option est absente ou erronée, il obtient une adresse, puis s'arrête sur une erreur de provisionnement ou de TFTP.
> - Définir seulement les options que les modèles de téléphones du site utilisent vraiment : 66 pour la plupart des marques de téléphones SIP, 150 pour les téléphones Cisco, et 42 pour les serveurs NTP.
> - Lire les options de l'étendue voix elle-même, pas seulement les options du serveur, car une option d'étendue l'emporte sur une option de serveur.
> - Sur un serveur DHCP Windows, l'option 150 n'est pas prédéfinie : lancer `Add-DhcpServerv4OptionDefinition` seulement quand `Get-DhcpServerv4OptionDefinition` renvoie une erreur indiquant que l'option n'existe pas.
> - Noter l'ancienne valeur dans le billet de changement avant toute modification.
> - Prouver le résultat sur la page d'état du téléphone, qui doit afficher le même serveur de provisionnement, et par son bail dans l'étendue voix.

## Objectif

Un téléphone sorti de l'usine ne sait rien du site : il apprend l'adresse de son serveur de provisionnement par DHCP, dans la même réponse qui lui donne son adresse IP. Quand cette option est absente ou erronée, le téléphone obtient une adresse, puis s'arrête sur une erreur de provisionnement ou de TFTP. Ce guide montre comment lire et définir ces options sur les deux serveurs DHCP les plus courants dans les petits et moyens sites.

Retour au runbook principal : [21 Liste de contrôle pour le provisionnement d'un téléphone IP](README.fr.md).

## Prérequis

- [ ] L'étendue voix (exemples ici : `192.168.20.0/24` sur le VLAN 20) et le serveur DHCP qui la dessert (exemples : le serveur Windows `dhcp01`, ou le routeur ou le commutateur Cisco du site)
- [ ] Le nom ou l'adresse du serveur de provisionnement (exemples : `prov.corp.example.com`, `192.168.1.20`) et le serveur NTP (exemple : `192.168.1.10`)
- [ ] Le guide de provisionnement du fabricant du téléphone : quelle option le modèle lit, et dans quel format
- [ ] Des droits d'administrateur sur le serveur DHCP pour toute modification, avec un billet de changement

---

## Les options

| Option | Nom | Valeur | Définie dans | Utilisée par |
|---|---|---|---|---|
| **66** | TFTP server name | Texte : un nom ou une adresse ; beaucoup de téléphones SIP acceptent aussi une URL comme `https://prov.corp.example.com/` | RFC 2132, section 9.4 | La plupart des marques de téléphones SIP |
| **67** | Bootfile name | Texte : un nom de fichier | RFC 2132, section 9.5 | Certains téléphones, pour nommer le premier fichier à télécharger |
| **150** | TFTP server address | Une ou plusieurs adresses IPv4 | RFC 5859 | Téléphones Cisco |
| **42** | NTP servers | Une ou plusieurs adresses IPv4 | RFC 2132, section 8.3 | Tout téléphone qui affiche l'heure ou vérifie des certificats |

Définir seulement les options que les modèles de téléphones du site utilisent vraiment : le guide de provisionnement du fabricant indique laquelle est lue en premier. L'étendue voix a aussi besoin des options habituelles 3 (routeur) et 6 (serveurs DNS), vérifiées dans [Étendues DHCP, baux et relais](../16-DNS-and-DHCP-Troubleshooting/DHCP-SCOPE-AND-RELAY.fr.md#étape-3--les-options-de-létendue-sont-elles-correctes-).

Trois faits de la RFC 5859 aident quand les deux options existent, ou quand l'option 150 liste plusieurs serveurs :

- Un appareil qui reçoit les deux devrait donner à l'option 150 la **priorité sur** l'option 66. Une ancienne valeur oubliée dans l'option 150 peut donc cacher une option 66 correcte.
- Les adresses sont listées par ordre de préférence, et le téléphone les essaie l'une après l'autre.
- Chaque adresse est essayée quatre fois, avec une attente de quatre secondes. Un premier serveur en panne n'arrête donc pas le téléphone, mais retarde chaque démarrage d'environ 16 secondes.

> [!IMPORTANT]
> Le guide du fabricant passe avant la règle générale. Le guide de CallManager de Cisco dit de **ne pas utiliser l'option 66 avec l'option 150** : sur un site qui a des téléphones Cisco et des téléphones d'une autre marque, donner à chaque marque sa propre option avec une stratégie DHCP, comme décrit [plus bas](#tester-dabord-une-nouvelle-valeur-sur-un-seul-téléphone), au lieu d'envoyer les deux à tout le monde. Les téléphones Yealink lisent aussi l'option 43 quand l'option 66 ne donne rien : vérifier qu'une option 43 destinée à d'autres équipements, comme des points d'accès, ne leur est pas envoyée. L'ordre complet pour chaque marque est dans [Fichiers de provisionnement, étape 3](PROVISIONING-FILES.fr.md#étape-3--trouver-quel-serveur-le-téléphone-utilise).

## Sur un serveur DHCP Windows

### Lire les options de l'étendue voix

```powershell
Get-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0
Get-DhcpServerv4OptionValue -ComputerName dhcp01
```

La première commande liste les options de l'étendue, la deuxième les options définies pour tout le serveur. Une option d'étendue l'emporte sur une option de serveur.

**Résultat attendu :** les lignes des options 3, 6 et 42, et 66 ou 150, avec les valeurs du site.

### Définir les options 66 et 42

Les options 66 et 42 sont prédéfinies sur un serveur DHCP Windows : elles peuvent être définies directement.

```powershell
Set-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0 -OptionId 66 -Value 'prov.corp.example.com'
Set-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0 -OptionId 42 -Value 192.168.1.10
```

### Définir l'option 150

L'option 150 n'est pas prédéfinie. Vérifier si elle a déjà été définie sur ce serveur, la définir une fois si ce n'est pas le cas, puis la régler dans l'étendue :

```powershell
Get-DhcpServerv4OptionDefinition -ComputerName dhcp01 -OptionId 150

Add-DhcpServerv4OptionDefinition -ComputerName dhcp01 -Name 'TFTP Server Address' -OptionId 150 -Type IPv4Address -MultiValued

Set-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0 -OptionId 150 -Value 192.168.1.20
```

Lancer `Add-DhcpServerv4OptionDefinition` seulement quand la première commande renvoie une erreur indiquant que l'option n'existe pas. Avec plusieurs serveurs de provisionnement, donner les adresses sous forme de liste : `-Value 192.168.1.20, 192.168.1.21`.

```mermaid
flowchart TD
    A["Get-DhcpServerv4OptionDefinition<br/>-OptionId 150"] --> B{"Erreur : l'option<br/>n'existe pas ?"}
    B -->|Oui| C["Add-DhcpServerv4OptionDefinition<br/>une fois sur ce serveur"]
    B -->|"Non, déjà définie"| D["Set-DhcpServerv4OptionValue<br/>dans l'étendue voix"]
    C --> D
    D --> E["Get-DhcpServerv4OptionValue affiche<br/>l'option 150 avec sa valeur"]
```

**Résultat attendu :** `Get-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0` affiche maintenant la nouvelle option avec sa valeur.

### Tester d'abord une nouvelle valeur sur un seul téléphone

Une mauvaise valeur dans l'étendue atteint tous les téléphones du site à leur prochain redémarrage. Une **réservation** a ses propres options, qui l'emportent sur celles de l'étendue : la modification peut donc être testée sur un seul téléphone :

```powershell
# Turn the current lease of the test phone into a reservation
Get-DhcpServerv4Lease -ComputerName dhcp01 -IPAddress 192.168.20.51 |
    Add-DhcpServerv4Reservation -ComputerName dhcp01
# Give the new value to this phone only, then restart it
Set-DhcpServerv4OptionValue -ComputerName dhcp01 -ReservedIP 192.168.20.51 -OptionId 66 -Value 'prov.corp.example.com'
```

Les commentaires signifient : transformer le bail actuel du téléphone de test en réservation ; donner la nouvelle valeur à ce téléphone seulement, puis le redémarrer.

Quand le téléphone se provisionne correctement, définir la même valeur dans l'étendue, puis retirer le test :

```powershell
Remove-DhcpServerv4OptionValue -ComputerName dhcp01 -ReservedIP 192.168.20.51 -OptionId 66
Remove-DhcpServerv4Reservation -ComputerName dhcp01 -IPAddress 192.168.20.51
```

Le serveur DHCP de Windows applique la valeur la plus précise : réservation, puis stratégie d'étendue, puis stratégie de serveur, puis étendue, puis serveur. Deux marques qui ont besoin de deux valeurs différentes dans la même étendue peuvent aussi profiter de cet ordre : une **stratégie DHCP** basée sur la classe de fournisseur, que le téléphone envoie dans l'option 60, donne à chaque marque sa propre option.

**Résultat attendu :** le téléphone de test utilise le nouveau serveur, et les autres téléphones n'ont pas changé.

## Sur un pool DHCP Cisco IOS

Dans les petits sites, le routeur ou le commutateur de couche 3 est souvent le serveur DHCP du VLAN voix :

```text
ip dhcp excluded-address 192.168.20.1 192.168.20.10
!
ip dhcp pool VOICE
 network 192.168.20.0 255.255.255.0
 default-router 192.168.20.1
 dns-server 192.168.1.10
 option 42 ip 192.168.1.10
 option 150 ip 192.168.1.20
```

Pour les téléphones qui lisent l'option 66, utiliser une valeur texte à la place de l'option 150 (pas en plus de celle-ci quand des téléphones Cisco partagent le pool, voir [les options](#les-options)) :

```text
ip dhcp pool VOICE
 option 66 ascii prov.corp.example.com
```

Pour lire le pool et ses baux :

```text
show running-config | section ip dhcp pool VOICE
show ip dhcp pool VOICE
show ip dhcp binding
```

**Résultat attendu :** le pool affiche les options définies, et ses baux comprennent des adresses attribuées aux téléphones.

## Prouver qu'un téléphone a reçu les options

1. Sur le téléphone, ouvrir la page d'état du réseau (menu ou page web) : elle affiche l'adresse, la passerelle et, sur la plupart des modèles, le serveur de provisionnement ou TFTP utilisé.
2. Sur un serveur DHCP Windows, trouver le bail du téléphone d'après son adresse MAC :

```powershell
Get-DhcpServerv4Lease -ComputerName dhcp01 -ScopeId 192.168.20.0 |
    Where-Object ClientId -eq '00-00-5e-00-53-01'
```

Remplacer `00-00-5e-00-53-01` (une adresse MAC de documentation) par l'adresse MAC du téléphone, écrite avec des tirets. Si rien n'est trouvé, le téléphone envoie peut-être un identifiant client différent de son adresse MAC : chercher alors le bail par l'adresse IP affichée sur le téléphone (`Get-DhcpServerv4Lease -ComputerName dhcp01 -IPAddress 192.168.20.51`).

3. Un téléphone qui a reçu l'option mais qui n'arrive toujours pas à se provisionner a maintenant un problème de serveur ou de fichier : le serveur de provisionnement doit répondre depuis le VLAN voix et contenir un fichier pour cette adresse MAC ([runbook 21, étape 1](README.fr.md#étape-1--préparer-le-compte-dans-le-pbx-et-le-fichier-de-provisionnement)).

> [!NOTE]
> Un téléphone dont le serveur de provisionnement a été saisi dans son propre menu, ou qui garde le serveur appris auparavant, peut ignorer une nouvelle valeur DHCP. Après la modification de l'option, redémarrer le téléphone ; s'il utilise encore l'ancien serveur, chercher dans ses paramètres un serveur manuel ou « alternate » (de secours).

---

## Vérification

- [ ] L'étendue voix fournit les options 3, 6 et 42, et l'option de provisionnement (66 ou 150) que lisent les modèles de téléphones
- [ ] La page d'état du téléphone affiche le même serveur de provisionnement
- [ ] Le téléphone a un bail dans l'étendue voix avec son adresse MAC

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| `Set-DhcpServerv4OptionValue` échoue pour l'option 150 | L'option n'est pas définie sur ce serveur | La définir avec `Add-DhcpServerv4OptionDefinition`, puis la régler de nouveau |
| Les téléphones d'une marque se provisionnent, ceux de l'autre marque non | Chaque marque lit une option différente, ou un format différent | Consulter le guide du fabricant ; définir l'option que lit cette marque |
| L'option est définie sur le serveur, mais le téléphone ne la reçoit pas | Définie sur une autre étendue ou un autre serveur, ou une option d'étendue la remplace | Lire les options de l'étendue voix elle-même, pas seulement les options du serveur |
| Mauvaise heure sur tous les téléphones | Option 42 absente, ou serveur NTP injoignable depuis le VLAN voix | Définir l'option 42 ; vérifier que le pare-feu autorise NTP (UDP 123) depuis le VLAN voix |

## Retour arrière

Noter l'ancienne valeur dans le billet de changement avant toute modification.

```powershell
Remove-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.20.0 -OptionId 150
```

Sur Cisco IOS, retirer une option avec la forme `no` dans le pool, par exemple `no option 150`. La nouvelle valeur n'atteint chaque téléphone que lorsqu'il renouvelle son bail ou redémarre.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 21 : Liste de contrôle pour le provisionnement d'un téléphone IP](README.fr.md) · [Sommaire](../README.fr.md#runbooks)
