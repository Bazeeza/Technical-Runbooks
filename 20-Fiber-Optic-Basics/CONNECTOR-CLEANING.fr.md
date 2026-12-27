# Inspection et nettoyage des connecteurs

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](CONNECTOR-CLEANING.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](CONNECTOR-CLEANING.md)

![Level](https://img.shields.io/badge/Level-Beginner%E2%80%93Intermediate-2b9dff?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%20min%20per%20connector-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Fiber%20LC%20%7C%20SC-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | La face d'extrémité d'un connecteur de fibre : ce que l'on voit au microscope, et quoi en faire. |
| **Émetteur** | **bazeeza** |
| **Message** | Reconnaître ce qui se trouve sur la face d'extrémité, choisir le bon outil pour un cordon ou un port, nettoyer sans empirer la situation, et savoir quand remplacer le connecteur ou ne pas y toucher. |
| **Récepteur** | Techniciens terrain, étudiants en télécommunications. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · microscope pour fibre, nettoyeurs à cassette et à un clic, lingettes et bâtonnets non pelucheux, alcool isopropylique à 99 % |
| **Référence** | [Cisco: Inspection and cleaning procedures for fiber-optic connections](https://www.cisco.com/c/en/us/support/docs/optical/synchronous-digital-hierarchy-sdh/51834-cleanfiber2.html) · [FOA: Cleaning](https://www.thefoa.org/tech/ref/termination/cleaning.html) · [FOA: Inspection with a microscope](https://www.thefoa.org/tech/ref/testing/test/scope.html) · [Fluke Networks: Key changes to IEC 61300-3-35](https://www.flukenetworks.com/blog/cabling-chronicles/easier-fiber-end-face-inspection) |

---

> [!NOTE]
> **Points clés**
>
> - Éteindre le laser et prouver que la fibre est éteinte avant d'en approcher un microscope.
> - Nettoyer à sec d'abord, avec une partie propre de l'outil à chaque fois. L'alcool vient en dernier, et il est toujours suivi d'un passage à sec.
> - Un bâtonnet, une lingette ou une section de ruban de cassette ne sert qu'une fois.
> - Ne jamais nettoyer un port que l'on ne peut pas inspecter : on risque de pousser la saleté sur le cœur.
> - La saleté s'enlève, les dommages non. Une marque toujours au même endroit après plusieurs nettoyages est un défaut à juger, pas de la saleté à frotter.

## Objectif

L'étape 3 du runbook donne la règle : inspecter, nettoyer, inspecter de nouveau, brancher. Ce guide donne les détails qui font la différence devant un panneau : ce que sont les marques vues au microscope, quel outil va avec un cordon et lequel avec un port, et quand arrêter de nettoyer.

Retour au runbook principal : [20 Notions de base sur la fibre optique](README.fr.md).

## Prérequis

- [ ] La fenêtre de changement, si le lien est en service
- [ ] Un photomètre, pour prouver que la fibre est éteinte
- [ ] Un microscope pour fibre de 200x ou plus (le minimum que donne Cisco), avec un filtre infrarouge, et un embout pour les ports
- [ ] Des nettoyeurs de la bonne taille de férule : 1,25 mm pour LC, 2,5 mm pour SC et ST
- [ ] De l'alcool isopropylique à 99 %, des lingettes et des bâtonnets non pelucheux, et un contenant fermé pour les capuchons

---

## Étape 1 — Rendre la fibre sécuritaire

> [!WARNING]
> Un microscope concentre la lumière dans l'œil. Désactiver le port ou retirer le module optique aux **deux** extrémités, puis vérifier au photomètre qu'aucune lumière n'arrive. Une sonde vidéo, qui montre l'image sur un écran, élimine le risque de regarder dans la fibre.

## Étape 2 — Reconnaître ce que l'on voit

La face d'extrémité a trois parties visibles : le **cœur** au centre (9, 50 ou 62,5 µm), où passe la lumière ; la **gaine optique** autour, jusqu'à 125 µm ; puis la **férule**, la céramique qui tient la fibre.

| Ce que vous voyez | Origine probable | Quoi faire |
|---|---|---|
| De petits points dispersés | Poussière | Nettoyer à sec |
| Des traînées ou un film | Huile de la peau, ou vapeur condensée de l'air | Nettoyer à sec, puis à l'alcool si cela reste |
| Des gouttelettes ou des anneaux | Liquide, souvent de l'alcool qui n'a pas été séché | Nettoyer à sec |
| Un dépôt poudreux | Eau ou solvant évaporé | Nettoyage humide, suivi aussitôt d'un passage à sec |
| Une fine ligne droite qui ne bouge jamais | Rayure | Le nettoyage ne l'enlève pas : voir l'étape 5 |
| Une zone sombre au bord net | Éclat ou piqûre dans le verre | Remplacer le connecteur ou le cordon si elle atteint le cœur |

## Étape 3 — Nettoyer le connecteur d'un cordon

1. **Nettoyeur à cassette :** ouvrir une section neuve du ruban, appuyer légèrement la férule et la tirer **une seule fois** le long de la fente. Tourner le connecteur d'un quart de tour et répéter dans la deuxième fente. Ne pas frotter, et ne pas passer deux fois au même endroit.
2. **Lingette non pelucheuse**, sans cassette : la plier en un carré de 4 à 8 épaisseurs et déplacer légèrement la férule en forme de 8.
3. **Inspecter.** S'il reste de la saleté, répéter une fois le nettoyage à sec, sur une section propre.
4. **Nettoyage humide** seulement si la saleté est toujours là : une goutte d'alcool isopropylique à 99 % sur une lingette, passer le connecteur de la partie humide vers la partie sèche, puis finir avec une nouvelle lingette sèche ou la cassette.
5. **Inspecter**, puis brancher aussitôt.

Pour un connecteur **APC** incliné (vert), tenir la férule pour que sa face repose à plat sur la surface de nettoyage, et ne pas faire le quart de tour.

**Résultat attendu :** plus rien sur le cœur, et rien de détaché sur la gaine optique ni sur la férule.

## Étape 4 — Nettoyer un port ou un adaptateur de panneau

Le connecteur à l'arrière d'un panneau, ou à l'intérieur d'un module optique, s'atteint par l'ouverture :

1. **Inspecter avec la sonde pour ports.** Sans sonde, ne pas nettoyer : faire une escalade.
2. Si l'image ne devient jamais nette sur la gaine optique, l'appareil contient peut-être une lentille. Ne pas le nettoyer.
3. Utiliser un **nettoyeur à un clic** de la bonne taille : l'insérer bien droit, pousser jusqu'au clic, le retirer.
4. Sans nettoyeur à un clic, utiliser un **bâtonnet sec non pelucheux** : l'insérer doucement, le tourner plusieurs fois dans le **même** sens, le jeter.
5. **Inspecter de nouveau** avant de brancher.

Ne pas mettre d'alcool dans un port ou un module optique : Cisco n'y recommande pas le nettoyage humide, car il peut endommager l'équipement. Pour la même raison, ne pas toucher à un port dont le cœur est propre : le nettoyer quand même ajoute un risque sans rien apporter.

**Résultat attendu :** une image propre à travers le port, puis une meilleure valeur Rx ([mesures optiques](OPTICAL-READINGS.fr.md)).

## Étape 5 — Nettoyer, remplacer ou accepter

```mermaid
flowchart TD
    A["Marque sur la face d'extrémité"] --> B{"Disparue après un nettoyage à sec,<br/>un deuxième, puis humide et sec ?"}
    B -->|Oui| OK["Brancher aussitôt"]
    B -->|"Non, toujours au même endroit"| C{"Sur le cœur ?"}
    C -->|Oui| R["Remplacer le cordon<br/>ou le connecteur"]
    C -->|"Non, hors du cœur"| D{"Perte mesurée et<br/>sous le bilan ?"}
    D -->|Oui| N["Accepter, et le noter"]
    D -->|Non| R
```

La norme pour ce jugement est **IEC 61300-3-35**. Elle divise la face d'extrémité en zones et elle est la plus stricte sur le cœur. Son édition de 2022, telle que la résume Fluke Networks, change deux choses sur le terrain :

- Les zones de l'adhésif et de la férule ne décident plus d'une réussite ou d'un échec, mais les particules détachées doivent quand même y être nettoyées, car elles peuvent se déplacer vers le cœur.
- Un connecteur qui échoue à l'inspection peut quand même être utilisé si sa perte d'insertion et sa perte de retour sont mesurées et bonnes.

Les appareils d'inspection avec réussite ou échec automatique appliquent les limites de la norme à votre place. Sans un tel appareil, le schéma ci-dessus est une règle de travail prudente, pas le texte de la norme.

---

## Vérification

- [ ] Les deux côtés de chaque raccordement ont été inspectés **après** le dernier nettoyage
- [ ] La puissance Rx est la même ou meilleure qu'avant, aux deux extrémités
- [ ] Les lingettes et bâtonnets utilisés sont jetés, et les ports ouverts ont leur capuchon
- [ ] Le billet nomme les connecteurs nettoyés, remplacés ou acceptés avec un défaut

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Le connecteur est plus sale après le nettoyage | Ruban, lingette ou bâtonnet réutilisé, ou embout d'outil sale | Nouvelle section ou nouveau bâtonnet ; nettoyer l'embout du microscope |
| Des anneaux ou un voile après un nettoyage humide | Alcool laissé à sécher, ou vieil alcool qui a absorbé l'eau de l'air | Nettoyer à sec aussitôt ; ouvrir un nouveau contenant |
| Le connecteur est de nouveau sale après un seul branchement | L'autre côté du raccordement est sale | Nettoyer et inspecter les **deux** côtés avant de brancher |
| Rx moins bonne après le travail | Un cordon mal enfoncé, ou les fibres inversées | Pousser jusqu'au clic ; vérifier la [polarité](README.fr.md#étape-4--vérifier-la-polarité) |

## Retour arrière

Un nettoyage ne s'annule pas : c'est pourquoi une inspection le précède. Si un cordon donne un moins bon résultat après le travail, mettre à sa place un cordon connu comme bon et garder l'ancien, étiqueté, pour une deuxième inspection.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 20 : Notions de base sur la fibre optique](README.fr.md) · [Mesures optiques sur le commutateur](OPTICAL-READINGS.fr.md) · [Sommaire](../README.fr.md#runbooks)
