# Dépannage DNS et DHCP (Windows)

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner%20to%20Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9330%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Windows%20Server-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Un poste de travail Windows qui ne reçoit aucune adresse, reçoit une mauvaise adresse ou ne résout pas les noms. |
| **Émetteur** | **bazeeza** |
| **Message** | Lire le bail et les paramètres DNS, prouver si la panne vient du client, du chemin ou du serveur, corriger ce que le soutien technique peut corriger et faire une escalade pour le reste, avec des preuves. |
| **Récepteur** | Techniciens du soutien technique, administrateurs systèmes et réseau débutants. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Windows PowerShell et invite de commandes, modules DhcpServer et DnsServer côté serveur |
| **Référence** | [Microsoft: Guidance for troubleshooting DHCP](https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/troubleshoot-dhcp-guidance) · [ipconfig](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig) · [Get-NetIPConfiguration](https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-netipconfiguration) · [Resolve-DnsName](https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname) · [Clear-DnsClientCache](https://learn.microsoft.com/en-us/powershell/module/dnsclient/clear-dnsclientcache) · [Get-DnsServerResourceRecord](https://learn.microsoft.com/en-us/powershell/module/dnsserver/get-dnsserverresourcerecord) · [RFC 2131: DHCP](https://www.rfc-editor.org/rfc/rfc2131) · [RFC 3927: IPv4 link-local addresses](https://www.rfc-editor.org/rfc/rfc3927) |

---

> [!NOTE]
> **Points clés**
>
> - Vérifier le DHCP en premier, car les adresses des serveurs DNS arrivent généralement dans le bail DHCP.
> - Lire le bail avec `ipconfig /all` : une adresse `169.254.x.x` signifie qu'aucun serveur DHCP n'a répondu.
> - Localiser la panne en demandant si un autre appareil branché sur la même prise murale ou dans le même VLAN reçoit une adresse, et faire une escalade tout de suite si tout un VLAN est touché.
> - Vider le cache du résolveur, puis utiliser `Resolve-DnsName` avec `-DnsOnly -NoHostsFile` pour prouver si la réponse vient du DNS ou du fichier `hosts` et du cache.
> - Copier dans le billet les lignes inattendues du fichier `hosts` au lieu de les supprimer, et laisser les enregistrements périmés du serveur aux administrateurs DNS.
> - Faire une escalade avec les faits dont l'équipe systèmes ou réseau a besoin : adresse, serveur DHCP, serveurs DNS et nom testé.

## Objectif

Les étapes 2 et 5 du runbook [04 Dépannage réseau](../04-Network-Troubleshooting/README.fr.md) indiquent **que** le DHCP ou le DNS échoue. Ce runbook va un niveau plus loin et indique **où** : sur le poste de travail, sur le chemin vers le serveur ou sur le serveur lui-même. À la fin, le poste de travail a un bail valide et résout les noms internes comme les noms publics, ou le billet contient les faits exacts dont l'équipe systèmes ou réseau a besoin.

Fichiers associés :

- [`Get-DnsDhcpStatus.ps1`](Get-DnsDhcpStatus.ps1) : rapport en lecture seule du bail, des paramètres DNS, du fichier `hosts` et des tests de noms, pour le billet.
- [Étendues DHCP, baux et relais](DHCP-SCOPE-AND-RELAY.fr.md) : vérifications côté serveur quand tout un VLAN est sans adresse.
- [Enregistrements DNS et localisateur de contrôleur de domaine](DNS-RECORDS-AND-DC-LOCATOR.fr.md) : types d'enregistrements, TTL et enregistrements SRV d'un domaine.

## Prérequis

- [ ] Un accès au poste de travail (sur place ou par [soutien à distance](../07-Remote-Support/README.fr.md)), PowerShell, des droits d'administrateur pour les commandes de réparation
- [ ] Les valeurs attendues, si elles sont connues : sous-réseau et passerelle du VLAN de l'utilisateur, serveurs DNS internes, nom du domaine interne
- [ ] Pour l'étape 7 et le [guide des étendues et du relais](DHCP-SCOPE-AND-RELAY.fr.md) seulement : un accès en lecture au serveur DHCP ou DNS (outils RSAT ou session sur le serveur)

---

## Comment DHCP et DNS fonctionnent ensemble

```mermaid
sequenceDiagram
    participant PC as Poste de travail
    participant SW as Commutateur et passerelle
    participant DHCP as Serveur DHCP
    participant DNS as Serveur DNS
    PC->>SW: DHCPDISCOVER, diffusion UDP 67
    SW->>DHCP: relayé par ip helper-address quand le serveur est dans un autre VLAN
    DHCP-->>PC: DHCPOFFER avec adresse, masque, passerelle, serveurs DNS, durée du bail
    PC->>DHCP: DHCPREQUEST pour l'adresse offerte
    DHCP-->>PC: DHCPACK, le bail commence
    PC->>DNS: requête pour intranet.corp.example.com
    DNS-->>PC: enregistrement A, mis en cache par le service Client DNS
```

Le DNS dépend du DHCP : les adresses des serveurs DNS arrivent généralement **dans** le bail DHCP. Un PC sans bail, ou avec un bail d'un mauvais serveur, a aussi les mauvais serveurs DNS. C'est pourquoi le DHCP est vérifié en premier.

| Terme | Signification |
|---|---|
| **DORA** | Discover, Offer, Request, Acknowledge : les quatre messages d'un nouveau bail. Discover est une diffusion (broadcast) : il ne traverse donc pas un routeur sans **relais DHCP** |
| **Bail** | L'adresse est prêtée pour une durée limitée. Le client tente de renouveler à 50 % du bail et, si son serveur ne répond pas, interroge n'importe quel serveur à 87,5 % (RFC 2131) |
| **APIPA** | `169.254.x.x` : l'adresse que Windows se donne quand aucun serveur DHCP n'a répondu (RFC 3927). Elle ne fonctionne qu'avec d'autres hôtes APIPA sur le même lien |
| **Étendue** | La plage d'adresses qu'un serveur DHCP distribue pour un sous-réseau, avec ses options (routeur, serveurs DNS, nom de domaine) |
| **Cache du résolveur** | Windows garde chaque réponse, bonne ou mauvaise, pendant la durée de vie (TTL) de l'enregistrement : un enregistrement corrigé peut sembler encore en panne tant que le cache n'est pas vidé |

---

## Étape 1 — Lire la configuration du client

```powershell
Get-NetIPConfiguration -Detailed
```

```cmd
ipconfig /all
```

Lire la carte active dans la sortie de `ipconfig /all` :

| Champ | Normal | À quoi ressemble un problème |
|---|---|---|
| **DHCP Enabled** | `Yes` | `No` : quelqu'un a défini une adresse statique, voir la section Retour arrière |
| **IPv4 Address** | Dans le sous-réseau attendu, suivie de `(Preferred)` | **`Autoconfiguration IPv4 Address 169.254.x.x`** : aucune réponse DHCP · une adresse dans un sous-réseau inattendu : mauvais VLAN ou serveur DHCP non autorisé · `(Duplicate)` : un autre appareil utilise la même adresse |
| **Lease Obtained / Lease Expires** | Récent, expiration dans le futur | Date ancienne ou absente : le bail n'a jamais été renouvelé |
| **DHCP Server** | Le serveur DHCP de l'organisation | Une adresse inconnue, souvent un routeur grand public branché sur le réseau |
| **DNS Servers** | Les serveurs DNS internes | Des résolveurs publics ou l'adresse d'un routeur domestique sur un PC du domaine : les noms internes échoueront |

**Résultat attendu :** chaque champ correspond aux valeurs attendues. Noter le serveur DHCP et les serveurs DNS pour le billet.

## Étape 2 — Demander un nouveau bail

```cmd
ipconfig /release
ipconfig /renew
```

`/release` rend l'adresse et `/renew` lance un nouvel échange DORA. Dans une session à distance, la connexion tombe au moment de `/release` : lancer les deux commandes sur une seule ligne (`ipconfig /release && ipconfig /renew` dans l'invite de commandes, `ipconfig /release; ipconfig /renew` dans Windows PowerShell 5.1) ou demander plutôt à l'utilisateur de redémarrer le PC.

