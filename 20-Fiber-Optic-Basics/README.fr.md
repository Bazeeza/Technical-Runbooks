# Notions de base sur la fibre optique : connecteurs, tests et nettoyage

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Beginner%E2%80%93Intermediate-2b9dff?style=flat-square)
![Time](https://img.shields.io/badge/Time-15%E2%80%9345%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Fiber%20%7C%20Cisco%20IOS%20XE-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Les liens en fibre entre les commutateurs, les baies et les bâtiments : reconnaître les types de fibre et de connecteurs, et remettre en service un lien en fibre en panne ou instable. |
| **Émetteur** | **bazeeza** |
| **Message** | Identifier la fibre, les connecteurs et les modules optiques aux deux extrémités, lire la puissance optique sur le commutateur, inspecter et nettoyer chaque connecteur avant d'accuser quoi que ce soit d'autre, vérifier la polarité, et faire une escalade avec des mesures. |
| **Récepteur** | Techniciens terrain et techniciens réseau, étudiants en télécommunications. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · commandes `show` de Cisco IOS XE · microscope d'inspection de fibre, localisateur visuel de défaut, source lumineuse et photomètre |
| **Référence** | [FOA: Fiber optic safety](https://www.thefoa.org/tech/safety.htm) · [FOA: Cleaning](https://www.thefoa.org/tech/ref/termination/cleaning.html) · [FOA: Inspection with a microscope](https://www.thefoa.org/tech/ref/testing/test/scope.html) · [FOA: Connector identification](https://www.thefoa.org/tech/connID.htm) · [FOA: Color codes](https://www.thefoa.org/tech/ColCodes.htm) · [FOA: Fiber polarity](https://www.thefoa.org/tech/ref/install/polarity.html) · [FOA: Visual tracing and fault location](https://www.thefoa.org/tech/ref/testing/test/visual.html) · [Cisco: Inspection and cleaning procedures for fiber-optic connections](https://www.cisco.com/c/en/us/support/docs/optical/synchronous-digital-hierarchy-sdh/51834-cleanfiber2.html) · [Cisco: SFP modules for Gigabit Ethernet data sheet](https://www.cisco.com/c/en/us/products/collateral/interfaces-modules/gigabit-ethernet-gbic-sfp-modules/product_data_sheet0900aecd8033f885.html) · [Cisco: Troubleshoot transceivers in Cisco IOS XE](https://www.cisco.com/c/en/us/support/docs/ios-nx-os-software/ios-xe-17/226619-troubleshoot-transceivers-in-cisco-ios.html) · [Cisco: Unsupported transceiver, gbic-invalid](https://www.cisco.com/c/en/us/support/docs/interfaces-modules/gbics/200296-Unsupported-GBIC-SFP-in-sub-module-of.html) |

---

> [!NOTE]
> **Points clés**
>
> - Ne jamais regarder dans l'extrémité d'une fibre, un connecteur ou le port d'un module optique, car la lumière infrarouge est invisible et peut endommager l'œil : inspecter seulement avec un microscope d'inspection de fibre.
> - Les deux extrémités d'un lien doivent utiliser des modules optiques de la même norme et le même type de fibre, puisque la fibre monomode et la fibre multimode ne peuvent pas être mélangées et qu'un module SR ne forme jamais de lien avec un module LR.
> - Lire la puissance Tx et Rx sur les deux commutateurs avec `show interfaces TenGigabitEthernet1/1/1 transceiver detail` avant de toucher au câblage.
> - Inspecter, nettoyer, inspecter de nouveau, puis brancher, pour chaque connecteur et chaque port du chemin, car un connecteur sale salit aussi le connecteur propre dans lequel il est branché.
> - Quand aucune des deux extrémités ne reçoit de lumière Rx et que les connecteurs sont propres, inverser les deux fibres du connecteur duplex à une seule extrémité.
> - Si des connecteurs propres et de bonne polarité donnent toujours trop peu de lumière, mesurer la perte, la comparer avec le bilan de perte, et faire une escalade avec les mesures.

## Objectif

Les liens en fibre transportent les liaisons montantes d'un réseau : des commutateurs d'accès jusqu'au cœur du réseau, entre les baies et entre les bâtiments. Quand l'un d'eux tombe, un étage entier peut perdre le réseau. La plupart des pannes de fibre ne sont pas des fibres cassées, mais des **connecteurs sales**, des **fibres inversées** ou des **modules optiques incompatibles**, et un technicien qui sait quoi chercher trouve et corrige ces trois causes en quelques minutes. Ce runbook couvre les liens duplex multimodes et monomodes avec des connecteurs LC ou SC, le cas le plus courant dans les bâtiments.

Le guide complémentaire [Bilan de perte et tests](LOSS-BUDGET-AND-TESTING.fr.md) explique comment calculer la perte qu'un lien peut avoir, et comment comparer à ce chiffre la lecture d'un photomètre ou les mesures optiques du commutateur.

## Prérequis

- [ ] L'identification du lien : les deux commutateurs et leurs ports, et les positions sur les panneaux de brassage aux deux extrémités (étiquettes, voir [panneaux de brassage et étiquetage](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.fr.md))
- [ ] Un accès en lecture aux deux commutateurs (commandes `show`)
- [ ] Un microscope d'inspection de fibre ou une sonde vidéo avec le bon embout (LC ou SC), et des outils de nettoyage de fibre : nettoyeurs à un clic pour les ports et les connecteurs, lingettes non pelucheuses, liquide de nettoyage conçu pour la fibre
- [ ] Des capuchons anti-poussière pour chaque connecteur et chaque port ouvert
- [ ] Une fenêtre de changement si le lien est encore en service : débrancher une liaison montante qui fonctionne coupe tous les utilisateurs qui se trouvent derrière

---

## Sécurité d'abord

> [!WARNING]
> La lumière des fibres réseau est **infrarouge** : elle est invisible, et elle peut endommager l'œil même quand rien ne semble allumé. Ne jamais regarder dans l'extrémité d'une fibre, un connecteur ou le port d'un module optique, avec ou sans loupe. Inspecter seulement avec un microscope d'inspection de fibre (ou une sonde vidéo), et seulement sur une fibre débranchée de tout équipement actif à l'extrémité éloignée, ou avec le module optique retiré.

- Garder les capuchons anti-poussière jusqu'au moment du branchement, et les remettre aussitôt.
- Prouver qu'une fibre est éteinte avec un photomètre, pas avec les yeux. L'appareil photo d'un téléphone n'est pas une preuve non plus : la Fiber Optic Association note que les téléphones récents ne montrent plus la lumière infrarouge de façon fiable.
- Porter des lunettes de sécurité à protections latérales pour manipuler de la fibre nue. La Fiber Optic Association considère les débris de verre dans l'œil comme un danger plus réel que la lumière de la plupart des réseaux.
- Les éclats d'une fibre cassée ou clivée sont de minuscules échardes de verre : les jeter dans un contenant identifié, jamais sur le sol ou sur l'établi, et ne pas manger ni boire dans la zone de travail.
- Ne pas plier un cordon de brassage plus serré que son rayon de courbure nominal, ni l'écraser dans une porte ou sous un collier de serrage : la lumière s'échappe dans les courbures prononcées.

## Savoir ce que l'on regarde

### Types de fibre

| Type | Cœur | Couleur de la gaine (courante) | Source lumineuse | Utilisation typique |
|---|---|---|---|---|
| Monomode **OS1 / OS2** | 9 µm | Jaune | Laser, 1310 et 1550 nm | Entre les bâtiments, longues distances, liens des fournisseurs |
| Multimode **OM1** | 62,5 µm | Orange | DEL ou VCSEL, 850 et 1300 nm | Installations anciennes |
| Multimode **OM2** | 50 µm | Orange | 850 nm | Installations anciennes |
| Multimode **OM3 / OM4** | 50 µm | Turquoise (aqua), OM4 parfois violette | VCSEL, 850 nm | À l'intérieur d'un bâtiment, 10 Gb/s et plus |
| Multimode **OM5** | 50 µm | Vert lime | 850 à 950 nm | Liens récents de centre de données |

La fibre monomode et la fibre multimode **ne peuvent pas être mélangées** sur un même lien : les modules optiques, les cordons de brassage et le câblage doivent tous être du même type.

### Connecteurs

| Connecteur | Apparence | Où on le trouve |
|---|---|---|
| **LC** | Petit, carré, loquet comme un RJ45 ; paires duplex attachées ensemble par une pince | Modules optiques SFP et SFP+, la plupart des panneaux de brassage |
| **SC** | Plus gros, carré, poussé-tiré (*push-pull*) | Panneaux plus anciens, équipements des fournisseurs |
| **ST** | Rond, verrouillage à baïonnette par rotation | Anciennes installations multimodes |
| **MPO / MTP** | Plat, rectangulaire, 8 à 24 fibres dans un seul connecteur | Liaisons principales à haute densité des centres de données |

La férule, le cylindre blanc qui tient la fibre, mesure 1,25 mm de diamètre sur un connecteur LC et 2,5 mm sur SC et ST : un outil de nettoyage ou un embout de microscope conçu pour une taille ne convient pas à l'autre.

La couleur du corps du connecteur aide aussi, selon le code de couleurs TIA-598. La prendre comme un indice et la confirmer avec le texte imprimé sur le câble :

| Corps du connecteur | Fibre |
|---|---|
| Beige | Multimode 62,5 µm (OM1) |
| Noir | Multimode 50 µm (OM2) |
| Turquoise (aqua) | Multimode 50 µm, optimisée pour le laser (OM3, OM4) |
| Bleu | Monomode |
| Vert | Monomode, face d'extrémité inclinée (APC) |

La face d'extrémité est polie de l'une de deux façons. Les connecteurs **UPC** sont plats et habituellement **bleus** en monomode ; les connecteurs **APC** sont inclinés à 8 degrés et toujours **verts**. Un connecteur APC ne doit jamais être raccordé à un connecteur UPC : les faces d'extrémité ne se touchent pas correctement, la perte est élevée et les deux peuvent être endommagés.

### Modules optiques

Le port du commutateur ne communique pas directement avec la fibre : un **module optique (transceiver)** (SFP pour 1 Gb/s, SFP+ pour 10 Gb/s, et ainsi de suite) convertit le signal en lumière. Les deux extrémités d'un lien doivent utiliser des modules optiques de la **même norme** :

| Norme | Fibre | Longueur d'onde | Portée (selon IEEE 802.3, câblage typique) |
|---|---|---|---|
| 1000BASE-SX | Multimode | 850 nm | Jusqu'à 550 m sur fibre de 50 µm à 500 MHz·km (comme l'OM2) |
| 1000BASE-LX | Monomode | 1310 nm | Jusqu'à 5 km (10 km avec les modules de nombreux fabricants) |
| 10GBASE-SR | Multimode | 850 nm | 300 m sur OM3, 400 m sur OM4 |
| 10GBASE-LR | Monomode | 1310 nm | 10 km |

Un module optique SR à une extrémité et un module optique LR à l'autre ne forment jamais de lien, même sur une fibre parfaite.

> [!NOTE]
> Il existe une exception documentée à la règle sur le mélange des fibres. La fiche technique de Cisco permet les modules optiques 1000BASE-LX/LH sur de la fibre multimode ancienne, jusqu'à 550 m, avec un cordon spécial de **conditionnement de mode** (*mode-conditioning*) aux modules optiques. Un tel cordon ne doit pas être remplacé par un cordon ordinaire.

## Arbre de décision

```mermaid
flowchart TD
    A[Lien en fibre en panne ou instable] --> B["Étape 1 : même type de module optique<br/>et de fibre aux deux extrémités ?"]
    B -->|Non| B1[Remplacer par des modules<br/>ou des cordons compatibles]
    B -->|Oui| C["Étape 2 : lire la puissance<br/>optique sur les deux commutateurs"]
    C -->|Puissance Rx normale| C1["Pas la fibre : vérifier la vitesse,<br/>la configuration du port, les erreurs"]
    C -->|Rx faible ou absente| D["Étape 3 : inspecter et nettoyer<br/>chaque connecteur"]
    D -->|Lien actif| OK[Vérifier et fermer]
    D -->|Toujours en panne| E["Étape 4 : vérifier la polarité"]
    E -->|Lien actif| OK
    E -->|Toujours en panne| F["Étape 5 : tester le lien<br/>et faire une escalade avec des mesures"]
```

## Étape 1 — Identifier les deux extrémités

Suivre l'étiquette du lien depuis un port de commutateur, en passant par les panneaux de brassage, jusqu'à l'autre port de commutateur, et noter pour **chaque extrémité** : le commutateur et le port, le modèle du module optique, le type de fibre du cordon de brassage (couleur de la gaine) et le type de connecteur.

Sur chaque commutateur :

```text
show interfaces status
show inventory
show interfaces TenGigabitEthernet1/1/1 transceiver detail
```

Remplacer `TenGigabitEthernet1/1/1` par le port de la liaison montante. `show inventory` liste chaque module optique installé avec son identifiant de produit (par exemple `SFP-10G-SR` ou `SFP-10G-LR`).

**Résultat attendu :** la même norme de module optique aux deux extrémités, et des cordons de brassage du même type de fibre que les modules optiques (par exemple turquoise pour SR, jaune pour LR).

## Étape 2 — Lire la puissance optique

La plupart des modules optiques récents fournissent leurs propres mesures (**surveillance optique numérique**, DOM) : température, tension, courant du laser, puissance émise (**Tx**) et puissance reçue (**Rx**) en dBm. Les lire sur les **deux** commutateurs :

```text
show interfaces TenGigabitEthernet1/1/1 transceiver detail
```

**Résultat attendu :** un tableau avec la valeur actuelle et quatre seuils (alarme haute, avertissement haut, avertissement bas, alarme basse). Un indicateur à côté d'une valeur signale une mesure hors des seuils : `++` alarme haute, `+` avertissement haut, `-` avertissement bas, `--` alarme basse.

| Ce que vous voyez | Signification | Suite |
|---|---|---|
| Tx normale, Rx normale aux deux extrémités, lien toujours en panne | La lumière passe dans les deux sens : la fibre est correcte | Vérifier la configuration du port, la vitesse et les erreurs ([runbook 17](../17-VLAN-and-Trunk-Troubleshooting/README.fr.md) pour une liaison trunk) |
| Rx avec un indicateur `-` ou `--`, Tx normale à l'autre extrémité | La lumière arrive trop faible : connecteur sale, mauvais cordon de brassage, courbure prononcée ou lien long | Étape 3 |
| Rx à la plus basse valeur possible (souvent autour de -40 dBm) à une extrémité ou aux deux | Aucune lumière n'arrive : fibres inversées, mauvais port du panneau de brassage, fibre cassée, ou module optique éloigné éteint | Étape 3, puis étape 4 |
| Alarme haute de Rx (`++`) sur un lien monomode court | Trop de lumière : un module optique longue portée sur une fibre très courte | Utiliser le bon module optique, ou un atténuateur selon la fiche technique du module optique |
| `Transceiver monitoring is disabled` ou aucune donnée DOM | La surveillance est désactivée dans la configuration du commutateur, ou le module optique ou la plateforme ne fournit pas de DOM | Faire d'abord [activer la surveillance](OPTICAL-READINGS.fr.md#étape-2--activer-la-surveillance-si-elle-est-désactivée) par l'équipe réseau ; si le module n'a pas de DOM, utiliser un photomètre (étape 5) |

Le guide [Mesures optiques sur le commutateur](OPTICAL-READINGS.fr.md) va plus loin : les messages de journal qui datent le début d'une panne, un tableau pour lire les deux sens ensemble, et un script qui compare les deux extrémités hors ligne.

> [!NOTE]
> Le dBm est un niveau de puissance sur une échelle logarithmique : 0 dBm vaut 1 mW, -3 dBm en vaut la moitié, -10 dBm le dixième. Une différence de 3 dB entre deux mesures veut dire que la moitié de la lumière a été perdue. Le guide complémentaire explique comment comparer les mesures à un [bilan de perte](LOSS-BUDGET-AND-TESTING.fr.md#calculer-un-bilan-de-perte).

## Étape 3 — Inspecter et nettoyer chaque connecteur

La taille compte sur un cœur monomode de 9 µm. Le guide de nettoyage de Cisco donne deux chiffres : une particule de poussière de 1 µm peut bloquer jusqu'à 1 % de la lumière (0,05 dB), et un grain de 9 µm, trop petit pour être vu sans microscope, peut bloquer complètement le cœur. La règle est **inspecter, nettoyer, inspecter de nouveau, puis brancher**, pour chaque connecteur **et** chaque port du chemin, car un connecteur sale salit aussi le connecteur propre dans lequel il est branché.

1. Si le lien est en service, convenir de la fenêtre de changement : débrancher coupe le lien.
2. Retirer le module optique ou débrancher l'extrémité éloignée, puis débrancher un connecteur à la fois.
3. **Inspecter** la face d'extrémité au microscope. Une face d'extrémité propre montre un cœur et une gaine optique uniformes, sans taches, film ni rayures au centre.
4. Si elle est sale, faire d'abord un **nettoyage à sec** : un nettoyeur à un clic pour les ports et les connecteurs, ou une lingette non pelucheuse pour un connecteur.
5. **Inspecter de nouveau.** S'il reste de la saleté, répéter une fois le nettoyage à sec avec une partie propre de l'outil, et inspecter. Seulement si cela échoue aussi, faire un **nettoyage humide** avec une goutte d'alcool isopropylique à 99 % sur une lingette, immédiatement suivi d'un essuyage à sec pour qu'aucun liquide ne sèche sur la face d'extrémité, puis inspecter une dernière fois. Ne pas faire de nettoyage humide à l'intérieur d'un port ou du réceptacle d'un module optique : Cisco avertit que cela peut endommager l'équipement. L'alcool est très inflammable : le garder loin des flammes et des étincelles.
6. Une rayure ou un éclat dans le cœur ne s'enlève pas au nettoyage : il faut remplacer le connecteur ou le cordon de brassage.
7. Brancher aussitôt, en tenant le connecteur par son boîtier, et mettre les capuchons sur tout ce qui reste ouvert.

Le guide [Inspection et nettoyage des connecteurs](CONNECTOR-CLEANING.fr.md) montre comment reconnaître chaque type de marque, comment utiliser chaque outil sur un cordon ou dans un port, et quand arrêter de nettoyer et remplacer.

**Résultat attendu :** des faces d'extrémité propres sur chaque connecteur du chemin, et une meilleure mesure de Rx à l'étape 2, ou le lien actif.

> [!TIP]
> Ne jamais souffler sur un connecteur ni l'essuyer sur un vêtement ou du coton : cela ajoute de l'humidité, de l'huile, de la poussière et des fils. L'air en bombe peut laisser un résidu de son gaz propulseur, et l'air comprimé d'atelier projette une fine brume d'huile. Un capuchon anti-poussière protège des dommages mais ne garde pas une face d'extrémité propre, car son propre plastique peut porter de l'agent de démoulage : inspecter après avoir retiré un capuchon, et inspecter aussi les cordons de brassage neufs sortis du sachet.

## Étape 4 — Vérifier la polarité

Un lien duplex utilise deux fibres : chaque émetteur (**Tx**) doit atteindre le récepteur (**Rx**) de l'autre extrémité. Si les deux fibres sont inversées quelque part sur le chemin, Tx rencontre Tx et rien n'est reçu à aucune des deux extrémités.

```mermaid
flowchart LR
    subgraph SA[Commutateur A]
        ATX[Tx]
        ARX[Rx]
    end
    subgraph SB[Commutateur B]
        BTX[Tx]
        BRX[Rx]
    end
    ATX -->|fibre 1| BRX
    BTX -->|fibre 2| ARX
```

Savoir comment le câblage permanent est construit avant d'inverser quoi que ce soit. Dans la conception que décrit la Fiber Optic Association, le câblage lui-même est croisé : la fibre 1 d'un panneau de brassage arrive à la position 2 de l'autre panneau, et des cordons duplex ordinaires servent aux deux extrémités. Quand le câblage n'est pas croisé (fibre 1 vers position 1), un des cordons duplex du lien doit être croisé. C'est pourquoi un lien qui fonctionnait peut tomber après le remplacement d'un cordon : comparer l'ancien et le nouveau cordon avant d'accuser le panneau.

Signes d'un défaut de polarité : le lien n'est jamais monté depuis le brassage, aucune des deux extrémités ne reçoit de lumière Rx, et les connecteurs sont propres. Pour le corriger, inverser les deux fibres du connecteur duplex **à une seule extrémité**, sur le cordon de brassage (de nombreuses pinces LC duplex le permettent sans outil). Si un localisateur visuel de défaut est disponible, sa lumière rouge montre quelle fibre, à l'extrémité éloignée, est celle dans laquelle on injecte la lumière.

**Résultat attendu :** une puissance Rx apparaît aux deux extrémités et le lien devient actif.

## Étape 5 — Tester le lien et faire une escalade

Quand des connecteurs propres et de bonne polarité ne donnent toujours aucune lumière ou trop peu, le défaut se trouve dans le câblage lui-même (une fibre cassée, une mauvaise épissure, un connecteur endommagé dans un panneau) et demande des appareils de test :

| Outil | Ce qu'il montre | Quand l'utiliser |
|---|---|---|
| **Localisateur visuel de défaut** (VFL, laser rouge, 635 à 650 nm) | La continuité sur quelques kilomètres (typiquement 3 à 5 km), et une lueur rouge aux cassures ou aux courbures prononcées, à travers une gaine jaune ou orange mais pas à travers une gaine noire ou grise | Savoir quelle fibre est laquelle, trouver une cassure dans une baie ou un panneau |
| **Source lumineuse et photomètre** (ensemble de test de perte optique) | La perte totale du lien en dB, à la longueur d'onde de fonctionnement | Comparer avec le bilan de perte : réussite ou échec |
| **Réflectomètre** (OTDR) | L'emplacement, le long de la fibre, de chaque connecteur, épissure, courbure ou cassure, et la perte de chacun | Liens longs, localisation d'un défaut entre bâtiments ; habituellement l'outil de l'entrepreneur en câblage |

Mesurer la perte, la comparer avec le [bilan de perte](LOSS-BUDGET-AND-TESTING.fr.md), et faire une escalade à l'équipe de câblage ou à l'entrepreneur avec les mesures.

---

## Vérification

- [ ] Le lien est actif sur les deux commutateurs (`show interfaces status`)
- [ ] La puissance Rx aux deux extrémités est dans les seuils, sans indicateur, dans `show interfaces ... transceiver detail`
- [ ] Les compteurs d'erreurs de l'interface n'augmentent pas pendant quelques minutes (`show interfaces TenGigabitEthernet1/1/1 | include errors`)
- [ ] Chaque port et chaque connecteur ouvert a retrouvé son capuchon anti-poussière
- [ ] Le billet indique ce qui a été nettoyé ou remplacé, et les valeurs de Rx avant et après

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Lien actif, mais les erreurs CRC ou d'entrée continuent d'augmenter | Signal faible près du seuil bas : connecteur sale ou cordon de brassage endommagé | Étape 3 ; remplacer le cordon de brassage ; comparer Rx avec les seuils |
| Le lien monte et tombe sans arrêt | Puissance Rx limite, connecteur mal enfoncé, ou cordon pincé par une porte ou un collier | Rebrancher et nettoyer ; vérifier le parcours du cordon ; historique de Rx dans les journaux |
| Port err-disabled dès l'insertion du module optique, avec `gbic-invalid error detected` dans `show logging` | Module optique non pris en charge par le commutateur ou par sa version de logiciel | Chercher la paire dans la [matrice de compatibilité de Cisco](https://tmgmatrix.cisco.com/), utiliser un module de la liste, puis `shutdown` et `no shutdown` sur le port (équipe réseau) |
| Le lien ne monte jamais, avec des connecteurs propres et de la lumière aux deux extrémités | Modules optiques de vitesses ou de normes différentes : un module 1 Gb/s ne forme pas de lien avec un module 10 Gb/s | Étape 1 : des modules optiques compatibles aux deux extrémités |
| Lien actif à 1 Gb/s sur un port 10 Gb/s | Les deux extrémités ont des modules 1 Gb/s (SFP au lieu de SFP+) | `show inventory` sur les deux commutateurs, puis une paire de modules 10 Gb/s adaptés à la fibre |
| Fonctionne avec un court cordon de test, échoue à travers les panneaux | Un défaut dans le câblage permanent | Étape 5 : tester et faire une escalade à l'équipe de câblage |

> [!NOTE]
> Cisco documente aussi `service unsupported-transceiver` et `no errdisable detect cause gbic-invalid`, qui font accepter un tel module par le commutateur. Ces commandes retirent une protection pour tout le commutateur : c'est une décision de l'équipe réseau, pas une correction du soutien technique.

## Retour arrière

Le nettoyage ne change rien qui doive être annulé. Une polarité inversée ou un cordon de brassage remplacé peut être remis comme avant si le résultat est pire : noter la position d'origine de chaque connecteur avant de la changer. Les modules optiques sont remplaçables à chaud sur la plupart des commutateurs, mais en remplacer un sur une liaison montante coupe le lien un moment : le faire pendant la fenêtre de changement.

## Informations à fournir lors d'une escalade

```text
Lien (commutateur et port A / B)             :
Positions de brassage à chaque extrémité     :
Modules optiques à chaque extrémité (modèle) :
Type de fibre et connecteur (OM4, LC...)     :
Puissance Rx / Tx à chaque extrémité (dBm)   :
Connecteurs inspectés et nettoyés            : oui / non, lesquels
Polarité vérifiée                            : oui / non
Perte mesurée (dB, longueur d'onde)          :
Bilan de perte du lien (dB)                  :
Actions déjà faites                          :
```

## Travaux liés

- [Inspection et nettoyage des connecteurs](CONNECTOR-CLEANING.fr.md) : les détails de l'étape 3, outil par outil
- [Mesures optiques sur le commutateur](OPTICAL-READINGS.fr.md) : transformer la puissance Tx et Rx des deux extrémités en décision
- [Bilan de perte et tests](LOSS-BUDGET-AND-TESTING.fr.md) : calculer la perte qu'un lien peut avoir et y comparer les mesures
- [08 Câblage réseau et terminaison](../08-Network-Cabling-and-Termination/README.fr.md) : le câblage en cuivre, l'autre moitié de la couche physique
- [Panneaux de brassage et étiquetage](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.fr.md) : les mêmes règles d'étiquetage s'appliquent aux panneaux de fibre
- [04 Dépannage réseau](../04-Network-Troubleshooting/README.fr.md) : la méthode couche par couche que ce runbook applique aux liaisons montantes en fibre
- [17 Dépannage des VLAN et des liaisons trunk](../17-VLAN-and-Trunk-Troubleshooting/README.fr.md) : quand la liaison montante en fibre est active mais qu'un VLAN ne la traverse pas

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Précédent : 19 Procédure de récupération BitLocker](../19-BitLocker-Recovery/README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Suivant : 21 Liste de contrôle pour le provisionnement d'un téléphone IP →](../21-IP-Phone-Provisioning/README.fr.md)
