# Bilan de perte et tests

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](LOSS-BUDGET-AND-TESTING.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](LOSS-BUDGET-AND-TESTING.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-15%E2%80%9330%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Fiber%20%7C%20Cisco%20IOS%20XE-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | La quantité de lumière qu'un lien en fibre peut perdre, et la façon de mesurer ce qu'il perd réellement. |
| **Émetteur** | **bazeeza** |
| **Message** | Calculer le bilan de perte d'un lien à partir de sa longueur, de ses raccordements et de ses épissures, le comparer aux modules optiques, mesurer la perte avec une source lumineuse et un photomètre, et utiliser les mesures optiques du commutateur comme estimation rapide. |
| **Récepteur** | Techniciens terrain et techniciens réseau, étudiants en télécommunications. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · commandes `show` de Cisco IOS XE · source lumineuse et photomètre |
| **Référence** | [FOA: Calculating fiber optic loss budgets](https://www.thefoa.org/tech/lossbudg.htm) · [FOA: Five ways to test loss](https://www.thefoa.org/tech/ref/testing/5ways/fiveways.html) · [Cisco: 10GBASE SFP+ modules data sheet](https://www.cisco.com/c/en/us/products/collateral/interfaces-modules/transceiver-modules/data_sheet_c78-455693.html) · [Cisco: SFP modules for Gigabit Ethernet data sheet](https://www.cisco.com/c/en/us/products/collateral/interfaces-modules/gigabit-ethernet-gbic-sfp-modules/product_data_sheet0900aecd8033f885.html) · [Cisco: Troubleshoot transceivers in Cisco IOS XE](https://www.cisco.com/c/en/us/support/docs/ios-nx-os-software/ios-xe-17/226619-troubleshoot-transceivers-in-cisco-ios.html) |

---

> [!NOTE]
> **Points clés**
>
> - Calculer le bilan de perte avant le test, comme la somme des pertes de la fibre, des raccordements et des épissures, en utilisant les valeurs maximales de la norme de câblage.
> - La perte du lien doit aussi rester inférieure au bilan de puissance des modules optiques, avec une certaine marge : vérifier les deux chiffres.
> - Le test avec une source lumineuse et un photomètre est le test de référence : inspecter et nettoyer d'abord chaque connecteur, et noter la méthode de référence avec le résultat.
> - Les connecteurs dominent dans les liens courts : un connecteur sale peut ajouter plusieurs dB et suffit à faire tomber un lien court alors que la fibre elle-même est correcte.
> - Les mesures de `show interfaces TenGigabitEthernet1/1/1 transceiver detail` sont une estimation rapide pour décider où chercher, pas pour certifier un lien.
> - Comparer la perte mesurée avec le bilan, par fibre et par longueur d'onde : une valeur inférieure est une réussite, une valeur supérieure est un échec.

## Objectif

« Ce lien est-il bon ? » a une réponse chiffrée. Chaque fibre, chaque raccordement et chaque épissure perd un peu de lumière, et la somme doit rester sous ce que permet la norme de câblage et sous ce que les modules optiques peuvent tolérer. Ce guide montre comment calculer ce chiffre avant le test, pour qu'une mesure se lise comme une **réussite** ou un **échec** plutôt que « ça a l'air correct ».

Retour au runbook principal : [20 Notions de base sur la fibre optique](README.fr.md).

## Prérequis

- [ ] La longueur du lien, et le nombre de raccordements et d'épissures sur le chemin (d'après le registre de câblage ou les étiquettes)
- [ ] Le type de fibre (OM3, OM4, OS2...) et la longueur d'onde de fonctionnement des modules optiques (transceivers)
- [ ] La fiche technique des modules optiques, pour leur bilan de puissance
- [ ] Pour une mesure : une source lumineuse et un photomètre pour cette longueur d'onde, des cordons de référence de test du même type de fibre, des outils d'inspection et de nettoyage

---

## Calculer un bilan de perte

Le bilan de perte d'un lien est la somme des pertes de ses éléments :

```text
Loss budget (dB) = fiber length (km) x fiber attenuation (dB/km)
                 + number of connections x loss per connection (dB)
                 + number of splices x loss per splice (dB)
```

Autrement dit : bilan de perte = longueur de fibre (km) x atténuation de la fibre (dB/km) + nombre de raccordements x perte par raccordement + nombre d'épissures x perte par épissure.

Un **raccordement** est une paire de connecteurs accouplés (un cordon de brassage branché dans un port de panneau). Utiliser les valeurs maximales de la norme de câblage, pour qu'un lien construit selon la norme réussisse toujours. Les valeurs ci-dessous sont les maximums de la TIA-568, tels que les indique la Fiber Optic Association :

| Élément | Perte maximale |
|---|---|
| Fibre multimode à 850 nm | 3,5 dB/km |
| Fibre multimode à 1300 nm | 1,5 dB/km |
| Fibre monomode, intérieure, à 1310 et 1550 nm | 1,0 dB/km |
| Fibre monomode, extérieure, à 1310 et 1550 nm | 0,5 dB/km |
| Raccordement (paire de connecteurs accouplés) | 0,75 dB |
| Épissure | 0,3 dB |

### Exemple 1 : lien multimode à l'intérieur d'un bâtiment

Un lien OM4 de 150 m entre un panneau de brassage d'une salle de télécommunication et un panneau de brassage d'une autre, testé de panneau à panneau à 850 nm, avec un raccordement à chaque extrémité et aucune épissure :

```text
Fiber        : 0.150 km x 3.5 dB/km = 0.53 dB
Connections  : 2 x 0.75 dB          = 1.50 dB
Splices      : 0                    = 0.00 dB
Loss budget                         = 2.03 dB
```

Dans ces calculs, *Fiber* désigne la fibre, *Connections* les raccordements, *Splices* les épissures et *Loss budget* le bilan de perte.

### Exemple 2 : lien monomode entre deux bâtiments

Un lien monomode extérieur de 2 km à 1310 nm, avec un raccordement à chaque extrémité et deux épissures là où le câble extérieur rejoint le câble intérieur :

```text
Fiber        : 2.0 km x 0.5 dB/km   = 1.00 dB
Connections  : 2 x 0.75 dB          = 1.50 dB
Splices      : 2 x 0.3 dB           = 0.60 dB
Loss budget                         = 3.10 dB
```

Ce sont des calculs, pas des mesures : la perte réelle d'un lien bien construit est habituellement plus faible, car les pertes typiques des connecteurs et des épissures sont bien inférieures aux maximums.

> [!NOTE]
> Les connecteurs dominent dans les liens courts. Dans l'exemple 1, les deux raccordements représentent les trois quarts du bilan : c'est pourquoi un connecteur sale, qui peut ajouter plusieurs dB, suffit à faire tomber un lien court alors que la fibre elle-même est correcte.

## Comparer avec les modules optiques

Les modules optiques ont leur propre limite : le **bilan de puissance**, la différence entre la lumière la plus faible que l'émetteur peut envoyer et la lumière la plus faible que le récepteur peut encore lire. Il provient de la fiche technique :

```text
Power budget (dB) = minimum Tx power (dBm) - receiver sensitivity (dBm)
```

Autrement dit : bilan de puissance = puissance Tx minimale moins la sensibilité du récepteur.

Le lien fonctionne quand sa perte est **inférieure** au bilan de puissance, avec une certaine marge pour le vieillissement et les réparations futures. Un lien qui respecte le bilan de perte du câblage mais qui utilise des modules optiques au bilan de puissance plus petit pose quand même problème : vérifier les deux chiffres.

Valeurs des fiches techniques de Cisco pour des modules optiques courants, avec le bilan de puissance calculé à partir d'elles :

| Module optique | Tx minimale | Rx minimale | Bilan de puissance | Perte maximale du lien donnée par la fiche technique |
|---|---|---|---|---|
| 1000BASE-SX | -9,5 dBm | -17 dBm | 7,5 dB | 3,6 dB sur OM2, 5 dB sur OM3, OM4 et OM5 |
| 1000BASE-LX/LH | -9,5 dBm | -20 dBm | 10,5 dB | 6 dB en monomode |
| 10GBASE-SR | -7,3 dBm | -9,9 dBm | 2,6 dB | Pas dans le tableau : utiliser le bilan de puissance et la portée |
| 10GBASE-LR | -8,2 dBm | -14,4 dBm | 6,2 dB | Pas dans le tableau : utiliser le bilan de puissance et la portée |

Deux leçons à tirer de ce tableau :

- **Le bilan de puissance ne suffit pas à 1 Gb/s.** La fiche technique donne une perte maximale plus basse pour le lien, et les deux limites doivent être respectées : un lien 1000BASE-SX sur OM2 qui perd 5 dB est hors spécification, même si 7,5 dB semble suffisant.
- **10GBASE-SR ne laisse presque aucune place.** L'exemple 1 (2,03 dB) utilise la plus grande partie de ses 2,6 dB : un seul connecteur sale peut faire tomber le lien, et la marge d'environ 3 dB que recommande la Fiber Optic Association n'existe pas. Limiter le nombre de panneaux de brassage sur ces liens.

### Trop de lumière

Sur les liens monomodes courts, vérifier aussi la puissance de réception **maximale** : un module optique longue portée peut surcharger, et même endommager, le récepteur à l'autre extrémité d'une fibre courte. Valeurs de la fiche technique 10 Gb/s de Cisco :

| Module optique | Rx maximale | Atténuateur fixe exigé par la fiche technique |
|---|---|---|
| 10GBASE-SR | -1,0 dBm | Aucun indiqué |
| 10GBASE-LR | 0,5 dBm | Aucun indiqué |
| 10GBASE-ER | -1 dBm | 5 dB sous 20 km |
| 10GBASE-ZR | -7 dBm | 15 dB sous 5 km, 10 dB de 5 à 25 km, 5 dB de 25 à 45 km |

Ne jamais tester une paire de modules ER ou ZR dos à dos avec un court cordon de brassage et sans atténuateur.

## Mesurer la perte avec une source lumineuse et un photomètre

C'est le test de référence pour un lien en fibre, utilisé pour accepter un nouveau câblage et pour prouver un défaut.

1. **Inspecter et nettoyer** les cordons de référence de test et chaque connecteur à tester ([étape 3 du runbook](README.fr.md#étape-3--inspecter-et-nettoyer-chaque-connecteur)).
2. **Établir la référence :** relier la source lumineuse au photomètre avec les cordons de référence, et régler le photomètre à 0 dB (ou noter la mesure) à la longueur d'onde à tester. La façon d'établir la référence (avec un, deux ou trois cordons de référence) détermine quels raccordements sont inclus dans le résultat : utiliser la méthode exigée par la norme de câblage ou par l'entrepreneur, et la **noter** avec le résultat.
3. **Brancher le lien** entre les cordons de référence, sans débrancher le cordon de la source.
4. **Lire la perte** en dB à chaque longueur d'onde de fonctionnement : 850 et 1300 nm en multimode, 1310 et 1550 nm en monomode.
5. **Comparer** avec le bilan de perte : une valeur inférieure est une réussite, une valeur supérieure est un échec.

**Résultat attendu :** une perte par fibre et par longueur d'onde, toutes sous le bilan, enregistrées avec la date, l'équipement et la méthode de référence.

### Accorder le bilan avec la méthode de référence

Régler le photomètre à 0 dB à travers plusieurs cordons cache les raccordements entre ces cordons : le résultat est plus bas pour le même lien. Le bilan doit laisser de côté le même nombre de raccordements, sinon un mauvais lien réussit le test :

| Référence établie avec | Raccordements cachés dans la référence | Raccordements à compter dans le bilan | Limite pour l'exemple 1 |
|---|---|---|---|
| 1 cordon | 0 | Tous, avec les deux extrémités du lien | 2,03 dB |
| 2 cordons | 1 | Tous sauf un | 1,28 dB |
| 3 cordons | 2 | Tous sauf les deux extrémités | 0,53 dB |

Dans un essai publié par la Fiber Optic Association, le même lien multimode de 520 m à 850 nm a donné 2,96 dB avec un cordon, 2,66 dB avec deux et 2,48 dB avec trois. Une perte sans sa méthode de référence ne peut être comparée à rien.

## Estimer la perte à partir du commutateur

Quand les deux extrémités ont des modules optiques avec surveillance optique numérique (DOM), les commutateurs donnent une estimation rapide sans rien débrancher :

```text
show interfaces TenGigabitEthernet1/1/1 transceiver detail
```

```text
Estimated loss (dB) = Tx power at the far end (dBm) - Rx power at the near end (dBm)
```

Autrement dit : perte estimée = puissance émise (Tx) à l'extrémité éloignée moins puissance reçue (Rx) à l'extrémité proche.

Le faire dans les deux sens, une fibre à la fois : Tx du commutateur A vers Rx du commutateur B, puis Tx du commutateur B vers Rx du commutateur A. Deux pertes différentes sur les deux fibres d'un même lien désignent la fibre ou le connecteur qui pose problème.

Les mesures des modules optiques sont moins précises que celles d'un photomètre étalonné. Les utiliser pour décider où chercher et pour comparer avant et après le nettoyage, pas pour certifier un lien. Le guide [Mesures optiques sur le commutateur](OPTICAL-READINGS.fr.md) explique les seuils, et [`Compare-OpticalPower.ps1`](Compare-OpticalPower.ps1) fait cette soustraction dans les deux sens.

## Lire le résultat

```mermaid
flowchart TD
    M["Perte mesurée, par fibre<br/>et par longueur d'onde"] --> B{"Sous le<br/>bilan de perte ?"}
    B -->|Oui| U{"Lien actif et stable ?"}
    U -->|Oui| G["Le lien est bon :<br/>enregistrer les valeurs"]
    U -->|"Non, lien en panne"| N["Pas un problème de perte : polarité,<br/>type de module optique ou configuration du port"]
    B -->|Non| F{"Au-dessus du bilan<br/>sur combien de fibres ?"}
    F -->|Une seule fibre| F1["Inspecter et nettoyer de nouveau ce chemin,<br/>puis un réflectomètre (OTDR) pour le localiser"]
    F -->|Les deux fibres| F2["Nettoyer chaque raccordement,<br/>puis un réflectomètre (OTDR)"]
```

| Résultat | Signification | Suite |
|---|---|---|
| Perte sous le bilan, lien actif et stable | Le lien est bon | Enregistrer les valeurs pour la prochaine comparaison |
| Perte sous le bilan, lien en panne | Pas un problème de perte | Polarité ([étape 4](README.fr.md#étape-4--vérifier-la-polarité)), type de module optique ([étape 1](README.fr.md#étape-1--identifier-les-deux-extrémités)) ou configuration du port |
| Perte au-dessus du bilan sur une seule fibre | Un connecteur, une épissure ou un cordon sur cette fibre | Inspecter et nettoyer de nouveau ce chemin ; puis un réflectomètre (OTDR) pour le localiser |
| Perte au-dessus du bilan sur les deux fibres | Raccordements sales ou endommagés sur le chemin commun, ou câble endommagé | Nettoyer chaque raccordement ; puis un réflectomètre (OTDR) |
| Perte beaucoup plus élevée à 1550 nm qu'à 1310 nm en monomode | Courbures prononcées : les longueurs d'onde plus longues fuient davantage dans les courbures | Vérifier le parcours du câble dans les baies et les chemins de câbles |

## Calcul automatisé

[`Get-FiberLossBudget.ps1`](Get-FiberLossBudget.ps1) fait ce calcul avec les valeurs maximales du tableau ci-dessus. Il fonctionne hors ligne et ne lit rien sur le PC ni sur les commutateurs :

```powershell
# Example 1, then example 2 with a loss of 1.9 dB read on the meter
.\Get-FiberLossBudget.ps1 -LengthKm 0.15 -FiberType Multimode -WavelengthNm 850
.\Get-FiberLossBudget.ps1 -LengthKm 2 -FiberType SingleModeOutside -WavelengthNm 1310 -Splices 2 -MeasuredLossDb 1.9
# Example 1 with a two-cord reference and the power values of a 10GBASE-SR transceiver
.\Get-FiberLossBudget.ps1 -LengthKm 0.15 -FiberType Multimode -WavelengthNm 850 -ReferenceCords 2 -TxMinDbm -7.3 -RxMinDbm -9.9
```

Les commentaires signifient : l'exemple 1, puis l'exemple 2 avec une perte de 1,9 dB lue sur le photomètre ; l'exemple 1 avec une référence à deux cordons et les puissances d'un module optique 10GBASE-SR.

| Valeur | Signification |
|---|---|
| `LossBudgetDb` | Le bilan de perte avec tous les raccordements |
| `TestLimitDb` | La limite pour le photomètre, sans les raccordements cachés par la méthode de référence (`-ReferenceCords`, 1 par défaut) |
| `Verdict` | `Pass` (réussite) ou `Fail` (échec) pour `-MeasuredLossDb` ; une perte négative est signalée comme invalide |
| `PowerLeftDb` | Ce qui reste du bilan de puissance si le lien perd tout son bilan : une valeur négative veut dire que ces modules optiques ne conviennent pas au lien |

`-Connections` compte le raccordement de chaque extrémité du lien, et vaut 2 par défaut. Le script ne connaît pas la perte maximale donnée par une fiche technique à 1 Gb/s : la vérifier dans le [tableau des modules optiques](#comparer-avec-les-modules-optiques).

---

## Vérification

- [ ] Le bilan de perte du lien est écrit dans le billet ou le registre de câblage, avec les valeurs utilisées
- [ ] La perte mesurée (ou l'estimation du commutateur) y est comparée, par fibre et par longueur d'onde
- [ ] La méthode de référence et l'équipement de test sont notés avec toute mesure au photomètre

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Le photomètre affiche un gain (perte négative) | La référence a été établie avec des cordons sales, ou le cordon a été débranché de la source après la référence | Nettoyer les cordons, établir de nouveau la référence sans débrancher la source |
| Les résultats changent à chaque rebranchement du lien | Un connecteur sale ou usé, souvent un cordon de test | Inspecter et nettoyer ; remplacer les cordons de test usés |
| Aucune mesure de module optique sur le commutateur | La surveillance est désactivée, ou le module optique ou la plateforme ne la prend pas en charge | [Vérifier la surveillance](OPTICAL-READINGS.fr.md#étape-2--activer-la-surveillance-si-elle-est-désactivée), puis utiliser une source lumineuse et un photomètre |

## Retour arrière

Les calculs et les mesures ne changent rien sur le lien. Débrancher un lien pour le tester coupe le trafic qu'il transporte : le faire pendant une fenêtre de changement et rebrancher avec des connecteurs propres.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 20 : Notions de base sur la fibre optique](README.fr.md) · [Sommaire](../README.fr.md#runbooks)
