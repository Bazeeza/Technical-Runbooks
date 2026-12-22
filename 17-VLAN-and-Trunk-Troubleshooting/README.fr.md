# Dépannage des VLAN et des liaisons trunk (Cisco IOS)

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9330%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Cisco%20IOS%20%7C%20IOS%20XE-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Un appareil qui a un lien mais pas de réseau, ou un VLAN entier coupé, parce qu'un port est dans le mauvais VLAN ou qu'une liaison trunk ne le transporte pas. |
| **Émetteur** | **bazeeza** |
| **Message** | Suivre un VLAN du port de l'utilisateur jusqu'à la passerelle : port d'accès, base de données des VLAN, liaison trunk aux deux extrémités, interface de la passerelle, et ne corriger que le maillon qui rompt la chaîne. |
| **Récepteur** | Techniciens terrain et techniciens réseau débutants avec un accès en lecture aux commutateurs, techniciens du soutien technique qui font l'escalade d'une panne réseau. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Cisco IOS CLI |
| **Référence** | [Cisco: Configuring VLANs, Catalyst 9300 VLAN Configuration Guide (IOS XE 17.9)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vlans.html) · [Cisco: Configuring VLAN Trunks, same guide](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vlan_trunks.html) · [Cisco: Configuring VTP, same guide](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vtp.html) |

---

> [!NOTE]
> **Points clés**
>
> - Suivre le VLAN saut par saut avec des commandes `show`, du port d'accès à la base de données des VLAN, à la liaison trunk aux deux extrémités et à la passerelle, et ne corriger que le maillon qui rompt la chaîne.
> - Un VLAN ne fonctionne que si chaque maillon de la chaîne le transporte : le port d'accès en fait partie, le VLAN existe sur chaque commutateur, chaque liaison trunk l'autorise, et son interface de passerelle est active.
> - Un port dont le VLAN a été supprimé du commutateur lui reste affecté et affiche `(Inactive)` : il ne transmet rien, et la correction consiste à recréer le VLAN sur ce commutateur, pas à modifier le PC.
> - Lancer `show interfaces trunk` aux deux extrémités de chaque liaison trunk : le VLAN doit apparaître dans les trois blocs de VLAN, avec le même VLAN natif.
> - Enregistrer la configuration de l'interface dans le billet avant toute modification, et ne jamais utiliser `switchport trunk allowed vlan 10` sans `add` sur une liaison trunk en service, car cette commande remplace toute la liste.
> - Après la correction, les étapes 1 à 5 réussissent, le PC obtient une adresse dans son VLAN après `ipconfig /renew`, et la configuration est enregistrée avec `copy running-config startup-config`.

## Objectif

Vu du PC, un port dans le mauvais VLAN semble parfait : le lien est actif, les voyants clignotent, et pourtant le PC reçoit une adresse du mauvais sous-réseau, ou `169.254.x.x`, ou rien ne fonctionne. La même chose arrive à tout un étage quand une liaison trunk cesse de transporter son VLAN. Ce runbook suit le VLAN saut par saut avec des commandes `show`, pour trouver le maillon rompu avec des preuves. Les commandes de configuration sont données pour l'équipe réseau ; les exemples utilisent les VLAN de la [configuration de base du commutateur](../11-Cisco-Switch-Baseline/README.fr.md).

Fichiers associés :

- [Négociation des liaisons trunk et VLAN natif](TRUNK-NEGOTIATION-AND-NATIVE-VLAN.fr.md) : pourquoi une liaison trunk ne monte pas, modes DTP, incohérences de VLAN natif.
- [`Compare-TrunkOutput.ps1`](Compare-TrunkOutput.ps1) : comparaison hors ligne de la sortie de `show interfaces trunk` des deux extrémités, pour les étapes 3 et 4.

## Prérequis

