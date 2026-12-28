# Liste de contrôle pour le provisionnement d'un téléphone IP

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-15%E2%80%9330%20min%20per%20phone-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-SIP%20%7C%20Cisco%20IOS%20%7C%20DHCP-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | La mise en service d'un nouveau téléphone IP de bureau : le compte dans le PBX, le fichier de provisionnement, le port du commutateur, le VLAN voix, le DHCP et le premier démarrage. |
| **Émetteur** | **bazeeza** |
| **Message** | Préparer tout ce que le téléphone demandera avant de le brancher, suivre sa séquence de démarrage étape par étape, et remettre un téléphone qui s'enregistre, appelle dans les deux sens et est consigné. |
| **Récepteur** | Techniciens terrain et techniciens du soutien technique qui déploient des téléphones IP, étudiants en télécommunications. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · commandes `show` de Cisco IOS, options DHCP, CLI Asterisk · les exemples utilisent un PBX SIP générique et des adresses privées d'exemple |
| **Référence** | [Cisco: Configuring Power over Ethernet (Catalyst 9300)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-11/configuration_guide/int_hw/b_1711_int_and_hw_9300_cg/configuring_poe.html) · [Cisco: Voice VLAN configuration example](https://www.cisco.com/c/en/us/support/docs/switches/catalyst-2950-series-switches/113260-voice-vlan-00.html) · [Cisco: Configuring LLDP and LLDP-MED (Catalyst 9300)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/17-14/configuration_guide/int_hw/b_1714_int_and_hw_9300_cg/configuring_lldp__lldp_med__and_wired_location_service.html) · [RFC 2132: DHCP options](https://datatracker.ietf.org/doc/html/rfc2132) · [Cisco Unified CME: network parameters, DHCP option 150](https://www.cisco.com/c/en/us/td/docs/voice_ip_comm/cucme/admin/configuration/manual/cmeadm/cmenetwk.html) · [Grandstream: SIP device provisioning guide](https://documentation.grandstream.com/knowledge-base/sip-device-provisioning-guide/) · [Asterisk: res_pjsip options, qualify_frequency](https://docs.asterisk.org/Latest_API/API_Documentation/Module_Configuration/res_pjsip/) · CRTC, décisions de télécom 2010-387 et 2011-72 (adresse d'urgence des clients VoIP) |

---

> [!NOTE]
> **Points clés**
>
> - Préparer chaque réponse que le téléphone demandera avant de le brancher : alimentation, VLAN voix, adresse, serveur de provisionnement, fichier de configuration et enregistrement auprès du PBX.
> - Créer le poste et associer l'adresse MAC du téléphone dans l'outil de provisionnement, puis vérifier que le fichier de configuration existe sur le serveur de provisionnement sous le nom attendu par le modèle.
> - Le fichier de configuration contient le secret SIP : ne jamais envoyer le secret à l'utilisateur ni le coller dans le billet.
> - Vérifier que le port du commutateur a le VLAN de données, le VLAN voix, `spanning-tree portfast`, du budget PoE et CDP ou LLDP, sinon le téléphone démarre dans le VLAN de données.
> - L'étendue DHCP voix doit avoir des adresses libres et les options de passerelle, de DNS, de NTP et de serveur de provisionnement (66 ou 150) qu'utilise le modèle de téléphone.
> - Remettre le téléphone seulement quand `pjsip show contacts` le liste comme `Avail`, que les appels fonctionnent dans les deux sens avec l'audio dans les deux sens, et que la fiche d'inventaire est complète.

## Objectif

Un nouveau téléphone IP ne fait rien de lui-même : une fois branché, il demande au réseau de l'alimentation, un VLAN, une adresse, l'adresse d'un serveur de provisionnement, puis un fichier de configuration, et seulement ensuite il s'enregistre auprès du PBX. S'il manque une de ces réponses, le téléphone s'arrête à cette étape et l'utilisateur trouve un écran noir ou « No service » à sa première journée. Cette liste de contrôle prépare chaque réponse **avant** le branchement du téléphone, puis suit le démarrage étape par étape, pour que chaque téléphone fonctionne du premier coup et que le technicien suivant puisse retrouver comment il a été configuré.

Le guide complémentaire [Options DHCP pour les téléphones IP](DHCP-OPTIONS-FOR-PHONES.fr.md) montre comment définir les options du serveur de provisionnement sur un serveur DHCP Windows et dans un pool DHCP Cisco IOS. [Fichiers de provisionnement](PROVISIONING-FILES.fr.md) donne le fichier que demande chaque marque, et [Déployer plusieurs téléphones IP](MULTI-PHONE-DEPLOYMENT.fr.md) couvre un étage entier. Quand un téléphone qui fonctionnait cesse de fonctionner, utiliser plutôt le [runbook 10](../10-VoIP-SIP-Phone-Troubleshooting/README.fr.md).

## Prérequis

- [ ] La demande : utilisateur, numéro de poste, modèle du téléphone, emplacement et étiquette de la prise
- [ ] L'**adresse MAC** du téléphone, lue sur l'étiquette sous le téléphone ou sur la boîte
- [ ] Un accès à l'administration du PBX (ou un contact dans l'équipe téléphonie) et à l'outil de provisionnement utilisé sur le site
- [ ] Un accès en lecture au commutateur d'accès (commandes `show`) ; les modifications de configuration sont faites par l'équipe réseau ou avec son approbation
- [ ] Le numéro du VLAN voix et l'étendue DHCP voix du site (exemples ici : VLAN 20, sous-réseau `192.168.20.0/24`)

