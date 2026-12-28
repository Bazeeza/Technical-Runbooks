# Journal des modifications

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](CHANGELOG.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](CHANGELOG.md)

Tous les changements notables de ces runbooks sont listés ici.
Le format suit [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), et les versions suivent le [versionnage sémantique](https://semver.org/) : un nouveau runbook est une version mineure, une correction est un correctif (*patch*).

## [Unreleased]

### Ajouté

- 21 Liste de contrôle pour le provisionnement d'un téléphone IP : `PROVISIONING-FILES.fr.md`, un guide du fichier de configuration que demandent les téléphones Cisco, Grandstream et Yealink, de l'ordre dans lequel ils cherchent leur serveur, et d'un test du serveur qui demande seulement l'en-tête du fichier.
- 21 Liste de contrôle pour le provisionnement d'un téléphone IP : `MULTI-PHONE-DEPLOYMENT.fr.md`, un guide pour déployer un étage de téléphones : liste, budget PoE par classe, adresses libres, vérification des ports, téléphone pilote et lots.
- 21 Liste de contrôle pour le provisionnement d'un téléphone IP : `Test-PhonePortConfig.ps1`, une vérification hors ligne des ports de commutateur d'une configuration enregistrée, avec 22 tests Pester sur des exemples de texte inventés, et `Test-PhoneList.ps1`, une vérification d'une liste de téléphones qui donne le nom du fichier de chacun, avec 18 tests Pester.
- 21 Liste de contrôle pour le provisionnement d'un téléphone IP : le déplacement, le remplacement, la réutilisation et le retrait d'un téléphone, avec son adresse 9-1-1 et le secret SIP resté dans sa mémoire.
- 10 Dépannage des téléphones VoIP / SIP, guide du réseau pour la voix : les messages PoE du journal du commutateur, l'ordre des vérifications pour un seul port éteint ou pour tous, et pourquoi un téléphone qui n'envoie pas de LLDP-MED n'apprend jamais le VLAN voix.
- 11 Configuration de base d'un commutateur Cisco : une ligne facultative `lldp run` pour les téléphones d'autres marques que Cisco.
- 22 Accueil d'un nouvel employé et préparation de son poste de travail : les licences données par un groupe, et les limites d'un Temporary Access Pass (affiché une seule fois, 10 minutes pour inscrire une méthode sans mot de passe avec un passe à usage unique, rôles, deux messages d'erreur).
- 20 Notions de base sur la fibre optique : `CONNECTOR-CLEANING.fr.md`, un guide pour reconnaître ce qui se trouve sur une face d'extrémité, nettoyer un cordon ou un port avec le bon outil, et décider de remplacer ou d'accepter un connecteur.
- 20 Notions de base sur la fibre optique : `OPTICAL-READINGS.fr.md`, un guide pour lire la puissance Tx et Rx des deux extrémités : les indicateurs, l'activation de la surveillance, les messages `THRESHOLD_VIOLATION` et un tableau de décision pour les deux fibres.
- 20 Notions de base sur la fibre optique : `Compare-OpticalPower.ps1`, une comparaison hors ligne de la puissance optique des deux extrémités à partir de deux fichiers texte, avec 19 tests Pester sur des exemples de texte inventés.
- 20 Notions de base sur la fibre optique : les tailles de férule et les couleurs des connecteurs, le câblage croisé ou non, la portée d'un localisateur visuel de défaut, le message `gbic-invalid`, la puissance de réception maximale et les atténuateurs des modules ER et ZR, les lunettes de sécurité et la vérification au photomètre.
- 21 Liste de contrôle pour le provisionnement d'un téléphone IP : le test d'une option DHCP sur un seul téléphone avec une réservation, l'ordre dans lequel Windows applique les options, la priorité de l'option 150 sur l'option 66, les noms de fichiers d'un téléphone Grandstream, LLDP désactivé par défaut sur un Catalyst 9300, et l'état `NonQual` (aussi dans le runbook 10).
- 19 Procédure de récupération BitLocker : `RECOVERY-CAUSES.fr.md`, un guide pour trouver pourquoi un PC a demandé sa clé : les codes d'erreur de l'écran de récupération de Windows 11 24H2, les événements de démarrage du journal System avec l'ID de la clé utilisée, le changement à chercher derrière chaque raison, et la façon de renouveler les mesures de démarrage.
- 19 Procédure de récupération BitLocker : `Get-BitLockerReport.ps1`, un rapport en lecture seule de l'état de la protection, des ID des protecteurs, de l'événement de sauvegarde de chaque mot de passe de récupération et des récupérations avec leur raison, avec 22 tests Pester ; il ne lit jamais un mot de passe de récupération.
- 19 Procédure de récupération BitLocker : la recherche par ID de clé dans Active Directory, la liste complète des rôles Entra, l'indication affichée quand un disque a plusieurs clés, les mises à jour qui exigent une suspension manuelle, la stratégie de renouvellement du mot de passe de récupération, une protection qui ne reprend pas sans réseau, et `repair-bde` pour un disque endommagé.
- 18 L'Observateur d'événements de Windows pour le soutien technique : les démarrages avec une clé de récupération BitLocker et leur raison dans `Get-EventTimeline.ps1` et dans le guide des ID d'événements courants.
- 20 Notions de base sur la fibre optique : `Get-FiberLossBudget.ps1`, un calculateur de bilan de perte hors ligne avec 17 tests Pester ; le bilan à utiliser avec une référence à un, deux ou trois cordons ; les bilans de puissance de quatre modules optiques courants d'après les fiches techniques de Cisco ; l'exception du cordon de conditionnement de mode.
- 15 Notions de base de Microsoft 365 et d'Outlook : `OFFICE-ACTIVATION-ERROR-7ITA9.fr.md`, un cas réel où Microsoft 365 Apps ne s'activait pas avec un compte scolaire sur un PC personnel passé de Windows Famille à Éducation (erreur 7ita9, code 3399811147) : les preuves dans les journaux d'enregistrement de l'appareil et d'inscription MDM, la stratégie `Disable MDM Enrollment` qui l'a réglé, sa vérification, son retour arrière et ses limites, et les essais qui n'ont pas marché.
- 18 L'Observateur d'événements de Windows pour le soutien technique : `Get-EventTimeline.ps1`, une chronologie en lecture seule d'une plage horaire pour les événements du guide des ID d'événements courants (redémarrages avec le code d'arrêt et le champ du bouton d'alimentation de l'événement 41, redémarrages prévus avec le processus de l'événement 1074, plantages de programmes regroupés par module en défaut, services, disques, réseau, Windows Update, suspensions de BitLocker et sauvegardes de clé de récupération en échec, et avec `-IncludeSecurity` les événements d'ouverture de session), avec des constats et 27 tests Pester qui ne lisent jamais les vrais journaux ; une requête sur le spouleur d'impression filtrée sur sa source et le champ `PowerButtonTimestamp` de l'événement 41 dans le guide des ID d'événements courants.
- 19 Procédure de récupération BitLocker : les ID d'événements de sauvegarde, de suspension et de rotation du journal BitLocker Management dans le guide des protecteurs de clé ; le nom PowerShell de ce journal et les événements de suspension et de reprise à l'étape 6 ; la somme de contrôle de chaque bloc de 6 chiffres de la clé de récupération ; les rôles personnalisés de lecture des clés et la portée par unité administrative dans Microsoft Entra ID.
- 03 Déploiement de logiciels : les codes de sortie de `winget list` (`0` si le paquet est installé, `0x8A150014` sinon), vérifiés avec winget 1.30.
- Tests Pester pour `Reset-PrintQueue.ps1` (runbook 06), `Export-WifiDiagnostics.ps1` (runbook 09), `Install-StandardApps.ps1` (runbook 03) et `Get-OutlookClientInfo.ps1` (runbook 15) : chaque script du dépôt a maintenant des tests. Ils remplacent les services, `netsh`, `winget`, le Registre et les fichiers par des données de test, et ne changent donc jamais l'ordinateur.
- 17 Dépannage des VLAN et des liaisons trunk : `Compare-TrunkOutput.ps1`, une comparaison hors ligne de la sortie de `show interfaces trunk` des deux extrémités d'une liaison trunk, qui trouve une incohérence de VLAN natif, les VLAN autorisés à une seule extrémité et le bloc où un VLAN disparaît, avec 19 tests Pester sur des exemples de texte inventés ; la vérification `show vtp status` avant de créer un VLAN ; le mode DTP par défaut du Catalyst 9300, la règle du même domaine VTP pour DTP, l'avertissement de Cisco sur les boucles en cas de VLAN natif différent, et les valeurs par défaut d'une liaison trunk et la syntaxe des listes de VLAN.
- Tests Pester pour `Get-EmailHeaderSummary.ps1` (runbook 14) et `Test-RestoredFiles.ps1` (runbook 13), lancés sous PowerShell 7 et Windows PowerShell 5.1 comme les autres tests.
- 16 Dépannage DNS et DHCP : `Get-DnsDhcpStatus.ps1`, un rapport en lecture seule du bail, des paramètres DNS, du fichier `hosts` et des tests de noms, avec 21 tests Pester qui ne touchent jamais au vrai poste ni au réseau ; un tableau des ID d'événements du client DHCP ; les codes d'erreur qui distinguent un nom inexistant d'un serveur muet.
- 18 L'Observateur d'événements de Windows, ID d'événements courants : connexions Wi-Fi échouées (8002), événements du client DHCP, et la façon de chercher tout autre ID avec `Get-WinEvent -ListProvider`.
- Workflow de données personnelles (`personal-data.yml`) : échoue sur une adresse courriel autre que le contact public et les domaines d'exemple, sur une adresse de VPN maillé, ou sur un motif privé du secret facultatif `PRIVATE_PATTERNS`, dans n'importe quel fichier suivi ; n'affiche que le fichier et la ligne.
- 04 Network Troubleshooting : section *Automated check* qui exécute les étapes 1 à 6 avec `Test-NetworkHealth` du module Helpdesk Toolkit.
- 03 Software Deployment : section *Automated check* qui liste les logiciels installés depuis les clés de registre 64 bits, 32 bits et par utilisateur avec `Get-InstalledSoftware` du module Helpdesk Toolkit.
- 01 PC Boot Process, dépannage : section *Automated check* qui vérifie l'état du disque et l'espace libre avec `Get-DiskHealth` du module Helpdesk Toolkit, et une ligne correspondante dans la liste de vérification.
- 04 Network Troubleshooting : la section d'escalade montre comment joindre les étapes réseau sous forme d'un seul fichier HTML avec `Export-HelpdeskReport` du module Helpdesk Toolkit.
- Guide de style de la documentation en anglais et en français (`docs/STYLE.md`, `docs/STYLE.fr.md`) : boutons de langue, tableau « en un coup d'œil », arborescence du dépôt, mise en page, règles de traduction et de confidentialité.
- `scripts/Test-ReadmePair.ps1` : vérifie que chaque document traduit a sa jumelle et ses boutons de langue, et que chaque lien relatif pointe vers un fichier existant ; lancé par le workflow Markdown.
- Tests Pester pour `Test-ReadmePair.ps1`, lancés sous PowerShell 7 et Windows PowerShell 5.1 par le workflow PowerShell.
- README : boutons de langue, tableau « en un coup d'œil » et structure du dépôt avec un lien vers le README de chaque dossier.
- Versions françaises du README, du modèle de runbook, du guide de contribution, de ce journal et du README de l'archive (`*.fr.md`). Les notes d'étude copiées dans `archive/` restent en anglais seulement.
- Versions françaises des runbooks 01 (démarrage et dépannage d'un PC qui ne démarre pas) et 02 (installation propre et liste de vérification après installation).
- Versions françaises du runbook 03 (déploiement de logiciels) et de l'aide-mémoire des commandes du runbook 04.
- Versions françaises des runbooks 04 (dépannage réseau) et 05 (gestion des comptes Active Directory).
- Versions françaises des runbooks 06 (dépannage d'imprimante et déploiement par stratégie de groupe), 07 (Assistance rapide, Bureau à distance avec NLA et liste de contrôle de sécurité) et 10 (téléphones VoIP / SIP, déroulement d'un appel SIP et préparation du réseau pour la voix).
- Versions françaises des runbooks 11 (configuration de base d'un commutateur Cisco, sécurité des ports et ports err-disabled) et 12 (renforcement de base d'un serveur Linux, ports Docker et pare-feu).
- Versions françaises des runbooks 08 (câblage et terminaison, test des câbles, panneaux de brassage et étiquetage) et 09 (dépannage Wi-Fi et rapport de réseau sans fil).
- Versions françaises du runbook 13 (sauvegarde et restauration, sauvegardes Windows, sauvegardes Linux avec restic).
- Versions françaises des runbooks 14 (signalement d'hameçonnage, liste de vérification de première intervention, lecture des en-têtes) et 15 (Microsoft 365 et Outlook, profils Outlook et mode mis en cache, boîtes aux lettres partagées). Chaque runbook a maintenant sa version française.
- 16 Dépannage DNS et DHCP (Windows), en anglais et en français : bail et paramètres DNS du client, distinction client / chemin / serveur, `Resolve-DnsName` avec `-DnsOnly -NoHostsFile`, cache du résolveur et fichier `hosts`, enregistrements périmés ; un guide des étendues DHCP, des options, des baux et du relais `ip helper-address` ; un guide des types d'enregistrements DNS, du TTL et des enregistrements SRV du localisateur de contrôleur de domaine.
- 17 Dépannage des VLAN et des liaisons trunk (Cisco IOS), en anglais et en français : le VLAN suivi du port d'accès jusqu'à la SVI, les quatre blocs de `show interfaces trunk`, les VLAN inactifs et l'avertissement sur `allowed vlan add` ; un guide des modes DTP, des VLAN natifs différents et d'une liaison trunk statique.
- 18 L'Observateur d'événements de Windows pour le soutien technique, en anglais et en français : plage horaire, événements d'administration, filtres, `Get-WinEvent -FilterHashtable`, champs XML des événements et exports filtrés avec `wevtutil epl` ; un guide des ID d'événements courants pour les redémarrages, les plantages, les services, les disques, le réseau et les ouvertures de session.
- 19 Procédure de récupération BitLocker, en anglais et en français : vérification de l'appelant, ID de clé affiché sur l'écran de récupération, emplacements des clés dans Microsoft Entra ID, Intune et AD DS, transmission sécuritaire, déclencheurs courants et événements BitLocker ; un guide des protecteurs de clé, de la sauvegarde des clés, de `Suspend-BitLocker -RebootCount` et du remplacement d'un mot de passe de récupération utilisé.
- 20 Notions de base sur la fibre optique, en anglais et en français : sécurité oculaire, types de fibres, de connecteurs et de modules optiques, puissance optique lue avec `show interfaces transceiver detail`, inspecter-nettoyer-inspecter, polarité des liens duplex et outils de test ; un guide des bilans de perte avec deux exemples calculés, des mesures au photomètre et des estimations à partir du commutateur.
- 21 Liste de contrôle pour le provisionnement d'un téléphone IP, en anglais et en français : séquence de démarrage d'un téléphone, compte dans le PBX et fichier de provisionnement, port du commutateur avec VLAN voix et PoE, étendue DHCP voix, premier démarrage, tests d'enregistrement et d'appels, fiche d'inventaire ; un guide des options DHCP 66, 150 et 42 sur un serveur DHCP Windows et sur Cisco IOS.
- 22 Accueil d'un nouvel employé et préparation de son poste de travail, en anglais et en français : demande approuvée, comptes et licence avec un emplacement d'utilisation, accès par groupes de rôle, préparation du poste et du bureau, séance du premier jour où l'utilisateur change son mot de passe et inscrit sa MFA (avec un Temporary Access Pass quand l'organisation en utilise), puis le suivi ; un guide des champs de la demande, des groupes de rôle et de la fiche d'accueil dont le départ se sert comme liste de contrôle.
- L'index du README, le schéma des liens, la structure et le formulaire de signalement d'erreur listent les runbooks 16 à 21.
- L'index du README, le schéma des liens, la structure et le formulaire de signalement d'erreur listent le runbook 22.
- Liens *Précédent · Sommaire · Suivant* à la fin des runbooks 01 à 22, et lien de retour vers le runbook (avec le guide voisin, quand il y en a deux) à la fin de chaque guide annexe, dans les deux langues, comme le demande le guide de style pour une série. Le guide de contribution donne la règle pour le prochain runbook.
- Encadré *Points clés* en haut des runbooks 01 à 22, dans les deux langues : quatre à six phrases tirées de chaque runbook (méthode, décision importante, avertissement principal, vérification). Le modèle et le guide de style l'incluent maintenant.
- Encadré *Points clés* en haut des 27 guides annexes, dans les deux langues, écrit avec la même règle : seulement des faits et des commandes déjà présents dans chaque guide.

### Modifié

- Workflow Markdown : `Test-ReadmePair.ps1` est lancé avec `-RequireTwin`, donc un nouveau document sans sa version française fait échouer la vérification.
- Versions françaises : les formulaires à remplir des runbooks 04, 06, 09, 10, 13 et 14 ont des libellés traduits, comme les autres runbooks, selon une nouvelle règle du guide de style.
- Les runbooks 02, 03, 05 et 18 reçoivent un schéma dans les deux langues : étapes de l'installation, choix de la méthode d'installation, cycle de vie d'un compte, et resserrement d'une recherche dans les journaux d'événements.
- Dix-sept guides annexes reçoivent un schéma dans les deux langues, si bien que chaque guide des runbooks 01 à 22, sauf l'aide-mémoire des commandes, en a maintenant un : liste de vérification après installation, Bureau à distance avec NLA, test des câbles, terminaison RJ45, rapport sans fil, sécurité des ports, restic, sauvegardes Windows, en-têtes de courriel, profils Outlook, étendue et relais DHCP, VLAN natif non concordant, ID d'événements courants, protecteurs de clé BitLocker, bilan de perte, option DHCP 150 et groupes de rôle de l'accueil.
- README : les niveaux et les couleurs des domaines sont en texte simple (le tableau des couleurs donne le code hexadécimal utilisé par le schéma) au lieu d'emojis, que les lecteurs d'écran annoncent un par un et qui s'affichent différemment selon la plateforme.

### Corrigé

- Le guide du réseau pour la voix du runbook 10 (Dépannage des téléphones VoIP / SIP) disait que les états PoE `off`, `faulty` et `power-deny` signifient tous que l'appareil a demandé trop de puissance. Seul `power-deny` désigne le budget : chaque état a maintenant sa signification et ses vérifications.
- Le guide des options DHCP du runbook 21 (Liste de contrôle pour le provisionnement d'un téléphone IP) laissait entendre que les options 66 et 150 peuvent être envoyées ensemble. Le guide de CallManager de Cisco le déconseille : le guide donne maintenant à chaque marque sa propre option.
- Le runbook 20 (Notions de base sur la fibre optique) disait que n'importe quel grain de poussière peut bloquer la plus grande partie de la lumière. Cisco donne des chiffres selon la taille : jusqu'à 1 % pour 1 µm, un blocage complet pour 9 µm. L'étape de nettoyage passait aussi à l'alcool après un seul nettoyage à sec : Cisco répète d'abord le nettoyage à sec.
- Le runbook 20 disait qu'un lien entre des modules de vitesses différentes peut monter à 1 Gb/s. Un tel lien reste en panne ; un port 10 Gb/s fonctionne à 1 Gb/s quand les deux extrémités ont des modules 1 Gb/s.
- Le runbook 19 (Procédure de récupération BitLocker) envoyait le lecteur au journal BitLocker Management pour voir quand un PC était passé en récupération. Les événements d'un démarrage avec une clé de récupération, et leurs raisons, sont dans le journal System : l'étape 6 le dit maintenant.
- Le runbook 19 disait que chaque événement de sauvegarde nomme l'ID du mot de passe de récupération. Les événements 829 et 846 (échec de la sauvegarde dans le compte Microsoft ou dans Microsoft Entra ID) ne donnent qu'un code d'erreur.
- Le runbook 19 disait que taper une clé de récupération ne change rien. Microsoft indique que les mesures du TPM sont réinitialisées pour correspondre à la configuration actuelle.
- Le runbook 16 (Dépannage DNS et DHCP) et l'aide-mémoire du runbook 04 disaient que `Resolve-DnsName -DnsOnly -NoHostsFile` ignore le cache du résolveur. La référence de Microsoft ne le dit pas : le runbook lit maintenant le cache avec `-CacheOnly` et le vide avant le test.
- Le runbook 17 (Dépannage des VLAN et des liaisons trunk) disait qu'un port affecté à un VLAN qui n'existe pas affiche `(Inactive)`. Le guide des VLAN du Catalyst 9300 indique que cette commande crée le VLAN, sauf avec les modèles d'interface, et que les ports deviennent inactifs quand leur VLAN est supprimé : la note le dit maintenant.
- `Get-EmailHeaderSummary.ps1` comparait les domaines par leurs deux dernières étiquettes seulement : un Reply-To dans `fabrikam.co.uk` semblait donc du même domaine qu'un From dans `contoso.co.uk`, sans signal d'alerte. Il garde maintenant trois étiquettes sous les deuxièmes niveaux de pays courants (`co.uk`, `com.au` et semblables).
- 18 L'Observateur d'événements de Windows pour le soutien technique : la requête des ouvertures de session en échec du journal Security renvoie `No events were found` depuis une console qui n'est pas lancée en tant qu'administrateur, au lieu d'une erreur d'accès, ce qui se lit comme « aucun échec ». Le runbook et le guide des ID d'événements courants le signalent maintenant et donnent une vérification qui renvoie la vraie erreur d'accès.
- `Reset-PrintQueue.ps1` affichait `Pending files: 0` avec `-WhatIf` depuis une console qui n'est pas lancée en tant qu'administrateur, parce qu'un utilisateur standard ne peut pas lister le dossier de spoule. Il affiche maintenant `Pending files: unknown` avec un avertissement.

## [1.0.0] - 2026-11-02

Première version complète : 15 runbooks qui suivent tous le même modèle, avec des vérifications automatiques à chaque changement.

### Ajouté

- 06 Printer Troubleshooting : file d'impression, Print Spooler, ports réseau 9100/631/515, vérification du port et du pilote, avec `Reset-PrintQueue.ps1` et un guide pour déployer les imprimantes avec les préférences de stratégie de groupe.
- 07 Remote Support : procédure Quick Assist fondée sur le consentement, Bureau à distance avec authentification au niveau du réseau (NLA), et une liste de vérification de sécurité pour l'assistance à distance.
- 08 Network Cabling and Termination : codes de couleurs T568A/T568B avec un schéma de brochage, câble droit ou croisé, limites des Cat 5e/6/6A, sertissage RJ45, un guide de test des câbles avec les défauts de *wire map*, et un guide des panneaux de brassage et de l'étiquetage TIA-606.
- 09 Wi-Fi Troubleshooting : bandes et canaux 2,4/5/6 GHz, `netsh wlan show interfaces` et `show networks mode=bssid`, seuils de signal, corrections de profil et de WPA3, avec `Export-WifiDiagnostics.ps1` et un guide du rapport de réseau sans fil.
- 10 VoIP / SIP Phone Troubleshooting : la chaîne PoE → VLAN voix → enregistrement → SIP → RTP, vérifications Asterisk/FreePBX, audio à sens unique causé par le NAT, le SIP ALG et les ports RTP (UDP 10000–20000), avec un guide du déroulement d'un appel SIP (SDP, codes de réponse) et un guide de préparation du réseau voix (bande passante des codecs, DSCP EF 46, VLAN voix, PoE).
- 11 Cisco Switch Baseline : une configuration complète et commentée de commutateur d'accès (secrets de type 9, bannière, SSH version 2 seulement, VLAN et ACL de gestion, sécurité des ports, portfast et BPDU guard, VLAN « trou noir », trunk restreint avec un VLAN natif inutilisé), avec un guide de sécurité des ports et de récupération des ports err-disabled.
- 12 Linux Server Hardening Basics : clés SSH Ed25519, un fichier complémentaire `sshd_config.d` (`PasswordAuthentication no`, `PermitRootLogin no`, `AllowUsers`), ufw avec refus par défaut et `limit` sur SSH, une prison fail2ban avec bannissements progressifs, mises à jour de sécurité automatiques, et un guide qui explique pourquoi les ports publiés par Docker contournent ufw et comment les lier à `127.0.0.1`.
- 13 Backup and Restore : inventaire RPO et RTO, la règle 3-2-1, un test de restauration obligatoire et consigné, un guide Windows (Historique des fichiers, `wbadmin`, robocopy et ses codes de sortie), un guide Linux (restic avec un minuteur systemd, rétention et `restic check`, rsync comme miroir), et `Test-RestoredFiles.ps1` pour comparer un dossier restauré avec l'original par SHA-256.
- 14 Phishing Report and First Response : reconnaître, signaler avec le bouton **Report** intégré à Outlook, contenir selon ce que l'utilisateur a fait, escalader et consigner ; une liste de premières mesures (réinitialisation du mot de passe, `Revoke-MgUserSignInSession`, revue des méthodes MFA, vérification des transferts et de `Get-InboxRule -IncludeHidden`, isolement du poste), un guide de lecture de SPF, DKIM, DMARC, compauth et de la chaîne Received, et `Get-EmailHeaderSummary.ps1` avec un exemple fictif.
- 15 Microsoft 365 and Outlook Basics : vérifications du compte dans l'ordre (connexion, licence avec `Get-MgUserLicenseDetail`, boîte aux lettres, MFA avec vérification d'identité avant toute réinitialisation), un guide des profils Outlook, du mode Exchange mis en cache et de la reconstruction des fichiers `.ost`, un guide des boîtes aux lettres partagées (Full Access, Send As, Send on Behalf, mappage automatique), et `Get-OutlookClientInfo.ps1`.
- Intégration continue : markdownlint, vérification des liens relatifs, PSScriptAnalyzer, et analyse de chaque script par Windows PowerShell 5.1.
- Vérification hebdomadaire des liens externes vers la documentation des fabricants (`external-links.yml`), tenue à l'écart des pull requests.
- `CONTRIBUTING.md` avec les règles d'écriture, les règles des scripts et les vérifications locales.
- Formulaire d'issue **Report an error in a runbook**.
- Ce journal des modifications.

### Modifié

- Révision de publication des runbooks 01 à 05, pour que les cinq premiers suivent le modèle comme les suivants :
  - 01 Boot and BIOS / UEFI : procédure numérotée de Step 1 à 4, prérequis de suspension de BitLocker, sections de dépannage et de retour arrière ; le guide « le PC ne démarre pas » reçoit une liste de vérification.
  - 02 Windows 11 Clean Installation : commandes de vérification (UEFI, GPT, Secure Boot, activation) et une section de retour arrière qui explique pourquoi seule la sauvegarde peut annuler une installation propre.
  - 03 Software Deployment : retour arrière pour winget, les mauvaises mises à niveau (version précédente et `winget pin`) et MSI, et trois lignes de dépannage de plus.
  - 04 Network Troubleshooting : avertissement qu'une réinitialisation réseau peut effacer une configuration IP statique, sections de vérification, de dépannage et de retour arrière ; l'aide-mémoire des commandes reçoit ses badges et une capture Windows intégrée avec `pktmon`.
  - 05 Active Directory User Management : appartenances aux groupes exportées en CSV avant un départ, sections de dépannage et de retour arrière (y compris les restaurations depuis la corbeille AD).
- README : les niveaux de l'index correspondent maintenant au badge de chaque document (avec une légende), le schéma des liens est coloré par domaine, et le tableau du standard liste la section Rollback.
- `TEMPLATE.md` : bloc d'escalade facultatif et liste des travaux liés, et ce qu'il faut écrire quand une étape ne peut pas être annulée.
- Badge « Last reviewed » sur chaque document révisé pour cette version.
- 04 Network Troubleshooting : ports d'impression ajoutés à la liste des ports courants, avec des liens vers les runbooks 06 et 07 ; l'étape de la couche physique renvoie aux runbooks 08 et 09 ; la vérification des ports renvoie au runbook 10, et l'aide-mémoire reçoit des commandes Cisco switchport, trunk, err-disabled et PoE avec un lien vers le runbook 11 ; il reçoit aussi un test de port TCP et une commande pour les ports de conteneurs, avec un lien vers le runbook 12.
- 02 Windows 11 Clean Installation : la liste de vérification après installation renvoie au test de restauration et à l'Historique des fichiers.
- 05 Active Directory User Management et la liste de sécurité de l'assistance à distance (07) renvoient aux premières mesures en cas d'hameçonnage (runbook 14) ; les départs de comptes renvoient au retrait des autorisations sur les boîtes partagées (runbook 15).
- L'index du README, le schéma des liens et le formulaire de signalement d'erreur listent les runbooks 06 à 15.
- Les notes d'étude copiées (`LAN.md`, `ABC-Cybersecurity.md`, `RoadMAP.md`) sont déplacées dans [`archive/`](archive/README.fr.md), chacune avec une note qui crédite sa source. Elles ne sont plus présentées comme des runbooks originaux.

### Retiré

- Le fichier vide `Software Vulnerabilities.md`.
- Une liste de serveurs de laboratoire personnels dans les notes de plan de carrière archivées.

## [0.1.0] - 2026-10-20

### Ajouté

- Modèle de runbook (`TEMPLATE.md`) avec tableau d'en-tête, Objective, Prerequisites, Procedure, Verification, Troubleshooting et Rollback.
- 01 PC Boot Process and BIOS / UEFI, avec un arbre de décision de dépannage quand le PC ne démarre pas.
- 02 Windows 11 Clean Installation, avec une liste de vérification après installation.
- 03 Software Deployment (winget et MSI), avec `Install-StandardApps.ps1`.
- 04 Network Troubleshooting, avec un aide-mémoire des commandes Windows / Linux / Cisco IOS.
- 05 Active Directory User Management.
- README avec l'index des runbooks et le standard d'écriture.
