<h1 align="center">Technical Runbooks</h1>

<p align="center">
  <a href="README.fr.md"><img src="https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge" alt="Français"/></a>
  <a href="README.md"><img src="https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge" alt="English"/></a>
</p>

<p align="center">
  <b>Des procédures TI pas à pas, écrites pour être suivies sous pression et reproduites par n'importe quel technicien.</b><br>
  Soutien TI · Postes de travail · Réseau · Câblage · Wi-Fi · VoIP · Commutation Cisco · Serveurs Linux · Sauvegarde · Active Directory · Microsoft 365 · Réponse à l'hameçonnage · Impression · Assistance à distance · DNS et DHCP · VLAN et liaisons trunk · Journaux d'événements · BitLocker · Fibre optique · Provisionnement des téléphones IP · Accueil des nouveaux employés
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Runbooks-22-3fe0a0?style=flat-square" alt="22 runbooks"/>
  <img src="https://img.shields.io/badge/Langues-English%20%7C%20Fran%C3%A7ais-2b9dff?style=flat-square" alt="Anglais et français"/>
  <img src="https://img.shields.io/badge/Platforms-Windows%20%7C%20Linux%20%7C%20Cisco-555?style=flat-square" alt="Windows, Linux, Cisco"/>
  <img src="https://img.shields.io/badge/Author-bazeeza-c792ea?style=flat-square" alt="Author: bazeeza"/>
  <br>
  <a href="https://github.com/Bazeeza/Technical-Runbooks/actions/workflows/markdown.yml"><img src="https://img.shields.io/github/actions/workflow/status/Bazeeza/Technical-Runbooks/markdown.yml?branch=main&style=flat-square&label=Markdown" alt="Markdown CI status"/></a>
  <a href="https://github.com/Bazeeza/Technical-Runbooks/actions/workflows/powershell.yml"><img src="https://img.shields.io/github/actions/workflow/status/Bazeeza/Technical-Runbooks/powershell.yml?branch=main&style=flat-square&label=PowerShell" alt="PowerShell CI status"/></a>
  <a href="CHANGELOG.fr.md"><img src="https://img.shields.io/badge/Version-1.0.0-ffb454?style=flat-square" alt="Version 1.0.0"/></a>
</p>