**Résultat attendu :** une adresse valide en quelques secondes. Si `/renew` attend environ une minute puis échoue, le message Discover n'atteint aucun serveur : passer à l'étape 3.

Pour voir les messages du client DHCP lui-même :

```powershell
Get-WinEvent -ListLog *Dhcp* | Select-Object LogName, RecordCount
Get-WinEvent -LogName 'Microsoft-Windows-Dhcp-Client/Admin' -MaxEvents 20 |
    Format-Table TimeCreated, Id, Message -Wrap
```

| ID | Niveau | Ce que dit le client | Interprétation |
|---|---|---|---|
| 1001 | Error | Le serveur DHCP n'a attribué aucune adresse | Même cas que `169.254.x.x` : passer à l'étape 3 |
| 1002 | Error | Le serveur DHCP a refusé le bail (DHCPNACK) | Le PC a demandé une adresse que le serveur refuse : souvent un PC déplacé dans un autre sous-réseau. Comparer le serveur DHCP avec celui qui est attendu |
| 1003 | Warning | L'adresse n'a pas pu être renouvelée | Le serveur ou le relais ne répond pas ; le PC garde son adresse jusqu'à l'expiration du bail |
| 1005 | Warning | L'adresse est déjà utilisée sur le réseau | Conflit avec un autre appareil : voir `(Duplicate)` dans le tableau de dépannage |
| 1007 | Information | Le PC a configuré lui-même son adresse | La date où le PC s'est donné une adresse, utile à comparer avec un changement réseau |