---

## Démarrage d'un téléphone

```mermaid
flowchart TD
    P["Alimentation : PoE fourni<br/>par le port du commutateur"] --> V[VLAN voix appris<br/>par CDP ou LLDP-MED]
    V --> D["DHCP dans le VLAN voix :<br/>adresse, passerelle, DNS, NTP,<br/>serveur de provisionnement"]
    D --> F[Micrologiciel et fichier de configuration<br/>téléchargés depuis le serveur de provisionnement]
    F --> R[Enregistrement SIP<br/>auprès du PBX]
    R --> OK["Ligne prête :<br/>poste affiché à l'écran"]
```

| Étape du démarrage | Ce dont le téléphone a besoin | D'où cela vient | Section de la liste de contrôle |
|---|---|---|---|
| Alimentation | Du PoE de la bonne classe | Le port du commutateur et son budget de puissance | [Port du commutateur](#étape-2--préparer-le-port-du-commutateur) |
| VLAN voix | Le numéro du VLAN de la voix | CDP ou LLDP-MED, depuis le port du commutateur | [Port du commutateur](#étape-2--préparer-le-port-du-commutateur) |
| Adresse | Une adresse, une passerelle, des serveurs DNS et l'heure | L'étendue DHCP voix | [DHCP](#étape-3--vérifier-létendue-dhcp-voix) |
| Provisionnement | L'adresse du serveur de provisionnement | L'option DHCP 66 ou 150, ou une saisie sur le téléphone | [DHCP](#étape-3--vérifier-létendue-dhcp-voix) |
| Configuration | Un fichier propre à ce téléphone, en général nommé d'après son adresse MAC | Le serveur de provisionnement (TFTP, HTTP ou HTTPS) | [PBX et provisionnement](#étape-1--préparer-le-compte-dans-le-pbx-et-le-fichier-de-provisionnement) |
| Enregistrement | Poste, identifiant d'authentification, secret, adresse du PBX | Dans le fichier de configuration | [PBX et provisionnement](#étape-1--préparer-le-compte-dans-le-pbx-et-le-fichier-de-provisionnement) |

## Étape 1 — Préparer le compte dans le PBX et le fichier de provisionnement

1. **Créer le poste** dans le PBX avec le nom et le numéro de l'utilisateur, ou vérifier qu'il existe et qu'aucun autre téléphone ne l'utilise. Laisser le PBX générer un secret long et aléatoire.
2. **Associer le téléphone dans l'outil de provisionnement** : la plupart des PBX et des fabricants de téléphones en fournissent un (un module de gestion des terminaux, un portail de provisionnement du fabricant). Saisir l'**adresse MAC** du téléphone, le modèle et le poste. L'outil écrit le fichier de configuration que le téléphone téléchargera, avec le poste, le secret, l'adresse du PBX, le fuseau horaire et les touches de ligne.
3. **Vérifier que le fichier existe** sur le serveur de provisionnement, sous le nom attendu par le modèle (souvent l'adresse MAC en minuscules, sans séparateurs, avec une extension de fichier comme `.cfg` ou `.xml`, selon le fabricant). Les téléphones Grandstream, par exemple, demandent `cfg` suivi de l'adresse MAC, comme `cfg000b820102ab.xml`, puis un fichier au nom du modèle, puis `cfg.xml` : un téléphone qui reçoit seulement des réglages généraux, sans son poste, a probablement manqué son propre fichier. Les noms pour Cisco, Grandstream et Yealink, et un test du serveur qui ne montre jamais le secret, sont dans [Fichiers de provisionnement](PROVISIONING-FILES.fr.md).

**Résultat attendu :** un poste prêt dans le PBX, et un fichier de configuration pour cette adresse MAC sur le serveur de provisionnement.

> [!WARNING]
> Le fichier de configuration contient le secret SIP. Préférer le provisionnement en HTTPS avec authentification quand les téléphones le prennent en charge ; en TFTP ou en HTTP simple, le serveur de provisionnement doit être joignable seulement depuis le VLAN voix, jamais depuis Internet. Ne jamais envoyer le secret à l'utilisateur ni le coller dans le billet.

## Étape 2 — Préparer le port du commutateur

Suivre l'étiquette de la prise jusqu'au panneau de brassage et au port du commutateur ([panneaux de brassage et étiquetage](../08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.fr.md)), puis vérifier le port :

```text
show running-config interface GigabitEthernet1/0/7
show power inline GigabitEthernet1/0/7
show power inline
```

Remplacer `GigabitEthernet1/0/7` par le port de la prise.

| Vérification | Valeur attendue | Pourquoi |
|---|---|---|
| `switchport access vlan` | Le VLAN de données (10 dans les exemples) | Le PC derrière le téléphone reste dans le VLAN de données |
| `switchport voice vlan` | Le VLAN voix (20 dans les exemples) | Indique au téléphone avec quel VLAN étiqueter ses trames de voix |
| `spanning-tree portfast` | Présent | Le port transmet immédiatement, pour que la première requête DHCP du téléphone n'expire pas |
| Sécurité du port | Autorise au moins le téléphone et un PC | La [configuration de base](../11-Cisco-Switch-Baseline/README.fr.md) autorise 3 adresses par port utilisateur pour cette raison |
| PoE | Aucune ligne `power inline never` sur le port ; il reste du budget au commutateur dans `show power inline` | Un téléphone avec un écran couleur ou un module d'extension peut avoir besoin du PoE+ ([tableau des puissances](../10-VoIP-SIP-Phone-Troubleshooting/VOICE-NETWORK-READINESS.fr.md#alimentation-par-ethernet-poe)) |
| CDP ou LLDP | CDP activé pour les téléphones Cisco ; `lldp run` pour les téléphones qui utilisent LLDP-MED | Sans cela, le téléphone n'apprend pas le VLAN voix et démarre dans le VLAN de données. LLDP est **désactivé par défaut** sur un Catalyst 9300 : les téléphones d'une autre marque que Cisco échouent donc souvent ici sur un nouveau commutateur ; vérifier avec `show lldp` |
| Le VLAN voix lui-même | Listé comme `active` dans `show vlan brief` | Un VLAN voix qui n'existe pas sur le commutateur ne transporte rien, même quand le port est correct |

[`Test-PhonePortConfig.ps1`](Test-PhonePortConfig.ps1) lit les six premières lignes du tableau dans la sortie enregistrée de `show running-config interface`, sans se connecter au commutateur (il ne voit ni le budget PoE ni la liste des VLAN) :

```powershell
.\Test-PhonePortConfig.ps1 -Path .\port.txt -DataVlan 10 -VoiceVlan 20 | Format-List
```

Son verdict est `Ready` (prêt), `Not ready` (pas prêt) avec les problèmes trouvés, ou `Check` (à vérifier) quand le fichier ne prouve pas tout. Ajouter `-Discovery LLDP` pour un téléphone qui utilise LLDP-MED.

**Résultat attendu :** la configuration du port correspond aux ports utilisateurs de la [configuration de base d'un commutateur Cisco](../11-Cisco-Switch-Baseline/README.fr.md), et il reste au commutateur assez de budget de puissance pour un téléphone de plus.

## Étape 3 — Vérifier l'étendue DHCP voix

Le téléphone demande une adresse dans le VLAN voix. L'étendue de ce VLAN doit avoir des adresses libres et les options dont le téléphone a besoin :

| Option | Nom | Utilité pour le téléphone |
|---|---|---|
| 3 | Router | Passerelle du VLAN voix |
| 6 | DNS servers | Résoudre les noms du PBX et du serveur de provisionnement |
| 42 | NTP servers | L'heure exacte : journaux d'appels, horodatage des messages vocaux, vérification des certificats pour TLS |
| 66 | TFTP server name | Serveur de provisionnement, sous forme de nom ou d'adresse (la plupart des téléphones SIP) |
| 150 | TFTP server address | Adresses des serveurs de provisionnement (téléphones Cisco) |

Les adresses libres et le relais se vérifient comme dans [Étendues DHCP, baux et relais](../16-DNS-and-DHCP-Troubleshooting/DHCP-SCOPE-AND-RELAY.fr.md). La lecture et la définition des options 66 et 150 sont décrites dans [Options DHCP pour les téléphones IP](DHCP-OPTIONS-FOR-PHONES.fr.md).

**Résultat attendu :** l'étendue voix est active, n'est pas pleine, et fournit les options de passerelle, de DNS, de NTP et de serveur de provisionnement qu'utilise le modèle de téléphone.

## Étape 4 — Brancher le téléphone et observer le premier démarrage

1. Brancher le téléphone à la prise avec un cordon de brassage reconnu fonctionnel ; brancher le PC de l'utilisateur sur le port PC du téléphone.
2. Observer l'écran : le téléphone s'allume, affiche l'étape réseau ou VLAN, télécharge (un message de progression ou un redémarrage après une mise à jour du micrologiciel est normal), puis affiche le poste.
3. Sur le commutateur, vérifier ce qu'il voit :

```text
show power inline GigabitEthernet1/0/7
show cdp neighbors GigabitEthernet1/0/7 detail
show lldp neighbors GigabitEthernet1/0/7 detail
show mac address-table interface GigabitEthernet1/0/7
```

**Résultat attendu :** alimentation `on` avec la classe du téléphone, le téléphone listé comme voisin (CDP ou LLDP, selon le modèle), et son adresse MAC apprise dans le VLAN voix (20). L'adresse MAC du PC, si un PC est branché, se trouve dans le VLAN de données (10).

| Où le téléphone s'arrête | Cause probable | Correction |
|---|---|---|
| L'écran reste noir | Pas de PoE, ou pas assez | `show power inline` ; un autre port ; classe PoE ([runbook 10](../10-VoIP-SIP-Phone-Troubleshooting/README.fr.md#étape-1--vérifier-lalimentation-et-le-réseau)) |
| Adresse dans le sous-réseau de données | VLAN voix non appris | CDP ou `lldp run` sur le commutateur ; VLAN voix sur le port |
| Aucune adresse | Étendue voix pleine ou absente, ou relais absent sur le VLAN voix | Étape 3 |
| « Provisioning failed », « TFTP timeout », ou le téléphone garde ses paramètres d'usine | Option 66 ou 150 absente ou erronée, serveur injoignable, ou aucun fichier pour cette adresse MAC | Étape 3, puis étape 1 (nom du fichier et adresse MAC) ; [demander le fichier au serveur](PROVISIONING-FILES.fr.md#étape-4--demander-le-fichier-au-serveur-comme-le-fait-le-téléphone) |
| Le téléphone télécharge, puis affiche « No service » ou « Unregistered » | Poste, secret ou adresse du PBX erroné dans le fichier | [Runbook 10, étape 3](../10-VoIP-SIP-Phone-Troubleshooting/README.fr.md#étape-3--réparer-un-téléphone-qui-ne-senregistre-pas) |

## Étape 5 — Vérifier l'enregistrement et les appels

Sur le PBX (Asterisk avec le pilote PJSIP) :

```bash
asterisk -rx "pjsip show contacts"
```

**Résultat attendu :** le poste listé avec l'état `Avail` et l'adresse du téléphone dans le sous-réseau voix.

> [!NOTE]
> `Avail` veut dire que le PBX teste régulièrement le téléphone et que celui-ci répond. Ce test n'existe que si `qualify_frequency` est supérieur à 0 sur le PBX, et sa valeur par défaut dans Asterisk est 0. Sans lui, un téléphone enregistré est listé comme `NonQual` (non testé) : ce n'est pas une panne, mais la liste ne prouve plus que le téléphone répond encore ; se fier alors aux appels de test ci-dessous.

Ensuite, tester avec l'utilisateur, ou avec un collègue à l'autre bout :

- [ ] Un appel interne, dans les deux sens, avec l'audio dans les deux sens
- [ ] Un appel externe, dans les deux sens
- [ ] La messagerie vocale : le voyant de message et l'accès à la boîte vocale
- [ ] L'heure et la date affichées à l'écran sont justes (NTP)
- [ ] Le PC derrière le téléphone a une adresse de données et un accès au réseau

## Étape 6 — Consigner et remettre le téléphone

- Consigner dans l'inventaire des actifs : modèle du téléphone, adresse MAC, numéro de série, poste, utilisateur, emplacement et port du commutateur.
- Montrer à l'utilisateur les fonctions de base qu'il a demandées (messagerie vocale, transfert, touches de ligne) ou l'orienter vers le guide rapide du site.
- Fermer le billet avec les vérifications de l'étape 5.

## Déplacer, remplacer ou retirer un téléphone

Les mêmes étapes servent pour le reste de la vie du téléphone, mais elles ne sont pas toutes nécessaires chaque fois :

| Demande | Ce qui change | Étapes à faire |
|---|---|---|
| **Déplacer** vers un autre bureau | Le port, et l'emplacement dans les dossiers | Étape 2 sur le nouveau port, puis étapes 5 et 6. Le poste et le fichier restent les mêmes, car ils suivent l'adresse MAC |
| **Remplacer** un téléphone brisé | L'adresse MAC | Étape 1 : associer la nouvelle adresse MAC au **même** poste et retirer l'ancienne ; puis étapes 4 à 6 |
| **Donner à un autre utilisateur** | Le poste | Réinitialisation aux paramètres d'usine, puis étape 1 avec le nouveau poste ; puis étapes 4 à 6 |
| **Retirer** | Rien ne doit rester actif | Désactiver le poste, retirer le fichier et l'association, réinitialiser aux paramètres d'usine, mettre l'inventaire à jour |

> [!CAUTION]
> **Un déplacement peut envoyer le 9-1-1 au mauvais endroit.** L'adresse connue du service d'urgence vient des dossiers du fournisseur de téléphonie ou du PBX, pas de la position du téléphone. Quand un téléphone change d'étage, de bâtiment ou part à domicile, demander à l'équipe téléphonie de mettre à jour son adresse d'urgence **avant** qu'il y soit utilisé. Ne jamais faire d'appel de test au 9-1-1 sans une entente avec l'équipe téléphonie.

> [!WARNING]
> Un téléphone qui quitte le site sans réinitialisation aux paramètres d'usine contient encore le secret SIP de son dernier utilisateur. S'il est perdu ou volé, faire changer immédiatement le secret du poste.

---

## Vérification

- [ ] Le téléphone affiche le poste, et `pjsip show contacts` le liste comme `Avail`
- [ ] Le téléphone est dans le VLAN voix avec une adresse de l'étendue voix ; le PC derrière lui est dans le VLAN de données
- [ ] Les appels internes et externes s'établissent dans les deux sens, avec l'audio dans les deux sens
- [ ] L'heure du téléphone est juste
- [ ] La fiche d'inventaire contient l'adresse MAC, le poste et le port du commutateur

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Le téléphone garde les paramètres de son utilisateur précédent | Il a été réutilisé sans réinitialisation aux paramètres d'usine, ou un fichier existe encore pour son adresse MAC | Réinitialiser le téléphone aux paramètres d'usine (procédure dans le guide du fabricant), puis vérifier le fichier associé à son adresse MAC |
| Le téléphone redémarre en boucle pendant le premier démarrage | Téléchargement du micrologiciel interrompu, ou budget PoE trop faible pour le modèle | Le laisser alimenté sur un port qui a du budget ; vérifier `show power inline` |
| Fonctionne à un bureau, plus après un déménagement | Le nouveau port n'est pas configuré comme un port utilisateur | Étape 2 sur le nouveau port |
| Plusieurs nouveaux téléphones échouent en même temps, les anciens fonctionnent | Étendue voix pleine, ou serveur de provisionnement en panne | Étape 3 ; vérifier le serveur de provisionnement avec l'équipe téléphonie |
| Le PC derrière le téléphone n'a pas de réseau | Le port PC du téléphone, ou le VLAN de données sur le port du commutateur | Brancher le PC directement dans la prise pour comparer ; étape 2 |

## Retour arrière

- **PBX :** un poste qui n'est plus nécessaire est désactivé ou supprimé par l'équipe téléphonie ; l'association du téléphone est retirée de l'outil de provisionnement.
- **Port du commutateur :** les modifications sont faites par l'équipe réseau, qui garde la configuration précédente.
- **Téléphone :** une réinitialisation aux paramètres d'usine le ramène à ses paramètres par défaut ; le fichier de provisionnement reste sur le serveur jusqu'à ce qu'il soit retiré.

## Informations à fournir lors d'une escalade

```text
Utilisateur / poste                    :
Modèle du téléphone / adresse MAC      :
Emplacement (bâtiment / étage / prise) :
Commutateur et port                    :
Où le démarrage s'arrête               : alimentation / VLAN / adresse / provisionnement / enregistrement
Adresse et VLAN du téléphone           :
Serveur de provisionnement à l'écran   :
Enregistré (pjsip show contacts)       : oui / non
Actions déjà faites                    :
```

## Travaux liés

- [Options DHCP pour les téléphones IP](DHCP-OPTIONS-FOR-PHONES.fr.md) : options 66, 150 et 42 sur un serveur DHCP Windows et sur Cisco IOS
- [Fichiers de provisionnement](PROVISIONING-FILES.fr.md) : le nom du fichier pour chaque marque, et un test du serveur sans téléphone
- [Déployer plusieurs téléphones IP](MULTI-PHONE-DEPLOYMENT.fr.md) : budget PoE, adresses libres, téléphone pilote et lots
- [`Test-PhonePortConfig.ps1`](Test-PhonePortConfig.ps1) et [`Test-PhoneList.ps1`](Test-PhoneList.ps1) : vérifications hors ligne des ports du commutateur et de la liste des téléphones
- [10 Dépannage des téléphones VoIP / SIP](../10-VoIP-SIP-Phone-Troubleshooting/README.fr.md) : quand un téléphone qui fonctionnait cesse de fonctionner
- [Préparation du réseau pour la voix](../10-VoIP-SIP-Phone-Troubleshooting/VOICE-NETWORK-READINESS.fr.md) : codecs, bande passante, QoS, VLAN voix et budget PoE
- [11 Configuration de base d'un commutateur Cisco](../11-Cisco-Switch-Baseline/README.fr.md) : la configuration des ports utilisateurs avec le VLAN voix
- [16 Dépannage DNS et DHCP](../16-DNS-and-DHCP-Troubleshooting/README.fr.md) : quand le téléphone n'obtient pas d'adresse
- [22 Accueil d'un nouvel employé et préparation de son poste de travail](../22-New-Employee-Workstation-Onboarding/README.fr.md) : le téléphone fait partie du bureau préparé avant la première journée

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Précédent : 20 Notions de base sur la fibre optique](../20-Fiber-Optic-Basics/README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Suivant : 22 Accueil d'un nouvel employé →](../22-New-Employee-Workstation-Onboarding/README.fr.md)
