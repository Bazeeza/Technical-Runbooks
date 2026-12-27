# Mesures optiques sur le commutateur

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](OPTICAL-READINGS.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](OPTICAL-READINGS.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Cisco%20IOS%20XE%20%7C%20PowerShell%205.1-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | La puissance optique que les modules optiques d'un lien en fibre rapportent au commutateur. |
| **Émetteur** | **bazeeza** |
| **Message** | Lire la puissance Tx et Rx des deux extrémités, situer chaque valeur parmi ses quatre seuils, reconnaître les messages de journal d'un lien faible, activer la surveillance quand elle est désactivée, et comparer les deux extrémités pour trouver quelle fibre a le problème. |
| **Récepteur** | Techniciens réseau et techniciens terrain, étudiants en télécommunications. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · commandes Cisco IOS XE · PowerShell 5.1 pour la comparaison hors ligne |
| **Référence** | [Cisco: Troubleshoot transceivers in Cisco IOS XE](https://www.cisco.com/c/en/us/support/docs/ios-nx-os-software/ios-xe-17/226619-troubleshoot-transceivers-in-cisco-ios.html) · [Cisco: Catalyst 9300 interface and hardware commands](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-9/command_reference/b_179_9300_cr/interface_and_hardware_commands.html) · [Cisco: Troubleshoot port flaps on Catalyst 9000](https://www.cisco.com/c/en/us/support/docs/switches/catalyst-9500-series-switches/218397-troubleshoot-port-flaps-on-catalyst-9000.html) |

---

> [!NOTE]
> **Points clés**
>
> - Une seule mesure dit peu de choses : une fibre va du Tx d'un commutateur au Rx de l'autre, il faut donc lire les deux extrémités avant de décider.
> - La valeur à surveiller est Rx, comparée aux seuils imprimés sur la même ligne, qui appartiennent à ce modèle de module optique.
> - `-40.0` dBm veut dire aucune lumière. Du côté Rx, regarder le chemin ; du côté Tx, regarder le port qui émet, souvent désactivé.
> - Un message `THRESHOLD_VIOLATION` dans les journaux date le début du problème : le comparer aux changements faits ce jour-là.
> - `Compare-OpticalPower.ps1` fait la soustraction pour les deux fibres à partir de deux fichiers texte, sans se connecter à un commutateur.

## Objectif

L'étape 2 du runbook dit de lire la puissance optique. Ce guide explique comment transformer ces chiffres en décision : quelle fibre, quel sens, et si le problème est nouveau. Il ne demande aucun appareil de test et ne coupe pas le lien : il vient donc avant de débrancher le moindre connecteur.

Retour au runbook principal : [20 Notions de base sur la fibre optique](README.fr.md).

## Prérequis

- [ ] Un accès en lecture aux **deux** commutateurs (commandes `show`)
- [ ] Les deux ports du lien, d'après les étiquettes ou `show cdp neighbors`
- [ ] Des modules optiques qui prennent en charge la surveillance optique numérique (DOM)
- [ ] Pour le script : Windows PowerShell 5.1 et la sortie des deux commutateurs enregistrée en texte

---

## Étape 1 — Lire une ligne

```text
show interfaces TenGigabitEthernet1/1/1 transceiver detail
```

La commande affiche un tableau pour la température, un pour la tension, un pour le courant du laser, un pour la puissance émise et un pour la puissance reçue. Ce tableau de puissance reçue, inventé, montre la disposition ; certaines versions ajoutent une colonne `Lane` après le port :

```text
           Optical            High Alarm  High Warn  Low Warn   Low Alarm
           Receive Power      Threshold   Threshold  Threshold  Threshold
Port       (dBm)              (dBm)       (dBm)      (dBm)      (dBm)
---------  -----------------  ----------  ---------  ---------  ---------
Te1/1/1    -10.5  -           2.0         -1.0       -9.9       -13.9
```

La valeur, -10,5 dBm, se trouve entre l'avertissement bas (-9,9) et l'alarme basse (-13,9) : l'indicateur `-` dit la même chose.

| Indicateur | Nom | Signification sur la ligne Rx |
|---|---|---|
| `++` | Alarme haute | Beaucoup trop de lumière : mauvais module optique ou atténuateur manquant |
| `+` | Avertissement haut | Plus de lumière que ce pour quoi le récepteur est conçu |
| aucun | Normal | Entre les deux avertissements |
| `-` | Avertissement bas | Le lien peut fonctionner, sans aucune marge : le nettoyer avant qu'il tombe |
| `--` | Alarme basse | Pas assez de lumière : erreurs, lien instable ou en panne |

**Résultat attendu :** aucun indicateur sur aucune ligne, aux deux extrémités.

> [!NOTE]
> Les seuils viennent du module optique : deux modèles donnent donc deux séries de limites. Toujours comparer une valeur avec sa propre ligne, jamais avec les chiffres d'un autre port ou de cet exemple.

## Étape 2 — Activer la surveillance si elle est désactivée

Certains commutateurs affichent que **la surveillance des modules optiques est désactivée pour toutes les interfaces** (*transceiver monitoring is disabled for all interfaces*). Des mesures peuvent quand même apparaître sous cette ligne, mais le commutateur n'interroge pas les modules de lui-même. L'activer est un changement de configuration, qui revient à l'équipe réseau :

```text
configure terminal
 transceiver type all
  monitoring
 end
```

Le commutateur interroge ensuite les modules optiques toutes les 600 secondes par défaut. `monitoring interval` accepte de 300 à 3600 secondes : un message sur un signal faible peut donc arriver plusieurs minutes après la panne.

**Résultat attendu :** la ligne sur la surveillance désactivée a disparu de `show interfaces transceiver detail`.

Si un module optique ne prend pas en charge le DOM, ses valeurs restent à `N/A` ou il n'apparaît pas. `show interfaces transceiver supported-list` liste les modèles qui le prennent en charge. Pour les autres, utiliser une [source lumineuse et un photomètre](LOSS-BUDGET-AND-TESTING.fr.md#mesurer-la-perte-avec-une-source-lumineuse-et-un-photomètre).

## Étape 3 — Chercher le début du problème dans les journaux

```text
show logging | include SFF8472|UPDOWN|ERR_DISABLE
```

Un commutateur qui surveille ses modules optiques journalise le dépassement d'un seuil, avec la valeur et la limite :

```text
%SFF8472-5-THRESHOLD_VIOLATION: Te1/1: Rx power low warning; Operating value: -13.8 dBm, Threshold value: -9.9 dBm.
```

| Ce que montrent les journaux | Ce que cela suggère |
|---|---|
| Un avertissement bas qui commence à une heure précise | Quelque chose a été touché : un cordon déplacé, une porte de baie fermée sur un câble, des travaux dans le panneau |
| Des avertissements qui reviennent et disparaissent | Un connecteur mal enfoncé ou un cordon sous tension |
| La valeur passe directement à -40 dBm | La lumière s'est arrêtée : cordon débranché, fibre coupée, ou port éloigné désactivé |
| Des avertissements Rx sur plusieurs ports en même temps | Un câble, un panneau ou un équipement partagé, pas un seul connecteur |
| Le message vient d'un port qui n'est pas utilisé | Un module optique sans cordon : le retirer ou désactiver le port (équipe réseau) |

La colonne de droite est un point de départ, pas une preuve : la confirmer sur place.

## Étape 4 — Comparer les deux extrémités

Soustraire dans les deux sens, une fibre à la fois :

```text
Loss of fiber 1 (dB) = Tx of switch A (dBm) - Rx of switch B (dBm)
Loss of fiber 2 (dB) = Tx of switch B (dBm) - Rx of switch A (dBm)
```

Autrement dit : perte de la fibre 1 = Tx du commutateur A moins Rx du commutateur B ; perte de la fibre 2 = Tx du commutateur B moins Rx du commutateur A.

```mermaid
flowchart TD
    A["Tx et Rx lus sur<br/>les deux commutateurs"] --> B{"Tx normale à<br/>l'extrémité qui émet ?"}
    B -->|Non| B1["Port désactivé ou<br/>module optique faible"]
    B -->|Oui| C{"Rx normale à<br/>l'autre extrémité ?"}
    C -->|"Aucune lumière, environ -40 dBm"| C1["Connecteurs, polarité,<br/>puis fibre cassée"]
    C -->|"Faible, avec un indicateur"| C2["Inspecter et nettoyer<br/>ce chemin seulement"]
    C -->|Oui| D{"Perte sous le<br/>bilan de perte ?"}
    D -->|Non| C2
    D -->|Oui| E["Cette fibre est bonne :<br/>vérifier l'autre sens"]
```

| Fibre 1 | Fibre 2 | Conclusion |
|---|---|---|
| Normale | Normale | La fibre n'est pas le problème : types de modules optiques, configuration du port, erreurs |
| Faible ou aucune lumière | Normale | Un seul chemin : les connecteurs, le cordon et les épissures de la fibre 1 |
| Faible | Faible | Quelque chose de partagé : un câble plié ou endommagé, un connecteur duplex sale ou un panneau |
| Aucune lumière | Aucune lumière | Fibres inversées ([étape 4 du runbook](README.fr.md#étape-4--vérifier-la-polarité)), les deux cordons débranchés, ou câble coupé |

## Comparaison automatisée

[`Compare-OpticalPower.ps1`](Compare-OpticalPower.ps1) fait l'étape 4 sur du texte déjà copié. Enregistrer la sortie de `show interfaces <port> transceiver detail` de chaque commutateur dans son propre fichier, puis :

```powershell
# One port in each file
.\Compare-OpticalPower.ps1 -LocalPath .\switch-a.txt -RemotePath .\switch-b.txt
# Several ports in the files, and the loss budget of the link
.\Compare-OpticalPower.ps1 -LocalPath .\switch-a.txt -RemotePath .\switch-b.txt -LocalPort Te1/1/1 -RemotePort Te1/1/4 -MaxLossDb 2.03
```

Les commentaires signifient : un seul port dans chaque fichier ; plusieurs ports dans les fichiers, et le bilan de perte du lien.

Il renvoie un objet par fibre :

| Valeur | Signification |
|---|---|
| `TxDbm`, `RxDbm`, `RxFlag` | La puissance émise par une extrémité, reçue par l'autre, et l'indicateur du récepteur |
| `LossDb` | Tx moins Rx |
| `RxMarginDb` | L'écart entre Rx et son avertissement bas : une valeur petite ou négative veut dire aucune marge |
| `Verdict` | `OK`, ou le premier problème trouvé avec l'endroit où chercher |

Limites : le script ne connaît que le contenu des fichiers, considère -35 dBm ou moins comme « aucune lumière » et refuse les modules optiques à plusieurs voies (*lanes*), comme les modules 40 et 100 Gb/s. Ses tests utilisent un texte inventé qui suit la disposition documentée par Cisco, pas une capture d'un vrai commutateur : vérifier le premier résultat à la main. Calculer `-MaxLossDb` avec [`Get-FiberLossBudget.ps1`](LOSS-BUDGET-AND-TESTING.fr.md#calcul-automatisé).

---

## Vérification

- [ ] Aucun indicateur sur les lignes Tx et Rx aux deux extrémités
- [ ] La perte est connue dans les deux sens et se trouve sous le [bilan de perte](LOSS-BUDGET-AND-TESTING.fr.md#calculer-un-bilan-de-perte)
- [ ] Aucun nouveau message `THRESHOLD_VIOLATION` après la réparation, pendant plus d'un intervalle de surveillance
- [ ] Les valeurs Tx et Rx sont dans le billet, avant et après : elles servent de référence pour la prochaine panne

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| `N/A` au lieu d'une valeur | Le module optique ne prend pas en charge le DOM, ou rien n'est mesuré | `supported-list`, puis un photomètre |
| Tx à -40 dBm | Le laser est éteint : le port est désactivé ou err-disabled, ou le module optique est en panne | `show interfaces status`, puis remplacer le module dans une fenêtre de changement |
| Rx légèrement plus haute que la Tx de l'autre extrémité | Imprécision des mesures sur un lien très court | Rien à corriger s'il n'y a pas d'indicateur |
| Rx beaucoup plus haute que la Tx de l'autre extrémité | Les deux ports ne se font pas face | Vérifier les étiquettes et `show cdp neighbors` |
| Bonnes mesures, mais les erreurs continuent d'augmenter | Pas un problème de perte | Un autre module optique ou cordon, puis le port ([runbook 17](../17-VLAN-and-Trunk-Troubleshooting/README.fr.md) pour une liaison trunk) |

## Retour arrière

Les commandes `show` ne changent rien. Pour désactiver de nouveau la surveillance, entrer `no monitoring` sous `transceiver type all`.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 20 : Notions de base sur la fibre optique](README.fr.md) · [Bilan de perte et tests](LOSS-BUDGET-AND-TESTING.fr.md) · [Sommaire](../README.fr.md#runbooks)
