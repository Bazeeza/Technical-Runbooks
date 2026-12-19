# Enregistrements DNS et localisateur de contrôleur de domaine

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](DNS-RECORDS-AND-DC-LOCATOR.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](DNS-RECORDS-AND-DC-LOCATOR.md)

![Level](https://img.shields.io/badge/Level-Beginner%20to%20Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Windows%2011%20%7C%20Active%20Directory-0078D6?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Les types d'enregistrements DNS qu'un technicien rencontre tous les jours, comment les lire, et les enregistrements qu'un PC Windows utilise pour trouver son contrôleur de domaine. |
| **Émetteur** | **bazeeza** |
| **Message** | Demander le bon type d'enregistrement, lire la réponse et sa durée de vie (TTL), et prouver pourquoi une jonction au domaine ou une connexion au domaine échoue quand le DNS est erroné. |
| **Récepteur** | Techniciens du soutien technique, étudiants en TI, administrateurs systèmes débutants. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · PowerShell `Resolve-DnsName`, `nslookup`, `nltest` |
| **Référence** | [Microsoft: Locating Active Directory domain controllers](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/dc-locator) · [Troubleshooting DNS clients](https://learn.microsoft.com/en-us/windows-server/networking/dns/troubleshoot/troubleshoot-dns-client) · [Resolve-DnsName](https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname) · [nslookup](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/nslookup) · [Nltest](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/cc731935(v=ws.11)) |

---

> [!NOTE]
> **Points clés**
>
> - Demander un type d'enregistrement précis avec `Resolve-DnsName -Type <type>` et lire la valeur et sa durée de vie (TTL).
> - `DNS name does not exist` est une réponse claire du serveur : l'enregistrement manque, le problème ne vient pas du réseau.
> - Après le déménagement d'un serveur, certains PC gardent l'ancienne réponse pendant au plus une durée de vie, et `Clear-DnsClientCache` ne vide que le cache du PC lui-même.
> - Un PC du domaine trouve son contrôleur de domaine grâce à des enregistrements SRV qui n'existent que sur les serveurs DNS internes : vérifier `ipconfig /all` avant de toucher au compte.
> - Pour un problème de domaine, les enregistrements SRV `_ldap._tcp.dc._msdcs` doivent lister les contrôleurs de domaine et `nltest /dsgetdc` doit réussir.
> - Le billet nomme l'enregistrement (nom et type), la valeur trouvée et la valeur attendue.

## Objectif

« Le DNS ne fonctionne pas » est trop vague pour agir. Un nom peut avoir plusieurs enregistrements de types différents, chaque réponse a une durée de vie, et Active Directory dépend d'enregistrements particuliers que les utilisateurs ne voient jamais. Cette page donne le vocabulaire et les commandes pour dire exactement quel enregistrement manque ou est erroné, ce dont les administrateurs DNS ont besoin dans le billet.

## Prérequis

- [ ] Un poste de travail Windows joint au domaine, ou le PC qui n'arrive pas à le joindre
- [ ] Le nom du domaine interne (les exemples utilisent `corp.example.com`) et les adresses des serveurs DNS internes, tirés de `ipconfig /all`

---

## Les types d'enregistrements à connaître

| Type | Contient | Question typique |
|---|---|---|
| **A** | Une adresse IPv4 | « Quelle est l'adresse de `intranet.corp.example.com` ? » |
| **AAAA** | Une adresse IPv6 | La même question en IPv6 : Windows préfère IPv6 quand les deux existent |
| **CNAME** | Un autre nom (un alias) | « `portal` est un alias de quel serveur ? » |
| **PTR** | Un nom, pour une adresse | Recherche inversée : « quel nom a `192.168.10.42` ? » |
| **MX** | Les serveurs de courriel d'un domaine, avec une préférence | Où le courriel du domaine est livré |
| **TXT** | Du texte libre | Politiques SPF, DKIM et DMARC (voir [lire les en-têtes d'un courriel](../14-Phishing-Report-and-First-Response/READING-EMAIL-HEADERS.fr.md)), preuves de propriété du domaine |
| **SRV** | Un service : nom d'hôte, port, priorité et poids | « Quels serveurs offrent LDAP ou Kerberos pour ce domaine ? » |
| **NS** / **SOA** | Les serveurs responsables d'une zone, et les principaux réglages de la zone | Qui fait autorité pour `corp.example.com` |

## Étape 1 — Demander un type précis et lire la réponse

```powershell
Resolve-DnsName intranet.corp.example.com -Type A
Resolve-DnsName portal.corp.example.com -Type CNAME
Resolve-DnsName corp.example.com -Type MX
```

| Colonne | Ce qu'elle indique |
|---|---|
| **Name** | Le nom auquel l'enregistrement appartient : avec un CNAME, la réponse continue avec l'enregistrement A du nom cible |
| **Type** | Le type d'enregistrement réellement renvoyé |
| **TTL** | Combien de secondes cette réponse peut rester dans les caches |
| **Section** | `Answer` pour les enregistrements demandés, `Additional` pour les enregistrements supplémentaires ajoutés par le serveur |
| **IPAddress** / **NameHost** / **NameExchange** | L'adresse (A, AAAA), le nom (CNAME, PTR) ou le serveur de messagerie (MX) |

**Résultat attendu :** le type d'enregistrement demandé, avec la valeur attendue. Une erreur qui indique que le nom n'existe pas (`DNS name does not exist`) est une réponse claire du serveur : l'enregistrement manque, le problème ne vient pas du réseau.

## Étape 2 — Recherche inversée

```powershell
Resolve-DnsName 192.168.10.42
```

Quand on lui donne une adresse, `Resolve-DnsName` demande l'enregistrement **PTR** dans la zone de recherche inversée. Un enregistrement PTR manquant est courant et généralement sans conséquence, mais à cause de lui, certains outils et journaux affichent des adresses au lieu de noms. Deux noms différents pour la même adresse signalent un ancien enregistrement qui n'a pas été nettoyé.

## Étape 3 — Pourquoi les changements prennent du temps : la durée de vie (TTL)

```powershell
Get-DnsClientCache | Where-Object Entry -like '*intranet*' |
    Select-Object Entry, Type, TimeToLive, Data
```

Chaque résolveur qui a vu une réponse la garde jusqu'à la fin de sa durée de vie : le PC, mais aussi le serveur DNS qui a transmis la question. Après le déménagement d'un serveur vers une nouvelle adresse, certains PC gardent l'ancienne réponse pendant au plus une durée de vie. `Clear-DnsClientCache` ne vide que le cache du PC lui-même ; les caches des serveurs intermédiaires relèvent des administrateurs DNS.

> [!TIP]
> Avant un déménagement planifié, les administrateurs DNS peuvent réduire la durée de vie de l'enregistrement bien à l'avance. Le changement se propage alors en quelques minutes au lieu de plusieurs heures. Poser la question lors de la revue du changement.

## Étape 4 — Comment un PC trouve son contrôleur de domaine

Un PC du domaine n'a l'adresse d'un contrôleur de domaine écrite nulle part. À chaque démarrage et à chaque connexion, le **localisateur de contrôleur de domaine** (DC locator) demande au DNS les enregistrements SRV publiés par les contrôleurs de domaine eux-mêmes :

```mermaid
flowchart LR
    PC[PC du domaine] -->|"SRV _ldap._tcp.dc._msdcs.corp.example.com"| DNS[Serveur DNS interne]
    DNS -->|"dc01 et dc02, port 389"| PC
    PC -->|"Enregistrement A de dc01"| DNS
    PC -->|LDAP et Kerberos| DC[Contrôleur de domaine dc01]
```

Vérifier la même chaîne à la main :

```powershell
Resolve-DnsName -Type SRV _ldap._tcp.dc._msdcs.corp.example.com
Resolve-DnsName -Type SRV _kerberos._tcp.corp.example.com
```

```cmd
nltest /dsgetdc:corp.example.com
```

**Résultat attendu :** les enregistrements SRV listent les contrôleurs de domaine avec le port 389 pour LDAP et 88 pour Kerberos, et `nltest` nomme le contrôleur de domaine que le PC utiliserait, suivi de `The command completed successfully`.

> [!WARNING]
> Un PC du domaine qui utilise un résolveur public ou un routeur domestique comme serveur DNS ne peut pas voir ces enregistrements : ils n'existent que sur les serveurs DNS internes. Les symptômes ressemblent à un problème d'identité (jonction au domaine refusée avec « An Active Directory Domain Controller (AD DC) for the domain could not be contacted », c'est-à-dire qu'aucun contrôleur de domaine n'a pu être contacté, connexion lente, stratégie de groupe non appliquée), mais la correction est l'adresse du serveur DNS. Vérifier `ipconfig /all` avant de toucher au compte.

## Étape 5 — Les mêmes questions avec nslookup

`nslookup` existe sur toutes les versions de Windows et sur d'autres systèmes : sa sortie apparaît donc dans beaucoup de billets :

```cmd
nslookup intranet.corp.example.com
nslookup -type=srv _ldap._tcp.dc._msdcs.corp.example.com
nslookup -type=mx corp.example.com 1.1.1.1
```

Deux différences avec `Resolve-DnsName` comptent pendant un diagnostic :

| Comportement | Conséquence |
|---|---|
| `nslookup` envoie ses propres requêtes au serveur DNS et ignore le fichier `hosts` et le cache du résolveur Windows | Un nom qui fonctionne dans `nslookup` mais pas dans le navigateur signale le fichier `hosts` ou le cache ([étape 6 du runbook](README.fr.md#étape-6--vider-le-cache-et-vérifier-le-fichier-hosts)) |
| Au démarrage, `nslookup` recherche le nom de son propre serveur avec un enregistrement PTR | `Default Server: UnKnown` signifie seulement que le serveur DNS n'a pas d'enregistrement PTR ; ce n'est pas une erreur |

---

## Vérification

- [ ] Le type d'enregistrement en question renvoie la valeur attendue avec `Resolve-DnsName -Type <type>`
- [ ] Pour un problème de domaine : les enregistrements SRV `_ldap._tcp.dc._msdcs` listent les contrôleurs de domaine et `nltest /dsgetdc` réussit
- [ ] Le billet nomme l'enregistrement (nom et type), la valeur trouvée et la valeur attendue

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| `DNS name does not exist` pour un nom interne | Enregistrement manquant, ou requête envoyée à un résolveur public | Vérifier les serveurs DNS dans `ipconfig /all`, puis demander l'enregistrement aux administrateurs DNS |
| Jonction au domaine refusée, le contrôleur de domaine ne peut pas être contacté | Le PC n'utilise pas les serveurs DNS internes | Remettre la carte en DHCP ou sur les serveurs DNS internes, refaire la requête SRV |
| Ancienne adresse encore renvoyée après le déménagement d'un serveur | Réponse en cache, encore dans sa durée de vie | `Clear-DnsClientCache` sur le PC ; attendre la fin de la durée de vie sur les serveurs intermédiaires |
| Fonctionne dans `nslookup`, échoue dans l'application | Entrée du fichier `hosts` ou réponse négative en cache | [Étape 6 du runbook](README.fr.md#étape-6--vider-le-cache-et-vérifier-le-fichier-hosts) |
| Les enregistrements SRV listent un contrôleur de domaine qui a été retiré | Anciens enregistrements laissés après une rétrogradation | Faire une escalade aux administrateurs Active Directory |

## Retour arrière

Cette page ne fait que lire le DNS : il n'y a rien à annuler. Vider le cache du client ne fait que forcer de nouvelles requêtes.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 16 : Dépannage DNS et DHCP (Windows)](README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Voir aussi : Étendues DHCP, baux et relais](DHCP-SCOPE-AND-RELAY.fr.md)