- [ ] Un accès console ou SSH au commutateur d'accès et à son commutateur montant ; le mode EXEC privilégié (`enable`) pour `show running-config`, `show logging` et toute modification
- [ ] L'adresse MAC de l'appareil (d'après `ipconfig /all`, **Physical Address**) ou son port de commutateur (étiquette de la prise murale, voir le [runbook 08](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.fr.md))
- [ ] Le VLAN attendu pour cette prise, d'après la documentation du site
- [ ] Pour toute modification : un billet de changement approuvé. Une mauvaise commande sur une liaison trunk peut couper un commutateur entier, y compris votre propre session SSH

---

## Le chemin d'un VLAN

```mermaid
flowchart LR
    PC[PC] ---|"port d'accès Gi1/0/7<br/>non étiqueté, VLAN 10"| ACC[Commutateur d'accès]
    ACC ---|"trunk Gi1/0/25<br/>étiquetés 10, 20, 99<br/>natif 998"| DIST[Commutateur de distribution]
    DIST --> SVI["SVI Vlan10<br/>passerelle 192.168.10.1"]
```

| Terme | Signification |
|---|---|
| **Port d'accès** | Appartient à un seul VLAN de données (plus un VLAN voix facultatif). Les trames vers le PC et depuis le PC ne portent aucune étiquette |
| **Liaison trunk** | Transporte plusieurs VLAN entre commutateurs. Chaque trame porte une **étiquette 802.1Q** avec le numéro de son VLAN |
| **VLAN natif** | Le seul VLAN dont les trames traversent une liaison trunk **sans** étiquette. Les deux extrémités doivent s'entendre sur ce VLAN |
| **Liste des VLAN autorisés** | Les VLAN qu'une liaison trunk peut transporter. Un VLAN absent de la liste à une extrémité ne passe pas |
| **SVI** | L'`interface VlanX` d'un commutateur de couche 3 ou d'un routeur : la passerelle du VLAN |

Un VLAN ne fonctionne que si **chaque** maillon de la chaîne le transporte : le port d'accès en fait partie, le VLAN existe sur chaque commutateur, chaque liaison trunk l'autorise, et son interface de passerelle est active.

## Étape 1 — Trouver le port et son état

À partir de l'adresse MAC (Cisco l'écrit en trois groupes de quatre chiffres hexadécimaux) :

```text
show mac address-table address aabb.ccdd.eeff
show interfaces status
```

**Résultat attendu :** la table des adresses MAC donne le VLAN et le port où l'appareil a été vu. `show interfaces status` donne pour chaque port son état (`connected`, `notconnect`, `err-disabled`), son VLAN, ou `trunk`.

| Ce que vous voyez | Suite |
|---|---|
| L'adresse MAC est apprise sur le port attendu, dans le **mauvais** VLAN | Étape 2 : le port est dans le mauvais VLAN |
| L'adresse MAC est apprise sur un port marqué `trunk` | L'appareil est derrière un autre commutateur ou un téléphone IP : suivre la liaison trunk jusqu'au commutateur suivant et recommencer là |
| L'adresse MAC n'est apprise nulle part | Aucune trame n'arrive : câble, port err-disabled ou port inactif ([runbook 11](../11-Cisco-Switch-Baseline/PORT-SECURITY-AND-ERR-DISABLED.fr.md), [runbook 08](../08-Network-Cabling-and-Termination/CABLE-TESTING.fr.md)) |
| Le port est `connected` dans le bon VLAN | Étape 3 : le problème se trouve plus haut dans la chaîne |

## Étape 2 — Vérifier le port d'accès et la base de données des VLAN

```text
show interfaces GigabitEthernet1/0/7 switchport
show vlan brief
```

| Champ de `show interfaces switchport` | Port utilisateur sain |
|---|---|
| **Administrative Mode** | `static access` |
| **Operational Mode** | `static access` (un `trunk` ici sur un port utilisateur est une erreur de configuration) |
| **Negotiation of Trunking** | `Off` |
| **Access Mode VLAN** | `10 (USERS)` |
| **Voice VLAN** | `20 (VOICE)` sur un port avec un téléphone IP |

**Résultat attendu :** le VLAN d'accès est celui attendu pour cette prise, et `show vlan brief` liste ce VLAN `active` avec ce port sur sa ligne.

> [!NOTE]
> Quand un VLAN est supprimé du commutateur, à la main ou par une mise à jour VTP, ses ports ne sont pas déplacés : Cisco indique qu'ils deviennent inactifs et le restent jusqu'à leur affectation à un autre VLAN. La sortie affiche alors le VLAN **`(Inactive)`**, par exemple `Access Mode VLAN: 30 (Inactive)`, et le port ne transmet rien. La correction consiste à recréer le VLAN sur ce commutateur, pas à modifier le PC.
>
> Le cas inverse ne se produit pas en ligne de commande : sur un Catalyst 9300, `switchport access vlan 30` pour un VLAN qui n'existe pas crée le VLAN 30. Cisco fait une exception, les modèles d'interface (*interface templates*), où le VLAN doit être créé d'abord. Un port inactif indique donc un VLAN supprimé, ou un modèle appliqué avant que son VLAN existe.