Un événement 1003 avant l'appel de l'utilisateur montre que le DHCP échouait déjà pendant que l'ancien bail fonctionnait encore.

## Étape 3 — Localiser la panne : client, chemin ou serveur

Une seule question sépare les trois cas : **un autre appareil branché sur la même prise murale ou dans le même VLAN reçoit-il une adresse ?**

| Test | Résultat | Conclusion |
|---|---|---|
| Brancher un portable reconnu fonctionnel sur la même prise | Il reçoit une adresse | La panne est sur le PC de l'utilisateur : carte réseau, pilote, pare-feu tiers ou client RPV (VPN) |
| Même test | Il ne reçoit pas d'adresse non plus | La panne est sur le chemin ou sur le serveur : continuer ci-dessous |
| Autres utilisateurs du même VLAN | Eux aussi sans adresse | Problème de serveur ou de relais pour tout le VLAN : **faire une escalade tout de suite**, c'est une panne générale |
| Autres utilisateurs du même VLAN | Ils fonctionnent | La prise ou le port du commutateur : mauvais VLAN, sécurité des ports, câble ([runbook 17](../17-VLAN-and-Trunk-Troubleshooting/README.fr.md), [runbook 11](../11-Cisco-Switch-Baseline/PORT-SECURITY-AND-ERR-DISABLED.fr.md), [runbook 08](../08-Network-Cabling-and-Termination/CABLE-TESTING.fr.md)) |

Quand le serveur DHCP se trouve dans un autre VLAN, le routeur ou le commutateur de couche 3 doit transmettre la diffusion avec `ip helper-address`. Un relais absent ou erroné coupe le DHCP pour tout un VLAN d'un coup. Le [guide des étendues et du relais](DHCP-SCOPE-AND-RELAY.fr.md) montre comment le vérifier.