| Élément | Contenu |
|---|---|
| Objectif | Donner à tout technicien des procédures TI pas à pas, qu'on peut suivre sous pression et qui donnent le même résultat à chaque fois |
| Technologies | Windows 11, Windows Server et Active Directory, PowerShell, BitLocker avec Microsoft Entra ID et Intune, Microsoft 365 et Exchange Online, Cisco IOS, fibre optique et modules SFP, options DHCP pour téléphones IP, Linux (OpenSSH, ufw, fail2ban, restic), Asterisk/FreePBX, Markdown, GitHub Actions |
| Niveau | Débutant à intermédiaire (indiqué pour chaque runbook dans l'[index](#runbooks)) |
| Contenu | 22 runbooks avec des guides complémentaires, des scripts PowerShell et des fichiers de configuration, un [modèle](TEMPLATE.fr.md) de runbook, un [guide de style](docs/STYLE.fr.md) et des vérifications automatiques de qualité |
| Statut | Maintenu : version 1.0.0 publiée le 2026-11-02, changements suivants dans le [journal des modifications](CHANGELOG.fr.md) |
| Lire en premier | [04 Dépannage réseau](04-Network-Troubleshooting/README.fr.md), le runbook auquel la plupart des autres se rattachent |

> **En bref :** procédures TI pas à pas, rédigées en anglais selon un gabarit unique (objectif, prérequis, étapes avec résultat attendu, vérification, dépannage, sources officielles). Chaque modification est vérifiée automatiquement (markdownlint, liens, PSScriptAnalyzer). Les anciennes notes d'étude copiées de sources externes sont rangées dans [`archive/`](archive/README.fr.md), avec leur source.

> [!NOTE]
> Chaque runbook et chaque guide complémentaire a sa version française (`X.fr.md` à côté de `X.md`), avec les mêmes sections, les mêmes commandes et les mêmes liens. Les liens de cette page pointent vers les versions françaises ; l'original anglais reste la référence, et les blocs de code ne sont jamais traduits. Le bouton **English** en haut de chaque page permet de changer de langue.

---

## Runbooks

| # | Runbook | Ce que vous saurez faire | Niveau | Durée |
|---|---|---|---|---|
| 01 | [**Démarrage du PC et BIOS / UEFI**](01-PC-Boot-Process-and-BIOS-UEFI/README.fr.md) | Expliquer chaque étape du démarrage, entrer dans le firmware, régler l'ordre de démarrage, vérifier Secure Boot et le TPM | Beginner | 20 min |
| | ↳ [Dépannage : le PC ne démarre pas](01-PC-Boot-Process-and-BIOS-UEFI/TROUBLESHOOTING.fr.md) | Trouver l'étape qui échoue avec un arbre de décision, réparer avec WinRE | Beginner–Intermediate | 15–60 min |
| 02 | [**Installation propre de Windows 11**](02-Windows-11-Clean-Installation/README.fr.md) | Vérifier la compatibilité, créer la clé USB, installer en GPT/UEFI | Beginner | 60–90 min |
| | ↳ [Liste de vérification après installation](02-Windows-11-Clean-Installation/POST-INSTALL-CHECKLIST.fr.md) | Livrer un poste à jour, sécurisé, nommé et vérifié | Beginner | 30–45 min |
| 03 | [**Déploiement de logiciels (winget et MSI)**](03-Software-Deployment/README.fr.md) | Installer, vérifier, mettre à jour et désinstaller des logiciels en mode silencieux, lire les codes de sortie | Beginner–Intermediate | 15 min |
| | ↳ [`Install-StandardApps.ps1`](03-Software-Deployment/Install-StandardApps.ps1) | Installer une liste d'applications standard avec vérification et journalisation | Intermediate | 5 min |
| 04 | [**Dépannage réseau**](04-Network-Troubleshooting/README.fr.md) | Diagnostiquer un « pas d'Internet » couche par couche, du câble jusqu'au port | Beginner–Intermediate | 10–30 min |
| | ↳ [Aide-mémoire des commandes](04-Network-Troubleshooting/COMMAND-CHEATSHEET.fr.md) | Les commandes équivalentes sous Windows, Linux et Cisco IOS | Beginner | — |
| 05 | [**Gestion des comptes Active Directory**](05-Active-Directory-User-Management/README.fr.md) | Déverrouiller, réinitialiser, créer et désactiver des comptes en sécurité, trouver la source d'un verrouillage | Beginner–Intermediate | 5–20 min |
| 06 | [**Dépannage d'imprimante**](06-Printer-Troubleshooting/README.fr.md) | Trouver le maillon en panne, de l'appareil jusqu'au spouleur, tester les ports 9100/631, corriger le port ou le pilote | Beginner–Intermediate | 10–30 min |
| | ↳ [`Reset-PrintQueue.ps1`](06-Printer-Troubleshooting/Reset-PrintQueue.ps1) | Vider une file bloquée : arrêter le spouleur, vider le dossier spool, redémarrer et vérifier | Beginner | 2 min |
| | ↳ [Déployer des imprimantes par stratégie de groupe](06-Printer-Troubleshooting/GPO-DEPLOYMENT.fr.md) | Connecter une imprimante partagée pour un service à l'ouverture de session, avec ciblage et retrait propre | Intermediate | 20 min |
| 07 | [**Soutien à distance avec Assistance rapide**](07-Remote-Support/README.fr.md) | Choisir le bon outil à distance, se connecter avec le consentement de l'utilisateur, travailler et fermer la session en sécurité | Beginner | 5 min |
| | ↳ [Bureau à distance avec NLA](07-Remote-Support/RDP.fr.md) | Activer RDP sur le port 3389 avec NLA, limiter les comptes et les adresses sources | Intermediate | 15 min |
| | ↳ [Liste de contrôle de sécurité](07-Remote-Support/SECURITY-CHECKLIST.fr.md) | Appliquer les mêmes règles de consentement et de traçabilité à chaque session, réagir à une arnaque | Beginner | 2 min |
| 08 | [**Câblage réseau et terminaison**](08-Network-Cabling-and-Termination/README.fr.md) | Sertir un câble RJ45 en T568A ou T568B, choisir Cat 5e, 6 ou 6A, travailler en sécurité | Beginner | 10–15 min |
| | ↳ [Test des câbles et défauts du schéma de câblage](08-Network-Cabling-and-Termination/CABLE-TESTING.fr.md) | Tester chaque câble, lire les coupures, courts-circuits, paires croisées et séparées, et les corriger | Beginner–Intermediate | 2–10 min |
| | ↳ [Panneaux de brassage et étiquetage](08-Network-Cabling-and-Termination/PATCH-PANEL-AND-LABELING.fr.md) | Raccorder un panneau de brassage ou une prise keystone et étiqueter les deux extrémités avec un identifiant TIA-606 | Beginner | 5 min par port |
| 09 | [**Dépannage Wi-Fi**](09-WiFi-Troubleshooting/README.fr.md) | Lire la bande, le canal et le signal avec `netsh wlan`, distinguer un problème de couverture, une interférence et une panne du PC | Beginner–Intermediate | 10–30 min |
| | ↳ [`Export-WifiDiagnostics.ps1`](09-WiFi-Troubleshooting/Export-WifiDiagnostics.ps1) | Enregistrer toutes les sorties de diagnostic Wi-Fi dans un seul dossier pour le billet, en lecture seule | Beginner | 1 min |
| | ↳ [Lire le rapport de réseau sans fil](09-WiFi-Troubleshooting/WLAN-REPORT.fr.md) | Transformer trois jours d'historique Wi-Fi en déconnexions datées avec leur raison | Intermediate | 10 min |
| 10 | [**Dépannage des téléphones VoIP / SIP**](10-VoIP-SIP-Phone-Troubleshooting/README.fr.md) | Suivre la chaîne PoE → VLAN voix → enregistrement → SIP → RTP, corriger l'audio à sens unique causé par le NAT et le SIP ALG | Intermediate | 10–30 min |
| | ↳ [Lire un appel SIP](10-VoIP-SIP-Phone-Troubleshooting/SIP-CALL-FLOW.fr.md) | Suivre un enregistrement et un appel, lire le SDP et les codes de réponse SIP | Intermediate | 15 min |
| | ↳ [Préparation du réseau pour la voix](10-VoIP-SIP-Phone-Troubleshooting/VOICE-NETWORK-READINESS.fr.md) | Calculer la bande passante des codecs, vérifier DSCP EF 46, le VLAN voix et le budget PoE | Intermediate | 20 min |
| 11 | [**Configuration de base d'un commutateur Cisco**](11-Cisco-Switch-Baseline/README.fr.md) | Configurer un commutateur d'accès de façon sécurisée : SSH v2 seulement, VLAN, sécurité des ports, portfast, VLAN « trou noir », trunk restreint | Intermediate | 30–45 min |
| | ↳ [`access-switch-baseline.cfg`](11-Cisco-Switch-Baseline/access-switch-baseline.cfg) | La configuration de base complète, commentée section par section | Intermediate | — |
| | ↳ [Sécurité des ports et ports err-disabled](11-Cisco-Switch-Baseline/PORT-SECURITY-AND-ERR-DISABLED.fr.md) | Trouver pourquoi un port utilisateur est bloqué, identifier l'appareil et rétablir le port en sécurité | Intermediate | 5–15 min |
| 12 | [**Renforcement de base d'un serveur Linux**](12-Linux-Server-Hardening/README.fr.md) | Se connecter avec des clés SSH seulement, bloquer root et les mots de passe, régler ufw pour refuser les connexions entrantes, bannir les tentatives avec fail2ban, appliquer les correctifs automatiquement | Intermediate | 45–60 min |
| | ↳ [`10-hardening.conf`](12-Linux-Server-Hardening/10-hardening.conf) et [`jail.local`](12-Linux-Server-Hardening/jail.local) | Le fichier complémentaire du serveur SSH et la prison fail2ban, commentés ligne par ligne | Intermediate | — |
| | ↳ [Ports Docker et pare-feu](12-Linux-Server-Hardening/DOCKER-PORT-BINDING.fr.md) | Comprendre pourquoi un port de conteneur publié contourne ufw, le lier à 127.0.0.1 derrière un proxy inverse | Intermediate | 10–15 min |
| 13 | [**Sauvegarde et restauration**](13-Backup-and-Restore/README.fr.md) | Fixer le RPO et le RTO, appliquer la règle 3-2-1, automatiser les sauvegardes et faire un test de restauration consigné | Intermediate | 60 min + 30 min par test |
| | ↳ [Sauvegardes Windows](13-Backup-and-Restore/WINDOWS-BACKUP.fr.md) | Historique des fichiers, Windows Server Backup (`wbadmin`) et robocopy, avec restauration dans un dossier séparé | Intermediate | 20–40 min |
| | ↳ [Sauvegardes Linux avec restic](13-Backup-and-Restore/RESTIC-LINUX.fr.md) | Instantanés chiffrés sur un minuteur systemd, rétention, vérification du dépôt et restaurations | Intermediate | 30–45 min |
| | ↳ [`Test-RestoredFiles.ps1`](13-Backup-and-Restore/Test-RestoredFiles.ps1) | Prouver une restauration : comparer chaque fichier avec l'original par SHA-256, enregistrer un rapport CSV | Beginner | 2 min |
| 14 | [**Signalement d'hameçonnage et première intervention**](14-Phishing-Report-and-First-Response/README.fr.md) | Reconnaître un courriel d'hameçonnage, le faire signaler avec le bouton **Report** d'Outlook, contenir selon ce que l'utilisateur a fait, escalader et consigner | Beginner | 10–30 min |
| | ↳ [Liste de vérification de première intervention](14-Phishing-Report-and-First-Response/FIRST-RESPONSE-CHECKLIST.fr.md) | Réinitialiser le mot de passe, révoquer les sessions, revoir les méthodes MFA, trouver les règles de transfert, isoler le poste | Beginner | 5–30 min |
| | ↳ [Lire les en-têtes d'un courriel](14-Phishing-Report-and-First-Response/READING-EMAIL-HEADERS.fr.md) et [`Get-EmailHeaderSummary.ps1`](14-Phishing-Report-and-First-Response/Get-EmailHeaderSummary.ps1) | Lire From, Reply-To, Return-Path, SPF, DKIM, DMARC et la chaîne Received, avec un script de résumé en lecture seule | Intermediate | 10 min |
| 15 | [**Notions de base de Microsoft 365 et d'Outlook**](15-Microsoft-365-Outlook-Basics/README.fr.md) | Vérifier dans l'ordre la connexion, la licence, la boîte aux lettres et la MFA, puis le client Outlook, puis l'accès aux boîtes partagées | Beginner | 10–45 min |
| | ↳ [Profils Outlook et mode Exchange mis en cache](15-Microsoft-365-Outlook-Basics/OUTLOOK-PROFILE-AND-CACHE.fr.md) | Démarrer en mode sans échec, créer un profil propre, régler la période hors connexion, reconstruire un fichier `.ost` en sécurité | Beginner | 15–45 min |
| | ↳ [Boîtes aux lettres partagées et permissions](15-Microsoft-365-Outlook-Basics/SHARED-MAILBOXES-AND-PERMISSIONS.fr.md) | Accorder, vérifier et retirer Full Access, Send As et Send on Behalf, contrôler le mappage automatique | Intermediate | 10–20 min |
| | ↳ [Erreur d'activation Office 7ita9 sur un PC personnel](15-Microsoft-365-Outlook-Basics/OFFICE-ACTIVATION-ERROR-7ITA9.fr.md) | Convertir le code d'erreur, lire le journal d'inscription, bloquer l'inscription MDM pour garder l'enregistrement de l'appareil | Intermediate | 15–30 min |
| | ↳ [`Get-OutlookClientInfo.ps1`](15-Microsoft-365-Outlook-Basics/Get-OutlookClientInfo.ps1) | Lister les clients Outlook, les profils, les fichiers de données et l'espace libre pour le billet, en lecture seule | Beginner | 1 min |
| 16 | [**Dépannage DNS et DHCP (Windows)**](16-DNS-and-DHCP-Troubleshooting/README.fr.md) | Lire le bail et les paramètres DNS, distinguer une panne du client d'une panne du chemin ou du serveur, tester la résolution avec `Resolve-DnsName` | Beginner–Intermediate | 10–30 min |
| | ↳ [Étendues DHCP, baux et relais](16-DNS-and-DHCP-Troubleshooting/DHCP-SCOPE-AND-RELAY.fr.md) | Vérifier le service, une étendue pleine, les options de l'étendue, le bail d'un client et le relais `ip helper-address` | Intermediate | 10–20 min |
| | ↳ [Enregistrements DNS et localisateur de contrôleur de domaine](16-DNS-and-DHCP-Troubleshooting/DNS-RECORDS-AND-DC-LOCATOR.fr.md) | Demander le bon type d'enregistrement, lire le TTL, vérifier les enregistrements SRV dont un PC du domaine a besoin | Beginner–Intermediate | 10 min |
| | ↳ [`Get-DnsDhcpStatus.ps1`](16-DNS-and-DHCP-Troubleshooting/Get-DnsDhcpStatus.ps1) | Produire un rapport du bail, des paramètres DNS, du fichier `hosts` et des tests de noms pour le billet, en lecture seule | Beginner | 1 min |
| 17 | [**Dépannage des VLAN et des liaisons trunk (Cisco IOS)**](17-VLAN-and-Trunk-Troubleshooting/README.fr.md) | Suivre un VLAN du port d'accès jusqu'à la passerelle, trouver le maillon manquant, le corriger sans couper la liaison trunk | Intermediate | 10–30 min |
| | ↳ [Négociation des liaisons trunk et VLAN natif](17-VLAN-and-Trunk-Troubleshooting/TRUNK-NEGOTIATION-AND-NATIVE-VLAN.fr.md) | Prévoir le résultat de DTP, corriger un VLAN natif différent aux deux extrémités, configurer une liaison trunk statique | Intermediate | 10–20 min |
| | ↳ [`Compare-TrunkOutput.ps1`](17-VLAN-and-Trunk-Troubleshooting/Compare-TrunkOutput.ps1) | Comparer la sortie de `show interfaces trunk` des deux extrémités et trouver où un VLAN disparaît, hors ligne | Intermediate | 1 min |
| 18 | [**L'Observateur d'événements de Windows pour le soutien technique**](18-Windows-Event-Viewer-for-Help-Desk/README.fr.md) | Partir de l'heure du symptôme pour trouver le bon événement, filtrer avec `Get-WinEvent`, joindre au billet seulement les événements utiles | Beginner | 10–20 min |
| | ↳ [ID d'événements courants pour le soutien technique](18-Windows-Event-Viewer-for-Help-Desk/COMMON-EVENT-IDS.fr.md) | Distinguer un redémarrage prévu d'un plantage, lire les plantages d'applications et les événements de services, de disques, de réseau et d'ouverture de session | Beginner–Intermediate | 5–15 min |
| | ↳ [`Get-EventTimeline.ps1`](18-Windows-Event-Viewer-for-Help-Desk/Get-EventTimeline.ps1) | Lister les événements de redémarrage, de plantage, de services, de disques, de réseau et de mises à jour d'une plage horaire avec ce qu'ils indiquent, en lecture seule | Beginner | 1 min |
| 19 | [**Procédure de récupération BitLocker**](19-BitLocker-Recovery/README.fr.md) | Vérifier l'appelant, trouver la clé qui correspond à l'ID affiché à l'écran, la transmettre de façon sécuritaire, trouver la cause et remplacer la clé utilisée | Beginner–Intermediate | 10–20 min |
| | ↳ [Protecteurs de clé, sauvegarde et remplacement](19-BitLocker-Recovery/KEY-PROTECTORS-AND-BACKUP.fr.md) | Lister les protecteurs d'un disque, prouver que la clé est sauvegardée, suspendre la protection avant des travaux sur le firmware, remplacer un mot de passe de récupération | Intermediate | 10–15 min |
| | ↳ [Trouver pourquoi BitLocker a demandé la clé](19-BitLocker-Recovery/RECOVERY-CAUSES.fr.md) | Lire le code d'erreur de l'écran de récupération et les événements de démarrage, les relier à un changement, arrêter un écran qui revient toujours | Beginner–Intermediate | 5–15 min |
| | ↳ [`Get-BitLockerReport.ps1`](19-BitLocker-Recovery/Get-BitLockerReport.ps1) | Présenter l'état de la protection, les ID des protecteurs, les preuves de sauvegarde et les récupérations avec leur raison, en lecture seule et sans aucun mot de passe | Beginner–Intermediate | 1 min |
| 20 | [**Notions de base sur la fibre optique : connecteurs, tests et nettoyage**](20-Fiber-Optic-Basics/README.fr.md) | Reconnaître les types de fibres, de connecteurs et de modules optiques, lire la puissance optique sur le commutateur, inspecter et nettoyer, corriger la polarité | Beginner–Intermediate | 15–45 min |
| | ↳ [Inspection et nettoyage des connecteurs](20-Fiber-Optic-Basics/CONNECTOR-CLEANING.fr.md) | Reconnaître ce qui se trouve sur une face d'extrémité, nettoyer un cordon ou un port avec le bon outil, décider quand remplacer | Beginner–Intermediate | 5 min par connecteur |
| | ↳ [Mesures optiques sur le commutateur](20-Fiber-Optic-Basics/OPTICAL-READINGS.fr.md) | Lire la puissance Tx et Rx des deux extrémités selon leurs seuils, dater une panne avec les journaux, trouver quelle fibre a le problème | Intermediate | 5–15 min |
| | ↳ [`Compare-OpticalPower.ps1`](20-Fiber-Optic-Basics/Compare-OpticalPower.ps1) | Comparer la puissance optique des deux extrémités à partir de deux fichiers texte et obtenir la perte et un verdict pour chaque fibre, hors ligne | Intermediate | 1 min |
| | ↳ [Bilan de perte et tests](20-Fiber-Optic-Basics/LOSS-BUDGET-AND-TESTING.fr.md) | Calculer la perte permise d'un lien, la mesurer avec une source lumineuse et un photomètre, l'estimer à partir du commutateur | Intermediate | 15–30 min |
| | ↳ [`Get-FiberLossBudget.ps1`](20-Fiber-Optic-Basics/Get-FiberLossBudget.ps1) | Calculer le bilan de perte selon la méthode de référence utilisée, y comparer une mesure et les modules optiques, hors ligne | Intermediate | 1 min |
| 21 | [**Liste de contrôle pour le provisionnement d'un téléphone IP**](21-IP-Phone-Provisioning/README.fr.md) | Préparer le compte dans le PBX, le fichier de provisionnement, le port du commutateur et l'étendue DHCP voix, suivre le premier démarrage, tester les appels et consigner le téléphone | Intermediate | 15–30 min par téléphone |
| | ↳ [Options DHCP pour les téléphones IP](21-IP-Phone-Provisioning/DHCP-OPTIONS-FOR-PHONES.fr.md) | Lire et régler les options 66, 150 et 42 sur un serveur DHCP Windows et sur Cisco IOS, prouver qu'un téléphone les a reçues | Intermediate | 10–20 min |
| | ↳ [Fichiers de provisionnement](21-IP-Phone-Provisioning/PROVISIONING-FILES.fr.md) | Trouver le fichier que demande un téléphone Cisco, Grandstream ou Yealink, tester le serveur sans montrer le secret SIP | Intermediate | 5–15 min |
| | ↳ [Déployer plusieurs téléphones IP](21-IP-Phone-Provisioning/MULTI-PHONE-DEPLOYMENT.fr.md) | Vérifier la liste, le budget PoE et l'étendue voix, prouver un téléphone pilote, brancher les autres par lots | Intermediate | — |
| | ↳ [`Test-PhonePortConfig.ps1`](21-IP-Phone-Provisioning/Test-PhonePortConfig.ps1) | Vérifier à partir d'une configuration enregistrée que des ports sont prêts pour un téléphone et un PC, hors ligne | Intermediate | 1 min |
| | ↳ [`Test-PhoneList.ps1`](21-IP-Phone-Provisioning/Test-PhoneList.ps1) | Trouver les erreurs de saisie et les doublons d'une liste de téléphones, obtenir le nom du fichier de chacun, hors ligne | Beginner | 1 min |
| 22 | [**Accueil d'un nouvel employé et préparation de son poste de travail**](22-New-Employee-Workstation-Onboarding/README.fr.md) | Vérifier la demande, créer les comptes et la licence, donner les accès par groupes de rôle, préparer le poste et le bureau, inscrire la MFA avec l'utilisateur le premier jour | Beginner–Intermediate | 2–4 h sur plusieurs jours |
| | ↳ [Demande d'accueil, accès et fiche](22-New-Employee-Workstation-Onboarding/ONBOARDING-REQUEST-AND-RECORD.fr.md) | Recueillir les champs de la demande, traduire un poste en groupes de rôle, traiter un changement de poste, remplir la fiche que le départ défera | Beginner | 10–15 min |
| | ↳ [Préparer le poste de travail](22-New-Employee-Workstation-Onboarding/WORKSTATION-PREPARATION.fr.md) | Prouver qu'un appareil Autopilot a son profil, réutiliser le PC d'un ancien employé, vérifier le mot de passe Windows LAPS sans l'afficher | Intermediate | 15–30 min plus l'installation |
| | ↳ [`Get-WorkstationReadiness.ps1`](22-New-Employee-Workstation-Onboarding/Get-WorkstationReadiness.ps1) | Vérifier en une commande le nom, la jonction, BitLocker, le pare-feu, l'antivirus, les administrateurs et les profils d'un PC avant la remise, en lecture seule | Beginner–Intermediate | 1 min |
| | ↳ [`Compare-RoleAccess.ps1`](22-New-Employee-Workstation-Onboarding/Compare-RoleAccess.ps1) | Trouver les groupes manquants et en trop d'un utilisateur pour son rôle, hors ligne | Beginner | 1 min |

Les **niveaux** correspondent au badge en haut de chaque document. **Beginner** (débutant) : soutien de premier niveau, sans droits d'administrateur au-delà du poste. **Beginner–Intermediate** : les premières étapes relèvent du premier niveau, les suivantes demandent des droits d'administrateur ou des connaissances plus poussées. **Intermediate** (intermédiaire) : administration d'un serveur, d'un équipement réseau ou d'un locataire (*tenant*).

---

## Comment les runbooks se relient

```mermaid
flowchart LR
    R01[01 Démarrage et firmware] --> R02[02 Installation de Windows 11]
    R02 --> R03[03 Déploiement de logiciels]
    R02 --> R04[04 Dépannage réseau]
    R02 --> R05[05 Active Directory]
    R04 -.->|l'utilisateur ne peut pas se connecter| R05
    R04 -.->|imprimante injoignable| R06[06 Dépannage d'imprimante]
    R05 -->|imprimantes par GPO| R06
    R07[07 Assistance à distance] -.->|sert à exécuter| R04
    R07 -.-> R06
    R08[08 Câblage et raccordement] -->|couche physique| R04
    R09[09 Dépannage Wi-Fi] -->|le lien est actif| R04
    R07 -.-> R09
    R11[11 Configuration de base Cisco] -->|ports d'accès et VLAN| R04
    R08 -->|PoE et prises| R10[10 Téléphones VoIP et SIP]
    R11 -->|VLAN voix et PoE| R10
    R09 -.->|téléphone logiciel en Wi-Fi| R10
    R12[12 Durcissement Linux] -->|compte de sauvegarde et clés SSH| R13[13 Sauvegarde et restauration]
    R13 -->|données de l'utilisateur rendues| R02
    R07 -.->|accès admin aux serveurs| R12
    R15[15 Microsoft 365 et Outlook] -->|compte, MFA, boîte aux lettres| R14[14 Réponse à l'hameçonnage]
    R05 -->|réinitialisation synchronisée| R14
    R07 -.->|appel frauduleux, mêmes réflexes| R14
    R02 --> R15
    R04 -.->|Outlook hors connexion| R15
    R04 -->|pas de bail ou pas de nom| R16[16 DNS et DHCP]
    R04 -->|passerelle injoignable| R17[17 VLAN et liaisons trunk]
    R11 -->|conception des trunks et VLAN| R17
    R17 -.->|port dans le mauvais VLAN| R16
    R16 -.->|contrôleur de domaine introuvable| R05
    R18[18 Observateur d'événements] -.->|redémarrage, plantage, service| R01
    R18 -.->|source du verrouillage| R05
    R07 -.->|sert à exécuter| R18
    R01 -.->|changement de firmware| R19[19 Récupération BitLocker]
    R19 -.->|clé perdue, données seulement en sauvegarde| R13
    R18 -.->|événements BitLocker| R19
    R08 -->|liaisons montantes en fibre| R20[20 Notions de base sur la fibre]
    R20 -->|liaison montante active| R17
    R11 -->|ports voix| R21[21 Provisionnement des téléphones IP]
    R16 -->|options de l'étendue voix| R21
    R21 -.->|le téléphone cesse de fonctionner| R10
    R02 -->|poste prêt| R22[22 Accueil d'un nouvel employé]
    R05 -->|compte et groupes de rôle| R22
    R15 -->|licence et MFA| R22
    R19 -.->|clé de récupération sauvegardée| R22
    R21 -->|téléphone du bureau| R22

    classDef workstation fill:#070d1c,stroke:#3fe0a0,color:#3fe0a0
    classDef network fill:#070d1c,stroke:#2b9dff,color:#2b9dff
    classDef server fill:#070d1c,stroke:#ffb454,color:#ffb454
    classDef identity fill:#070d1c,stroke:#c792ea,color:#c792ea
    class R01,R02,R03,R06,R07,R18,R22 workstation
    class R04,R08,R09,R10,R11,R16,R17,R20,R21 network
    class R12,R13 server
    class R05,R14,R15,R19 identity
```

| Couleur | Domaine | Runbooks |
|---|---|---|
| Vert `#3fe0a0` | Poste de travail et soutien aux utilisateurs | 01, 02, 03, 06, 07, 18, 22 |
| Bleu `#2b9dff` | Réseau, câblage et téléphonie | 04, 08, 09, 10, 11, 16, 17, 20, 21 |
| Orange `#ffb454` | Serveurs et protection des données | 12, 13 |
| Violet `#c792ea` | Identité, courriel et sécurité | 05, 14, 15, 19 |

Un nouveau poste suit la chaîne de gauche à droite : réglages du firmware, système d'exploitation, applications, vérification du réseau, compte utilisateur. Les imprimantes viennent en dernier, souvent déployées par stratégie de groupe, et l'assistance à distance est la façon dont la plupart de ces procédures sont réalisées depuis le soutien TI. Le câblage et le Wi-Fi se trouvent sous le runbook réseau : quand l'étape 1 du runbook 04 ne trouve aucun lien, ce sont eux qu'on consulte ensuite. La configuration de base du commutateur définit les ports d'accès et les VLAN dont dépend chaque appareil filaire, y compris les téléphones IP du runbook 10. Côté serveurs, le runbook 12 durcit un serveur Linux avant qu'il n'héberge quoi que ce soit, et le runbook 13 garantit que chaque machine de la chaîne, poste ou serveur, a une sauvegarde qui a vraiment été restaurée. Côté utilisateurs, le runbook 15 couvre le compte Microsoft 365, la MFA et Outlook dont chaque nouveau poste a besoin, et le runbook 14 réutilise les mêmes centres d'administration quand un mot de passe a été volé par un courriel d'hameçonnage. Les runbooks 16 et 17 vont un niveau plus loin que le runbook 04 quand il s'arrête au DHCP, au DNS ou à la passerelle, et le runbook 18 est l'étape de collecte de preuves que tous les autres peuvent utiliser : les journaux d'événements disent quand et pourquoi un PC a redémarré, un programme a planté ou un compte a été verrouillé. Le runbook 19 prend le relais quand un changement de firmware fait demander la clé BitLocker, le runbook 20 descend sous le câblage en cuivre jusqu'aux liaisons montantes en fibre, et le runbook 21 prépare un nouveau téléphone IP avant qu'il arrive au runbook 10. Le runbook 22 rassemble toute la chaîne pour une personne qui arrive : il part d'une demande approuvée et appelle les runbooks 05, 15, 02, 03, 19 et 21 dans l'ordre, puis se termine par une séance avec l'utilisateur le premier jour.

---

## Le standard des runbooks

Chaque runbook suit le même [modèle](TEMPLATE.fr.md), pour qu'un technicien sache toujours où regarder :

| Section | Rôle |
|---|---|
| **Tableau d'en-tête** | Referent, Sender, Message, Receiver, Channel, Code, Reference : ce qu'est le document, qui l'a écrit, pour qui, et quelles sources officielles le soutiennent |
| **Objective** (objectif) | Le problème résolu et l'état final attendu |
| **Prerequisites** (prérequis) | Ce qui doit être prêt **avant** de commencer (droits, outils, sauvegardes) |
| **Procedure** (procédure) | Des étapes numérotées avec la commande exacte, **pourquoi** on la lance et le résultat attendu |
| **Verification** (vérification) | Comment prouver que le travail est terminé |
| **Troubleshooting** (dépannage) | Symptôme → cause probable → correction |
| **Rollback** (retour arrière) | Comment annuler chaque changement, ou pourquoi il ne peut pas l'être |
| *Bloc d'escalade* (facultatif) | Les faits dont le niveau de soutien suivant a besoin, prêts à coller dans le billet |

Principes d'écriture :

1. **Reproductible** : un autre technicien obtient le même résultat sans poser de questions.
2. **Sûr** : les étapes risquées portent un avertissement, la protection des données et le retour arrière passent en premier.
3. **Expliqué** : chaque commande dit *pourquoi*, pas seulement *comment*.
4. **Sourcé** : les commandes sont vérifiées dans la documentation officielle des fabricants.

---

## Structure du dépôt

```text
Technical-Runbooks/
├── 01-PC-Boot-Process-and-BIOS-UEFI/        étapes du démarrage, réglages du firmware, PC qui ne démarre pas
├── 02-Windows-11-Clean-Installation/        installation propre en GPT/UEFI, liste après installation
├── 03-Software-Deployment/                  winget et MSI, Install-StandardApps.ps1
├── 04-Network-Troubleshooting/              diagnostic couche par couche, aide-mémoire des commandes
├── 05-Active-Directory-User-Management/     déverrouiller, réinitialiser, créer et désactiver des comptes
├── 06-Printer-Troubleshooting/              spouleur et ports, Reset-PrintQueue.ps1, imprimantes par GPO
├── 07-Remote-Support/                       Quick Assist, Bureau à distance avec NLA, liste de sécurité
├── 08-Network-Cabling-and-Termination/      T568A/T568B, test des câbles, panneaux de brassage, brochage
├── 09-WiFi-Troubleshooting/                 netsh wlan, Export-WifiDiagnostics.ps1, rapport sans fil
├── 10-VoIP-SIP-Phone-Troubleshooting/       PoE, VLAN voix, déroulement d'un appel SIP, réseau voix
├── 11-Cisco-Switch-Baseline/                configuration de base d'un commutateur d'accès, err-disabled
├── 12-Linux-Server-Hardening/               clés SSH, ufw, fail2ban, ports Docker et pare-feu
├── 13-Backup-and-Restore/                   3-2-1, sauvegardes Windows et restic, Test-RestoredFiles.ps1
├── 14-Phishing-Report-and-First-Response/   signaler, contenir, lire les en-têtes, Get-EmailHeaderSummary.ps1
├── 15-Microsoft-365-Outlook-Basics/         vérifications du compte, profils Outlook, boîtes partagées
├── 16-DNS-and-DHCP-Troubleshooting/         bail et client DNS, Get-DnsDhcpStatus.ps1, relais DHCP, enregistrements DNS
├── 17-VLAN-and-Trunk-Troubleshooting/       du port d'accès à la passerelle, négociation trunk, VLAN natif, Compare-TrunkOutput.ps1
├── 18-Windows-Event-Viewer-for-Help-Desk/   filtrage avec Get-WinEvent, ID d'événements courants, Get-EventTimeline.ps1
├── 19-BitLocker-Recovery/                   clé de récupération par ID de clé, protecteurs, causes de récupération, Get-BitLockerReport.ps1
├── 20-Fiber-Optic-Basics/                   types de fibres et de connecteurs, nettoyage, mesures optiques, polarité, bilan de perte, Compare-OpticalPower.ps1, Get-FiberLossBudget.ps1
├── 21-IP-Phone-Provisioning/                démarrage du téléphone, liste de provisionnement, options DHCP, fichiers de provisionnement, plusieurs téléphones, Test-PhonePortConfig.ps1, Test-PhoneList.ps1
├── 22-New-Employee-Workstation-Onboarding/  demande, comptes et licence, groupes de rôle, préparation du poste, séance du premier jour, Get-WorkstationReadiness.ps1, Compare-RoleAccess.ps1
├── archive/                                 anciennes notes d'étude tirées de sources externes, créditées
├── docs/                                    guide de style de la documentation (anglais et français)
├── scripts/                                 Test-ReadmePair.ps1 et les tests Pester des scripts (tests/)
├── .github/                                 workflows de CI, formulaire d'issue, Dependabot
├── .markdownlint-cli2.jsonc                 règles markdownlint
├── PSScriptAnalyzerSettings.psd1            règles d'analyse PowerShell
├── TEMPLATE.md                              le modèle de runbook (TEMPLATE.fr.md en français)
├── CONTRIBUTING.md                          règles d'écriture, règles des scripts et vérifications locales
├── CHANGELOG.md                             historique des versions
├── README.md                                version anglaise
└── README.fr.md                             version française (ce fichier)
```

Chaque fichier `.md` traduit a sa jumelle `.fr.md` dans le même dossier : les 22 runbooks et leurs guides complémentaires, ainsi que `TEMPLATE.fr.md`, `CONTRIBUTING.fr.md`, `CHANGELOG.fr.md`, `docs/STYLE.fr.md` et `archive/README.fr.md`.

| Dossier | README |
|---|---|
| `01-PC-Boot-Process-and-BIOS-UEFI/` | [README.fr.md](01-PC-Boot-Process-and-BIOS-UEFI/README.fr.md) |
| `02-Windows-11-Clean-Installation/` | [README.fr.md](02-Windows-11-Clean-Installation/README.fr.md) |
| `03-Software-Deployment/` | [README.fr.md](03-Software-Deployment/README.fr.md) |
| `04-Network-Troubleshooting/` | [README.fr.md](04-Network-Troubleshooting/README.fr.md) |
| `05-Active-Directory-User-Management/` | [README.fr.md](05-Active-Directory-User-Management/README.fr.md) |
| `06-Printer-Troubleshooting/` | [README.fr.md](06-Printer-Troubleshooting/README.fr.md) |
| `07-Remote-Support/` | [README.fr.md](07-Remote-Support/README.fr.md) |
| `08-Network-Cabling-and-Termination/` | [README.fr.md](08-Network-Cabling-and-Termination/README.fr.md) |
| `09-WiFi-Troubleshooting/` | [README.fr.md](09-WiFi-Troubleshooting/README.fr.md) |
| `10-VoIP-SIP-Phone-Troubleshooting/` | [README.fr.md](10-VoIP-SIP-Phone-Troubleshooting/README.fr.md) |
| `11-Cisco-Switch-Baseline/` | [README.fr.md](11-Cisco-Switch-Baseline/README.fr.md) |
| `12-Linux-Server-Hardening/` | [README.fr.md](12-Linux-Server-Hardening/README.fr.md) |
| `13-Backup-and-Restore/` | [README.fr.md](13-Backup-and-Restore/README.fr.md) |
| `14-Phishing-Report-and-First-Response/` | [README.fr.md](14-Phishing-Report-and-First-Response/README.fr.md) |
| `15-Microsoft-365-Outlook-Basics/` | [README.fr.md](15-Microsoft-365-Outlook-Basics/README.fr.md) |
| `16-DNS-and-DHCP-Troubleshooting/` | [README.fr.md](16-DNS-and-DHCP-Troubleshooting/README.fr.md) |
| `17-VLAN-and-Trunk-Troubleshooting/` | [README.fr.md](17-VLAN-and-Trunk-Troubleshooting/README.fr.md) |
| `18-Windows-Event-Viewer-for-Help-Desk/` | [README.fr.md](18-Windows-Event-Viewer-for-Help-Desk/README.fr.md) |
| `19-BitLocker-Recovery/` | [README.fr.md](19-BitLocker-Recovery/README.fr.md) |
| `20-Fiber-Optic-Basics/` | [README.fr.md](20-Fiber-Optic-Basics/README.fr.md) |
| `21-IP-Phone-Provisioning/` | [README.fr.md](21-IP-Phone-Provisioning/README.fr.md) |
| `22-New-Employee-Workstation-Onboarding/` | [README.fr.md](22-New-Employee-Workstation-Onboarding/README.fr.md) |
| `archive/` | [README.fr.md](archive/README.fr.md) |

---

## Vérifications de qualité

Chaque push et chaque pull request sont vérifiés automatiquement par GitHub Actions, et les liens externes sont vérifiés une fois par semaine :

| Vérification | Ce qu'elle détecte |
|---|---|
| **markdownlint** | Niveaux de titres sautés, blocs de code sans langage, espaces en fin de ligne, plusieurs titres de premier niveau ([règles](.markdownlint-cli2.jsonc)) |
| **lychee** (hors ligne) | Liens relatifs qui pointent vers un fichier absent |
| **lychee** (hebdomadaire, en ligne) | Liens vers la documentation des fabricants qui ont changé ou disparu ([workflow](.github/workflows/external-links.yml)) |
| **PSScriptAnalyzer** | Erreurs et avertissements PowerShell, comme des verbes non approuvés ou des variables inutilisées ([paramètres](PSScriptAnalyzerSettings.psd1)) |
| **Windows PowerShell 5.1** | Scripts qui ne seraient pas analysés par le shell par défaut de Windows 11 |
| **Test-ReadmePair** | Documents sans leur jumelle française (`-RequireTwin`, puisque tous les documents hors de `archive/` sont traduits), documents sans leurs boutons de langue, et liens relatifs vers un fichier absent ([script](scripts/Test-ReadmePair.ps1), [guide de style](docs/STYLE.fr.md)) |
| **Pester** | Régressions dans les scripts du dépôt, testées sous PowerShell 7 et Windows PowerShell 5.1 ([Test-ReadmePair](scripts/tests/Test-ReadmePair.Tests.ps1), [Get-DnsDhcpStatus](scripts/tests/Get-DnsDhcpStatus.Tests.ps1), [Compare-TrunkOutput](scripts/tests/Compare-TrunkOutput.Tests.ps1), [Get-EventTimeline](scripts/tests/Get-EventTimeline.Tests.ps1), [Get-BitLockerReport](scripts/tests/Get-BitLockerReport.Tests.ps1), [Get-FiberLossBudget](scripts/tests/Get-FiberLossBudget.Tests.ps1), [Compare-OpticalPower](scripts/tests/Compare-OpticalPower.Tests.ps1), [Test-PhonePortConfig](scripts/tests/Test-PhonePortConfig.Tests.ps1), [Test-PhoneList](scripts/tests/Test-PhoneList.Tests.ps1), [Get-WorkstationReadiness](scripts/tests/Get-WorkstationReadiness.Tests.ps1), [Compare-RoleAccess](scripts/tests/Compare-RoleAccess.Tests.ps1), [Get-EmailHeaderSummary](scripts/tests/Get-EmailHeaderSummary.Tests.ps1), [Test-RestoredFiles](scripts/tests/Test-RestoredFiles.Tests.ps1), [Reset-PrintQueue](scripts/tests/Reset-PrintQueue.Tests.ps1), [Export-WifiDiagnostics](scripts/tests/Export-WifiDiagnostics.Tests.ps1), [Install-StandardApps](scripts/tests/Install-StandardApps.Tests.ps1), [Get-OutlookClientInfo](scripts/tests/Get-OutlookClientInfo.Tests.ps1)) ; les tests qui ont besoin de classes Windows ou de lettres de lecteur sont ignorés sous Linux |
| **Données personnelles** | Adresses courriel autres que le contact public et les domaines d'exemple (`example.*`, `contoso`), adresses de VPN maillé (`100.64/10`), et motifs privés facultatifs gardés dans un secret du dépôt ; seuls le fichier et la ligne sont affichés ([workflow](.github/workflows/personal-data.yml)) |

## Contribuer

Vous avez trouvé une commande fausse ou une étape cassée ? Utilisez le formulaire **[Report an error in a runbook](https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml)** (signaler une erreur dans un runbook), ou lisez le [guide de contribution](CONTRIBUTING.fr.md) avant d'ouvrir une pull request. Les changements sont listés dans le [journal des modifications](CHANGELOG.fr.md).

> [!NOTE]
> Le dossier [`archive/`](archive/README.fr.md) contient d'anciennes notes d'étude copiées de sources externes (TryHackMe, un dépliant de sensibilisation, un message de forum). Elles sont conservées avec leur source créditée et ne font pas partie de la série de runbooks.

---

## Travaux liés

- [**Projets-Runbooks**](https://github.com/Bazeeza/Projets-Runbooks) : runbooks de laboratoire en français (réseaux Cisco, supervision Zabbix, scripts de durcissement CIS, services AWS, MeshCentral)

<p align="center"><sub>Écrit par <b>bazeeza</b> · Technicien en réseau et télécommunication · Montréal, QC · <a href="mailto:info@bazeeza.ca">info@bazeeza.ca</a></sub></p>