> [!TIP]
> Avant de créer un VLAN manquant, lancer `show vtp status` et lire **VTP Operating Mode** et **VTP Domain Name**. Le mode serveur VTP est le mode par défaut, mais sur un **client** VTP on ne peut ni créer, ni modifier, ni supprimer de VLAN : le VLAN se crée sur le serveur VTP du domaine. Les VLAN de la plage étendue (1006 à 4094) ne sont pas enregistrés dans la base de données des VLAN et ne sont pas reconnus par VTP, sauf si le commutateur utilise VTP version 3.

## Étape 3 — Vérifier la liaison trunk vers le commutateur montant

```text
show interfaces trunk
```

La sortie contient quatre blocs. Les lire dans l'ordre pour le port montant :

| Bloc | Ce qu'il faut vérifier |
|---|---|
| **Port, Mode, Encapsulation, Status, Native vlan** | `Status` est `trunking`, et `Native vlan` (VLAN natif) a la valeur convenue (998 dans la configuration de base) |
| **Vlans allowed on trunk** | Le VLAN en cause figure dans la liste (VLAN autorisés) |
| **Vlans allowed and active in management domain** | Le VLAN est autorisé **et** existe sur ce commutateur |
| **Vlans in spanning tree forwarding state and not pruned** | Le VLAN est réellement transmis. Absent seulement ici : le spanning tree le bloque sur ce port, ou l'élagage (*pruning*) l'a retiré |

**Résultat attendu :** le VLAN de l'utilisateur apparaît dans les trois blocs de VLAN du port montant. Si le port montant n'apparaît pas du tout, il ne fonctionne pas en trunk : voir le [guide sur la négociation des liaisons trunk](TRUNK-NEGOTIATION-AND-NATIVE-VLAN.fr.md).

## Étape 4 — Comparer avec l'autre extrémité

Une liaison trunk a deux extrémités, et les deux doivent concorder. Trouver le voisin et refaire l'étape 3 sur celui-ci :

```text
show cdp neighbors GigabitEthernet1/0/25 detail
show logging | include NATIVE_VLAN_MISMATCH
```

**Résultat attendu :** CDP (ou LLDP sur les réseaux à plusieurs fabricants) nomme le commutateur montant et son port. La commande `show interfaces trunk` lancée sur ce commutateur affiche le même VLAN natif et une liste des VLAN autorisés qui contient aussi le VLAN de l'utilisateur. Un message CDP `%CDP-4-NATIVE_VLAN_MISMATCH` dans le journal signifie que les deux extrémités ne s'entendent pas sur le VLAN natif.

## Étape 5 — Vérifier la passerelle du VLAN

Sur le commutateur de couche 3 ou le routeur qui porte la passerelle :

```text
show ip interface brief | include Vlan
show ip interface Vlan10
```

**Résultat attendu :** `Vlan10` est `up up` avec l'adresse de la passerelle. Une SVI reste `down` quand aucun port actif, d'accès ou trunk, ne transporte son VLAN sur ce commutateur : c'est souvent le symptôme visible d'un problème de liaison trunk trouvé aux étapes 3 et 4. Si la passerelle est active mais que les PC de ce VLAN n'obtiennent aucune adresse, vérifiez le relais DHCP de cette interface ([guide du relais DHCP](../16-DNS-and-DHCP-Troubleshooting/DHCP-SCOPE-AND-RELAY.fr.md)).

## Étape 6 — Corriger le maillon rompu (équipe réseau)

Enregistrer l'état actuel de l'interface dans le billet **avant** toute modification :

```text
show running-config interface GigabitEthernet1/0/7
show running-config interface GigabitEthernet1/0/25
```

Appliquer ensuite seulement la correction qui correspond au constat :