## Étape 4 — Lire les paramètres du client DNS

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object ServerAddresses
Get-DnsClient | Select-Object InterfaceAlias, ConnectionSpecificSuffix
Get-DnsClientGlobalSetting | Select-Object SuffixSearchList
```

**Résultat attendu :** les serveurs DNS internes sur la carte active, et le domaine interne comme suffixe de connexion ou dans la liste de recherche. Sans suffixe, un nom court comme `intranet` n'est pas complété en `intranet.corp.example.com` et échoue, alors que le nom complet fonctionne.

## Étape 5 — Tester la résolution, puis comparer les serveurs

```powershell
Resolve-DnsName intranet.corp.example.com
Resolve-DnsName intranet.corp.example.com -DnsOnly -NoHostsFile
Resolve-DnsName www.microsoft.com -Server 1.1.1.1 -DnsOnly
```

| Première commande | Deuxième commande | Troisième commande | Conclusion |
|---|---|---|---|
| Fonctionne | Échoue | — | La réponse vient du fichier `hosts` ou du cache, pas du DNS : vérifier les deux ci-dessous |
| Échoue | Échoue | Fonctionne | Le serveur DNS configuré ne répond pas ou ne connaît pas le nom : faire une escalade aux administrateurs DNS avec l'adresse du serveur |
| Échoue | Échoue | Échoue | Aucun trafic DNS ne sort du PC : pare-feu, RPV (VPN) ou proxy qui filtre le port 53 en UDP et en TCP |
| Fonctionne, mauvaise adresse | Fonctionne, mauvaise adresse | — | Enregistrement périmé sur le serveur : voir l'étape 7 |

`Resolve-DnsName` utilise normalement le fichier `hosts` et le cache du résolveur, comme n'importe quelle application. `-DnsOnly` n'utilise que le protocole DNS et `-NoHostsFile` ignore le fichier `hosts`, mais la référence de Microsoft ne dit pas que l'une ou l'autre option ignore le cache du résolveur. Pour prouver que la réponse vient du serveur, lire ce que contient le cache, le vider, puis refaire la requête :

```powershell
Resolve-DnsName intranet.corp.example.com -CacheOnly
Clear-DnsClientCache
Resolve-DnsName intranet.corp.example.com -DnsOnly -NoHostsFile
```

Une erreur à la première commande signifie seulement que le nom n'est pas dans le cache. Si la première et la dernière commande renvoient des adresses différentes, le cache gardait une ancienne réponse : noter les deux dans le billet.

« Échoue » regroupe des pannes différentes : lire l'erreur avant de faire une escalade. Le message suit la langue d'affichage de Windows, mais pas le code :

```powershell
try { Resolve-DnsName intranet.corp.example.com -DnsOnly -ErrorAction Stop }
catch { $_.FullyQualifiedErrorId }
```

| Début du code | Signification | Étape suivante |
|---|---|---|
| `DNS_ERROR_RCODE_NAME_ERROR` | Un serveur DNS a répondu : le nom n'existe pas | Vérifier l'orthographe et que les serveurs DNS sont bien les serveurs internes, puis demander l'enregistrement |
| `ERROR_TIMEOUT` | Aucun serveur DNS n'a répondu à temps | Vérifier le bail et la passerelle, puis comparer avec un résolveur public |
| `RECORD_DOES_NOT_EXIST` | Avec `-CacheOnly` : le nom n'est pas dans le cache | Normal, ce n'est pas une panne |

> [!NOTE]
> Les noms internes n'existent que sur les serveurs DNS internes. `Resolve-DnsName intranet.corp.example.com -Server 1.1.1.1` **doit** échouer : ce n'est pas un test du service interne. Utiliser un nom public pour la comparaison avec un résolveur public.

## Étape 6 — Vider le cache et vérifier le fichier hosts

```powershell
Get-DnsClientCache | Where-Object Entry -like '*intranet*'
Get-Content -Path "$env:windir\System32\drivers\etc\hosts"
Clear-DnsClientCache
```

`Clear-DnsClientCache` fait la même chose que `ipconfig /flushdns`. Les recherches qui ont échoué sont aussi mises en cache : un nom corrigé sur le serveur peut donc continuer d'échouer sur le PC tant que le cache n'est pas vidé.

Une ligne du fichier `hosts` qui n'est pas un commentaire (pas de `#` au début) remplace le DNS pour ce nom. Des lignes ajoutées par un ancien projet ou par un logiciel malveillant sont une cause classique de « un site va vers le mauvais serveur ». Ne pas les supprimer de votre propre chef : les copier dans le billet et demander, car certains logiciels ajoutent des lignes volontairement.

