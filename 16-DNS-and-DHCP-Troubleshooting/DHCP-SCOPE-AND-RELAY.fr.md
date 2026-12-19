# Étendues DHCP, baux et relais : quand tout un VLAN est sans adresse

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](DHCP-SCOPE-AND-RELAY.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](DHCP-SCOPE-AND-RELAY.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%20Server%20%7C%20Cisco%20IOS-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Le côté serveur du DHCP : le service, l'étendue d'un VLAN, ses options, ses baux, et le relais qui amène les requêtes des autres VLAN. |
| **Émetteur** | **bazeeza** |
| **Message** | Vérifier dans l'ordre que le serveur fonctionne et est autorisé, que l'étendue est active et pas pleine, que ses options sont correctes et que le relais transmet les requêtes. |
| **Récepteur** | Administrateurs systèmes et réseau débutants, techniciens du soutien technique avec un accès en lecture au serveur DHCP. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · module PowerShell DhcpServer, Cisco IOS CLI |
| **Référence** | [Microsoft: Guidance for troubleshooting DHCP](https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/troubleshoot-dhcp-guidance) · [Get-DhcpServerv4ScopeStatistics](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/get-dhcpserverv4scopestatistics) · [Get-DhcpServerv4Lease](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/get-dhcpserverv4lease) · [RFC 2131: DHCP](https://www.rfc-editor.org/rfc/rfc2131) |

---

> [!NOTE]
> **Points clés**
>
> - Vérifier dans l'ordre que le serveur fonctionne et est autorisé, que l'étendue est active et pas pleine, que ses options sont correctes et que le relais transmet les requêtes.
> - Dans un domaine, un serveur DHCP Windows qui n'est pas autorisé ne distribue aucune adresse.
> - Agrandir la plage, raccourcir le bail ou corriger une option de l'étendue relève d'une décision des administrateurs : faire une escalade avec `PercentageInUse` et `LeaseDuration`.
> - Aucun bail pour l'adresse MAC du client signifie que la requête n'a jamais atteint le serveur : vérifier `ip helper-address` sur la SVI, souvent manquant après un changement réseau.
> - Les étapes 1 à 4 ne font que lire ; noter l'ancienne valeur dans le billet de changement avant toute modification d'administrateur.
> - Vérifier qu'après `ipconfig /renew`, un PC touché reçoit un bail et que `Get-DhcpServerv4Lease` l'affiche sur le serveur.

## Objectif

L'étape 3 du [runbook DNS et DHCP](README.fr.md) a établi que le problème ne concerne pas un seul PC : un portable reconnu fonctionnel ne reçoit pas d'adresse non plus, ou tout un VLAN est touché. Cette page vérifie les quatre éléments qui peuvent couper le DHCP pour de nombreux utilisateurs à la fois, du serveur jusqu'au réseau, et indique lesquels le soutien technique peut corriger et lesquels relèvent d'une décision des administrateurs.

```mermaid
flowchart TD
    S1{"Étape 1 - service Running<br/>et serveur autorisé ?"} -->|Non autorisé| N1[Le serveur ne distribue aucune adresse]
    S1 -->|Oui| S2{"Étape 2 - étendue Active<br/>et pas pleine ?"}
    S2 -->|"Épuisée"| E2["Escalade avec PercentageInUse<br/>et LeaseDuration"]
    S2 -->|Oui| S3{"Étape 3 - options 3, 6 et 15<br/>correctes ?"}
    S3 -->|Non| E3["Corriger l'option de l'étendue<br/>(administrateurs)"]
    S3 -->|Oui| S4{"Étape 4 - bail pour<br/>cette adresse MAC ?"}
    S4 -->|"Oui, encore valide"| P["Problème entre le serveur<br/>et le PC, ou sur le PC"]
    S4 -->|Aucun bail| S5{"Étape 5 - ip helper-address<br/>sur la SVI ?"}
    S5 -->|"Aucune ligne, ou l'adresse d'un ancien serveur"| E5["Ajouter ip helper-address<br/>(équipe réseau)"]
```

## Prérequis

- [ ] Un accès en lecture au serveur DHCP : le groupe **DHCP Users** existe pour un accès en lecture seule, ce qui empêche toute modification par erreur
- [ ] Les **DHCP Server Tools** (RSAT) sur le poste d'administration, ou une session sur le serveur
- [ ] Le sous-réseau du VLAN touché (par exemple `192.168.10.0/24`) et, pour l'étape 5, un accès en lecture au routeur ou au commutateur de couche 3
- [ ] L'adresse MAC d'un appareil touché, tirée de `ipconfig /all` (**Physical Address**)

Les exemples utilisent un serveur DHCP nommé `dhcp01` à l'adresse `192.168.1.10` et un VLAN d'utilisateurs 10 en `192.168.10.0/24`. Les remplacer par les valeurs du site.

---

## Étape 1 — Le service fonctionne-t-il et est-il autorisé ?

```powershell
Get-Service -Name DHCPServer
Get-DhcpServerInDC
```

**Résultat attendu :** le service est `Running`, et le serveur figure dans la liste des serveurs DHCP autorisés dans Active Directory. Dans un domaine, un serveur DHCP Windows qui n'est pas autorisé ne distribue aucune adresse : cela protège le réseau contre un serveur installé par erreur.

## Étape 2 — L'étendue est-elle active et pas pleine ?

```powershell
Get-DhcpServerv4Scope -ComputerName dhcp01 |
    Select-Object ScopeId, Name, State, StartRange, EndRange, LeaseDuration
Get-DhcpServerv4ScopeStatistics -ComputerName dhcp01 |
    Where-Object PercentageInUse -gt 80
```

| Ce que vous voyez | Signification |
|---|---|
| `State` ne vaut pas `Active` | L'étendue existe mais ne distribue rien, souvent après une maintenance |
| `PercentageInUse` proche de 100 | L'étendue est épuisée : les nouveaux appareils ne reçoivent pas d'adresse, ceux qui ont déjà un bail le gardent jusqu'à son expiration |
| Aucune étendue avec le `ScopeId` du VLAN | Le serveur n'a pas de plage pour ce sous-réseau : la requête arrive mais ne peut pas recevoir de réponse |

Une étendue se remplit quand la plage est trop petite pour le VLAN, ou quand le bail est long et que beaucoup d'appareils passent (Wi-Fi invités, salle de formation). Agrandir la plage ou raccourcir le bail est une décision de conception : faire une escalade avec le pourcentage et la durée du bail.

## Étape 3 — Les options de l'étendue sont-elles correctes ?

```powershell
Get-DhcpServerv4OptionValue -ComputerName dhcp01 -ScopeId 192.168.10.0
Get-DhcpServerv4OptionValue -ComputerName dhcp01
```

La première commande liste les options de l'étendue, la deuxième les options définies pour tout le serveur. Une option d'étendue l'emporte sur une option de serveur.

| Option | Nom | Valeur attendue |
|---|---|---|
| 3 | Router | La passerelle de ce VLAN, par exemple `192.168.10.1` |
| 6 | DNS Servers | Les serveurs DNS internes, jamais un résolveur public sur un réseau de domaine |
| 15 | DNS Domain Name | Le domaine interne, par exemple `corp.example.com` : il devient le suffixe de connexion de l'étape 4 du runbook |

**Résultat attendu :** les valeurs correspondent à ce que les PC reçoivent dans `ipconfig /all`. Une option 3 erronée donne « une adresse mais pas d'Internet », une option 6 erronée donne « Internet mais pas de noms internes ». L'étendue d'un VLAN voix a généralement d'autres options, pour le serveur de provisionnement et l'heure des téléphones IP : voir [Options DHCP pour les téléphones IP](../21-IP-Phone-Provisioning/DHCP-OPTIONS-FOR-PHONES.fr.md).

## Étape 4 — Qu'est-il arrivé à ce client ?

```powershell
Get-DhcpServerv4Lease -ComputerName dhcp01 -ScopeId 192.168.10.0 |
    Where-Object ClientId -eq 'aa-bb-cc-dd-ee-ff'
Get-DhcpServerv4Reservation -ComputerName dhcp01 -ScopeId 192.168.10.0
Get-DhcpServerv4ExclusionRange -ComputerName dhcp01 -ScopeId 192.168.10.0
```

Écrire l'adresse MAC avec des tirets, comme le serveur la stocke dans `ClientId`. `ipconfig /all` l'affiche en majuscules, ce qui n'a pas d'importance : `-eq` n'est pas sensible à la casse dans PowerShell.

| Constat | Signification |
|---|---|
| Un bail pour cette adresse MAC, encore valide | Le serveur a répondu : le problème se trouve entre le serveur et le PC, ou sur le PC lui-même |
| Aucun bail | La requête n'a jamais atteint le serveur : vérifier le relais à l'étape 5 |
| Une réservation pour cette adresse MAC, avec une adresse déjà utilisée par un autre appareil | Conflit : la réservation ou l'autre appareil doit changer |
| Des baux nommés `BAD_ADDRESS` | Un client a refusé l'adresse offerte parce qu'un autre appareil l'utilisait déjà : un appareil statique dans la plage |

Un appareil statique (imprimante, caméra, serveur) dont l'adresse se trouve dans la plage mais pas dans une exclusion est une cause classique de conflits. La correction est une exclusion ou une réservation pour cette adresse : une modification réservée aux administrateurs.

Le serveur tient aussi un journal texte quotidien dans `%windir%\System32\dhcp\` (`DhcpSrvLog-Mon.log`, `DhcpSrvLog-Tue.log`...). Chaque fichier commence par une légende de ses codes d'événement ; y chercher l'adresse MAC du client pour voir chaque bail, renouvellement et refus avec son heure.

## Étape 5 — Le relais transmet-il les requêtes ?

Un DHCPDISCOVER est une diffusion (broadcast), et les routeurs ne transmettent pas les diffusions. Quand le serveur est dans un autre VLAN, la passerelle du VLAN des utilisateurs doit **relayer** la requête vers l'adresse du serveur. Sur Cisco IOS, c'est `ip helper-address` sur l'interface tournée vers les clients (la SVI `Vlan10` sur un commutateur de couche 3) :

```text
show running-config interface Vlan10
show ip interface Vlan10 | include Helper
```

**Résultat attendu :** `Helper address is 192.168.1.10`, l'adresse du serveur DHCP. Aucune ligne, ou l'adresse d'un ancien serveur, signifie que les requêtes de ce VLAN n'atteignent jamais le serveur : chaque appareil du VLAN qui a besoin d'un nouveau bail échoue, alors que les autres continuent de fonctionner jusqu'à l'expiration de leur bail.

La configuration correcte, appliquée par l'équipe réseau :

```text
configure terminal
interface Vlan10
 ip helper-address 192.168.1.10
end
```

Avec deux serveurs DHCP (basculement), l'interface a une ligne `ip helper-address` pour chaque serveur.

> [!NOTE]
> Un relais manquant apparaît souvent après un changement réseau : un nouveau VLAN, un commutateur cœur remplacé, une SVI déplacée vers un autre appareil. « Depuis la maintenance d'hier soir, le troisième étage n'a plus de réseau » mène d'abord ici.

---

## Vérification

- [ ] Le service est `Running` et le serveur figure dans la liste de `Get-DhcpServerInDC`
- [ ] L'étendue du VLAN est `Active` et utilisée à moins de 80 %
- [ ] Les options 3, 6 et 15 correspondent à la passerelle du VLAN, aux serveurs DNS internes et au domaine interne
- [ ] L'interface du VLAN des utilisateurs affiche `Helper address is` avec le bon serveur
- [ ] Après `ipconfig /renew`, un PC touché reçoit un bail et `Get-DhcpServerv4Lease` l'affiche sur le serveur

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Les nouveaux appareils échouent, les anciens fonctionnent | Étendue épuisée | Faire une escalade avec `PercentageInUse` et `LeaseDuration` ; les administrateurs agrandissent la plage ou raccourcissent le bail |
| Tout un VLAN échoue juste après un changement réseau | Relais manquant sur la nouvelle passerelle | Ajouter `ip helper-address` sur la SVI (équipe réseau) |
| Adresse reçue, mais pas de passerelle ou une mauvaise passerelle | Option 3 manquante ou erronée dans l'étendue | Corriger l'option de l'étendue (administrateurs) |
| Les noms internes échouent pour tout un VLAN | Option 6 ou 15 erronée dans l'étendue | Corriger l'option de l'étendue, puis `ipconfig /renew` sur un PC pour le prouver |
| Beaucoup de baux `BAD_ADDRESS` | Appareils statiques dans la plage | Les trouver, ajouter des exclusions ou des réservations |
| Le serveur a un bail pour le PC, le PC affiche toujours `169.254` | Le DHCPOFFER ne revient pas : pare-feu entre les VLAN, ou pare-feu ou client RPV (VPN) du PC lui-même | Tester avec un portable reconnu fonctionnel, vérifier le filtrage des ports UDP 67 et 68 |

## Retour arrière

Les étapes 1 à 4 ne font que lire. La modification du relais de l'étape 5 s'annule avec `no ip helper-address 192.168.1.10` sur la même interface. Les modifications d'étendue, d'option, d'exclusion et de réservation sont des modifications d'administrateurs : noter l'ancienne valeur dans le billet de changement avant de les appliquer, pour que la même commande avec l'ancienne valeur la rétablisse.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 16 : Dépannage DNS et DHCP (Windows)](README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Voir aussi : Enregistrements DNS et localisateur de contrôleur de domaine](DNS-RECORDS-AND-DC-LOCATOR.fr.md)