| Constat | Correction |
|---|---|
| Port d'accès dans le mauvais VLAN | `interface Gi1/0/7` puis `switchport access vlan 10` |
| VLAN absent de la base de données des VLAN | `vlan 10` puis `name USERS` sur ce commutateur, ou sur le serveur VTP du domaine quand `show vtp status` indique un client VTP |
| VLAN absent de la liste des VLAN autorisés de la liaison trunk | `interface Gi1/0/25` puis `switchport trunk allowed vlan add 10`, sur **chaque** extrémité où il manque |
| VLAN natif différent entre les deux extrémités | `switchport trunk native vlan 998` sur l'extrémité erronée, selon la norme du site |

> [!WARNING]
> `switchport trunk allowed vlan 10` **sans** `add` remplace toute la liste par le seul VLAN 10 : tous les autres VLAN, y compris le VLAN de gestion du commutateur, sont coupés d'un coup. Toujours utiliser `add` ou `remove` sur une liaison trunk en service, et lire le résultat avec `show interfaces trunk` avant de partir.

**Résultat attendu :** après la correction, les étapes 1 à 5 réussissent, et le PC obtient une adresse dans son VLAN après `ipconfig /renew`.

## Vérification automatisée

Les étapes 3 et 4 demandent de lire deux longues sorties côte à côte. [`Compare-TrunkOutput.ps1`](Compare-TrunkOutput.ps1) fait cette comparaison sur un poste de travail, à partir du texte déjà copié : il ne se connecte jamais à un commutateur.

1. Sur chaque commutateur, lancer `terminal length 0` (pas de pause `--More--` pour cette session), puis `show interfaces trunk`.
2. Enregistrer chaque sortie dans un fichier texte, par exemple `access-trunk.txt` et `dist-trunk.txt`. Un journal de session complet fonctionne aussi : seuls les quatre blocs de `show interfaces trunk` sont lus.
3. Lancer le script avec le port montant de chaque extrémité et le VLAN de l'utilisateur :

```powershell
.\Compare-TrunkOutput.ps1 -LocalPath .\access-trunk.txt -RemotePath .\dist-trunk.txt -LocalPort Gi1/0/25 -RemotePort Gi1/0/3 -Vlan 10
.\Compare-TrunkOutput.ps1 -LocalPath .\access-trunk.txt -RemotePath .\dist-trunk.txt -OutputPath .\trunk-report.txt
```

Les noms de port peuvent être courts ou longs (`Gi1/0/25` ou `GigabitEthernet1/0/25`). Ils sont facultatifs quand un fichier ne liste qu'un seul port trunk. Si la stratégie d'exécution refuse le fichier, autoriser les scripts pour cette fenêtre seulement : `Set-ExecutionPolicy -Scope Process RemoteSigned`. Une copie téléchargée avec un navigateur reste bloquée : lire d'abord le script, puis lancer `Unblock-File .\Compare-TrunkOutput.ps1`.

| Partie du rapport | Ce qu'elle contient |
|---|---|
| **Local end / Remote end** | Mode, encapsulation, état, VLAN natif, et les VLAN autorisés, actifs et transmis du port |
| **Allowed on one end only** | Les VLAN qu'une extrémité autorise et l'autre non : ils ne traversent pas la liaison trunk |
| **VLANs followed** | Pour chaque `-Vlan`, s'il est autorisé, actif et transmis à chaque extrémité |
| **Findings** | Le premier bloc où chaque VLAN disparaît, une incohérence de VLAN natif, un port qui n'est pas en trunk, et l'étape à lire ensuite |

Les constats suivent l'ordre de l'étape 3 : un VLAN **non autorisé** demande `allowed vlan add` ; **autorisé mais pas actif** signifie que le VLAN n'existe pas sur ce commutateur (étape 2) ; **actif mais pas transmis** désigne le spanning tree ou l'élagage. Le script ne lit que ce que les commutateurs ont affiché : il ne voit donc ni le port d'accès ni la passerelle, et les étapes 2 et 5 restent manuelles.

> [!NOTE]
> Les sorties et le rapport contiennent le plan des ports et des VLAN du site : les joindre au billet, ne pas les publier.

---

## Vérification