## Étape 7 — Vérifier l'enregistrement sur le serveur (administrateurs)

Les postes de travail du domaine inscrivent eux-mêmes leur nom dans le DNS. Quand un PC change d'adresse, un ancien enregistrement peut rester.

Sur le poste de travail, inscrire de nouveau le nom (invite en administrateur) :

```cmd
ipconfig /registerdns
```

Sur le serveur DNS, ou avec RSAT :

```powershell
Get-DnsServerResourceRecord -ZoneName 'corp.example.com' -Name 'pc-042' -RRType A
```

**Résultat attendu :** un seul enregistrement A, avec l'adresse affichée par `ipconfig /all` sur le PC. Deux enregistrements, ou un seul avec une ancienne adresse, signalent un problème de réglages de vieillissement et de nettoyage (aging and scavenging) de la zone : c'est une décision des administrateurs DNS, pas un enregistrement à supprimer depuis le soutien technique. Le [guide des enregistrements DNS](DNS-RECORDS-AND-DC-LOCATOR.fr.md) explique les types d'enregistrements et comment un PC trouve son contrôleur de domaine.

## Vérification automatisée

[`Get-DnsDhcpStatus.ps1`](Get-DnsDhcpStatus.ps1) lance en une seule commande les vérifications du client des étapes 1, 4 et 5, et celle du fichier `hosts` de l'étape 6, sans droits d'administrateur :

```powershell
.\Get-DnsDhcpStatus.ps1 -InternalName intranet.corp.example.com
.\Get-DnsDhcpStatus.ps1 -InternalName intranet.corp.example.com -OutputPath "$env:USERPROFILE\Desktop\dns-dhcp.txt"
```

Si la stratégie d'exécution refuse le fichier, autoriser les scripts pour cette fenêtre seulement : `Set-ExecutionPolicy -Scope Process RemoteSigned`. Une copie téléchargée avec un navigateur reste bloquée : lire d'abord le script, puis lancer `Unblock-File .\Get-DnsDhcpStatus.ps1`.

| Partie du rapport | Contenu |
|---|---|
| **Active adapters** | Adresses avec leur état, passerelle, serveur DHCP, dates du bail, serveurs DNS et suffixe |
| **Active lines of the hosts file** | Chaque ligne qui n'est pas un commentaire |
| **Name tests** | `Answered`, `NameNotFound`, `NoAnswer`, `NoAddress` (le nom existe sans enregistrement A), `NotInCache`, ou le code d'une autre erreur |
| **Findings** | Ce que les faits indiquent, et l'étape à lire ensuite |

Il lit des objets Windows au lieu du texte de `ipconfig` : il fonctionne donc de la même façon sur un Windows en français. Il ne change rien : il ne renouvelle pas le bail et ne vide pas le cache, si bien que les étapes 2 et 6 restent des décisions manuelles. Il lit le cache avant toute requête, parce que la requête suivante pourrait le remplir.

> [!NOTE]
> Le test de comparaison envoie un nom public à `1.1.1.1`. Là où les résolveurs externes ne sont pas permis, ajouter `-PublicResolver ''`. Le rapport contient des noms et des adresses internes : le joindre au billet, ne pas le publier.

---

## Vérification

