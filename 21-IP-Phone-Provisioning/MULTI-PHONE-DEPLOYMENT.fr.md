# Déployer plusieurs téléphones IP : capacité, pilote et lots

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](MULTI-PHONE-DEPLOYMENT.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](MULTI-PHONE-DEPLOYMENT.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-SIP%20%7C%20Cisco%20IOS%20%7C%20DHCP-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Le déploiement d'un groupe de téléphones IP sur un étage ou un site, plutôt qu'un téléphone à la fois. |
| **Émetteur** | **bazeeza** |
| **Message** | Vérifier la liste, le budget PoE et l'étendue voix avant le jour prévu, prouver les réglages sur un téléphone pilote, puis brancher les autres par petits lots et les compter. |
| **Récepteur** | Techniciens terrain et techniciens du soutien technique qui participent à un déploiement de téléphones, étudiants en télécommunications. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Windows PowerShell 5.1, commandes `show` de Cisco IOS, CLI Asterisk · adresses privées d'exemple |
| **Référence** | [Cisco: Configuring Power over Ethernet (Catalyst 9300)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-11/configuration_guide/int_hw/b_1711_int_and_hw_9300_cg/configuring_poe.html) · [Cisco: Perpetual PoE and Fast PoE (Catalyst 9300)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-11/configuration_guide/int_hw/b_1711_int_and_hw_9300_cg/configuring_perpetual_poe_and_fast_poe.html) · [Microsoft: Get-DhcpServerv4ScopeStatistics](https://learn.microsoft.com/en-us/powershell/module/dhcpserver/get-dhcpserverv4scopestatistics) |

---

> [!NOTE]
> **Points clés**
>
> - Un mauvais réglage sur un téléphone est un incident ; le même réglage sur trente téléphones est une panne générale. Le prouver d'abord sur un téléphone pilote.
> - Vérifier la liste avant le jour prévu : une mauvaise adresse MAC ou un poste en double se corrige en une minute à un bureau, pas sur une échelle.
> - Calculer le budget PoE avec la puissance que le commutateur **réserve**, pas avec celle que le téléphone utilise vraiment.
> - Compter les adresses libres de l'étendue voix avant de brancher quoi que ce soit.
> - Brancher par lots et compter après chacun : quand un lot échoue, seul ce lot est à comprendre.

## Objectif

Le [runbook 21](README.fr.md) met en service **un** téléphone. Avec vingt ou cinquante téléphones, trois choses qui n'échouent jamais pour un seul commencent à échouer : le budget de puissance du commutateur, le nombre d'adresses de l'étendue voix et l'exactitude de la liste. Ce guide les vérifie avant le jour prévu, puis donne un ordre de travail qui garde une erreur petite.

## Prérequis

- [ ] La liste des téléphones : adresse MAC, poste, marque, utilisateur, étiquette de la prise
- [ ] Les postes et les fichiers de configuration, créés comme au [runbook 21, étape 1](README.fr.md#étape-1--préparer-le-compte-dans-le-pbx-et-le-fichier-de-provisionnement)
- [ ] Un accès en lecture aux commutateurs et à l'étendue DHCP voix
- [ ] Une date convenue avec les utilisateurs, et ce qu'ils utilisent pour appeler pendant le remplacement d'un téléphone

---

## L'ordre de travail

```mermaid
flowchart LR
    L[Liste vérifiée] --> C["Capacité :<br/>PoE et adresses"]
    C --> P[Ports vérifiés]
    P --> T[Un téléphone pilote]
    T -->|fonctionne| B[Lots]
    T -->|échoue| X[Corriger, tester de nouveau]
    X --> T
    B --> N[Compter et consigner]
```

## Étape 1 — Vérifier la liste

```powershell
.\Test-PhoneList.ps1 -Path .\phones.csv | Where-Object Verdict -eq 'Fix'
```

[`Test-PhoneList.ps1`](Test-PhoneList.ps1) trouve les adresses MAC erronées ou répétées et les postes utilisés deux fois. Avec `-ProvisioningPath`, il vérifie aussi que chaque téléphone a son fichier de configuration ([fichiers de provisionnement](PROVISIONING-FILES.fr.md)).

**Résultat attendu :** aucune ligne. Chaque téléphone de la liste a le verdict `OK`.

> [!TIP]
> Lire le code à barres de l'étiquette avec un lecteur au lieu de taper l'adresse MAC, et mettre la colonne au format **texte** dans Excel avant la première saisie : sinon, une adresse MAC faite seulement de chiffres est transformée en nombre.

## Étape 2 — Calculer le budget PoE

Le commutateur réserve la puissance selon la **classe** qu'annonce le téléphone. Sur un Catalyst 9300 :

| Classe PoE du téléphone | Puissance maximale de la classe |
|---|---|
| 1 | 4 W |
| 2 | 7 W |
| 0 ou 3 | 15,4 W |
| 4 | 30 W (15,4 W au départ, jusqu'à ce que le téléphone demande plus) |

Multiplier par le nombre de téléphones de chaque commutateur, et comparer avec la colonne `Remaining` :

```text
show power inline
```

**Exemple** (calculé, non mesuré) : 24 téléphones de classe 2 demandent 24 × 7 = 168 W. Les mêmes 24 téléphones en classe 3 demandent 24 × 15,4 = 369,6 W. Les téléphones se ressemblent sur le bureau, mais le deuxième groupe ne tient pas sur un commutateur où il reste 300 W.

La réservation réelle peut être plus basse, car un téléphone peut négocier sa puissance avec CDP ou LLDP. La classe donne la valeur prudente pour la planification.

**Résultat attendu :** pour chaque commutateur, la puissance nécessaire est inférieure à `Remaining`, avec une marge pour les points d'accès et les caméras qui partagent le même budget.

## Étape 3 — Compter les adresses libres

```powershell
Get-DhcpServerv4ScopeStatistics -ComputerName dhcp01 -ScopeId 192.168.20.0 | Format-List
```

Comparer les adresses libres avec le nombre de téléphones. Pendant un remplacement, l'ancien téléphone et le nouveau ont **tous les deux** un bail : compter les nouveaux téléphones en plus des anciens jusqu'à l'expiration des anciens baux.

**Résultat attendu :** plus d'adresses libres que de nouveaux téléphones. Sinon, demander une étendue plus grande ou une durée de bail plus courte avant le jour prévu ([Étendues DHCP, baux et relais](../16-DNS-and-DHCP-Troubleshooting/DHCP-SCOPE-AND-RELAY.fr.md)).

## Étape 4 — Vérifier tous les ports du commutateur d'un coup

Enregistrer la sortie de `show running-config` du commutateur dans un fichier texte, puis :

```powershell
.\Test-PhonePortConfig.ps1 -Path .\switch.txt -DataVlan 10 -VoiceVlan 20 | Where-Object Verdict -ne 'Ready' | Format-List Port, Problems, Warnings
```

Ajouter `-Discovery LLDP` pour les téléphones qui apprennent leur VLAN avec LLDP-MED. Le script lit le fichier et ne se connecte jamais au commutateur.

**Résultat attendu :** aucune ligne pour les ports du déploiement. Un port qui apparaît est corrigé par l'équipe réseau avant le jour prévu.

> [!WARNING]
> Une configuration complète contient des hachages de mots de passe et des adresses internes. Garder le fichier seulement le temps de la vérification, ne jamais le joindre à un billet, et le supprimer ensuite.

## Étape 5 — Tout prouver sur un téléphone pilote

Prendre un téléphone de **chaque modèle**, le brancher à une vraie prise de l'étage, pas à l'atelier, et suivre le [runbook 21, étapes 4 et 5](README.fr.md#étape-4--brancher-le-téléphone-et-observer-le-premier-démarrage) jusqu'au bout : alimentation, VLAN voix, adresse, fichier, enregistrement, appels dans les deux sens, réseau du PC derrière le téléphone.

Le laisser en service une journée si le calendrier le permet, puis le redémarrer une fois : un téléphone qui ne fonctionne que grâce à un réglage manuel échoue à ce redémarrage.

**Résultat attendu :** le pilote redémarre et s'enregistre seul, sans aucun réglage manuel.

## Étape 6 — Brancher par lots

1. Choisir des lots qui partagent le même commutateur, par exemple de 8 à 10 téléphones.
2. Brancher le lot, attendre que chaque téléphone affiche son poste, puis compter :

```text
show power inline | include auto.*on
show mac address-table vlan 20
```

```bash
asterisk -rx "pjsip show contacts"
```

3. Faire un appel de test par téléphone avant le lot suivant.
4. Si deux téléphones d'un lot échouent de la même façon, **arrêter** : chercher la cause commune (étendue, serveur, commutateur) avant d'en brancher d'autres.

Une mise à jour du micrologiciel allonge le premier démarrage. Quand tous les téléphones téléchargent le même fichier en même temps, le serveur devient lent : une raison de plus de travailler par lots.

**Résultat attendu :** le nombre de téléphones enregistrés augmente de la taille du lot, et aucun téléphone qui fonctionnait avant ne s'est arrêté.

## Étape 7 — Terminer et consigner

- Consigner chaque téléphone comme au [runbook 21, étape 6](README.fr.md#étape-6--consigner-et-remettre-le-téléphone) : la liste de l'étape 1, complétée avec le port du commutateur, fait un bon inventaire.
- Lire `show power inline` une dernière fois et noter la puissance restante dans la documentation du site : la prochaine personne qui ajoutera un point d'accès en aura besoin.
- Retirer les postes, les fichiers et les baux des anciens téléphones, et réinitialiser les anciens téléphones aux paramètres d'usine : leur mémoire contient encore un secret SIP.

> [!NOTE]
> **Quand le commutateur redémarre, tous ses téléphones perdent leur alimentation.** Sur un Catalyst 9300, *Perpetual PoE* garde l'alimentation pendant le rechargement du commutateur, et *Fast PoE* la rétablit en quelques secondes après une panne de courant. Cisco demande de les configurer **avant** de brancher les appareils : le proposer à l'équipe réseau avant le déploiement, pas après.

---

## Vérification

- [ ] Chaque téléphone de la liste a le verdict `OK`, et son port le verdict `Ready`
- [ ] Le nombre de téléphones enregistrés est égal au nombre de téléphones branchés
- [ ] Le budget PoE et l'étendue voix ont tous les deux une marge restante, notée dans la documentation
- [ ] Les anciens téléphones sont réinitialisés, et leurs postes et fichiers sont retirés

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Les premiers téléphones fonctionnent, les derniers restent éteints | Budget PoE épuisé | `show power inline` : étape 2 ; répartir les téléphones sur plusieurs commutateurs |
| Les premiers téléphones fonctionnent, les derniers n'ont pas d'adresse | Étendue voix pleine | Étape 3 |
| Tous les téléphones d'un commutateur sont dans le VLAN de données | `lldp run` absent sur ce commutateur, ou VLAN voix absent de la liaison montante | Étape 4 avec `-Discovery LLDP` ; [runbook 17](../17-VLAN-and-Trunk-Troubleshooting/README.fr.md) |
| Tous les téléphones échouent au téléchargement | Serveur de provisionnement ou option DHCP | [Fichiers de provisionnement, étape 4](PROVISIONING-FILES.fr.md#étape-4--demander-le-fichier-au-serveur-comme-le-fait-le-téléphone) |
| Deux utilisateurs reçoivent les appels l'un de l'autre | Deux téléphones échangés entre deux bureaux | Comparer l'adresse MAC sous chaque téléphone avec la liste |

## Retour arrière

Garder les anciens téléphones et leurs postes jusqu'à la fin du lot : remettre l'ancien téléphone sur la même prise rétablit le service d'un utilisateur. Après l'étape 7, l'ancien téléphone doit être provisionné de nouveau comme un neuf.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 21 : Liste de contrôle pour le provisionnement d'un téléphone IP](README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Voir aussi : Fichiers de provisionnement](PROVISIONING-FILES.fr.md)