- [ ] `show interfaces <port> switchport` affiche `static access` avec le VLAN d'accès attendu, pas `(Inactive)`
- [ ] `show vlan brief` liste le VLAN `active` sur le commutateur d'accès
- [ ] `show interfaces trunk` aux **deux** extrémités de chaque liaison trunk liste le VLAN dans les trois blocs de VLAN, avec le même VLAN natif
- [ ] La SVI du VLAN est `up up`
- [ ] L'appareil obtient une adresse dans le sous-réseau attendu et joint sa passerelle (étapes 2 et 3 du [runbook 04](../04-Network-Troubleshooting/README.fr.md))
- [ ] La configuration est enregistrée (`copy running-config startup-config`) et la modification est notée dans le billet

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Le PC obtient une adresse du sous-réseau d'un autre service | Port d'accès dans le mauvais VLAN | Étape 2, puis `switchport access vlan` |
| Le PC obtient `169.254.x.x`, port `connected` | VLAN inactif sur le commutateur, ou non transporté par la liaison trunk | Étapes 2 et 3 |
| Un VLAN entier échoue sur un commutateur, les autres VLAN fonctionnent | VLAN absent de la liste des VLAN autorisés du port montant | Étape 3 aux deux extrémités, puis `allowed vlan add` |
| Tous les VLAN échouent sur un commutateur après une modification | Liste des VLAN autorisés remplacée sans `add`, ou liaison trunk transformée en port d'accès | Restaurer depuis la console la configuration de l'interface enregistrée |
| `%CDP-4-NATIVE_VLAN_MISMATCH` dans le journal | VLAN natif différent aux deux extrémités | Aligner les deux extrémités sur la norme du site |
| VLAN autorisé mais absent du bloc de transmission | Le spanning tree bloque le port pour ce VLAN, ou élagage VTP | `show spanning-tree vlan 10`, faire une escalade de la question de conception |
| Le téléphone IP fonctionne, pas le PC derrière lui | VLAN voix correct, VLAN de données erroné sur le port | Étape 2 : lire à la fois `Access Mode VLAN` et `Voice VLAN` |

## Retour arrière

Chaque modification de l'étape 6 s'annule avec la configuration enregistrée avant celle-ci : réappliquer l'ancienne valeur de `switchport access vlan`, ou `switchport trunk allowed vlan remove 10` pour un VLAN ajouté par erreur. Tant que la modification n'est pas enregistrée avec `copy running-config startup-config`, un `reload` ramène aussi le commutateur à sa configuration enregistrée, mais il coupe tous les utilisateurs du commutateur pendant plusieurs minutes : ne l'utiliser que depuis la console et en dernier recours.

## Informations à fournir lors d'une escalade

```text
Utilisateur / appareil / adresse MAC :
Commutateur / port / prise murale    :
VLAN attendu / VLAN trouvé           :
show interfaces <port> switchport : Operational Mode, Access Mode VLAN, Voice VLAN
Port montant et voisin               : show cdp neighbors <port> detail
show interfaces trunk         : blocs allowed / active / forwarding pour le VLAN, aux deux extrémités
État de la SVI                       : show ip interface brief | include Vlan
VTP                                  : show vtp status, VTP Operating Mode et VTP Domain Name
Actions déjà faites                  :
```

## Travaux liés

- Avant : [04 Dépannage réseau](../04-Network-Troubleshooting/README.fr.md), étape 3, où un ping vers la passerelle qui échoue mène ici
- [Négociation des liaisons trunk et VLAN natif](TRUNK-NEGOTIATION-AND-NATIVE-VLAN.fr.md) : pourquoi une liaison trunk ne monte pas, modes DTP, incohérences de VLAN natif
- [11 Configuration de base d'un commutateur Cisco](../11-Cisco-Switch-Baseline/README.fr.md) : comment les ports d'accès et la liaison trunk restreinte sont configurés au départ
- [16 Dépannage DNS et DHCP](../16-DNS-and-DHCP-Troubleshooting/README.fr.md) : un port dans le mauvais VLAN est une cause courante d'un mauvais bail DHCP
- [10 Dépannage des téléphones VoIP / SIP](../10-VoIP-SIP-Phone-Troubleshooting/README.fr.md) : le VLAN voix sur le même port d'accès
- [20 Notions de base sur la fibre optique](../20-Fiber-Optic-Basics/README.fr.md) : quand la liaison trunk est une liaison montante en fibre en panne ou instable, avant de regarder les VLAN

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Précédent : 16 Dépannage DNS et DHCP (Windows)](../16-DNS-and-DHCP-Troubleshooting/README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Suivant : 18 L'Observateur d'événements de Windows pour le soutien technique →](../18-Windows-Event-Viewer-for-Help-Desk/README.fr.md)