- [ ] `ipconfig /all` affiche `DHCP Enabled: Yes`, une adresse dans le sous-réseau attendu marquée `(Preferred)`, le serveur DHCP de l'organisation et les serveurs DNS internes
- [ ] `Resolve-DnsName <internal name> -DnsOnly -NoHostsFile` renvoie l'adresse attendue
- [ ] `Resolve-DnsName www.microsoft.com` fonctionne (noms publics par les serveurs DNS internes)
- [ ] L'utilisateur ouvre l'application qui ne fonctionnait pas
- [ ] Le billet indique la cause trouvée et l'étape qui l'a corrigée

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| `169.254.x.x` sur un seul PC | Carte réseau, pilote, RPV (VPN) ou pare-feu tiers sur ce PC | Comparer avec un portable reconnu fonctionnel sur la même prise (étape 3), mettre à jour ou réinstaller le pilote |
| `169.254.x.x` pour tout un VLAN | Serveur DHCP en panne, étendue pleine ou relais manquant après un changement réseau | Faire une escalade tout de suite ; voir le [guide des étendues et du relais](DHCP-SCOPE-AND-RELAY.fr.md) |
| Adresse dans un sous-réseau inattendu, serveur DHCP inconnu | Un routeur grand public branché sur le réseau répond comme serveur DHCP non autorisé | Trouver l'appareil avec l'adresse du serveur DHCP et la table MAC du commutateur, le débrancher, renouveler le bail |
| `(Duplicate)` à côté de l'adresse | Un autre appareil a la même adresse, souvent un appareil statique dans la plage DHCP | Faire une escalade : l'appareil statique a besoin d'une exclusion ou d'une réservation |
| Le nom complet fonctionne, le nom court échoue | Suffixe DNS ou liste de recherche manquant | Vérifier l'option DHCP du nom de domaine, ou la stratégie de groupe qui définit la liste des suffixes |
| Les noms internes échouent, les noms publics fonctionnent | Serveurs DNS publics ou d'un routeur domestique sur la carte | Remettre la carte en DHCP (section Retour arrière), renouveler le bail |
| Un site s'ouvre sur le mauvais serveur | Entrée du fichier `hosts`, réponse en cache ou enregistrement périmé | Étape 6, puis étape 7 |
| Fonctionne, puis échoue de nouveau au bout d'un moment | Deux serveurs DHCP ou deux enregistrements qui répondent à tour de rôle | Relever l'adresse du serveur DHCP et la liste des enregistrements à chaque échec, faire une escalade |

## Retour arrière

Les commandes de réparation de ce runbook sont sans risque : `/release` et `/renew` ne font que demander un nouveau bail, vider le cache ne fait que forcer de nouvelles requêtes, et `/registerdns` réécrit l'enregistrement actuel. Rien à annuler.

Si une adresse statique ou des serveurs DNS statiques ont été définis, même pour un test, remettre la carte en DHCP, après avoir noté les anciennes valeurs dans le billet :

```cmd
netsh interface ipv4 show config name="Ethernet"
netsh interface ipv4 set address name="Ethernet" source=dhcp
netsh interface ipv4 set dnsservers name="Ethernet" source=dhcp
ipconfig /renew
```

## Informations à fournir lors d'une escalade

```text
Utilisateur / appareil / lieu     :
Prise murale / port du commutateur :
Adresse IPv4 et sous-réseau       :
Serveur DHCP (ipconfig /all)      :
Serveurs DNS (ipconfig /all)      :
Autre appareil, même prise        : reçoit une adresse oui / non
Autres utilisateurs, même VLAN    : touchés oui / non
Nom testé et résultat             : Resolve-DnsName <name> -DnsOnly -NoHostsFile
Actions déjà faites               :
```

## Travaux liés

- Avant : [04 Dépannage réseau](../04-Network-Troubleshooting/README.fr.md), la méthode couche par couche qui mène ici
- [Étendues DHCP, baux et relais](DHCP-SCOPE-AND-RELAY.fr.md) : vérifications côté serveur quand tout un VLAN est sans adresse
- [Enregistrements DNS et localisateur de contrôleur de domaine](DNS-RECORDS-AND-DC-LOCATOR.fr.md) : types d'enregistrements, recherches inversées et pourquoi une jonction au domaine a besoin du DNS
- Ensuite : [17 Dépannage des VLAN et des liaisons trunk](../17-VLAN-and-Trunk-Troubleshooting/README.fr.md), quand la prise est dans le mauvais VLAN
- [05 Gestion des comptes d'utilisateurs Active Directory](../05-Active-Directory-User-Management/README.fr.md) : des problèmes de connexion qui sont en réalité des problèmes DNS

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Précédent : 15 Notions de base de Microsoft 365 et d'Outlook](../15-Microsoft-365-Outlook-Basics/README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Suivant : 17 Dépannage des VLAN et des liaisons trunk (Cisco IOS) →](../17-VLAN-and-Trunk-Troubleshooting/README.fr.md)
