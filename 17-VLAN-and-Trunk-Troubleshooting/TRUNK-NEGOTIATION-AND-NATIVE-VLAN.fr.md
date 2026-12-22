# Négociation des liaisons trunk et VLAN natif

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](TRUNK-NEGOTIATION-AND-NATIVE-VLAN.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](TRUNK-NEGOTIATION-AND-NATIVE-VLAN.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-10%E2%80%9320%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Cisco%20IOS%20%7C%20IOS%20XE-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--11-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Un lien entre deux commutateurs qui ne devient pas une liaison trunk, ou une liaison trunk dont les deux extrémités ne s'entendent pas sur le VLAN natif. |
| **Émetteur** | **bazeeza** |
| **Message** | Lire le mode trunk aux deux extrémités, prévoir le résultat de la négociation DTP, aligner le VLAN natif, et configurer une liaison trunk statique qui ne dépend pas de la négociation. |
| **Récepteur** | Techniciens réseau débutants, étudiants en TI qui préparent des laboratoires de commutation. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Cisco IOS CLI |
| **Référence** | [Cisco: Configuring VLAN Trunks, Catalyst 9300 VLAN Configuration Guide (IOS XE 17.9)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vlan_trunks.html) · [Cisco: Configuring VLANs, same guide](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vlans.html) · [Cisco: Configuring VTP, same guide](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/configuration_guide/vlan/b_179_vlan_9300_cg/configuring_vtp.html) |

---

> [!NOTE]
> **Points clés**
>
> - Lire le mode de chaque extrémité avec `show interfaces GigabitEthernet1/0/25 switchport` sur les deux commutateurs du lien, car la moitié de la réponse se trouve à l'extrémité distante.
> - `dynamic auto` aux deux extrémités ne forme jamais de liaison trunk, et `trunk` face à `access` donne un lien où seul le trafic d'un VLAN passe.
> - Le VLAN natif doit être identique aux deux extrémités : la correction d'une incohérence consiste à aligner les deux extrémités sur la norme du site, jamais à ramener la liaison trunk sur un VLAN d'utilisateurs.
> - La configuration de base ne compte pas sur la négociation : les deux extrémités sont définies de façon statique avec `switchport mode trunk` et `switchport nonegotiate`, le même VLAN natif et la même liste des VLAN autorisés.
> - Sur une liaison trunk en service, une liste sans `add` remplace la liste existante et peut couper des VLAN encore utilisés : utiliser `switchport trunk allowed vlan add <vlan>`.
> - Vérifier avec `show interfaces trunk` sur les deux commutateurs : le port est `trunking`, avec le même VLAN natif et les mêmes VLAN autorisés.

## Objectif

L'étape 3 du [runbook sur les VLAN et les liaisons trunk](README.fr.md) a trouvé un port montant absent de la sortie de `show interfaces trunk`, ou l'étape 4 a trouvé une incohérence de VLAN natif. Les deux viennent de la façon dont les deux extrémités du lien sont configurées. Cette page explique ce que décide chaque extrémité, pourquoi certaines combinaisons ne forment jamais de liaison trunk, et pourquoi la [configuration de base](../11-Cisco-Switch-Baseline/README.fr.md) définit les liaisons trunk de façon statique, avec la négociation désactivée.

## Prérequis

- [ ] Un accès en mode EXEC privilégié aux **deux** commutateurs du lien (l'extrémité distante aussi : la moitié de la réponse s'y trouve)
- [ ] La norme du site pour les liaisons trunk : VLAN natif, VLAN autorisés
- [ ] Pour toute modification : un billet de changement approuvé et, idéalement, un accès console, car une modification de la liaison trunk montante peut couper votre session SSH

---

## Étape 1 — Lire le mode de chaque extrémité

```text
show interfaces GigabitEthernet1/0/25 switchport
```

| Champ | Ce qu'il indique |
|---|---|
| **Administrative Mode** | Ce que le port est configuré pour faire : `static access`, `trunk`, `dynamic auto` ou `dynamic desirable` |
| **Operational Mode** | Ce que le port fait maintenant : `trunk` ou `static access` (ou `down`) |
| **Administrative Trunking Encapsulation** | `dot1q` (802.1Q). Les anciens modèles qui prennent aussi en charge ISL peuvent afficher `negotiate` |
| **Negotiation of Trunking** | `On` quand des trames DTP sont envoyées, `Off` avec `switchport nonegotiate` ou `switchport mode access` |
| **Trunking Native Mode VLAN** | Le VLAN natif de cette extrémité |

**Résultat attendu :** sur une liaison montante qui fonctionne, **Operational Mode** est `trunk` sur les deux commutateurs et **Trunking Native Mode VLAN** est identique des deux côtés. Noter le mode administratif de chaque extrémité pour l'étape 2.

## Étape 2 — Prévoir le résultat de DTP

**DTP** (Dynamic Trunking Protocol) est un protocole Cisco qui permet à deux ports de s'entendre pour former une liaison trunk. Le résultat dépend de la paire de modes :

| Cette extrémité ↓ / Autre extrémité → | `dynamic auto` | `dynamic desirable` | `trunk` | `access` |
|---|---|---|---|---|
| **`dynamic auto`** | Accès | Trunk | Trunk | Accès |
| **`dynamic desirable`** | Trunk | Trunk | Trunk | Accès |
| **`trunk`** | Trunk | Trunk | Trunk | Connectivité limitée |
| **`access`** | Accès | Accès | Connectivité limitée | Accès |

Deux cas surprennent :

- **`dynamic auto` aux deux extrémités ne forme jamais de liaison trunk.** Chaque extrémité attend que l'autre le demande. Deux commutateurs neufs raccordés avec leurs réglages par défaut peuvent donc se retrouver avec un simple lien d'accès dans le VLAN 1.
- **`trunk` face à `access`** donne un lien qui fonctionne à moitié : l'extrémité trunk étiquette les trames, l'extrémité accès n'attend pas d'étiquettes. Seul le trafic d'un VLAN passe, ce qui est plus difficile à diagnostiquer qu'un lien qui ne fonctionne pas du tout.

Le mode par défaut d'un port dépend du modèle et de la version du logiciel : le lire avec l'étape 1 plutôt que de le supposer. Pour le Catalyst 9300, Cisco indique `dynamic auto` comme mode par défaut de toutes les interfaces Ethernet : deux de ces commutateurs reliés avec leurs réglages par défaut tombent dans le premier cas ci-dessus.

DTP exige aussi que les deux commutateurs soient dans le **même domaine VTP** : Cisco indique que les interfaces doivent être dans le même domaine VTP pour négocier automatiquement la liaison trunk. Deux extrémités `dynamic desirable` dans des domaines VTP différents peuvent donc rester un lien d'accès. Comparer **VTP Domain Name** dans `show vtp status` sur les deux commutateurs ; une liaison trunk statique aux deux extrémités (étape 4) ne dépend pas de la négociation.

> [!NOTE]
> DTP n'existe que sur les commutateurs Cisco, et un port configuré avec `switchport nonegotiate` n'envoie aucune trame DTP. Face au commutateur d'un autre fabricant, ou à un port dont la négociation est désactivée, seul un `switchport mode trunk` statique aux deux extrémités forme la liaison trunk.

## Étape 3 — Vérifier le VLAN natif aux deux extrémités

```text
show interfaces trunk
show logging | include NATIVE_VLAN_MISMATCH
show spanning-tree inconsistentports
```

Le VLAN natif est le seul VLAN envoyé **sans étiquette** sur la liaison trunk. Si une extrémité utilise 998 et l'autre 1, les trames non étiquetées quittent le premier commutateur depuis le VLAN 998 et entrent dans le second commutateur dans le VLAN 1 : les deux VLAN sont reliés par accident. C'est pourquoi les deux extrémités doivent concorder :

- CDP signale l'incohérence par un message de journal `%CDP-4-NATIVE_VLAN_MISMATCH` ;
- le spanning tree peut aussi placer le port dans un état incohérent pour les VLAN concernés, listés par `show spanning-tree inconsistentports`, et cesser de les transmettre jusqu'à ce que les extrémités concordent ;
- le guide des liaisons trunk de Cisco fait d'un VLAN natif identique un prérequis de toute liaison trunk 802.1Q, et avertit qu'un VLAN natif différent aux deux extrémités peut provoquer des **boucles de spanning tree**. Une incohérence se corrige donc dans la même fenêtre de changement, pas plus tard.

```mermaid
flowchart LR
    A["Premier commutateur<br/>VLAN natif 998"] -->|trames non étiquetées depuis le VLAN 998| L[Liaison trunk]
    L -->|entrent dans le VLAN 1| B["Second commutateur<br/>VLAN natif 1"]
    B -.-> J["VLAN 998 et VLAN 1<br/>reliés par accident"]
    B -.-> C["Message de journal CDP<br/>%CDP-4-NATIVE_VLAN_MISMATCH"]
    B -.-> ST["Spanning tree<br/>port incohérent, cesse de transmettre"]
    J --> FIX["Aligner les deux extrémités<br/>sur la norme du site"]
```

**Résultat attendu :** la colonne `Native vlan` de `show interfaces trunk` affiche la même valeur sur les deux commutateurs, aucun nouveau message d'incohérence, et aucun port incohérent. Pour comparer les deux extrémités à partir des sorties enregistrées, utiliser la [vérification automatisée du runbook 17](README.fr.md#vérification-automatisée) : elle signale une incohérence de VLAN natif et les VLAN autorisés à une seule extrémité.

> [!WARNING]
> La configuration de base déplace volontairement le VLAN natif vers un VLAN inutilisé (998). Un VLAN natif égal à un VLAN d'utilisateurs permet à un attaquant de ce VLAN d'envoyer des trames à double étiquette qui atteignent un autre VLAN (**saut de VLAN par double étiquetage**, *VLAN hopping by double tagging*). La correction d'une incohérence consiste à aligner les deux extrémités sur la norme du site, jamais à ramener la liaison trunk sur un VLAN d'utilisateurs.

## Étape 4 — Configurer une liaison trunk statique (équipe réseau)

La configuration de base ne compte pas sur la négociation : les deux extrémités sont définies de façon statique, avec le même VLAN natif et la même liste des VLAN autorisés.

```text
configure terminal
interface GigabitEthernet1/0/25
 description UPLINK to distribution switch
 switchport mode trunk
 switchport nonegotiate
 switchport trunk native vlan 998
 switchport trunk allowed vlan 10,20,99
end
show interfaces trunk
```

Sur les modèles qui prennent en charge à la fois ISL et 802.1Q (par exemple Catalyst 3560 ou 3750), `switchport mode trunk` est refusé tant que l'encapsulation n'est pas définie : ajouter d'abord `switchport trunk encapsulation dot1q`. Sur les modèles qui ne prennent en charge que 802.1Q, la commande n'existe pas et n'est pas nécessaire.

| Ligne | Pourquoi |
|---|---|
| `switchport mode trunk` | Le port est une liaison trunk, quoi que dise l'autre extrémité |
| `switchport nonegotiate` | Pas de DTP : personne ne peut brancher un appareil qui demande au port de devenir une liaison trunk (**usurpation de commutateur**, *switch spoofing*) |
| `switchport trunk native vlan 998` | Le trafic non étiqueté aboutit dans un VLAN vide, le même aux deux extrémités |
| `switchport trunk allowed vlan 10,20,99` | Seuls les VLAN dont ce commutateur a besoin traversent le lien |

Sans les deux dernières lignes, les valeurs par défaut de Cisco s'appliquent : tous les VLAN de 1 à 4094 sont autorisés sur la liaison trunk, et le VLAN natif est le VLAN 1. Une liste de VLAN s'écrit **sans aucune espace** : des VLAN seuls séparés par des virgules, et des plages formées de deux numéros reliés par un trait d'union, le plus petit en premier, par exemple `10,20,30-35`.

> [!WARNING]
> La forme complète `allowed vlan 10,20,99` est destinée à une **nouvelle** liaison trunk. Sur une liaison trunk en service, une liste sans `add` remplace la liste existante et peut couper des VLAN encore utilisés : utiliser `switchport trunk allowed vlan add <vlan>` (voir l'[étape 6 du runbook](README.fr.md#étape-6--corriger-le-maillon-rompu-équipe-réseau)).

**Résultat attendu :** `show interfaces trunk` sur les deux commutateurs affiche le port `trunking`, l'encapsulation `802.1q`, le VLAN natif 998 et les mêmes VLAN autorisés. `show interfaces Gi1/0/25 switchport` affiche `Negotiation of Trunking: Off`.

---

## Vérification

- [ ] **Operational Mode** est `trunk` aux deux extrémités du lien
- [ ] Le VLAN natif est identique aux deux extrémités et correspond à la norme du site
- [ ] Aucun message `NATIVE_VLAN_MISMATCH` après la modification, et `show spanning-tree inconsistentports` est vide
- [ ] La liste des VLAN autorisés est identique aux deux extrémités et contient chaque VLAN que dessert le commutateur d'accès
- [ ] La configuration est enregistrée sur les deux commutateurs et la modification est notée dans le billet

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Port montant absent de `show interfaces trunk`, les deux extrémités en `dynamic auto` | Personne ne demande à former la liaison trunk | `switchport mode trunk` statique aux deux extrémités (étape 4) |
| Le port montant ne passe pas en trunk alors qu'une extrémité est en `dynamic desirable` | Les deux commutateurs sont dans des domaines VTP différents, donc DTP ne négocie pas | Comparer `show vtp status` aux deux extrémités, puis liaison trunk statique aux deux extrémités (étape 4) |
| `switchport mode trunk` refusé avec un message sur l'encapsulation | Modèle qui prend en charge ISL et 802.1Q | `switchport trunk encapsulation dot1q` d'abord |
| Un seul VLAN fonctionne à travers le lien | `trunk` à une extrémité, `access` à l'autre | Mettre les deux extrémités en trunk |
| `%CDP-4-NATIVE_VLAN_MISMATCH` | VLAN natif différent aux deux extrémités | Aligner sur la norme du site (étape 3) |
| Les VLAN cessent d'être transmis sur le port montant, port incohérent listé | Le spanning tree réagit à l'incohérence de VLAN natif | Aligner le VLAN natif ; le port se rétablit dès que les deux extrémités concordent |
| La liaison trunk vers le commutateur d'un autre fabricant ne monte pas | DTP est propre à Cisco | Liaison trunk statique aux deux extrémités, vérifier les réglages d'étiquetage de l'autre fabricant |

## Retour arrière

Avant toute modification, copier dans le billet la sortie de `show running-config interface <port>` des **deux** extrémités. Pour annuler, réappliquer ces lignes sur les mêmes interfaces. Si la modification a coupé la session SSH, se connecter à la console et restaurer les lignes enregistrées ; tant que rien n'a été enregistré avec `copy running-config startup-config`, un `reload` depuis la console revient à la configuration enregistrée, au prix d'une interruption pour tous les utilisateurs de ce commutateur.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 17 : Dépannage des VLAN et des liaisons trunk (Cisco IOS)](README.fr.md) · [Sommaire](../README.fr.md#runbooks)
