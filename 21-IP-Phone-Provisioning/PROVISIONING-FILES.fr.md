# Fichiers de provisionnement : quel fichier le téléphone demande-t-il ?

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](PROVISIONING-FILES.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](PROVISIONING-FILES.md)

![Level](https://img.shields.io/badge/Level-Intermediate-ffb454?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%E2%80%9315%20min-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Cisco%20%7C%20Grandstream%20%7C%20Yealink-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Élément | Contenu |
|---|---|
| **Référent** | Le fichier de configuration que télécharge un téléphone IP : son nom pour trois marques, l'ordre des demandes, et le test du serveur sans téléphone. |
| **Émetteur** | **bazeeza** |
| **Message** | Trouver le nom exact du fichier à partir de l'adresse MAC, vérifier que le serveur le fournit, et distinguer un fichier absent d'un serveur injoignable. |
| **Récepteur** | Techniciens terrain et techniciens du soutien technique qui déploient des téléphones IP, étudiants en télécommunications. |
| **Canal** | Dépôt GitHub `Bazeeza/Technical-Runbooks` |
| **Code** | Français, rédaction technique (traduction de l'original anglais) · Windows PowerShell 5.1 · les exemples utilisent les adresses MAC de documentation de la RFC 9542 et des noms d'exemple |
| **Référence** | [Grandstream: SIP device provisioning guide](https://documentation.grandstream.com/knowledge-base/sip-device-provisioning-guide/) · [Cisco Unified CME: configuration files for phones](https://www.cisco.com/c/en/us/td/docs/voice_ip_comm/cucme/admin/configuration/manual/cmeadm/cmefiles.html) · [Cisco Unified CallManager 4.2: Cisco TFTP](https://www.cisco.com/en/US/docs/voice_ip_comm/cucm/admin/4_2_1/ccmsys/a02tftp.html) · [Yealink VP59 Auto Provisioning Guide (copie sur ManualsLib)](https://www.manualslib.com/manual/1599211/Yealink-Vp59.html?page=27) · [Microsoft: Invoke-WebRequest](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/invoke-webrequest?view=powershell-5.1) · [RFC 9542: MAC addresses for documentation](https://www.rfc-editor.org/rfc/rfc9542.html) |

---

> [!NOTE]
> **Points clés**
>
> - Le nom du fichier est formé à partir de l'adresse MAC du téléphone, et chaque marque a sa propre forme.
> - Les majuscules et les minuscules comptent : un serveur Linux traite `00005E0053AB.cfg` et `00005e0053ab.cfg` comme deux fichiers différents.
> - Un téléphone qui reçoit des réglages généraux mais aucun poste a probablement manqué son propre fichier et utilisé un fichier commun.
> - Tester le serveur depuis un PC dans le VLAN voix, et demander seulement l'en-tête du fichier : son contenu renferme le secret SIP.
> - `404` signifie que le serveur répond mais n'a aucun fichier de ce nom ; un délai dépassé signifie que le serveur est injoignable.

## Objectif

Un nouveau téléphone obtient une adresse, trouve son serveur de provisionnement, puis s'arrête : « Provisioning failed ». La question est alors toujours la même : **quel fichier a-t-il demandé, et le serveur l'a-t-il ?** Ce guide y répond sans ouvrir le téléphone, et sans deviner.

Retour au runbook principal : [21 Liste de contrôle pour le provisionnement d'un téléphone IP](README.fr.md).

## Prérequis

- [ ] L'adresse MAC du téléphone, lue sur son étiquette
- [ ] La marque et le modèle du téléphone
- [ ] L'adresse du serveur de provisionnement et le protocole du site (TFTP, HTTP ou HTTPS)
- [ ] Un PC dont la connexion réseau permet de joindre le serveur de provisionnement

---

## Étape 1 — Écrire correctement l'adresse MAC

La même adresse s'écrit de plusieurs façons. Seuls les 12 chiffres hexadécimaux comptent :

| Où on la lit | Forme |
|---|---|
| Étiquette de la plupart des téléphones, baux DHCP de Windows | `00-00-5E-00-53-AB` ou `00:00:5E:00:53:AB` |
| Commutateur Cisco (`show mac address-table`) | `0000.5e00.53ab` |
| Nom de fichier sur le serveur de provisionnement | `00005e0053ab` ou `00005E0053AB`, sans séparateurs |

Les erreurs de lecture typiques sur une étiquette sont `8` et `B`, ou `0` et `D`. La lettre `O` n'apparaît jamais : c'est toujours un zéro.

## Étape 2 — Trouver le nom du fichier

Pour l'adresse MAC `00-00-5E-00-53-AB` :

| Marque | Fichier de ce téléphone | Casse de l'adresse MAC | Si le téléphone ne le trouve pas |
|---|---|---|---|
| **Cisco** (CME, téléphones SCCP ; aussi décrit pour CUCM) | `SEP00005E0053AB.cnf.xml` | Majuscules dans les exemples de Cisco | Il demande un fichier par défaut |
| **Grandstream** | `cfg00005e0053ab.xml` | Minuscules dans l'exemple du fabricant | Il demande un fichier au nom du modèle, puis `cfg.xml` |
| **Yealink** | `00005e0053ab.cfg` | Minuscules, et le guide précise que la casse compte | Il garde seulement les réglages du fichier commun |

Un téléphone Yealink cherche d'abord des **fichiers d'amorçage** (*boot files*). Un fichier d'amorçage est une courte liste des fichiers à télécharger :

```mermaid
flowchart TD
    A["Fichier d'amorçage de ce téléphone<br/>00005e0053ab.boot"] -->|trouvé| Z["Télécharge les fichiers listés<br/>dans le fichier d'amorçage"]
    A -->|introuvable| B["Fichier d'amorçage commun<br/>y000000000000.boot"]
    B -->|trouvé| Z
    B -->|introuvable| C["Fichier CFG commun du modèle<br/>y0000000000XX.cfg"]
    C --> D["Fichier CFG de ce téléphone<br/>00005e0053ab.cfg"]
```

Cela explique une panne déroutante : quand un fichier d'amorçage existe, le téléphone télécharge **seulement ce que ce fichier liste**. Un `00005e0053ab.cfg` correct qui n'y figure pas n'est jamais lu.

Pour toute autre marque, lire le guide de provisionnement du fabricant : ne pas deviner le nom d'après une autre marque.

[`Test-PhoneList.ps1`](Test-PhoneList.ps1) fait les étapes 1 et 2 pour toute une liste de téléphones, et trouve les doublons :

```powershell
.\Test-PhoneList.ps1 -Path .\phones.csv
```

Le fichier CSV a besoin de trois colonnes :

```text
Mac,Extension,Brand
00-00-5E-00-53-01,201,Yealink
0000.5e00.5302,202,Grandstream
```

**Résultat attendu :** une ligne par téléphone, avec le nom de son fichier et le verdict `OK`.

## Étape 3 — Trouver quel serveur le téléphone utilise

Un téléphone peut apprendre son serveur de plusieurs façons, et la première qui répond l'emporte :

| Téléphone | Ordre donné par le fabricant |
|---|---|
| **Cisco** (guide de CallManager 4.2) | Adresse saisie sur le téléphone, puis le nom DNS `CiscoCM1`, puis le champ *next server* de la réponse DHCP, puis l'option 150, puis le champ du nom de serveur, puis l'option 66. Le guide dit aussi de **ne pas utiliser l'option 66 avec l'option 150** |
| **Yealink** (guide du VP59) | Zero Touch, puis un serveur PnP, puis DHCP (option personnalisée, option 66, option 43), puis l'adresse gardée dans le téléphone |

Une adresse saisie sur un téléphone Cisco cache donc tout ce que le DHCP envoie. C'est la raison habituelle pour laquelle un téléphone **réutilisé** continue d'appeler le serveur de son ancien site : le réinitialiser aux paramètres d'usine avant le déploiement.

Les options DHCP se règlent dans [Options DHCP pour les téléphones IP](DHCP-OPTIONS-FOR-PHONES.fr.md).

## Étape 4 — Demander le fichier au serveur, comme le fait le téléphone

En HTTP ou en HTTPS, demander seulement l'**en-tête**. La réponse dit si le fichier existe, sans montrer son contenu :

```powershell
$url = 'https://prov.corp.example.com/00005e0053ab.cfg'
try {
    (Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing).StatusCode
}
catch {
    # An error status such as 404 arrives here; without a status, the server did not answer
    if ($_.Exception.Response) { $_.Exception.Response.StatusCode.value__ } else { $_.Exception.Message }
}
```

Le commentaire signifie : un code d'erreur comme 404 arrive ici ; sans code, le serveur n'a pas répondu.

| Réponse | Signification | Suite |
|---|---|---|
| `200` | Le fichier est là | Le problème est dans le téléphone ou dans le fichier : lire le journal du serveur à l'heure du dernier redémarrage |
| `401` ou `403` | Le serveur refuse : il veut un nom d'utilisateur, un certificat ou une autre adresse source | Comparer avec les réglages de provisionnement du téléphone |
| `404` | Le serveur répond, mais n'a aucun fichier de ce nom exact | Étape 2 : nom, casse et dossier |
| Nom non résolu | DNS | Option 6 de l'étendue voix, puis le [runbook 16](../16-DNS-and-DHCP-Troubleshooting/README.fr.md) |
| Délai dépassé | Le serveur ou le chemin est en panne, ou un pare-feu bloque | Tester depuis le VLAN voix, puis escalader à l'équipe réseau |

Certains serveurs refusent la méthode `Head` et répondent `405` : ils sont joignables, mais le test ne dit pas si le fichier existe.

En **TFTP**, il est impossible de demander seulement l'en-tête : un test télécharge tout le fichier, avec le secret SIP. Lire plutôt le journal du serveur TFTP : il montre le nom que le téléphone a demandé.

> [!WARNING]
> Ne pas ouvrir le fichier, ne pas le télécharger sur son PC et ne pas le joindre à un billet : il contient le secret SIP du poste. Si un site donne ces fichiers à quiconque les demande, avertir l'équipe téléphonie : une adresse MAC devinée suffit alors pour voler un poste.

**Résultat attendu :** `200` pour le fichier du téléphone, depuis un PC dans le VLAN voix.

---

## Vérification

- [ ] Le nom du fichier correspond à la marque, avec les bonnes majuscules et minuscules
- [ ] Le serveur répond `200` pour ce nom, ou son journal montre un téléchargement terminé
- [ ] Après un redémarrage, le téléphone affiche son propre poste, pas seulement des réglages généraux
- [ ] Aucune copie d'un fichier de configuration ne reste sur votre PC ni dans le billet

## Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| Le téléphone a le fuseau horaire et la langue du site, mais aucun poste | Il a reçu un fichier commun, pas le sien | Étape 2 : nom et casse de son propre fichier |
| Le fichier est correct, mais le téléphone ignore ses modifications | Un fichier d'amorçage (Yealink) ne le liste pas, ou le téléphone appelle un autre serveur | Lire le fichier d'amorçage ; étape 3 |
| `200` depuis votre PC, mais le téléphone échoue | Votre PC est dans un autre VLAN, ou le téléphone refuse le certificat ou n'est pas à l'heure | Tester depuis le VLAN voix ; vérifier l'option 42 (NTP) |
| Le téléphone réutilisé affiche les réglages d'un autre site | Un serveur saisi sur le téléphone l'emporte sur le DHCP | Réinitialiser aux paramètres d'usine |
| Deux téléphones affichent le même poste | Le même fichier a été copié pour deux adresses MAC | Lancer `Test-PhoneList.ps1` sur la liste ; corriger l'association dans l'outil de provisionnement |

## Retour arrière

Ce guide ne fait que lire. Un fichier renommé ou réassocié sur le serveur est remis en place par l'équipe téléphonie ; le téléphone reprend les anciens réglages à son prochain redémarrage.

---

<sub>Écrit par bazeeza · Vous avez trouvé une erreur ? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Signalez-la ici</a>.</sub>

[← Retour au runbook 21 : Liste de contrôle pour le provisionnement d'un téléphone IP](README.fr.md) · [Sommaire](../README.fr.md#runbooks) · [Voir aussi : Options DHCP pour les téléphones IP](DHCP-OPTIONS-FOR-PHONES.fr.md)
