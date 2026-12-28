# Journal de bord

Une entrée par session, en ajout seulement. Une entrée fausse n'est jamais effacée : on ajoute une correction datée qui y renvoie.

---

## 2026-10-21 — Phase 0 : environnement, copie de travail, documentation

**Contexte :** macOS 27.0.1 (26A434), arm64 (MacBook Pro M1 Pro). Xcode 27.1 (27A9275) installé dans `/Applications/Xcode.app`. Swift 6.4 (CLT). Git 2.54.0. `gh` connecté au compte `MsieurPafi`. Commit de départ `134e02f`.
**Objectif :** Phase 0, étapes 1 à 3 (et préparer 4 à 6).

**Fait :**
- Étape 1 — relevé de l'environnement (versions ci-dessus).
- Étape 2 — clone de `https://github.com/MsieurPafi/AirBattery` dans `src/`. Remotes :
  - `origin` → le fork (push autorisé sur accord de Côme) ;
  - `upstream` → `lihaoyun6/AirBattery`, push `DISABLED` ;
  - `archive` → `../AirBattery.git`, push `DISABLED`, avec un refspec supplémentaire `+refs/pull/*/head:refs/remotes/archive/pr/*` : les têtes des PR archivées sont dans `archive/pr/<N>`. Seul `git fetch` touche le miroir, en lecture.
  - `origin/main`, `upstream/main` et `archive/main` pointent tous sur `134e02f`.
- Étape 3 — squelette de `docs/`. Décisions D-001 à D-005 consignées (bundle ID `io.github.msieurpafi`, schéma `airbattery-plus://`, validés par Côme le 2026-10-21). `.DS_Store` ajouté au `.gitignore` (`build/` y était déjà).

**Échecs :**
- `xcode-select -p` → `/Library/Developer/CommandLineTools` ; `xcodebuild -version` → `xcode-select: error: tool 'xcodebuild' requires Xcode, but active developer directory '/Library/Developer/CommandLineTools' is a command line tools instance`.
- Avec `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` : `xcodebuild -version` répond `Xcode 27.1`, mais toute autre commande → `You have not agreed to the Xcode license agreements. Please run 'sudo xcodebuild -license' from within a Terminal window to review and agree to the Xcode and Apple SDKs license.` (`-checkFirstLaunchStatus` → code 69).
  **Bloquant pour l'étape 4.** Nécessite `sudo` : à faire par Côme (voir Prochaine étape).

**Contournements :** aucun.
**Décisions :** D-001 à D-005.
**Testé sur appareil réel :** non.
**Pistes ouvertes :** —
**Prochaine étape :** Côme lance dans un terminal `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`, `sudo xcodebuild -license accept`, `sudo xcodebuild -runFirstLaunch`. Ensuite : build de référence de `main` (étape 4).

---

## 2026-10-21 (suite) — Phase 0 : build de référence, identité, Sparkle

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1 (27A9275), commit de départ `86106af`. Côme a lancé `sudo xcode-select -s …`, `sudo xcodebuild -license accept` et `sudo xcodebuild -runFirstLaunch` : `xcode-select -p` → `/Applications/Xcode.app/Contents/Developer`, `-checkFirstLaunchStatus` → 0. Le bloquant de l'entrée précédente est levé.
**Objectif :** Phase 0, étapes 4 à 6.

**Fait :**
- Étape 4 — build de référence de `main` tel quel. Trois erreurs, détaillées dans `COMPAT.md` § Build : signature (équipe de l'auteur, attendu), cible de déploiement 11.0 refusée par Xcode 27.1 (minimum 12.0), `import ServiceManagement` manquant. Avec `CODE_SIGNING_ALLOWED=NO MACOSX_DEPLOYMENT_TARGET=12.0` et l'import ajouté : **BUILD SUCCEEDED**.
- `774c380` (branche `fix/build-xcode27`) : `fix: add missing ServiceManagement import`.
- Étape 5 — `4737267` (branche `chore/fork-identity`) : bundle IDs `io.github.msieurpafi.*` dérivés d'un réglage `APP_ID_PREFIX`, schéma `airbattery-plus://`, constantes Swift dans `Shared/AppIdentifiers.swift` (D-006), `DEVELOPMENT_TEAM = PCH7VR8GPS` (« Come Bouquet (Personal Team) », gratuite). Vérifié dans le `.app` produit : `CFBundleIdentifier` des trois bundles = `io.github.msieurpafi.AirBattery`, `….AirBattery.widget`, `….AirBatteryHelper` ; `CFBundleURLSchemes` = `[airbattery-plus]`.
- Étape 6 — `994dca4` (branche `chore/disable-sparkle`) : `SUFeedURL` et `SUPublicEDKey` retirés, `SUEnableAutomaticChecks = NO`, updater jamais démarré, UI de mise à jour masquée (flag `updatesEnabled`). Vérifié : le `Info.plist` du `.app` n'a plus de `SUFeedURL`, et le binaire ne contient plus `raw.githubusercontent` ni `lihaoyun6`.
- Les trois branches sont fusionnées en fast-forward dans `main`. **Rien n'est poussé sur `origin`.**

**Échecs :**
- Premier essai sur le schéma d'URL : `plutil -replace CFBundleURLTypes.0.CFBundleURLSchemes.0 -string airbattery-plus` a **inséré** la valeur au lieu de remplacer l'ancienne (le `.app` déclarait `airbattery-plus` **et** `airbattery`). Corrigé avec `plutil -remove …CFBundleURLSchemes.1` avant le commit. À retenir : vérifier le résultat de `plutil -replace` sur un élément de tableau.
- Signature avec l'équipe personnelle non testée : `security find-identity -v -p codesigning` → `0 valid identities found`. Aucun certificat de développement dans le trousseau (W-002).

**Contournements :** W-001 (cible de déploiement en ligne de commande), W-002 (builds sans signature).
**Décisions :** D-006 (acceptée), D-007 (proposée : cible de déploiement 12.0, en attente de Côme).
**Testé sur appareil réel :** non. L'app n'a pas encore été lancée.
**Pistes ouvertes :**
- Un fichier `docs/Collé 21-10-2026 à 16.28.57.textClipping` (contenu : `sudo xcodebuild -license accept`) est apparu, sans doute glissé par erreur depuis le terminal. Non versionné, laissé en place : à supprimer par Côme.
- Warnings `switch must be exhaustive` dans les trois widgets : sûrement un nouveau cas de `WidgetFamily` dans le SDK 27.
- `kIOMasterPortDefault` déprécié (`Supports.swift:426`).
**Prochaine étape :** Côme valide D-007 et crée le certificat de développement ; ensuite, build signé, puis étape 7 (premier lancement, après avoir quitté l'AirBattery officielle), en vérifiant en particulier que le widget s'enregistre avec la signature gratuite.

---

## 2026-10-21 (suite 2) — Cible de déploiement 12.0 (D-007)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1 (27A9275), commit de départ `89d8521`.
**Objectif :** appliquer D-007, validée par Côme.

**Fait :**
- `138b433` (branche `build/deployment-target-12`, fusionnée en fast-forward dans `main`) : `MACOSX_DEPLOYMENT_TARGET` passé de 11.0 à 12.0, 10 occurrences dans `project.pbxproj`.
- Build `clean build` sans `MACOSX_DEPLOYMENT_TARGET` en ligne de commande, schémas `AirBattery` et `abt` : OK. `LSMinimumSystemVersion` = 12.0 pour l'app, le widget et le helper ; `vtool -show-build abt` → `minos 12.0`.
- W-001 retiré. Warnings inchangés (cf. `COMPAT.md`).

**Échecs :**
- Correction de l'entrée précédente et de W-001 : j'avais compté 8 occurrences de `MACOSX_DEPLOYMENT_TARGET`, il y en a 10 (2 au niveau projet + 8 dans les targets).
- Un `clean build` du schéma `abt` efface aussi les produits du schéma `AirBattery` (`-derivedDataPath` partagé) : refaire un `build` de l'app avant d'inspecter le `.app`.

**Contournements :** W-002 reste (builds sans signature).
**Décisions :** D-007 acceptée.
**Testé sur appareil réel :** non.
**Prochaine étape :** certificat de développement pour l'équipe `PCH7VR8GPS`, build signé, puis étape 7 (premier lancement).

---

## 2026-10-21 (suite 3) — Build signé avec l'équipe personnelle

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1 (27A9275), commit de départ `6cb684b`.
**Objectif :** lever W-002 (signature) et préparer l'étape 7.

**Fait :**
- Côme a créé le certificat « Apple Development » dans Xcode (Réglages › Comptes › Gérer les certificats). `security find-identity -v -p codesigning` → 1 identité valide, équipe `PCH7VR8GPS`.
- Build signé sans option particulière : OK, aucun profil de provisionnement requis. Détail des signatures et entitlements dans `COMPAT.md` § « Build signé ». W-002 retiré.
- PlugInKit a enregistré le widget du fork depuis `DerivedData` ; container sandboxé créé (vide).
- Binaires libimobiledevice embarqués : s'exécutent (`1.3.0-210-g73b6fd1`, ad hoc). Aucun appareil iOS branché.
- AirBattery officielle : app principale arrêtée ; seule son extension widget (`com.lihaoyun6.AirBattery.widget`, lancée par WidgetKit) tourne. Elle ne scanne pas le BLE.

**Échecs :**
- `security find-certificate -c "Apple Development"` renvoie d'abord un certificat **expiré** (`notAfter=Jul 12 14:08:21 2025`, même équipe) resté dans le trousseau. Sans effet sur la signature (`find-identity -v` ne liste que le valide), mais Côme peut le supprimer de Trousseaux d'accès s'il veut faire le ménage.

**Contournements :** aucun actif.
**Décisions :** —
**Testé sur appareil réel :** non (app pas encore lancée).
**Prochaine étape :** étape 7, premier lancement avec Côme (checklist donnée en session).

---

## 2026-10-21 (suite 4) — Étape 7 : premier lancement

**Contexte :** macOS 27.0.1 (26A434), build Debug signé (`PCH7VR8GPS`) @ `51cf3a0`. App officielle arrêtée (seule son extension widget tournait). Lancement : `open --stdout … --stderr … build/DerivedData/Build/Products/Debug/AirBattery.app`, logs capturés avec `/usr/bin/log stream` dans `build/logs/run-2026-10-21-1646.log`.
**Objectif :** Phase 0, étape 7 : vérifier source par source avec Côme.

**Fait (testé par Côme, sur ses appareils) :**
- Autorisations Bluetooth et réseau local demandées et accordées.
- Icône dans la barre des menus, batterie interne OK.
- AirPods Pro : écouteurs + boîtier OK.
- Réglages : la fenêtre s'ouvre, section « Update » absente.
- Widget du fork ajouté : affichage OK. Vérifié côté système : c'est bien `…/DerivedData/…/AirBatteryWidgetExtension.appex` (PID 11596) qui le sert. **Un widget WidgetKit fonctionne avec une signature d'Apple ID gratuit.**
- iPhone 17 en USB + Apple Watch associée : OK.
- Après 12 min : 0,4 % CPU, 114 Mo de mémoire résidente, aucun crash.

**Échecs :**
- Souris Logitech MX Anywhere 3 (BLE) absente. Diagnostic dans `COMPAT.md`, note 1.
- `abt` depuis le shell → `Operation not permitted` sur `data.json` (`COMPAT.md`, note 2).
- Côté outillage, deux pièges à retenir : `timeout` n'existe pas sur macOS (exit 127), et **sous zsh, `log` est une commande interne** qui masque `/usr/bin/log` (`log: too many arguments`, et un `log show` qui ne renvoie rien sans erreur). Toujours écrire `/usr/bin/log`.

**Découverte :** 4 crashs de l'app **officielle** 1.6.3 sur ce Mac entre le 14 et le 19/10, tous dans `AppDelegate.deviceIsConnected` (`samples/2026-10-21_26A434_official-1.6.3-crashes.md`). Ça confirme upstream #215/#206 sur macOS 27 et place la PR #216 en tête de la Phase 1.

**Contournements :** aucun.
**Décisions :** —
**Testé sur appareil réel :** oui, par Côme : Mac, AirPods Pro, iPhone 17, Apple Watch, souris MX Anywhere 3, widget.
**Pistes ouvertes :** souris BLE HID (`retrieveConnectedPeripherals`), accès de `abt` aux données, faute SwiftUI des cases vides du widget.
**Prochaine étape :** Phase 0 terminée. Phase 1 : intégrer la PR #216 (concurrence), en tenant compte des recouvrements avec #214 et la 1.6.4 communautaire.

**Ajout (2026-10-21, fin de session) :** avec l'accord de Côme, `main` poussé sur `origin` (`MsieurPafi/AirBattery`) : `134e02f..165f557`, fast-forward. Les branches de travail (`fix/build-xcode27`, `chore/fork-identity`, `chore/disable-sparkle`, `build/deployment-target-12`) restent locales ; elles sont entièrement contenues dans `main`.

---

## 2026-10-21 (suite 5) — Phase 1 : intégration de la PR #216 (concurrence)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, commit de départ `061f05b`, branche `fix/215-concurrency`.
**Objectif :** corriger le crash de `deviceIsConnected` (upstream #215/#206), observé 4 fois sur l'app officielle chez Côme.

**Fait :**
- `git fetch upstream pull/{216,214,210}/head:upstream-pr-N`. Lecture des diffs : #216 = 3 commits ; #214 ne touche pas à la concurrence.
- Sources de la 1.6.4/1.6.5 communautaire trouvées (`callieskye/Air-Battery`), remote `callie` en lecture seule. Comparaison dans D-008 et `UPSTREAM.md`.
- Cherry-pick de #216 (`7b06120`, `d4af77a`), un conflit résolu, libellé de file renommé (`59a054d`). Revue : pas d'interblocage possible (aucun appel externe sous `devicesLock`), la closure ne capture plus d'`IOBluetoothDevice`.
- Build signé OK. Fork relancé avec ce build (PID 13065) ; logs veille/réveil capturés dans `build/logs/run-*-pr216-sleepwake.log`.

**Échecs :** —
**Contournements :** —
**Décisions :** D-008.
**Testé sur appareil réel :** en cours (checklist veille/réveil donnée à Côme).
**Pistes ouvertes :** correctifs de callieskye à porter un par un (liste dans `UPSTREAM.md`).
**Prochaine étape :** si le test de Côme est concluant, fusionner `fix/215-concurrency` dans `main` ; ensuite, PR #214 (popups d'appairage), à valider avec Côme.

---

## 2026-10-21 (suite 6) — PR #216 fusionnée, évaluation de la PR #214

**Contexte :** macOS 27.0.1 (26A434), commit de départ `3aca53b`.

**Fait :**
- Retour de Côme : « l'app a l'air de tenir ». Vérifié de mon côté à 17:36 : fork (PID 13065) en vie depuis 30 min, 0 % CPU, 88 Mo ; au moins une veille capot fermé (`Clamshell Sleep` 17:29:33) et plusieurs réveils dans `build/logs/run-2026-10-21-1705-pr216-sleepwake.log` ; **aucun rapport de crash** (AirBattery, comptest, ideviceinfo, wificonnection) depuis le 21/10. Erreurs du fork limitées au bruit CoreBluetooth (`No name or address`, `handlePeerDisconnectionCompleted: <private> not found`).
- `fix/215-concurrency` fusionnée en fast-forward dans `main`.
- PR #214 : description et diff lus ; essai sur la branche `fix/89-ios-ble-allowlist` (cherry-pick `-x` de `3f2a6eb`, `781f750`, `ceaede7`, `c9f9505` → `814b1fe`, `58d6905`, `7f7eb03`, `8d2ee1c` ; `aa85210`, l'import, est sauté). Aucun conflit ; build OK dans `build/DerivedData-trial` (pour ne pas écraser l'app en cours d'exécution), sans nouveau warning. **Non fusionnée** : en attente de la décision de Côme.
- Réglages du fork (`defaults read io.github.msieurpafi.AirBattery`) : aucune des clés `ideviceOverBLE`, `readBLEDevice`, `readBTDevice`, `readBTHID` n'est définie, donc toutes à leur valeur par défaut. En particulier, la découverte d'iPhone par Bluetooth est **désactivée** : Côme n'est pas exposé aux popups d'appairage (#169/#158) avec le fork tel quel.

**Échecs :**
- La sortie standard de l'app, redirigée vers un fichier par `open --stdout`, reste vide : `print()` est mis en tampon complet quand stdout n'est pas un terminal, et ne se vide qu'à la sortie. On ne peut donc pas prouver que `deviceIsConnected` a tourné après les réveils. Piste : `os.Logger` (consigné dans `IDEAS.md`).

**Décisions :** —
**Testé sur appareil réel :** oui, veille/réveil par Côme (PR #216). Observation à poursuivre quelques jours.
**Prochaine étape :** décision de Côme sur #214.

---

## 2026-10-21 (suite 7) — PR #214 testée et fusionnée

**Contexte :** macOS 27.0.1 (26A434), commit de départ `93dd9d2`.

**Fait :**
- Côme avait activé « Discover iOS devices via Bluetooth » sur le build **sans** #214 (PID 13065, lancé à 17:05), sans trouver le bouton « Manage ». Normal : vérifié avec `ps` (chemin `build/DerivedData`) et `defaults read io.github.msieurpafi.AirBattery ideviceOverBLE` → `1`. Bascule immédiate sur le build d'essai `build/DerivedData-trial` (PID 15963).
- Test de Côme : « Manage » › « Pair… » sur son iPhone : OK, l'iPhone remonte. La Watch apparaît dans « Nearby Apple Devices » ; « Pair… » dessus affiche le message de refus prévu (seuls iPhone/iPad sont supportés).
- `fix/89-ios-ble-allowlist` rebasée sur `main` (seulement des commits de doc entre-temps), puis fast-forward. Rebuild dans `build/DerivedData`, relance (PID 16543) : l'autorisation persiste (`authorizedIOSBLEDevices` = 1 entrée « iPhone »).
- `build/DerivedData-trial` supprimé ; `pluginkit` ne liste plus qu'un seul widget du fork.

**Échecs :** —
**Décisions :** D-009.
**Testé sur appareil réel :** oui, par Côme (iPhone 17, Apple Watch).
**Pistes ouvertes :** traduire les nouveaux textes en français (avec #170).
**Prochaine étape :** PR #210 (Wi-Fi privée d'iOS, `syncmac`) : recompiler `wificonnection` depuis les sources plutôt qu'intégrer le binaire de la PR.

---

## 2026-10-21 (suite 8) — Nouveau flux Git, évaluation de la PR #210

**Contexte :** macOS 27.0.1 (26A434), `main` @ `ecf31cb` (poussé).

**Fait :**
- Côme revient sur l'autorisation de pousser `main` : désormais une branche par gros sujet, poussée librement sur `origin`, avec une PR sur son fork qu'il fusionne lui-même (D-010, règle ajoutée dans `CLAUDE.md` § Git).
- PR #210 (`syncmac` pour `wificonnection`) lue : description, `wificonnection.c`, appel ajouté dans `IDeviceBattery.writeBatteryInfo`.
- **Côme est-il concerné ?** Mesures en lecture seule, iPhone débranché :
  - `idevice_id -l` → rien en USB ; `idevice_id -n` → **1 appareil joignable en Wi-Fi**.
  - `log show --last 2h --predicate 'process == "usbmuxd" AND eventMessage CONTAINS "Ignoring"'` : seulement des `already attached as N-fe80::… Ignoring bonjour add event` (l'appareil est **déjà** rattaché) ; **0** message `Pariable=false`, le symptôme décrit par la PR. Une seule adresse MAC annoncée.
  - Conclusion : sur son réseau domestique, le rattachement Wi-Fi fonctionne. Le cas de la PR se produirait sur un autre réseau Wi-Fi (l'adresse privée « fixe » d'iOS est différente pour chaque réseau), et ne serait corrigé qu'au prochain branchement USB.
- Recompilation de `wificonnection` : le dépôt n'embarque **aucun en-tête** (`AirBattery/libimobiledevice/` = `COPYING`, `bin/`, `lib/`). `otool -L bin/wificonnection` : liée à `libimobiledevice-1.0.6`, `libimobiledevice-glue-1.0.0`, `libusbmuxd-2.0.6`, `libplist-2.0.4`, `libssl.3`, `libcrypto.3` via `@executable_path/../lib/`. Les binaires s'identifient comme `1.3.0-210-g73b6fd1`. Il faut donc récupérer les en-têtes de ces bibliothèques, à des commits compatibles.

**Avis sur #210 (donné à Côme) :** diagnostic solide, code propre et idempotent. Mais il réécrit le *pair record* système (partagé avec Finder/Xcode) sans garder l'adresse d'origine, et il lance un processus de plus à **chaque** sondage USB. À reprendre avec trois améliorations : garder l'ancienne valeur, n'appeler `syncmac` qu'une fois par branchement USB, recompiler depuis les sources (script dans `scripts/`). Priorité moyenne, puisque Côme n'est pas touché chez lui.

**Décisions :** D-010.
**Testé sur appareil réel :** non (mesures passives seulement).
**Prochaine étape :** choix de Côme entre #210 (avec ces améliorations) et la souris MX Anywhere 3 (bug qu'il constate lui-même).

---

## 2026-10-21 (suite 9) — Batterie de la souris Logitech MX Anywhere 3 (BLE)

**Contexte :** macOS 27.0.1 (26A434), branche `fix/ble-hid-battery` depuis `main` @ `ecf31cb`.
**Objectif :** afficher la batterie de la souris de Côme (BLE HID, `0x046D:0xB025`), absente jusqu'ici (COMPAT note 1).

**Fait :**
- `BLEBattery.readConnectedPeripherals()`, appelée à chaque `scan()` : `retrieveConnectedPeripherals(withServices: [180F])`, puis `connect` (première fois) ou `readValue(2A19)` (connexion logique déjà ouverte). Le traitement existant de `2A19` crée l'appareil, avec le type `Mouse` tiré de `system_profiler`.
- Test de Côme : la MX Anywhere 3 apparaît, avec l'icône souris et **le même pourcentage** que Réglages › Bluetooth ; aucun popup ; aucun appareil disparu.
- **Coût mesuré** (fork PID 18254, réglages par défaut, intervalle 1 min), via `log show` sur `bluetoothd`, session `AirBattery-central-18254`, sur 2 min en régime établi :
  - 4 `RetrieveConnectedPeripheralsWithServices` : l'ajout, 1 appel par cycle de 29 s, un simple message XPC ;
  - la souris n'est **pas** reconnectée à chaque fois : seulement une lecture `2A19` (1 octet) par minute au plus. Les 4 `ConnectPeripheral` / `CancelPeripheralConnection` observés sont ceux de l'iPhone autorisé (PR #214), vérifiés dans les journaux `bluetoothd` (`peerType iPhone`) ;
  - processus entier : 2,60 s de CPU en 4 min 11 s, démarrage compris (~1 %).
- Constat au passage : le gros de l'activité Bluetooth vient du scan BLE actif existant (4 scans + 168 `RetrieveAddressForPeripheral` en 2 min). Consigné dans `IDEAS.md` (piste #178/#207).

**Échecs :** —
**Testé sur appareil réel :** oui, par Côme (MX Anywhere 3).
**Prochaine étape :** PR sur le fork, à faire relire par Côme.

---

## 2026-10-21 (suite 10) — `abt` débloqué ; pense-bête UI

**Contexte :** macOS 27.0.1 (26A434), branche `fix/abt-data-access` depuis `main` @ `0dcb797`.

**Fait :**
- Pense-bête dans `IDEAS.md` : « soucis d'UI signalés par Côme », sans détail pour l'instant, à sa demande.
- Cause du blocage d'`abt` (COMPAT note 2) : `abt` lisait `data.json` et `NearcastData/` dans le container sandboxé du widget (`~/Library/Containers/io.github.msieurpafi.AirBattery.widget/…`), protégé contre les processus lancés depuis un terminal depuis macOS 14.
- Correctif : `AirBatteryModel.exportForTools()`, appelée par `writeData()` dans l'app principale seulement. Elle écrit `data.json` et `nearcast.json` dans `~/Library/Application Support/io.github.msieurpafi.AirBattery/`, et `abt` lit là. Les écritures sont devenues atomiques (`.atomic`).
- Vérifié depuis le shell de Claude Code, qui était refusé avant : `abt` → tableau avec 3 appareils (Mac 100 % +, MX Anywhere 3 85 % -, iPhone 95 % -) ; `abt --csv` OK ; `abt --nearcast --json` OK (`nearcast.json` = `[]`, aucun Mac Nearcast).

**Échecs :** —
**Testé sur appareil réel :** sur le Mac de Côme, depuis un shell, par Claude. Pas encore depuis le Terminal de Côme.
**Prochaine étape :** PR sur le fork.

---

## 2026-10-21 (suite 11) — Alléger le scan Bluetooth ; `EXC_GUARD` (#207) corrigé

**Contexte :** macOS 27.0.1 (26A434), branche `perf/ble-scan` depuis `main` @ `58d83d6`.
**Objectif :** réduire l'activité Bluetooth d'AirBattery, en mesurant avant et après.

**Mesures avant** (fork PID 21379, réglages par défaut + iPhone autorisé en BLE), via `log show` sur `bluetoothd` :
- scan actif : 15 s au démarrage, puis **5,25 s toutes les 29 s** (≈ 18 %) ;
- `CBMsgIdRetrieveAddressForPeripheral` : rafales de 12 **toutes les 24 s**, sans lien avec le scan. Elles viennent du minuteur `widgetDataTimer` (`system_profiler` + `MagicBattery.scanDevices()` → `IOBluetoothDevice.pairedDevices()` + `addressString`) ;
- `system_profiler SPBluetoothDataType -json` : 0,07 s réel, ~0,03 s CPU par appel, donc négligeable ;
- **`EXC_GUARD` : 1 193 lignes noyau mentionnant AirBattery en 10 min**, par paires, une fois par seconde (`type=0x1 flavor=0x200`, port Mach, nom invalide). C'est upstream #207, reproduit ici.

**Fait :**
- `0b75d57` : cause de #207 trouvée et confirmée par un binaire de test isolé (voir COMPAT note 4). `InternalFinder.close()` appelait `IOServiceClose()` sur un service jamais ouvert ; l'appel est supprimé. Après : **0** `EXC_GUARD` en 2 min puis en 5 min. Batterie du Mac toujours correcte (`abt` : 100 %, en charge).
- `eaf2b92` : plus de scan si aucune des options AirPods/BT, iOS par BLE et BLE générique n'est active.
- `87b86c6` (D-011) : un scan par intervalle de rafraîchissement. Mesuré : scans à 18:31:07 (15,7 s, démarrage), puis 18:32:07, 18:33:07, 18:34:07, 18:35:07, de 5,0 à 5,25 s chacun, soit **≈ 9 %**. Souris, iPhone et Watch relus à chaque scan (`abt --json` : `update` ≤ 1 min).
- Test de Côme : AirPods invisibles boîtier fermé (déjà le cas avant), **visibles en 45–60 s à l'ouverture**, stables en utilisation.

**Échecs / corrections :**
- **Correction d'une affirmation faite à Côme** : j'avais dit que les AirPods connectés au Mac étaient lus via `system_profiler`, sans le scan. C'est faux : `MagicBattery.getAirpods()` existe mais n'est plus appelé depuis le commit upstream `5991915` (2024). Les AirPods dépendent uniquement du scan BLE. Corrigé auprès de Côme avant sa décision finale.
- Mesure de `system_profiler` : ma première commande redirigeait mal la sortie (`2>&1 >/dev/null`) et a affiché le JSON complet (adresses MAC, numéros de série) dans la session. Rien n'a été écrit dans le dépôt.

**Décisions :** D-011.
**Testé sur appareil réel :** oui, par Côme (AirPods Pro) ; mesures par Claude.
**Prochaine étape :** PR sur le fork.

---

## 2026-10-21 (suite 12) — Interface Liquid Glass

**Contexte :** macOS 27.0.1 (26A434), branche `ui/liquid-glass` depuis `main` @ `21aa862`.
**Objectif :** soucis d'UI signalés par Côme : « ce n'est pas du Liquid Glass », coins mal arrondis.

**Fait :**
- Lecture du code : le menu est un `NSPopover` système (`togglePopover`, ancre masquée par `shouldHideAnchor`) qui contient la vue SwiftUI `popover`. La liste est entourée d'un cadre gris à coins de 4 pt, les lignes ont des coins de 2,9 pt. Pas d'option de compatibilité de design ; `DTSDKName` = `macosx27.0`.
- PR upstream #200 lue : non reprise (UPSTREAM.md, D-012).
- SDK 27 : `ConcentricRectangle`, `containerShape`, `glassEffect` et `GlassEffectContainer` sont disponibles (macOS 26+). Finalement non utilisés : un rayon mesuré suffit et reste lisible.
- Itérations sur captures de Côme, mesurées en recadrant/agrandissant avec `sips` (Retina ×2) :
  1. rayon du popover ≈ 18 pt ; liste en retrait de 5,5 pt → carte remplie à 13 pt de rayon, lignes à 12 pt (`68c4b83`) ;
  2. capture au-dessus d'un fond coloré : le popover **est** en Liquid Glass (fond flouté visible) ; boutons à 4,5/7,5 pt du bord, donc dans la courbe → recentrés sur l'arc (≈ 18 pt des bords), marge du bas égalisée ;
  3. comparaison avec BetterDisplay et Parcel : écart barre des menus → popover de 9,5 pt chez nous contre 2,5–3 pt chez eux → popover remonté de 7 pt sur macOS 26+ (`8604193`).
- Côme valide le rendu, et préfère ne pas reprendre les autres écarts relevés (icônes, taille du texte, séparateurs, carte), consignés dans `IDEAS.md`.

**Échecs :** —
**Décisions :** D-012.
**Testé sur appareil réel :** oui, par Côme (captures, mode clair et sombre).
**Pistes ouvertes :** fenêtre « Dock » (`fromDock`) et alertes (`BatteryAlertView`) pas revues ; décalage de 7 pt non vérifié sur une barre de 24 pt.
**Prochaine étape :** PR sur le fork, fusion demandée par Côme.

---

## 2026-10-21 (suite 13) — Release 1.7.0 (pre-release)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, branche `release/1.7.0` depuis `main` @ `5c166c4`.
**Objectif :** première release du fork, demandée par Côme.

**Fait :**
- Configuration Release vérifiée : compile, binaire universel (`x86_64 arm64`), signé `PCH7VR8GPS`, hardened runtime, sans `SUFeedURL`.
- Choix de Côme (D-013) : 1.7.0, DMG, pre-release, `AirBattery Plus.app`.
- `d9cb557` : `MARKETING_VERSION` 1.6.3 → 1.7.0, `CURRENT_PROJECT_VERSION` 163 → 170 (app et widget ; le helper garde sa propre version).
- `900e8f5` : encart « fork » dans le README (AGPL, lien vers l'original, macOS 12+, téléchargements depuis le fork) et `CHANGELOG.md` en anglais, avec crédits aux PR upstream #216 (son auteur), #214 (Moyuin-aka), #161, #162, #163, #177. `9925e69` : mention du nom de fichier.
- Build Release propre (`clean build`, `build/DerivedData-release`). DMG avec `hdiutil create -format UDZO` (app + raccourci Applications), vérifié avec `hdiutil verify` et monté pour un `codesign --verify --deep --strict`. SHA-256 `980cea67bdefff8a73a0766134d88b346041b4950d34f90a663219a21007f45e`.
- Premier DMG refait : l'app s'appelait `AirBattery.app` et aurait écrasé l'officielle dans Applications.
- Test de Côme : installation depuis le DMG dans Applications, menu, widget et version 1.7.0 OK.
- Tag annoté `v1.7.0` sur `9925e69`, poussé. Pre-release publiée : https://github.com/MsieurPafi/AirBattery/releases/tag/v1.7.0 (DMG + `.sha256`). DMG retéléchargé avec `gh release download` : même SHA-256.

**Échecs :** —
**Décisions :** D-013.
**Testé sur appareil réel :** oui, par Côme (DMG installé dans Applications). Gatekeeper non testé sur un DMG *téléchargé* (pas de quarantaine sur un fichier créé localement).
**Pistes ouvertes :** la copie de développement (`build/DerivedData`) et l'app installée ont le même bundle ID ; ne lancer que l'une des deux.
**Prochaine étape :** correctifs de la 1.6.5 de callieskye.

---

## 2026-10-21 (suite 14) — Correctifs de callieskye : inventaire et lot 1 (robustesse)

**Contexte :** macOS 27.0.1 (26A434), branche `port/callie-1-robustness` depuis `main` @ `8379500`.
**Objectif :** inventorier la 1.6.5 de callieskye, puis porter les correctifs par lots (validé par Côme).

**Fait :**
- Inventaire complet dans `UPSTREAM.md` (diff `134e02f..callie/main`, 24 fichiers, +2 230/−557). Affirmations vérifiées sur le Mac de Côme : #80 sans objet (clé déjà présente), `grep "\d"` fonctionne sur macOS 27, `MaxCapacity` = 100 dans `AppleSmartBattery` (un pourcentage), `CycleCount` = 301 au premier niveau.
- Lot 1 :
  - `6ea85bb` : `IDeviceBattery.parseBattery()`, plus de `Int(…)!` / `Bool(…)!` / `.first!` ; `comptest` limité à 15 s. Testé isolément (code extrait du fichier) : format documenté → `95% charging=false` ; champ manquant, valeur non numérique, sortie vide → `nil` ; espaces tolérés ; 140 → 100. L'iPhone n'était pas joignable en Wi-Fi à ce moment-là (`idevice_id -n` vide) : pas d'échantillon réel.
  - `f64e3bc` : plus de force-casts dans `BTDBattery` (lignes de `logReader.sh`) ni dans `MagicBattery` (system_profiler, IORegistry) ; garde « fabricant Apple » dans `getAirpods()` (#106).
  - `7dd363b` : niveaux AirPods bornés à 100 (#76).
- Build Debug OK, sans nouveau warning.

**Échecs :** —
**Testé sur appareil réel :** non. Lot sans changement de comportement visible ; testé par analyse statique et tests isolés.
**Prochaine étape :** lot 2 (rafraîchissement).

---

## 2026-10-21 (suite 15) — Lots 2 à 4 de callieskye : rafraîchissement, batterie du Mac, Bluetooth

**Contexte :** macOS 27.0.1 (26A434), branches empilées `port/callie-2-refresh` → `port/callie-3-mac-battery` → `port/callie-4-bluetooth` (sur `port/callie-1-robustness`).

**Vérifications avant de porter (sur le Mac de Côme) :**
- #91 : avec l'app installée (1.7.0), menu fermé, relevés `abt --json` toutes les 75 s : Watch 76 → 82 → 83 %, `update` 0 à −1 min. La vue `MultiBatteryView` (Dock) fait bien tourner ses minuteurs sans icône dans le Dock : #91 **non reproduit**. Par contre, `IDeviceBattery.scanDevices()` y était appelé toutes les 5 s (`dockTimer`), sans limitation propre.
- #78 : `return` au lieu de `continue` confirmé dans `batteryAlert()`.
- Lots 3 et 4 : registre de la batterie, logs `bluetoothd` (12 h) et format `CBPowerSource` relevés (COMPAT.md notes 5 et 6, UPSTREAM.md).

**Fait :**
- Lot 2 : `b7757d0` (minuteur de 15 s pour les appareils iOS), `d069d4e` (#78).
- Lot 3 : `020bf44` (pourcentage via `IOPowerSources`).
- Lot 4 : `2d29f99` (#132/#178), `985e256` (#172).
- Non repris, avec preuves : Bose/#91 partie BT, #137, santé/cycles (#152). Voir UPSTREAM.md.

**Test groupé** (Côme a autorisé l'arrêt de son app installée ; build Debug PID 35965) :
- Rafraîchissement menu fermé (`abt --json` à 19:56:45, 19:57:56, 19:59:07) : iPhone, souris, AirPods à jour ; Watch 89 → 91 % (en charge). Mac 100 %, comme `pmset -g batt`. Aucune erreur ou faute de l'app.
- Comptage des lancements de `idevice_id` par échantillonnage `ps` (4/s) : **non concluant**, les processus sont trop brefs pour être vus. Le passage de 5 s à 15 s repose sur le code.
- `comptest` a planté pendant le test (COMPAT note 5) sans effet sur l'app.
- BLE générique (Côme a coché « Discover more BLE devices ») : journaux `bluetoothd` sur 4 min. 6 périphériques connectés à 20:00:36, **déconnectés à 20:00:44** ; aucun n'est recontacté aux scans de 20:01, 20:02 et 20:03 ; 3 nouveaux à 20:02:37, déconnectés 8 s plus tard. Seul l'iPhone autorisé (#214) se reconnecte chaque minute. Aucune demande d'appairage (seulement des `RetrievePairedPeersWithOptions`). Aucun de ces périphériques n'exposait de batterie.

**Échecs :** comptage des processus par `ps`, non concluant (voir ci-dessus).
**Testé sur appareil réel :** oui (Côme + mesures de Claude).
**Prochaine étape :** PR des lots 2 à 4 ; lot 5 (icônes et interface).

---

## 2026-10-21 (suite 16) — Lots 1-4 fusionnés ; lot 5 de callieskye (icônes et interface)

**Contexte :** macOS 27.0.1 (26A434). PR #9 → #12 fusionnées dans l'ordre par Claude, avec l'accord de Côme (bases de #10 à #12 repointées sur `main` avant fusion) : `main` @ `c2c8869`. Branche `port/callie-5-icons-ui`.

**Fait :**
- `d17f054` : icônes AirPods 4 ANC (#166, « 201B » → « 201b »), AirPods Max (#204/#205, nom contenant « airpods max »), MacBook Neo (#195, type `macbookneo` + `Mac17,5`).
- `6db2a6a` : survol de la liste Nearcast (#159).
- `27f28da` : icône d'un appareil épinglé mise à jour quand elle change (cache `pinnedIcons`, vidé au désépinglage) ; `autosaveName` stable pour l'icône principale et les épinglées (#182).
- Non repris : icône Pro par défaut, Siri Remote (image manquante), texte de survol (UPSTREAM.md).
- Test : Côme épingle la MX Anywhere 3 et la déplace (⌘-glisser) ; après relance, icône principale et épinglée **restées en place**. Découverte : Thaw identifiait l'icône épinglée par son texte « 85% » (COMPAT note 7).

**Échecs :** —
**Testé sur appareil réel :** oui (épinglage, position). Icônes AirPods 4/Max et MacBook Neo non testables (matériel absent).
**État laissé :** build Debug en cours d'exécution à la place de l'app installée (1.7.0) ; option « Discover more BLE devices » encore activée depuis le test du lot 4 (réglage partagé avec l'app installée).
**Prochaine étape :** PR du lot 5 ; choix des fonctions par Côme.

---

## 2026-10-21 (suite 17) — Release 1.7.1 (pre-release)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, branche `release/1.7.1` depuis `main` @ `911c3bd` (lots 1 à 5 de callieskye).

**Fait :**
- `01fa83e` : version 1.7.1 (171), section 1.7.1 du `CHANGELOG.md`.
- Build Release propre ; vérifié : 1.7.1 (171), universel, signé `PCH7VR8GPS`, pas de `SUFeedURL`, `codesign --verify --deep --strict` OK (dans `build/` et dans le DMG monté).
- DMG `AirBattery-Plus-1.7.1.dmg` (même procédure que 1.7.0, D-013), SHA-256 `dd0a614b42dc924dbcf1d48e366c2e3756ef77f86a34d38ef2aaacfc4f51654c`.
- Test de Côme : la 1.7.1 remplace la 1.7.0 dans Applications ; menu, widget et version 1.7.1 OK.
- Tag annoté `v1.7.1` sur `01fa83e`, poussé. Pre-release publiée : https://github.com/MsieurPafi/AirBattery/releases/tag/v1.7.1 (notes reprises du changelog, numéros upstream en police de code). DMG retéléchargé : même SHA-256.

**Échecs :** —
**Décisions :** — (procédure D-013)
**Testé sur appareil réel :** oui, par Côme.
**Note :** la bascule du mode économie d'énergie de callieskye (#117/#129) passe par `pmset -a lowpowermode`, qui exige les droits administrateur ; elle est déconseillée à Côme (refus silencieux sans privilèges).
**Prochaine étape :** première fonction choisie par Côme : tri de la liste par batterie (#56, #188).

---

## 2026-10-21 (suite 18) — Tri des appareils, nom affiché « AirBattery Plus »

**Contexte :** macOS 27.0.1 (26A434). Branches `feat/sort-devices` et `feat/display-name`, toutes deux depuis `main` @ `4349726`.

**Fait :**
- Vérification de début de session : aucun crash d'AirBattery ; **3 crashs de `comptest`** aujourd'hui (19:56, 20:06, 20:37), même pile qu'en COMPAT note 5. C'est plus fréquent que « une fois par jour » (#198), pendant des tests qui relançaient souvent le scan.
- **Tri** (`63fdc33`, choisi par Côme ; réglage dans Réglages › Menu Bar & Dock, appliqué au menu, au Dock et au widget) : `AirBatteryModel.sortForDisplay()`. Testé : les 4 ordres via `abt --csv` (qui lit le fichier écrit par `writeData()`, donc le tri du widget) ; regroupements testés isolément sur le code extrait (Watch avec iPhone, écouteurs avec boîtier, périphériques du Mac triés à part, parent absent, sans batterie en dernier). Côme : « le tri fonctionne bien ». Il a signalé « iPhone avant MacBook » comme un problème de casse : c'est en fait l'ordre alphabétique correct (I < M), et la preuve que le tri ignore la casse (`localizedStandardCompare`).
- Incident de test : `pkill -TERM -f "A\|B"` n'a rien arrêté (`pkill` lit `\|` comme un « | » littéral). La version de test tournait donc depuis 20:33, et son icône était sans doute masquée par Thaw ; en lançant la 1.7.1, Côme a réactivé l'instance déjà ouverte (même bundle ID). Échantillon `sample` : fil principal au repos, pas de blocage.
- **Widget « qui ouvre l'autre app »** : `pluginkit` → seulement deux widgets, `com.lihaoyun6.AirBattery.widget` (officielle) et `io.github.msieurpafi.AirBattery.widget` (1.7.1 dans Applications). Les deux apps ont `CFBundleName` = « AirBattery », sans nom d'affichage, et la galerie montre deux « AirBattery » identiques. Ce n'était pas une erreur de Côme.
- **Nom affiché** (`1352a0f`, D-014).

**Échecs :** ajout de `CFBundleName` dans `AirBattery/Info.plist` → sans effet (valeur générée depuis `PRODUCT_NAME` prioritaire), retiré.
**Testé sur appareil réel :** tri oui (Côme) ; nom affiché à vérifier dans la galerie une fois installé dans Applications (la galerie suit la copie enregistrée par PlugInKit, ici `/Applications/AirBattery Plus.app`).
**Prochaine étape :** fusion des deux PR, puis 1.7.2 (DMG testé par Côme avant publication).

---

## 2026-10-21 (suite 19) — Release 1.7.2 : tri des appareils et nom « AirBattery Plus »

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1. PR #15 (tri) et #16 (nom affiché) fusionnées par Claude avec l'accord de Côme (`main` @ `96f35b9`). Branche `release/1.7.2`.

**Fait :**
- `9ad27ee` : version 1.7.2 (172) et changelog.
- Premier DMG : la galerie montrait toujours deux « AirBattery ». LaunchServices nommait pourtant le fork « AirBattery Plus » (nom d'affichage et nom de fichier). Diagnostic : la galerie lit `CFBundleName`. Essais sans effet : clé `CFBundleName` dans `Info.plist` (écrasée par la valeur générée), réglage `INFOPLIST_KEY_CFBundleName` (ignoré).
- `58d70e4` (D-015) : `PRODUCT_NAME = "AirBattery Plus"` pour la cible app, `PRODUCT_MODULE_NAME = AirBattery`. Vérifié dans le binaire : classes AppleScript `_TtC10AirBattery7listAll`… inchangées.
- Deuxième DMG : le widget du fork **disparaît** de la galerie. Cause : PlugInKit avait choisi l'extension de la copie de **compilation** (`build/DerivedData-release/…/AirBattery Plus.app`, enregistrée au build) ; NotificationCenter journalise alors « Remove widgets belonging to extension … from storage ». Correctif : `pluginkit -r` + `lsregister -u` sur les copies de `build/`, `pluginkit -a` + `lsregister -f` sur `/Applications/AirBattery Plus.app`, suppression de `build/DerivedData-release` et de `build/dist/stage`. Le widget revient, avec la description « … from AirBattery Plus ».
- Barre latérale encore sur « AirBattery » : nom gardé en mémoire par NotificationCenter (lancé à 14:47). `killall NotificationCenter` avec l'accord de Côme → relancé automatiquement → « **AirBattery Plus** » affiché (confirmé par Côme).
- Tag `v1.7.2` sur `80b4142` (le DMG vient de `58d70e4` ; seule la doc diffère). Pre-release publiée : https://github.com/MsieurPafi/AirBattery/releases/tag/v1.7.2. SHA-256 `bbdc35ce41687a19265e5d1ff4d118ac0e38f285c7cd99b41bd01ac61b56d91d`, identique après retéléchargement. Les notes conseillent de se déconnecter si la galerie garde l'ancien nom.

**Échecs :** voir ci-dessus (deux tentatives sur `CFBundleName`, puis l'extension choisie dans la copie de build).
**À retenir :** une copie compilée dans `build/` (Debug ou Release) est enregistrée par LaunchServices et PlugInKit, et peut **prendre la place** de l'app installée pour le widget. Après un build Release, la désenregistrer ou supprimer le dossier ; ne pas laisser traîner de `build/dist/stage`.
**Testé sur appareil réel :** oui, par Côme (galerie, widget, tri).
**Prochaine étape :** autres fonctions de callieskye au choix de Côme ; reste de la tâche identité ; mises à jour GitHub / CI.

---

## 2026-10-21/22 (suite 20) — libimobiledevice recompilée ; cause de #198

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1. Branche `compat/libimobiledevice-rebuild` depuis `main` @ `a38f75a`.

**Fait :**
- `bd6e331` : fonctions restantes de callieskye marquées « non retenues » (décision de Côme).
- État des lieux : outils présents (clang, make, perl, pkg-config, Homebrew ; **pas** d'autoconf/automake). Binaires de 2024 : `1.3.0-210-g73b6fd1`, OpenSSL 3.2.1, `minos 14.0`.
- `comptest` : le gist de nikias ne correspond **pas** au binaire de 2024 (qui affichait l'UDID complet de la montre et lisait `DeviceName`, d'après `strings`). Copie adaptée dans `scripts/libimobiledevice/comptest.c`, origine en en-tête.
- Script `scripts/build-libimobiledevice.sh`. Échecs successifs, chacun corrigé :
  1. `configure: error: Package requirements (libtatsu-1.0 >= 1.0.3) were not met` → libtatsu 1.0.5 ajoutée (signalé à Côme).
  2. `Package requirements (libcurl >= 7.0) were not met` : variables passées en environnement sans effet → passées en arguments de `configure` (libcurl du SDK).
  3. `wificonnection.c:96:33: error: use of undeclared identifier 'PACKAGE_VERSION'` → `-DPACKAGE_VERSION='"1.4.0"'`.
  4. `libcrypto` contenait le chemin du dossier de build (`…/prefix-arm64/ssl/…`) → OpenSSL compilé pour un préfixe neutre `/usr/local/airbattery-openssl` puis installé via `DESTDIR`.
- Résultat (`3cb0e62`) : 5 outils + 6 bibliothèques universels, `minos 12.0`, dépendances en `@executable_path/../lib/`, signés ad hoc, aucun chemin personnel, licences et `VERSIONS.txt` livrés.
- Test : iPhone et Watch relus **en Wi-Fi** avec les nouveaux outils.
- 12:48 et 12:52 : crash du **nouveau** `comptest` (SIGABRT dans `idevice_free`). Lecture du source : `idevice_t device;` non initialisé + résultat de `idevice_new_with_options` ignoré, alors que la fonction ne remplit pas `device` en cas d'échec (vérifié dans `src/idevice.c` de 1.4.0). **Cause de #198.** Corrigé dans `5b4cf12`.
- Côme : demande « autoriser AirBattery Plus à rechercher des appareils sur les réseaux locaux » au réveil → cause : autorisation liée à l'UUID de l'exécutable (`nehelper`), qui change à chaque compilation (COMPAT note 8).
- Test USB (Côme, 13:09) : iPhone relu et passé en « en charge » pendant le branchement ; Watch à jour ; aucun crash de `comptest` depuis 13:06.

**Échecs :** voir les 4 étapes de compilation ci-dessus. L'échantillonnage `ps` (0,1 s) ne capte pas les outils, trop brefs.
**Décisions :** D-016.
**Testé sur appareil réel :** oui, par Côme (iPhone 17 en Wi-Fi et USB, Apple Watch).
**Pistes ouvertes :** surveiller les crashs de `comptest` sur plusieurs jours ; mentionner l'autorisation réseau local dans les notes de version.
**Prochaine étape :** PR, puis release 1.7.3.

---

## 2026-10-22 (suite 21) — Release 1.7.3 (pre-release)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1. PR #18 fusionnée avec l'accord de Côme (`main` @ `0c7df16`). Branche `release/1.7.3`.

**Fait :**
- `d62d71b` : version 1.7.3 (173) et changelog (correctif `comptest`/#198, outils recompilés, note sur l'autorisation réseau local redemandée à chaque mise à jour).
- Build Release propre : 1.7.3 (173), `CFBundleName` « AirBattery Plus », pas de `SUFeedURL`, `codesign --verify --deep --strict` OK, `ideviceinfo 1.4.0`, 7 fichiers de licence embarqués.
- DMG construit depuis un dossier temporaire du scratchpad (plus de `build/dist/stage`), puis copies de build désenregistrées (`pluginkit -r`, `lsregister -u`) et `build/DerivedData-release` supprimé **avant** l'installation par Côme : un seul widget du fork enregistré (`/Applications`).
- Test de Côme : 1.7.3 installée, version 1.7.3, iPhone, Watch et widget OK.
- Tag `v1.7.3` sur `d62d71b` (commit compilé). Pre-release publiée : https://github.com/MsieurPafi/AirBattery/releases/tag/v1.7.3. SHA-256 `bdc98bbf1d10b1573f6be4acedafb21c2809666ee35a34ae5c229b3ee033790a`, identique après retéléchargement.
- Crashs : aucun nouveau rapport `comptest` depuis le correctif (derniers : 12:48 et 12:52, avant `5b4cf12`).

**Échecs :** —
**Testé sur appareil réel :** oui, par Côme.
**Prochaine étape :** surveiller `comptest` sur plusieurs jours ; reste de la tâche identité (README, crédits, textes d'aide dont `NSLocalNetworkUsageDescription`) ; mises à jour GitHub / CI.

---

## 2026-10-23 — Relevé des logs, icône de l'iPhone Duo

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `b13b907`. Branche `feat/iphone-duo-icon`.

**Fait :**
- Crashs : **aucun rapport** depuis le correctif de `comptest` (`5b4cf12`) ; derniers rapports le 2026-10-22 à 12:48 et 12:52, avant le correctif. 1.7.3 lancée depuis ~21 h, RSS ~89 Mo, 0 `EXC_GUARD`.
- Bruit dans les logs sur 24 h (non investigué) : 897 `Cannot create IOBluetoothDevice`, 149 « No name or address », 145 `handlePeerDisconnectionCompleted`, 58 CoreBluetooth « API MISUSE … can only accept this command while in the powered on state », 25 messages AppKit.
- Nouvel iPhone de Côme : **iPhone Duo**, modèle `iPhone19,4`, vu comme type « iPhone » avec l'icône générique. Pas de symbole Duo dans le catalogue SF Symbols de macOS 27.
- Icône `iphone.duo` dessinée d'après l'icône officielle envoyée par Côme (celle qu'affiche l'iPhone) : format presque carré, petits rayons côté charnière (gauche), grands rayons à droite, caméra en haut à droite, barre en bas. Même style que `iphone.svg` (gabarit, contour 0,85, écran 0,2125). Générée par un petit script (courbes de Bézier, pas d'arcs SVG).
- `getDeviceIcon` : `iPhone19,4` → `iphone.duo`. Build OK, image présente dans `Assets.car`. Copie de build désenregistrée (`pluginkit -r`, `lsregister -u`) ; seul le widget de `/Applications` reste enregistré.

**Échecs :** —
**Testé sur appareil réel :** oui, par Côme (21:40) : la version de test voit l'iPhone Duo (`iPhone19,4`) et affiche la nouvelle icône dans le menu. Ensuite : copie de build désenregistrée, 1.7.3 de `/Applications` relancée.
**Pistes ouvertes :** l'Apple Watch n'apparaît plus depuis l'appairage de l'iPhone Duo (sans doute à re-autoriser en USB avec le nouvel iPhone) ; bruit de logs ci-dessus.
**Prochaine étape :** fusion de la PR #20.

---

## 2026-10-25 — Icône Duo absente, Apple Watch disparue, bruit des logs

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `e828441`. Branche `docs/session-2026-10-25`. App installée : 1.7.3, lancée depuis 41 h, RSS 48 Mo.

**Fait :**
- Crashs : aucun nouveau rapport depuis le 2026-10-22 12:52 (avant le correctif de `comptest`).
- Icône de l'iPhone Duo « pas utilisée » (Côme) : normal, l'app installée est la 1.7.3 et son `Assets.car` ne contient pas `iphone.duo` (`assetutil --info` → 0). L'icône arrivera avec la prochaine release.
- Apple Watch absente : l'iPhone Duo n'est vu qu'en Bluetooth (D-009) ; `idevice_id -l` et `-n` ne renvoient rien. Sans *pair record*, `comptest` ne peut pas joindre la Watch par l'iPhone (COMPAT note 12). Test demandé à Côme : branchement USB, « Se fier », « Afficher cet iPhone en Wi-Fi ».
- Bruit des logs (COMPAT note 11) : les messages IOBluetooth/CoreBluetooth restants sont émis aussi, en même nombre, par des processus système ; les « Cannot create IOBluetoothDevice » et « API MISUSE » ont disparu depuis la fin des tests. Rien à corriger dans le code.

**Échecs :** `ls /var/db/lockdown/` → `Operation not permitted` (dossier protégé, pas de vérification directe des *pair records*).
**Testé sur appareil réel :** non (en attente du branchement de l'iPhone Duo par Côme).
**Pistes ouvertes :** préciser dans l'aide de l'app qu'un iPhone doit être fiable en USB pour la Watch (tâche identité / textes d'aide).
**Prochaine étape :** résultat du branchement USB ; release 1.7.4 (icône Duo) quand Côme le souhaite.

**Ajout (2026-10-25, suite) :** Côme a branché l'iPhone Duo en USB, l'a déclaré fiable et a activé l'affichage en Wi-Fi. `idevice_id -l` et `-n` voient maintenant l'iPhone (`00008160-…`), et la **Watch est revenue** dans l'app (`Watch6,7`, 67 %). COMPAT note 12 confirmée.

---

## 2026-10-25 (suite) — Release 1.7.4 (pre-release)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1. Branche `release/1.7.4` (empilée sur `docs/session-2026-10-25`, PR #21 fusionnée avec l'accord de Côme : `85fa916`).

**Fait :**
- `os.Logger` passé dans « À faire » de `IDEAS.md` (demande de Côme).
- `4a90be5` : version 1.7.4 (174), changelog (icône iPhone Duo ; note « nouvel iPhone, pas de Watch » → COMPAT note 12).
- Build Release propre (`build/DerivedData-release`) : 1.7.4 (174), `CFBundleName` « AirBattery Plus », pas de `SUFeedURL`, `codesign --verify --deep --strict` OK, `iphone.duo` présent dans `Assets.car`, `ideviceinfo 1.4.0`.
- DMG depuis un dossier temporaire du scratchpad, `hdiutil verify` OK ; copies de build désenregistrées (`pluginkit -r`, `lsregister -u`) et `build/DerivedData-release` supprimé avant l'installation : un seul widget enregistré.
- Test de Côme : 1.7.4 installée, icône du Duo affichée. Widget 1.7.4 enregistré depuis `/Applications`.
- Tag `v1.7.4` sur `4a90be5`. Pre-release publiée : https://github.com/MsieurPafi/AirBattery/releases/tag/v1.7.4. SHA-256 `931d3f24c128e4c3f25aa3b5a3a34f781b89dfc8ca37e5cdc41cd5238e3fafd7`, identique après retéléchargement.

**Échecs :** — (avertissement : `hdiutil create -volname -format …` est déprécié sous macOS 27, « Please use 'diskutil image create from/blank …' » ; DMG valide, à reprendre pour le CI.)
**Testé sur appareil réel :** oui, par Côme.
**Pistes ouvertes :** identité du projet — liste de questions soumise à Côme (public ou non, « Plus » partout ou non, icône, nom de `abt`, copyright et crédits, traductions, liens upstream) ; rien d'écrit avant d'en avoir discuté (demande de Côme).
**Prochaine étape :** discussion sur l'identité.

---

## 2026-10-25 (suite 2) — Identité « AirBattery Plus » : nom, textes, `abtp`, README

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `3a23eb3`. Branche `feat/identity-name`.

**Fait :**
- Réponses de Côme aux 7 questions → **D-017** (projet public sans promotion ; « Plus » partout ; `abtp` ; copyright et crédits ; liens vers l'original regroupés ; icône et traductions en sujets à part, ajoutés dans IDEAS « À faire »). D-002 marquée « nom remplacé par D-014, D-015 puis D-017 ».
- Constat : la commande installée n'était pas `abt` mais **`airbattery`** (lien `/usr/local/bin/airbattery`, même nom que l'app officielle) ; `abt` n'était que le nom du fichier dans l'app.
- `bfcd1b0` : « AirBattery Plus » dans les demandes d'autorisation (Bluetooth, réseau local), réglages, astuces, À propos (lien vers le fork + « Based on AirBattery by lihaoyun6 ») ; copyright `© 2024 lihaoyun6, © 2026 Côme Bouquet.` (sans « All rights reserved », contradictoire avec l'AGPL). Traductions chinoises : clés mises à jour, seul le nom remplacé dans le texte ; `plutil -lint` OK ; aucune clé contenant « AirBattery » orpheline sauf « Quit AirBattery Plus » (déjà inutilisée).
- `e31d3db` : outil en ligne de commande renommé **`abtp`** (`PRODUCT_NAME = abtp`, lien `/usr/local/bin/abtp`, `commandName` et résumé dans `--help`). L'ancien lien `airbattery` est supprimé à l'installation ou la désinstallation **seulement** s'il pointe vers `…/AirBattery Plus.app/Contents/Resources/abt`. Vérifié : `abtp --help` et `abtp` (liste des appareils) depuis la copie de build. Installation/désinstallation **non testées** (mot de passe administrateur).
- `534bcae` : README réécrit (en-tête, installation du fork seulement, `abtp`, Q&R à jour dont la Watch avec un nouvel iPhone et « Manage », crédits : lihaoyun6 et son lien de dons, #216 @R0cketBean, #214 @Moyuin-aka, #161–163 @barkleesanders, #177 @leo1425, callieskye, bibliothèques ; licence) ; bandeau en anglais sur `README_zh.md` ; 28 liens « upstream #N » dans le changelog ; entrée « Unreleased ».
- Build Debug OK ; copie de build désenregistrée (seul le widget 1.7.4 de `/Applications` reste).

**Échecs :** —
**Testé sur appareil réel :** non (à faire par Côme : À propos, demandes d'autorisation, installation de `abtp`).
**Pistes ouvertes :** l'alignement des colonnes de `abtp` est faux avec des noms accentués ou des emojis (préexistant) ; mention éventuelle de Claude Code dans les crédits du README (au choix de Côme, comme la ligne ChatGPT de l'original).
**Prochaine étape :** relecture et test par Côme, puis fusion ; ensuite l'icône.

**Ajout (2026-10-25, suite 2) :** test de Côme sur la copie de build : fenêtre À propos, installation de `abtp` depuis les réglages, `abtp`, `abtp --help`, désinstallation et textes des réglages jugés corrects. Ensuite : aucun lien `abtp` ni `airbattery` dans `/usr/local/bin`, copie de build désenregistrée, 1.7.4 de `/Applications` relancée (seul widget enregistré).

---

## 2026-10-25 (suite 3) — Nouvelle icône (B2, Icon Composer)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `9d7de6e` (PR #23 fusionnée avec l'accord de Côme). Branche `feat/app-icon`.

**Fait :**
- 6 maquettes plates (A1, A2, B1, B2, C1, C2) + l'icône actuelle, rendues avec CoreSVG (`NSImage`) ; Côme choisit **B2**. Premier rendu : contour visible de l'éclair (remplissage et trait semi-transparents qui se superposent) → éclair dessiné à travers un masque.
- B2 affinée : éclair agrandi, « + » aligné en haut à droite ; contrôle à 16, 32, 64, 128, 256 px sur fond clair et sombre (« + » invisible à 16 px, lisible dès 32 px).
- Format Icon Composer reconstitué sans l'interface : modèle de fichier d'Xcode (`Icon Composer Icon.xctemplate/…/icon.json`), clés confirmées dans `IconComposerFoundation`/`IconRendering` (`groups`, `layers`, `image-name`, `glass`, `linear-gradient`, `orientation`, `shadow`, `translucency`…), type de fichier `folder.iconcomposer.icon` (`StandardFileTypes.xcspec`).
- `AirBattery/AppIcon.icon` (fond en dégradé, calques `bolt.svg` et `plus.svg` en verre) ajouté aux ressources de l'app. `actool` produit `IconImageStack` clair, sombre et teinté + `AppIcon.icns`, sans avertissement malgré l'`AppIcon.appiconset` du même nom. Rendu système vérifié avec `NSWorkspace.icon(forFile:)` (Liquid Glass correct).
- PNG de `AppIcon.appiconset` remplacés par la version plate de B2 (macOS 12–25, en-tête du README). Scripts `scripts/icon/make-icon-artwork.py` et `export-pngs.swift`. D-018. Copie de build désenregistrée.

**Échecs :** `iconutil -c iconset` sur l'`AppIcon.icns` généré ne contient que 16 à 128@2x (256 px max) : sans conséquence, le rendu système passe par `Assets.car`.
**Testé sur appareil réel :** rendu système sur macOS 27.0.1 seulement ; macOS 12–25 non testé.
**Pistes ouvertes :** vérifier l'icône dans le Dock et le Finder après installation d'une release (cache d'icônes de LaunchServices).
**Prochaine étape :** avis de Côme, fusion, puis release 1.8.0 (identité + icône).

---

## 2026-10-25 (suite 4) — Release 1.8.0 (pre-release)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1. PR #24 (icône) fusionnée avec l'accord de Côme (`main` @ `a2bbcb5`). Branche `release/1.8.0`.

**Fait :**
- `5fa7a79` : version 1.8.0 (180) ; changelog (identité D-017, `abtp`, icône D-018, README ; note sur le cache d'icônes de macOS).
- Build Release propre : 1.8.0 (180), `CFBundleName` « AirBattery Plus », pas de `SUFeedURL`, nouveau copyright et textes d'autorisation, `CFBundleIconName = AppIcon`, 3 `IconImageStack` (clair, sombre, teinté) + `AppIcon.icns`, `abtp` embarqué, `codesign --verify --deep --strict` OK.
- DMG depuis un dossier temporaire du scratchpad, `hdiutil verify` OK ; copies de build (Release, DMG, Debug) désenregistrées et `build/DerivedData-release` supprimé avant l'installation.
- Test de Côme : 1.8.0 installée, nouvelle icône, tout fonctionne. Widget 1.8.0 enregistré depuis `/Applications`.
- Tag `v1.8.0` sur `5fa7a79`. Pre-release publiée : https://github.com/MsieurPafi/AirBattery/releases/tag/v1.8.0. SHA-256 `da0e4167ce3996e55e07fe35096c713dc0a3510246029e5759b5ece145daca2c`, identique après retéléchargement.

**Échecs :** —
**Testé sur appareil réel :** oui, par Côme.
**Prochaine étape :** au choix de Côme : app et doc FR/EN, mises à jour GitHub / CI, `os.Logger`, fenêtre Dock et alertes en Liquid Glass.

---

## 2026-10-25 (suite 5) — Journalisation unifiée (`os.Logger`)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `44c77c9`. Branche `chore/os-logger`.

**Fait :**
- Inventaire : 51 `print` et 3 `NSLog` dans l'app ; 4 `print` dans `abtp` (sortie de la commande, conservés) ; rien dans le widget et le helper.
- `Shared/Log.swift` (8 catégories) et migration de tous les appels (D-019). Le Group ID Nearcast n'est plus journalisé. Nouvel avertissement `process` quand un outil dépasse son délai (nom de l'outil ou du script, jamais ses arguments).
- Échec de compilation à la première tentative : `reference to property 'launchAtLogin' in closure requires explicit use of 'self'` (l'interpolation de `Logger` est une fermeture) → `self.` ajouté. Avertissements de compilation inchangés (6, `kIOMasterPortDefault`, préexistants).
- Test (~1 min, copie de build à la place de la 1.8.0, puis 1.8.0 relancée et widget réenregistré) : `log stream --level debug --predicate 'subsystem == "io.github.msieurpafi.AirBattery"'` montre `Launch at login: true`, `Icon mode: sbar`, le démarrage des scans `ble`, `bluetooth`, `magic`, `idevice`, et une erreur `Notification authorization denied: Notifications are not allowed for this application` (copie de build, chemin différent de l'app installée).

**Échecs :** `open -g "airbattery-plus://writedata"` pendant le test n'a rien journalisé : l'URL a sans doute été confiée à l'app de `/Applications` (gestionnaire du schéma enregistré) plutôt qu'à la copie de build. Non approfondi.
**Testé sur appareil réel :** oui, par Claude (journalisation sur le Mac de Côme).
**Pistes ouvertes :** vérifier dans la prochaine release que l'app installée n'a pas la même erreur d'autorisation des notifications.
**Prochaine étape :** PR, fusion par Côme.

---

## 2026-10-25 (suite 6) — Fenêtre du Dock en Liquid Glass

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `9971a5b`. Branche `ui/liquid-glass-dock-alerts`.

**Fait :**
- Alertes : `NSAlert` standard (`createAlert` + `runModal`), déjà en Liquid Glass avec le SDK 27 : vérifié sur capture de Côme (astuce « Displaying AirBattery Plus on the Dock… »). Rien à changer.
- Fenêtre du Dock (`applicationShouldHandleReopen`) : `NSGlassEffectView` (18 pt), ombre, géométrie du popover (`ListMetrics.dockHeaderTopSpacing` = marge du popover + 2,5 pt). D-020.
- 1er essai : hauteur mesurée par `fittingSize` avant affichage → 72 pt (liste vide jusqu'au `onAppear`) ; la fenêtre grandissait ensuite vers le bas et était coupée par le bas de l'écran (capture de Côme, écran externe).
- 2e essai : `sizingOptions = []` + mesure dans la fenêtre → 0 pt (journal : `estimated height 72.000000, fitted 0.000000, frame {{1951, 76}, {353, 0}}`) : fenêtre réduite à un trait.
- 3e essai (retenu) : formule de hauteur existante + marges Liquid Glass, `sizingOptions = []`, fenêtre bornée à l'écran visible. Journal : `Dock window frame {{1938, 76}, {353, 237}}`. Validé par Côme sur les écrans interne et externe.
- Observation : la fenêtre À propos et l'alerte de la copie de build montraient l'**ancienne icône verte**, alors que le Finder, `NSRunningApplication.icon` et le catalogue compilé ont la nouvelle. Hypothèse : cache d'icônes de macOS pour cette copie. À confirmer sur l'app installée.

**Échecs :** voir les essais 1 et 2 ci-dessus.
**Testé sur appareil réel :** oui, par Côme.
**Pistes ouvertes :** icône de l'À propos (ci-dessus).
**Prochaine étape :** PR, fusion par Côme.

**Ajout (2026-10-25, suite 6) :**
- Icône de l'À propos : l'app installée (1.8.0) montre bien la **nouvelle** icône (Côme) → l'ancienne icône verte de la copie de build venait du cache d'icônes de macOS pour ce chemin.
- Côme signale des coins du bas non concentriques dans le **popover de la barre des menus** (1.8.0). Mesure au pixel sur sa capture : 5 pt sur les côtés, **3 pt** en bas entre le bord et la liste. Dans la fenêtre du Dock : ~11 pt en bas (formule de hauteur trop généreuse).
- Correctifs : `popover` reçoit sa liste dès l'initialisation (`State(initialValue:)`), ce qui permet de mesurer la fenêtre du Dock avec `fittingSize` ; marge du bas 9 pt pour le popover (le popover système en masque ~2), 6 puis 8 pt pour la fenêtre du Dock (3 pt mesurés avec 6). Mesures finales : popover 5/5 pt, fenêtre du Dock 6/5 pt (côté/bas). Validé par Côme. D-020 mise à jour.
- Au lancement de la copie de test, l'iPhone apparaissait avec l'icône Bluetooth (appareil BLE générique nommé « iPhone ») avant d'être reconnu : noté dans IDEAS (indexation par nom).
- Copie de build désenregistrée, 1.8.0 relancée (seul widget enregistré).

---

## 2026-10-25 (suite 7) — Documentation, étape 1 : structure

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `5e8600c`. Branche `docs/restructure`.

**Fait :**
- État des lieux et recommandations présentés à Côme ; tout validé → D-021.
- Documentation de travail déplacée dans `docs/dev/` (`git mv`, historique conservé) ; références mises à jour dans `CLAUDE.md`, `Sparkle.swift`, `InternalBattery.swift`, `CHANGELOG.md`. Les anciennes entrées de ce journal gardent les chemins `docs/…` d'origine.
- Guide utilisateur anglais `docs/guide/en/` (8 pages : démarrage, appareils, utilisation, Nearcast, `abtp`, réglages, autorisations et confidentialité, dépannage), rédigé d'après le code : valeurs par défaut des `@AppStorage`, textes des réglages, comportement des widgets et de `abtp`. Corrections faites en relisant le code : le menu « Transmit to… » est commenté (retiré du guide) ; le widget mono-appareil se règle par « Edit Widget » à partir de macOS 14 (le réglage n'existe que sous macOS 12–13) ; statut `=` de `abtp` quand la charge est en pause ; aucune requête internet dans le code (vérifié).
- `README.md` raccourci en vitrine ; `CONTRIBUTING.md` (signaler un bogue, compiler, pièges du widget et de l'accès réseau local, organisation du projet, PR, traductions, licence).
- Liens relatifs vérifiés par script : aucun lien cassé. Les liens vers la version française seront ajoutés à l'étape 2.

**Échecs :** —
**Testé sur appareil réel :** sans objet (documentation).
**Prochaine étape :** relecture par Côme, puis étape 2 (traduction française).

---

## 2026-10-25 (suite 8) — Documentation, étape 2 : traduction française

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `c86a341` (PR #28 fusionnée avec l'accord de Côme). Branche `docs/french`.

**Fait :**
- `README.fr.md` et `docs/guide/fr/` (9 pages, mêmes noms de fichiers que l'anglais pour que les paires soient évidentes). Liens de langue dans les deux sens sur chaque page ; lien « Français » dans l'en-tête du `README.md` ; `CONTRIBUTING.md` mis à jour (règle des deux langues).
- Termes système en français tels que macOS et iOS les affichent (« Réglages Système › Confidentialité et sécurité », « Ouvrir quand même », « Se fier », « Afficher cet iPhone en Wi-Fi », « Partage de connexion », « Modifier le widget »). Les réglages de l'app restent nommés en anglais, comme elle les affiche aujourd'hui : à passer en français à l'étape 3 avec la traduction de l'app.
- Typographie française par script : espace insécable avant « : ; ! ? » et avant « % », hors blocs et extraits de code (84 lignes).
- Petite correction de l'anglais : mention « in English or French » pour les issues.
- Vérification par script : aucun lien relatif ni ancre cassés (ancres générées à la manière de GitHub), mêmes pages en anglais et en français.

**Échecs :** —
**Testé sur appareil réel :** sans objet.
**Prochaine étape :** relecture par Côme (français), puis étape 3 : app en français à partir de la PR upstream #170 + String Catalog.

---

## 2026-10-25 (suite 9) — Documentation, étape 3 : l'app en français, String Catalogs

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `a1ae6cb` (PR #29 fusionnée avec l'accord de Côme). Branche `feat/french-localization`.

**Fait :**
- Inventaire : `Localizable.strings` partagé par l'app et le widget (zh-Hans, zh-Hant : 177 phrases), `InfoPlist.strings` (2), `Credits.rtf` ; `LOCALIZATION_PREFERS_STRING_CATALOGS` et `SWIFT_EMIT_LOC_STRINGS` déjà actifs. PR #170 (leo1425) : 149 phrases sur d'anciennes clés.
- « il y a X min » en une seule chaîne de format (`"%d mins ago"`, correctif de #170). Faute de frappe `"Cancle"` corrigée en `"Cancel"` (menu de débogage).
- Catalogues créés par script (`.strings` convertis avec `plutil`, clés de #170 renommées), puis `xcrun xcstringstool sync` avec les `.stringsdata` de l'app et du widget : +37 phrases extraites du code. 17 phrases absentes du code retirées, 12 marquées « ne pas traduire ». Contrôle des spécificateurs de format (`%@`, `%d`, `%lld`) : identiques dans toutes les langues.
- Traduction française complète (186 phrases) et relue ; `InfoPlist.xcstrings` (demandes Bluetooth et réseau local en français) ; `fr.lproj/Credits.rtf`. D-022.
- Projet : `fr` dans `knownRegions`, références des catalogues à la place des groupes de variantes `.strings`. Build OK : `fr.lproj` dans l'app et le widget (186 phrases, `InfoPlist.strings`, `Credits.rtf`) ; chinois toujours compilé (160 phrases).
- Test de Côme sur la copie de build (macOS en `fr-FR`) : « parfait ». Copie de build désenregistrée, 1.8.0 relancée.
- Guide français : noms des réglages remplacés par leurs noms français (d'après le catalogue), liens et ancres revérifiés.
- Questions de Côme : comment l'app choisit sa langue (préférences de langue de macOS, puis anglais ; réglage par app possible) ; la fréquence du widget dépend-elle de celle de Proximité (notée dans IDEAS, non creusée à sa demande).

**Échecs :**
- Crédits français : premier rendu sans la phrase d'accroche ni « Dérivé d' » : la police était déclarée avec `\fcharset134` (chinois), qui écrase la code page 1252 → `\fcharset0`.
- `grep -rnF … --include='*.swift'` comptait aussi les `.strings` (`grep` est un alias d'`ugrep`, qui ignore `--include` ici) : vérification refaite en Python.

**Testé sur appareil réel :** oui, par Côme (app en français).
**Prochaine étape :** PR ; puis étape 4 (captures d'écran) et une release.

---

## 2026-10-25 (suite 10) — Documentation, étape 4 : captures d'écran

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `7b6804c` (PR #30 fusionnée avec l'accord de Côme). Branche `docs/screenshots`.

**Fait :**
- Impossible de capturer l'écran moi-même (pas d'autorisation d'enregistrement de l'écran) : captures faites par Côme.
- Mode démo Debug (`-demoDevices YES`, D-023) : huit appareils neutres, vrais appareils masqués, Mac nommé « MacBook Pro ».
- 1er essai : les widgets montraient les vrais appareils (instantané gardé : la demande de rechargement venait de la copie de test) → widgets retirés et rajoutés. 2e essai : la ligne « iPhone » était le vrai iPhone Duo de Côme (indexation par nom) et les captures étaient en 1x (écran externe) → appareils de démo renommés (« iPhone 16 Pro », « iPad Pro »), captures refaites en 2x (mode HiDPI de BetterDisplay). Popover clair gris opaque (131/255) en capture « fenêtre », même sur fond blanc : le verre est rendu sans arrière-plan → capture par zone sur fond clair, découpe au masque arrondi (rayon 36 px en 2x, bord détecté au pixel).
- `img/preview.png` et `img/preview_dark.png` recomposés (grand widget, popover, widgets moyen et petit, marges transparentes rognées), vérifiés sur fond blanc et sur le fond sombre de GitHub. Procédure dans `CONTRIBUTING.md`.
- Observation non creusée (IDEAS) : « connected » journalisé environ une fois par minute dans la catégorie `bluetooth` pendant les tests.
- Copie de test désenregistrée, 1.8.0 relancée avec les vrais appareils.

**Échecs :** voir les trois essais ci-dessus.
**Testé sur appareil réel :** oui (captures de Côme).
**Prochaine étape :** PR, puis release 1.9.0.

---

## 2026-10-25 (suite 11) — Release 1.9.0 (pre-release)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1. PR #31 fusionnée avec l'accord de Côme (`main` @ `6b244dd`). Branche `release/1.9.0`.

**Fait :**
- `9001dda` : version 1.9.0 (190), changelog (app en français, fenêtre du Dock en Liquid Glass, marges du popover, guide utilisateur EN/FR et captures, journalisation unifiée).
- Build Release propre : 1.9.0 (190), `codesign --verify --deep --strict` OK, pas de `SUFeedURL`, `fr.lproj` dans l'app (186 phrases) et le widget, **aucune trace du mode démo** dans le binaire (`strings | grep demoDevices` → 0), `ideviceinfo 1.4.0`, `abtp`.
- DMG depuis un dossier temporaire du scratchpad, `hdiutil verify` OK ; copies de build (Release, DMG, Debug) désenregistrées et `build/DerivedData-release` supprimé.
- Tag `v1.9.0` sur `9001dda`. Pre-release publiée : https://github.com/MsieurPafi/AirBattery/releases/tag/v1.9.0. SHA-256 `fa020348fed7dcc069cb65659303207188673d9b520a7287ebe9b8188a728176`, identique après retéléchargement.

**Échecs :**
- Côme a répondu « 1.9.0 installée, l'app est en français » mais `/Applications` contenait encore la 1.8.0 (Info.plist de 14:34, pas de `fr.lproj`, processus lancé par moi à 16:44 après les captures) ; le français vu venait sans doute de la copie de test. **La release était déjà publiée** : je l'ai publiée sur la foi de ce message sans vérifier l'app installée au préalable. Signalé à Côme, fusion de la PR de release suspendue. Côme a ensuite réellement installé la 1.9.0 : À propos affiche 1.9.0 (190) en français (capture), vérifié côté système (Info.plist 1.9.0, `fr.lproj` présent, widget 1.9.0 enregistré depuis `/Applications`).
- Leçon pour la procédure de release : **vérifier la version de `/Applications` (PlistBuddy, pas `defaults read`, qui peut renvoyer une valeur en cache) avant de publier**, même quand Côme confirme son test.

**Testé sur appareil réel :** oui, par Côme (après la correction ci-dessus).
**Prochaine étape :** au choix de Côme : mises à jour depuis GitHub / CI ; indexation des appareils par identifiant ; observation « connected » chaque minute (IDEAS).

---

## 2026-10-25 (suite 12) — Fréquence du widget ; deux tâches ajoutées

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `6d02f11`, 1.9.0 installée. Branche `docs/session-2026-10-25-b`.

**Fait :**
- Crashs : aucun nouveau rapport (derniers : `comptest` le 2026-10-22 à 12:52, avant le correctif).
- Question de Côme : la fréquence du widget dépend-elle de la « Fréquence d'actualisation » de Proximité ? **Oui.**
  - App : `widgetViewTimer` (`Supports.swift`) toutes les `60 × updateInterval` s appelle `WidgetCenter.shared.reloadAllTimelines()`, sauf si le réglage du widget vaut « Défini par macOS » (`widgetInterval == -1`). `widgetDataTimer` (toutes les `24 × updateInterval` s) relance `system_profiler`, relit les accessoires Magic et réécrit `data.json`.
  - `updateInterval` est lu **une fois au lancement** (constantes globales) : un changement demande de relancer l'app, comme l'indique déjà le réglage.
  - Les minuteries sont rattachées à la vue de l'icône du Dock (`MultiBatteryView`), installée même en mode « barre des menus » : elles tournent quel que soit l'affichage choisi.
  - Widget : une seule entrée, politique `.atEnd` ; il ne se rafraîchit pas de lui-même à intervalle fixe.
  - Vérification : journaux de `chronod`, `record reload` pour `widget.battery.part3` à hh:mm:18 chaque minute (16:56 → 17:01).
  - Guide (EN et FR, page Réglages) complété en conséquence.
- `IDEAS.md` : question marquée résolue ; ajout de deux tâches demandées par Côme : renommer le dépôt GitHub (liste de ce qu'il faudra mettre à jour) et une grande analyse de l'app (performances, sécurité, qualité, journaux), avec les pistes déjà connues.

**Échecs :** —
**Testé sur appareil réel :** lecture des journaux système sur le Mac de Côme.
**Prochaine étape :** au choix de Côme : analyse de l'app, renommage du dépôt, mises à jour GitHub / CI, indexation par identifiant.

---

## 2026-10-25 (suite 13) — Dépôt renommé `AirBattery-Plus`

**Contexte :** macOS 27.0.1 (26A434), `main` @ `c4d3701`. Branche `chore/repo-rename`.

**Fait :**
- Récapitulatif des tâches fait avec Côme ; ordre proposé : renommage, analyse de l'app, indexation par identifiant (avec tests unitaires), mises à jour et CI. Côme commence par le renommage.
- `gh repo rename AirBattery-Plus --repo MsieurPafi/AirBattery --yes` → `MsieurPafi/AirBattery-Plus`, toujours fork de `lihaoyun6/AirBattery`. D-024.
- Remote `origin` de `src/` → `https://github.com/MsieurPafi/AirBattery-Plus.git` (`git fetch` OK).
- Liens mis à jour : `Credits.rtf` (Base, fr, zh-Hans, zh-Hant), guide EN et FR (prise en main, dépannage), `CONTRIBUTING.md`, `CLAUDE.md`. Les README utilisent des liens relatifs (rien à changer).
- Vérification : nouvelles adresses en 200, anciennes en 301 vers les nouvelles (dépôt et page de la release v1.9.0).

**Échecs :** —
**Testé sur appareil réel :** sans objet (les crédits de l'app installée garderont l'ancien lien, redirigé, jusqu'à la prochaine version).
**Prochaine étape :** analyse de l'app.

---

## 2026-10-25 (suite 14) — Analyse de l'app (performances, sécurité, qualité, journaux)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `ea88184` (PR #34 fusionnée avec l'accord de Côme), 1.9.0 installée. Branche `docs/audit-2026-10-25`.

**Fait :**
- Trois relectures du code en parallèle, par des agents en lecture seule : sécurité, performances et énergie, qualité et bogues.
- Mesures sur la 1.9.0 : 0,46 % de CPU, 28 Mo, ~13 réveils/s, 0 `EXC_GUARD`, pas de zombie, ~150 lignes de journal en 20 min.
- Constats principaux revérifiés par moi dans le code ou les journaux :
  - **reconnexion de la souris MX chaque minute** : journaux de `bluetoothd` alignés sur les « connected » de l'app à hh:mm:20 ;
  - **`logReader.sh` inopérant depuis `de55b38`** : `IFS=$'\n'` empêche le découpage des options, et `log show --level` sort en code 64 ;
  - notifications refusées pour la 1.9.0 ;
  - noms traduits (« (boîtier) ») utilisés comme identifiants ; « Apple Pencil » et « Pencil » absents du catalogue ;
  - fuite IOKit dans `MagicBattery` ; division par zéro dans `InternalBattery.charge` ;
  - « Jamais » inopérant ; connexion au démarrage par API dépréciée ;
  - la lecture BLE remplace le `deviceID` de l'iPhone ;
  - Nearcast : nom de fichier tiré de `sender`, clé de 8 caractères.
- Divergence entre les relectures sur la cause des « connected » : la piste iPhone est réfutée par les journaux, c'est la souris.
- Rapport priorisé avec un plan de 7 PR : `docs/dev/AUDIT-2026-10-25.md`. `IDEAS.md` mis à jour (analyse faite, « connected » expliqué, tri du widget déjà fait en 1.7.2).

**Échecs :** —
**Testé sur appareil réel :** mesures et journaux sur le Mac de Côme ; aucune correction appliquée.
**Pistes ouvertes :** vérifier les notifications dans Réglages Système (Côme) ; choisir l'ordre des corrections.
**Prochaine étape :** PR 1 du plan (correctifs rapides) si Côme valide.

---

## 2026-10-25 (suite 15) — Analyse, PR 1 : correctifs rapides

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `4cc6f76` (PR #35 fusionnée, plan validé par Côme : « dans l'ordre que tu as suggéré »). Branche `fix/audit-quick-wins`. Côme a réactivé les notifications d'AirBattery Plus dans Réglages Système (elles étaient désactivées).

**Fait (renvois à `AUDIT-2026-10-25.md`) :**
- Plantages (1.5) :
  - `charge` refuse une capacité nulle ; `as!` → `as?` sur `Temperature` et `ManufactureDate`.
  - `SPBluetoothDataTypeRaw[0]` → `.first` (7 endroits + `SPHardwareDataType`) ; entrées de `device_connected` en `guard … as? … else { continue }`.
  - Réglages lus par `ud.stringArray`, et `as? Int ?? 20` pour `disappearTime`.
  - AppleScript sans paramètre → -1.
  - `generateSymmetricKey` renvoie un optionnel pour un Group ID invalide ; Nearcast ne reprend au lancement que si l'identifiant est valide.
- « Jamais » : étiquette `Int(UInt32.max)` (type de la sélection).
- `getOtherBTBattery` : `continue` au lieu de `return`.
- `IOObjectRelease` de chaque objet de l'itérateur (4 boucles de `MagicBattery`).
- Minuteries BLE et BTD : fermetures au lieu de `target/selector` (le `Timer` était passé comme `longScan`).
- `abtp` : signe de l'âge des données, CSV RFC 4180 (noms entre guillemets, niveaux numériques).
- « Apple Pencil » et « Pencil » ne passent plus par `.local` (noms = identifiants, 1.4).
- Connexion au démarrage : type `LoginItem` (`SMAppService.loginItem(identifier: helper)` sur macOS 13+, `SMLoginItemSetEnabled` sur macOS 12) ; même helper qu'avant, pour ne pas créer une deuxième inscription. `ensureLoginItem` (`SMAppService.mainApp`, PR #161) et `registerDefaults`, inutilisés, sont supprimés. État lu au lancement : `true` chez Côme, donc l'inscription existante est bien reconnue.
- Notifications refusées : boîte de dialogue à l'enregistrement d'une alerte, avec bouton vers Réglages Système › Notifications ; 3 phrases ajoutées au catalogue (EN, FR).
- Nearcast, mesures d'attente :
  - nom de fichier = `sender` seulement s'il est sûr (`^[A-Za-z0-9-]{1,64}$`), sinon SHA-256 ; écriture atomique ;
  - plus de `BTTool.connect` à distance (type 254) ;
  - plus de réponse aux commandes inconnues (l'oracle) ; commande journalisée en privé, tronquée à 32 caractères ;
  - « Unknown Command » et « doesn't support command » retirés du catalogue.
- Build Debug OK, sans nouvel avertissement. Les avertissements « switch must be exhaustive » des widgets existaient déjà.
- Essai de 80 s sur le Mac de Côme (copie de test, puis 1.9.0 relancée et widget réenregistré) : appareils lus normalement, `abtp --csv` et `--json` corrects.

**Échecs :** premier build → `'@discardableResult' attribute cannot be applied to this declaration` (attribut de l'ancienne fonction resté au-dessus du nouveau type), corrigé.
**Testé sur appareil réel :** en partie. Non testés : bascule de « Ouvrir à la connexion » (à faire avec le DMG, sinon l'inscription pointerait vers la copie de test) ; boîte de dialogue des notifications (il faudrait les désactiver).
**Prochaine étape :** PR 2 (Bluetooth : reconnexion de la MX, anti-rebond, IOBluetooth sur le fil principal, verrou de `InternalBattery.status`).

---

## 2026-10-25 (suite 16) — Analyse, PR 2 : Bluetooth

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `0c3e575` (PR #36 fusionnée avec l'accord de Côme). Branche `fix/bluetooth-reconnects`.

**Fait :**
- **Souris MX** (AUDIT 1.1) : `didConnect` découvrait tous les services, et le premier service non batterie retirait le périphérique de `peripherals`, ce qui fermait la connexion de l'app. Désormais, pour les périphériques que macOS garde connectés (`systemConnectedPeripherals`, rempli par `readConnectedPeripherals`), seul `180F` est découvert et la référence est gardée : aux cycles suivants, simple `readValue`.
- **Premier essai insuffisant** : `bluetoothd` montrait encore une connexion de l'app par minute. Les sessions dans le journal de `bluetoothd` (`… from session "io.github.msieurpafi.AirBattery-central-…"`) ont montré que la MX n'était plus reconnectée (`CharacteristicReadValue`), mais que l'**iPhone autorisé en Bluetooth** l'était (`ideviceOverBLE` = 1 chez Côme).
  - La piste iPhone de la relecture qualité était donc juste pour cette partie. Mon premier verdict (« la souris seule ») était incomplet ; voir l'entrée de la suite 14 et AUDIT 1.1.
- **iPhone** (AUDIT 1.6) :
  - la lecture BLE ne remplace plus le `deviceID` (UDID) d'un iPhone ou iPad déjà connu ;
  - si l'appareil est connu sous un autre identifiant, donc tenu à jour par USB/Wi-Fi, la connexion BLE n'a lieu que si cette source est muette depuis 3 intervalles.
- **Anti-rebond** dans `deviceIsConnected` : au plus un traitement par adresse et par minute.
- **IOBluetooth sur le fil principal** (AUDIT 1.5) : `MagicBattery.getIOBTBattery` et `BTDBattery.getConnected` passent par `onMainThread` (nouveau, `Supports.swift`) et n'en sortent que des valeurs simples. Pas de risque d'interblocage relevé : `LogReader` libère son verrou avant de travailler, et aucun appel n'a lieu sous le verrou du modèle.
- `InternalBattery.status` protégé par un `NSLock`.
- **Mesure sur le Mac de Côme** (copie de test, 4 min, puis 1.9.0 relancée et widget réenregistré) :
  - aucun « connected » (1 par minute avant) ;
  - connexions BLE de l'app seulement au lancement, puis 8 lectures de valeur ;
  - iPhone et Watch gardent leur UDID et sont relus environ une fois par minute ;
  - 0 erreur.

**Échecs :** premier correctif insuffisant (voir ci-dessus).
**Testé sur appareil réel :** oui (mesures sur le Mac de Côme).
**Prochaine étape :** PR 3 (`logReader.sh`).

---

## 2026-10-25 (suite 17) — Analyse, PR 3 : `logReader.sh`

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `5aeee19` (PR #37 fusionnée avec l'accord de Côme). Branche `fix/logreader`.

**Fait :**
- Journaux réels : 2 h → 3 303 lignes, 0 `Battery M`, 0 paire `0x001D Characteristic Value`. Le format n'est pas vérifiable chez Côme (pas d'appareil Bluetooth classique d'une autre marque), donc on garde le chemin. COMPAT note 13.
- `logReader.sh`, mode « mac » :
  - options de `log show` dans un tableau, `--info` au lieu de `--level info` ;
  - lignes lues par `while IFS= read -r`, sans découpage ni expansion de motifs ;
  - noms et types échappés pour le JSON (AUDIT, sécurité L1) ;
  - `system_profiler` lancé seulement s'il y a des lignes à apparier ;
  - variable `LOGREADER_SAMPLE` pour les tests.
- `logReader.sh`, mode Pencil : chemin d'`idevicesyslog` mis entre guillemets. Il contient « AirBattery Plus.app » et ne tenait que grâce à l'ancien `IFS` global.
- `LogReader` (Swift) : la date de départ est passée en 4e argument au lieu de `setenv("START_TS")` (course sur l'environnement, AUDIT 1.5) ; fenêtre bornée à 10 min.
- **Second bogue trouvé en testant** : `log show --start` refusait le format de date de l'app, avec une espace avant le fuseau → format `yyyy-MM-dd HH:mm:ssZ`. Une valeur enregistrée dans l'ancien format ne se relit plus, et le cycle suivant utilise une fenêtre.
- Tests :
  - échantillon (`docs/dev/samples/logreader-mac-sample.log`) : JSON valide, appareil Apple exclu, guillemets échappés, `*` non développé ;
  - journaux réels : 10 min → code 0, 3,5 s ; avec date de départ → code 0 ;
  - Pencil avec un faux `idevicesyslog` dans un dossier à espace, en USB et en Wi-Fi : JSON correct ;
  - copie de test 1 min sur le Mac de Côme : aucune erreur, `logReaderLastTS` réécrit au nouveau format (`2026-10-25 17:56:06+0100`), puis 1.9.0 relancée et widget réenregistré.

**Échecs :** voir le second bogue ci-dessus.
**Testé sur appareil réel :** script et app sur le Mac de Côme ; pas d'appareil concerné pour vérifier une lecture de batterie réelle.
**Prochaine étape :** PR 4 (ordonnanceur et `process()`).

---

## 2026-10-25 (suite 18) — Analyse, PR 4 : ordonnanceur et `process()`

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `5e59153` (PR #38 fusionnée avec l'accord de Côme). Branche `perf/scheduler-process`.

**Fait :**
- **`process()`** :
  - délai par défaut de 20 s (8 `system_profiler`, `idevice_id`, `ideviceinfo`, `wificonnection`, `killall` n'en avaient pas) ;
  - sortie d'erreur vers `FileHandle.nullDevice` (le tube jamais lu pouvait bloquer l'outil) ;
  - à l'expiration, `terminateTree` arrête les descendants d'abord (via `pgrep -P`), puis SIGKILL 400 ms plus tard ; `kill()` direct au lieu de lancer `/bin/kill`.
  - Testé à part : `bash -c 'x=$(sleep 300…)'` avec 1 s de délai rend la main en 1 s, sans `sleep` restant.
- **iPhone/iPad** :
  - un seul scan à la fois (`scanning` sous verrou) ;
  - appareils inconnus (bloqués ou lecture en échec) relus au plus une fois par intervalle, séparément pour l'USB et le réseau ;
  - Pencil relu une fois par intervalle, une lecture par iPad à la fois.
- **`Scheduler`** (`AirBatteryApp.swift`) :
  - alertes (300 s), rechargement des widgets (intervalle), `system_profiler` + accessoires Magic + données des widgets (0,4 × intervalle, file série hors du fil principal), diffusion Nearcast ;
  - minuteries avec 10 % de tolérance, retirées de `MultiBatteryView` ;
  - tolérance aussi sur `mainTimer` (0,1 s) et `dockTimer` (0,5 s).
  - Premier build en échec : `Supports.swift` est aussi compilé dans le widget (`cannot find 'NCMessage' in scope`…). Classe déplacée dans `AirBatteryApp.swift` (cible app seule).
- **`writeData`** : écrit seulement si un champ affiché change (signature sans les horodatages) ou toutes les 5 min. Le rechargement des widgets n'a lieu que s'il y a eu écriture. `force: true` pour les actions de l'utilisateur, le lancement, les URL et AppleScript ; l'export pour `abtp` n'a lieu qu'en mode `force`.
- Batterie du Mac lue une fois par seconde au lieu de deux. Onglet Widget : type de Mac lu dans `machineType` au lieu de relancer `system_profiler`.
- **Mesure sur 6 min** (1.9.0 sur les 6 min précédentes, puis copie de test) :
  - `system_profiler` : 26 → 17, compté par les PID distincts « from system_profiler » dans les journaux de `bluetoothd` ;
  - enregistrements de rechargement des widgets (`chronod`) : 52 → 16 ;
  - CPU de la copie de test : 0,98 s en 345 s (0,28 %) ;
  - aucune erreur ; `abtp --csv` complet.
  - Les réveils mesurés avec `top` ne sont pas comparables d'un échantillon à l'autre : non retenus.
- 1.9.0 relancée et widget réenregistré.

**Échecs :** voir le premier build ci-dessus.
**Testé sur appareil réel :** oui (mesures sur le Mac de Côme).
**Pistes ouvertes :** le reste des `system_profiler` (~2,5 par minute) vient de la relecture des accessoires Magic toutes les 24 s ; une lecture par intervalle suffirait sans doute. Batterie du Mac sur notification (`IOPSNotificationCreateRunLoopSource`) plutôt qu'à la seconde : non fait.
**Prochaine étape :** PR 5 (indexation par identifiant + tests).

---

## 2026-10-25 (suite 19) — Analyse, PR 5 : identité des appareils et tests unitaires

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1 (Swift 6.4), `main` @ `09a90e8` (PR #39 fusionnée avec l'accord de Côme). Branche `feat/device-identity`.

**Fait :**
- Carte des identifiants par source (voir D-025). L'indexation par identifiant seul aurait risqué des doublons d'AirPods (identifiant d'annonce changeant) et la migration de toutes les listes de l'utilisateur, qui sont par nom : **portée réduite**, et le plan de l'analyse est ajusté.
- `Shared/Core/DeviceIdentity.swift` :
  - `canonicalName` (suffixe du boîtier dans les 4 langues) ;
  - `normalizedID` (adresses `aa-bb` / `AA:BB`) ;
  - `isUDID` ;
  - `matchIndex` (même identifiant d'abord, sinon même nom sauf deux UDID différents) ;
  - `[String].containsDeviceName`.
- Appliqué à `updateDevice`, `hideDevice`/`unhideDevice`, `getBlackList`, `getAll`, `getByName`, `checkIfBlocked`, aux alertes (`BatteryAlertView`, popover), aux épingles (`refeshPinnedBar`, popover), aux retraits des listes (11 tests d'appartenance et 4 retraits remplacés dans `ContentView`) et à AppleScript.
- `Shared/Core/BatteryParsing.swift` : lecture d'`ideviceinfo` déplacée depuis `IDeviceBattery.parseBattery`, qui délègue.
- Paquet Swift à la racine (`Package.swift`, `Tests/AirBatteryCoreTests`) : `swift test` → 12 tests, 0 échec. `.swiftpm/` ignoré (`.build/` l'était déjà).
- Build Debug OK. Nouvelle note « Metadata extraction skipped » du traitement AppIntents pour le helper : il est recompilé parce qu'il inclut `Shared`. Information, sans effet.
- Copie de test 2 min sur le Mac de Côme : mêmes 5 appareils, sans doublon, aucune erreur. Listes de Côme : aucune épingle ni appareil masqué ; alertes sur MX et Air75, non concernées. 1.9.0 relancée et widget réenregistré.

**Échecs :** —
**Testé sur appareil réel :** liste d'appareils seulement (pas d'AirPods sortis du boîtier pendant le test ; cas couvert par les tests unitaires).
**Prochaine étape :** PR 6 (Nearcast v2) : décision à prendre avec Côme sur la compatibilité avec le client iOS ; PR 7 (nettoyage) ; puis une release.

---

## 2026-10-25 (suite 20) — Nearcast v2 mis de côté, issues activées

**Contexte :** `main` @ `602ec5c` (PR #40 fusionnée avec l'accord de Côme). Branche `docs/nearcast-v2-todo`.

**Fait :**
- Nearcast v2 (PR 6 du plan) reporté : il rompt la compatibilité avec la v1 (client iOS, Mac non mis à jour), Côme n'utilise pas Nearcast, et les mesures d'attente de la PR #36 couvrent le plus grave. Côme juge le sujet important : à garder.
- Les issues étaient **désactivées** sur le dépôt (réglage par défaut d'un fork), alors que le guide et `CONTRIBUTING.md` pointent vers la page Issues. Activées avec l'accord de Côme (`gh repo edit --enable-issues`).
- Issue [#41](https://github.com/MsieurPafi/AirBattery-Plus/issues/41) « Nearcast v2: a secure protocol » (étiquette `enhancement`), texte versionné dans `docs/dev/issues/nearcast-v2.md`. Ligne « À faire » dans `IDEAS.md`.

**Échecs :** —
**Prochaine étape :** PR 7 (nettoyage), puis une release.

---

## 2026-10-25 (suite 21) — Analyse, PR 7 : nettoyage

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `622b94a` (PR #42 fusionnée). Branche `chore/cleanup`.

**Fait :**
- Inventaire par script : déclarations jamais référencées hors commentaires, faux positifs écartés (points d'entrée, classes AppleScript nommées dans le `.sdef`, méthodes de délégués).
- Supprimé :
  - fichiers `BTTool.swift` et `InfoButton.swift` (et leurs entrées du projet) ;
  - `appleMacPrefix` (~900 entrées sur une ligne), `dayAndWeek`, `roundedCorners`, `getFirstNCharacters`, `getMonoNum`, `pasteFromClipboard` ;
  - le `findParentKey` global (doublon de celui de `MagicBattery`, que l'inventaire ratait à cause de sa récursion) ;
  - `MagicBattery.getAirpods` et `getDeviceTypeWithPID`, `BLEBattery.getPaired`, `transDevice`, `unhideDevice` ;
  - `SDivider`, `SItem`, `SSlider`, `HoverButton` ;
  - les blocs commentés `test_data`, `.contextMenu` (73 lignes), `menuWillOpen`, « trans » de Nearcast, `hidpp` ;
  - 9 phrases du catalogue utilisées seulement par ce code (« Transmit to… », etc.).
- Gardé : le grand commentaire en tête de `BLEBattery.swift`, qui documente les octets des AirPods.
- Lecture du rapport `system_profiler` regroupée : `SPBluetoothDataModel.connectedDevices`, utilisé par `getLevel`, `getType`, `getDeviceType`, `getOtherBTBattery`.
- Noms corrigés : `refesh*` → `refresh*`, `isGroudIDValid` → `isGroupIDValid` (22 occurrences). Commande d'URL `reloadwidgets` acceptée en plus de `reloadwingets`, gardée pour les scripts existants.
- Bilan : 13 fichiers, +52 / −712 lignes, plus 2 fichiers supprimés. Build Debug sans nouvel avertissement, `swift test` 12/12.
- **Essai** : un premier essai de 2 min était faussé, parce que `open airbattery-plus://…` et `abtp` ont réveillé la 1.9.0 installée, qui est le gestionnaire du schéma d'URL ; deux instances tournaient. Second essai, la copie de test enregistrée temporairement comme gestionnaire (`lsregister -u` de `/Applications`, `-f` de la copie) : 5 appareils, `reloadwidgets` accepté, aucune erreur. Ensuite, copie désenregistrée, `/Applications` réenregistrée et relancée, widget réenregistré.

**Échecs :**
- Premier passage du script de suppression : `getPaired` coupée à une ligne (crochet `[String]` de la signature pris pour le bloc). Fichier restauré et suppression refaite par accolades.
- Premier essai faussé par le gestionnaire d'URL (voir ci-dessus). À retenir pour les essais d'`abtp` ou des URL : enregistrer la copie de test comme gestionnaire.

**Testé sur appareil réel :** oui (copie de test sur le Mac de Côme).
**Prochaine étape :** release 1.10.0 (PR 1 à 5 et 7 depuis 1.9.0).

---

## 2026-10-25 (suite 22) — Release 1.10.0 (pre-release)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1. PR #43 fusionnée avec l'accord de Côme (`main` @ `767e1a6`). Branche `release/1.10.0`.

**Fait :**
- `45190bb` : version 1.10.0 (`CURRENT_PROJECT_VERSION` 1100, qui reste supérieur à 190). Changelog réorganisé en Corrections, Performances, Changements et Sécurité : les entrées s'étaient accumulées PR après PR sous un seul titre.
- Build Release propre : 1.10.0 (1100), pas de `SUFeedURL`, `codesign --verify --deep --strict` OK, `fr.lproj` présent, aucune trace du mode démo, nouveau `logReader.sh`, `BTTool`/`InfoButton` absents, `ideviceinfo 1.4.0`, `abtp --help` OK.
- DMG depuis un dossier temporaire du scratchpad, `hdiutil verify` OK ; copies de build (Release, DMG, Debug) désenregistrées et `build/DerivedData-release` supprimé avant l'installation.
- Test de Côme : 1.10.0 installée, « tout fonctionne », y compris la checklist : appareils, « Ouvrir à la connexion » (une seule entrée dans Réglages Système), widget.
- **Vérification avant publication** (procédure depuis la suite 11) : PlistBuddy sur `/Applications` → 1.10.0 (1100), `fr.lproj` présent, processus lancé à 18:41, widget 1.10.0 enregistré, aucun nouveau rapport de plantage.
- Tag `v1.10.0` sur `45190bb`. Pre-release publiée : https://github.com/MsieurPafi/AirBattery-Plus/releases/tag/v1.10.0. SHA-256 `1b3e22e6145a097883572a81a65a5ce7f1d665ff3f7356cbc88faf2fe85bd77f`, identique après retéléchargement.

**Échecs :** —
**Testé sur appareil réel :** oui, par Côme.
**Prochaine étape :** au choix de Côme : mises à jour depuis GitHub / CI ; Nearcast v2 (#41).

## 2026-10-25 (suite 23) — Mises à jour par Sparkle (D-026)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, commit de départ `9c249c0` (PR #45 fusionnée avec l'accord de Côme), branche `feat/sparkle-updates`
**Objectif :** réactiver Sparkle avec une clé et un appcast propres au fork (option B choisie par Côme).

**Fait :**
- Clé EdDSA générée sur le Mac de Côme, avec son accord : `build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys --account io.github.msieurpafi.AirBattery`. Clé publique `uUnzqQIUgDEL6VMjBtNE8PfnsYDMrS8Tx/Kr6w8R7H8=` (relue avec `generate_keys -p --account …`). Clé privée dans le trousseau de session : sauvegarde à faire par Côme (D-026).
- `Info.plist` : `SUFeedURL` (raw `main`), `SUPublicEDKey` ; `SUEnableAutomaticChecks = NO` retiré. `Sparkle.swift` : `updatesEnabled = true`.
- `appcast.xml` de l'auteur (v1.6.3) remplacé par un flux vide du fork.
- `scripts/update-appcast.sh <dmg>` : lit la version dans l'app du DMG, convertit la section du `CHANGELOG.md` en HTML, lance `generate_appcast` dans un dossier temporaire avec l'appcast actuel, vérifie que la nouvelle entrée est signée, puis recopie `appcast.xml`.
- Essais du script (appcast remis à vide ensuite) : DMG de la 1.10.0 téléchargé de la release → entrée **non signée**, sans erreur (l'app n'a pas de `SUPublicEDKey`) : vérification ajoutée au script. DMG d'un build Debug de la branche → entrée signée. Deuxième version (copie modifiée en 1.10.1 / 1101, re-signée ad hoc, section de test temporaire dans le CHANGELOG) → les deux entrées présentes, chacune avec son adresse de release.
- Agent utilisateur de Sparkle relu dans le binaire (`%@%@/%@ Sparkle/%@`) : nom et version de l'app, pas de version de macOS ; écrit tel quel dans la page de confidentialité.
- Docs : guide EN/FR (prise en main § Mise à jour, réglages, confidentialité), `CHANGELOG.md` (*Unreleased*), `CONTRIBUTING.md` § Releases, `ARCHITECTURE.md`, `IDEAS.md`, D-026, D-004 marquée remplacée.

**Échecs :**
- Copie modifiée sans re-signature → `generate_appcast` : « Skipped AirBattery-Plus-1.10.1.dmg … The app failed Apple Code Signing checks … Code=-67030 ». Attendu : il vérifie la signature de code. Re-signée ad hoc pour l'essai.
- `hdiutil attach/detach` : avertissements de dépréciation sous macOS 27 (comme `hdiutil create`, suite 13) ; sans effet.
- Build Debug lancé directement depuis le shell (`…/Contents/MacOS/AirBattery Plus`) → arrêt immédiat, rapport `~/Library/Logs/DiagnosticReports/AirBattery Plus-2026-10-25-185757.ips` : « This app has crashed because it attempted to access privacy-sensitive data without a usage description … NSBluetoothAlwaysUsageDescription ». La clé est bien dans l'`Info.plist` du build : lancée depuis un shell, l'app a ce shell pour processus responsable aux yeux de TCC. **Ce rapport n'est pas un crash de l'app** (ne pas le compter au prochain relevé). Relancé avec `open -n` : démarre, Sparkle sans erreur ; arrêté, copie désenregistrée (`pluginkit -r`, `lsregister -u`), widget de `/Applications` réenregistré.

**Décisions :** D-026 (remplace D-004)
**Testé sur appareil réel :** non. Il faut une première version avec Sparkle installée à la main, puis la suivante livrée par Sparkle (Gatekeeper à observer).
**Prochaine étape :** PR ; puis release de la première version avec Sparkle, installée à la main par Côme, et une seconde pour essayer la mise à jour.

## 2026-10-25 (suite 24) — Release 1.11.0 (pre-release), première version avec Sparkle

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1. Clé privée sauvegardée par Côme (fichier d'export supprimé, vérifié : absent du Bureau). PR #46 fusionnée avec son accord (`main` @ `669f194`). Branche `release/1.11.0`. Numéro choisi avec Côme : 1.11.0 (nouvelle fonction) plutôt que 1.10.1.

**Fait :**
- `c75e4b7` : version 1.11.0 (`CURRENT_PROJECT_VERSION` 1110). *Unreleased* → `## 1.11.0`, avec la note sur l'accès au réseau local.
- Build Release propre (`clean build`, `build/DerivedData-release`). DMG `AirBattery-Plus-1.11.0.dmg` depuis un dossier du scratchpad (app + raccourci Applications), `hdiutil verify` OK. SHA-256 `b4b1f2bd18c76a3ed79bc3f9c046636d5e4b52ff0517b03ca3a9a41139398c5f`.
- App du DMG : 1.11.0 (1110), widget 1.11.0, `SUFeedURL` et `SUPublicEDKey` du fork, pas de `SUEnableAutomaticChecks`, `codesign --verify --deep --strict` OK, équipe `PCH7VR8GPS`, 5 `.lproj`, Sparkle.framework, outils libimobiledevice présents, aucune trace de `demoDevices`.
- `scripts/update-appcast.sh` sur ce DMG : entrée 1.11.0 signée, ajoutée à `appcast.xml` sur la branche. Signature identique à celle de `sign_update --account io.github.msieurpafi.AirBattery` (ed25519 est déterministe). **Le DMG publié doit être exactement ce fichier**, sinon la signature ne correspond plus.
- Copies de build désenregistrées (`pluginkit -r`, `lsregister -u`), `build/DerivedData-release` supprimé ; un seul widget enregistré, celui de `/Applications` (1.10.0).

**Ordre de publication :** tag et pre-release avec ce DMG d'abord, fusion de la PR (qui porte `appcast.xml`) ensuite.
**Échecs :** —
**Testé sur appareil réel :** en attente de Côme (installation à la main de la 1.11.0).
**Prochaine étape :** test de Côme, publication, fusion ; puis une 1.11.1 pour essayer une mise à jour livrée par Sparkle (Gatekeeper).

## 2026-10-25 (suite 25) — 1.11.0 publiée

**Contexte :** suite 24. Test de Côme : 1.11.0 installée à la main, « tout fonctionne ». Il a accepté les vérifications automatiques à la question du deuxième lancement.

**Fait :**
- **Vérification avant publication** : PlistBuddy sur `/Applications` → 1.11.0 (1110), `SUPublicEDKey` du fork ; processus lancé à 19:08 ; widget 1.11.0 enregistré (un seul) ; aucun nouveau rapport de plantage (le seul récent, 18:57, est le lancement depuis le shell de la suite 23). Préférences Sparkle : `SUEnableAutomaticChecks = 1`, `SUAutomaticallyUpdate = 1` (téléchargement et installation automatiques aussi activés), `SUSendProfileInfo = 0`, `SULastCheckTime` 18:08:54 UTC : la première vérification a eu lieu, sur le flux vide.
- Première tentative de publication refusée par le mode automatique (« Create Public Surface ») : la réponse de Côme n'autorisait pas explicitement la publication. Rien n'avait été créé (pas de tag) ; accord explicite demandé, puis obtenu.
- Tag annoté `v1.11.0` sur `c75e4b7`, poussé. Pre-release publiée : https://github.com/MsieurPafi/AirBattery-Plus/releases/tag/v1.11.0 (DMG + `.sha256`). DMG retéléchargé : même SHA-256 ; adresse du flux → HTTP 200.
- PR #47 fusionnée (`main` @ `ebef8b6`). `appcast.xml` servi par `raw.githubusercontent.com` : entrée 1.11.0 (1110) avec l'adresse de la release.

**Testé sur appareil réel :** oui, par Côme (installation à la main, réglages, question du deuxième lancement).
**Pour le test de la 1.11.1 :** avec `SUAutomaticallyUpdate = 1`, Sparkle télécharge la mise à jour en arrière-plan et l'installe **à la fermeture de l'app**, sans fenêtre. Pour la voir passer, utiliser « Rechercher des mises à jour… », ou observer la version après avoir quitté puis relancé l'app. Sparkle vérifie toutes les 24 h par défaut.
**Prochaine étape :** une 1.11.1 pour valider une mise à jour livrée par Sparkle (Gatekeeper, accès au réseau local, widget) ; ou CI / Nearcast v2, au choix de Côme.

## 2026-10-25 (suite 26) — 1.11.1 préparée pour tester une mise à jour par Sparkle

**Contexte :** PR #48 fusionnée avec l'accord de Côme (`main` @ `edcc55f`). Branche `release/1.11.1`. 1.11.0 installée chez Côme, vérification et installation automatiques activées.

**Fait :**
- `7f08ac5` : version 1.11.1 (`CURRENT_PROJECT_VERSION` 1111). Aucun changement de l'app : version de test de la mise à jour, dit tel quel dans le CHANGELOG.
- Build Release propre, DMG `AirBattery-Plus-1.11.1.dmg` (`hdiutil verify` OK), SHA-256 `5179f7e821421b017e8b02858fd03aa9953dc93c880d3e3cc1b098e0d01acd03`. App : 1.11.1 (1111), widget 1111, clé du fork, `codesign --verify --deep --strict` OK, équipe `PCH7VR8GPS`, pas de mode démo.
- **Exigence de signature** : Sparkle refuse une mise à jour dont la signature de code ne satisfait pas l'exigence désignée de l'app installée. Celle de la 1.11.0 : `identifier "io.github.msieurpafi.AirBattery" and anchor apple generic and certificate leaf[subject.CN] = "Apple Development: … (D8K49NUSH7)" and certificate 1[…6.2.1] exists`. Vérifiée sur la 1.11.1 avec `codesign -v -R=…` : satisfaite. Elle dépend du nom du certificat de développement : si un jour Xcode signe avec un autre certificat (autre nom), les mises à jour seront refusées par la version installée (la clé EdDSA seule ne suffit pas quand les deux apps sont signées). À revérifier à chaque release.
- `appcast.xml` : 1.11.1 ajoutée (signature identique à `sign_update`), 1.11.0 conservée.
- Copies de build désenregistrées, `build/DerivedData-release` supprimé, widget de `/Applications` seul enregistré.

**Testé sur appareil réel :** pas encore : le test passe par la publication (le flux est lu sur `main`).
**Prochaine étape :** accord de Côme pour publier la 1.11.1 et fusionner l'appcast, puis son test (checklist dans le résumé de la PR).

## 2026-10-25 (suite 27) — Mise à jour 1.11.0 → 1.11.1 par Sparkle : validée

**Contexte :** 1.11.1 publiée (tag `v1.11.1` sur `7f08ac5`, https://github.com/MsieurPafi/AirBattery-Plus/releases/tag/v1.11.1, DMG retéléchargé : même SHA-256), PR #49 fusionnée avec l'accord de Côme (`main` @ `acfc1b4`). Le CDN de `raw.githubusercontent.com` a servi l'ancien flux environ 40 s après la fusion.

**Fait :**
- Test de Côme : « Rechercher des mises à jour… » → 1.11.1 proposée, téléchargée, installée, relancée ; « AirBattery Plus v1.11.1 » dans les réglages. **Pas de demande d'accès au réseau local.**
- Vérifié : 1.11.1 (1111), signature valide, pas de quarantaine, `spctl -a` « rejected » (attendu, non notarisée) sans effet, processus relancé à 19:17:30, widget 1.11.1 seul enregistré, aucun rapport de plantage, `SULastCheckTime` 18:17:30 UTC.
- Pourquoi pas de demande d'accès au réseau local : UUID d'exécutable identiques entre la 1.11.0 et la 1.11.1 (pas de changement de code), déjà connus de `nesessionmanager`. Correction datée de la note 8 de COMPAT, guide EN/FR ajusté (« après la plupart des mises à jour »).
- Non vérifié : l'accès au réseau local en pratique (aucun iPhone en Wi-Fi ni en USB au moment de la vérification : `idevice_id -l` et `-n` vides).

**Décisions :** D-026 complétée (vérification faite).
**Testé sur appareil réel :** oui, par Côme.
**Prochaine étape :** au choix de Côme : CI GitHub Actions ; Nearcast v2 (#41) ; pistes de l'analyse.

## 2026-10-25 (suite 28) — Intégration continue (D-027)

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `37d2dd8`. Branche `ci/github-actions`. Avant cela, relecture de la doc à la demande de Côme : le README (EN/FR) disait encore « Rien n'est envoyé sur internet » → PR #51.

**Fait :**
- Images GitHub relues (`actions/runner-images`, `images/macos/`) : `xcode-27` (preview, annoncée dans actions/runner-images#14404) = macOS 27.0.1 (26A434), image 20261023, Xcode 27.1 (27A9275) par défaut, 27.0 et 27.2 RC aussi ; `macos-26` = macOS 26.6.2, Xcode 26.6 au plus. Dépôt public : minutes macOS gratuites.
- Build Release non signé en local (`CODE_SIGNING_ALLOWED=NO`, `build/DerivedData-ci`) : OK, puis désenregistré et supprimé.
- `scripts/ci-checks.sh` : passe en local. Échecs provoqués : entrée d'appcast sans signature → « Unsigned: 1.11.1 », sortie 1 ; préfixe modifié dans `AppIdentifiers.swift` → sortie 1. Fichiers remis en état avec `git checkout`.
- `.github/workflows/ci.yml` ; docs : `CONTRIBUTING.md` § Continuous integration, `ARCHITECTURE.md`, `IDEAS.md`, D-027.

**Échecs :**
- Premier essai d'échec provoqué avec `sed '0,/…/s///'` : syntaxe GNU, sans effet avec le `sed` BSD de macOS (aucune signature retirée, contrôle passé). Refait en Python.

**Décisions :** D-027
**Testé sur appareil réel :** sans objet.
**Prochaine étape :** premier passage du workflow sur la PR.

## 2026-10-25 (suite 29) — Premier passage du CI, fusion

**Fait :**
- Auto-fix de l'app Claude activé par Côme pour la PR #52 (relance de la session en cas d'échec du CI ; ne fusionne rien).
- Premier run (`40221352590`, PR #52) : **succès en 3 min 20 s** (18:27:45 → 18:31:04 UTC) sur l'image `xcode-27` : macOS 27.0.1, Xcode 27.1. Toutes les étapes en succès : contrôles rapides (« All checks passed. »), `swift test` (12 tests), builds Debug et Release non signés, contrôle du produit.
- PR #52 (CI) et #51 (README) fusionnées avec l'accord de Côme (`main` @ `e7bb70b`). Runs sur `main` déclenchés par les deux fusions ; le second annule le premier (`concurrency`, voulu).

**Décisions :** D-027
**Prochaine étape :** au choix de Côme : Nearcast v2 (#41) ; pistes de l'analyse (batterie du Mac sur notification, relecture des accessoires Magic moins fréquente, indexation par identifiant seul).

## 2026-10-25 (suite 30) — CI obligatoire sur `main`

**Fait :**
- PR #53 fusionnée après son CI (succès, 5 min 10 s ; `main` @ `3c6cade`). Run de `main` après la fusion de #51 : succès ; celui de #52 annulé par la `concurrency` (voulu).
- À la demande de Côme : ruleset « main: CI required » (`25833609`) créé par `gh api -X POST repos/MsieurPafi/AirBattery-Plus/rulesets` : suppression et force-push interdits, PR obligatoire (0 approbation), vérification `build` de GitHub Actions obligatoire, sans contournement. Relu avec `gh api repos/…/rules/branches/main` : `deletion`, `non_fast_forward`, `pull_request`, `required_status_checks`.
- Côme a demandé pourquoi l'auto-merge : proposé seulement pour « fusionner quand le CI passe » sans attendre ; pas activé (D-010). Branche `dev` évoquée par Côme : pas nécessaire (D-027, ajout).

**Décisions :** D-027 (ajout)
**Prochaine étape :** vérifier sur cette PR que la fusion est bloquée tant que le CI n'est pas passé.

## 2026-10-25 (suite 31) — Batterie du Mac lue sur notification

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `130d548`. Branche `perf/power-source-notifications`. Ordre choisi par Côme : batterie du Mac sur notification, puis accessoires Magic relus moins souvent, puis #210 si pas trop complexe ; indexation par identifiant seul mise de côté ; grosse étude de Nearcast v2 ensuite.

**Fait :**
- `PowerSourceMonitor` (`AirBatteryApp.swift`) : `IOPSNotificationCreateRunLoopSource` sur la boucle principale (`commonModes`), `NSProcessInfoPowerStateDidChange`, `NSWorkspace.didWakeNotification`, minuterie de secours de 60 s (tolérance 10 s). Chaque lecture poste `.internalBatteryChanged`.
- `mainBatteryView` : plus de lecture de la batterie toutes les secondes (`mainTimer`) ; mise à jour sur `.internalBatteryChanged`, à l'apparition et sur `onChange` des réglages d'affichage et des valeurs de test (`test_*`).
- Mesure avec `top -l 4 -s 60 -pid … -stats pid,cpu,idlew,time` (3 min) :
  - 1.11.1 installée (lancée depuis 30 min) : réveils au repos 29, 29, 31, 31 par minute ; temps CPU 14,65 → 15,19 s (0,18 s/min).
  - build Release de la branche (lancé 20 s avant) : réveils 0, 0, 0, 1 ; temps CPU 0,55 → 1,05 s (0,17 s/min).
  - Le temps CPU ne baisse pas : il vient surtout du reste (`system_profiler`, scans). Le gain porte sur les réveils.
- Pas de notification pendant 90 s de `log stream --level debug` : attendu, le Mac était sur secteur, bloqué à 80 % et pas en charge (`pmset -g batt`). Le message de débogage « Power source changed » sert à le vérifier au prochain test.
- Côme a vu son app quittée environ 4 min pendant la mesure ; 1.11.1 relancée, widget de `/Applications` seul enregistré, copies de build désenregistrées.

**Testé sur appareil réel :** non (débrancher et rebrancher le chargeur : à faire par Côme au test de la prochaine version).
**Prochaine étape :** accessoires Magic relus moins souvent (fréquence à valider avec Côme).

## 2026-10-25 (suite 32) — Accessoires relus une fois par intervalle ; issue #56

**Contexte :** branche `perf/accessories-per-interval`, partie de `perf/power-source-notifications` (PR #55, pas encore fusionnée).

**Fait :**
- Issue [#56](https://github.com/MsieurPafi/AirBattery-Plus/issues/56) créée avec l'accord de Côme : indexation par identifiant seul, mise de côté (renvoi vers D-025). IDEAS y renvoie.
- `Scheduler` : `system_profiler` + accessoires (`MagicBattery.scanDevices`) toutes les `min(intervalle, 300 s)` au lieu de 0,4 × intervalle ; écriture des données des widgets gardée à 0,4 × intervalle. Fréquence validée par Côme (« once per refresh interval »).
- Plafond de 5 min ajouté après relecture : l'intervalle va jusqu'à 99 min (`SSteper … max: 99`) et « Retirer l'appareil hors ligne » commence à 20 min (`disappearTime`) ; sans plafond, un accessoire aurait disparu entre deux lectures dès 21 min d'intervalle (avant : dès 50 min). Les accessoires restent lus au lancement (`MagicBattery.startScan`) et à chaque connexion (`deviceIsConnected`).
- Mesure (PID distincts « from system_profiler » dans les journaux de `bluetoothd`, 6 min, après 2 min de stabilisation) : 1.11.1 installée 17 (20:41:30–20:47:30) ; build Release de la branche 10 (20:49:56–20:55:56). Un premier comptage de la référence englobait le relancement de l'app (20) puis une fenêtre trop courte (boucle d'attente en syntaxe bash sous zsh : « condition expected: < ») : refait.
- App de Côme arrêtée environ 9 min pour la mesure ; 1.11.1 relancée, widget de `/Applications` seul enregistré.

**Testé sur appareil réel :** non (rien de visible : niveaux des accessoires mis à jour moins souvent).
**Prochaine étape :** #210, après évaluation de sa complexité.

## 2026-10-25 (suite 33) — #210 mise de côté ; décrochages Wi-Fi de l'iPhone (lecture seule)

**Contexte :** `main` @ `446a228` (PR #55 puis #57 fusionnées après leur CI, avec l'accord de Côme). Branche `docs/wifi-dropouts`. iPhone de Côme posé sur le bureau, inutilisé depuis un moment.

**Fait :**
- **#210 évaluée, mise de côté** avec Côme (UPSTREAM.md) : le problème qu'elle corrige (« Ignoring … (Pariable=false) » de `usbmuxd`) n'apparaît pas sur macOS 27.0.1 alors que l'iPhone utilise une adresse Wi-Fi privée.
- **Décrochages :** `log show --last 6h --predicate 'process == "usbmuxd" …'` : 462 « Attaching DeviceID », 453 « Interface already torn down » + détachement « sent from MuxInterface », 10 détachements par Bonjour. Attachement toutes les 38 s (médiane ; 3 s à 280 s), **durée médiane 6 s** (0 à 273 s), 65 à 85 par heure, régulier sur 6 h. Cohérent avec l'économie d'énergie du Wi-Fi d'un iPhone inactif (hypothèse, non prouvée).
- **Lecture comme le fait l'app**, 3 min, toutes les 5 s (`idevice_id -n` puis `ideviceinfo -n -q com.apple.mobile.battery`) : iPhone visible 8 fois sur 36 ; lecture réussie 7 fois sur 8 (82 %, pas en charge), un échec « Could not connect to lockdownd: Mux error (-8) » en fin de fenêtre.
- Journaux de l'app sur 6 h : 12 « Could not parse Watch battery info » (chacun suit une lecture réussie de l'iPhone : la Watch n'est pas lue quand l'iPhone est en veille) ; 30 « Start scanning » (lancements de la journée, dont mes copies de test).
- **Conséquence probable :** l'app ne lit l'iPhone en Wi-Fi que si son scan (toutes les 15 s) tombe dans une fenêtre d'environ 6 s : lectures irrégulières, marque « ⚠︎ » après 10 min sans lecture, et retrait de la liste après 20 min (`disappearTime`). Pourrait expliquer une partie des « iPhone qui disparaît » (upstream #192/#194) sur macOS 26/27. Non vérifié : à regarder dans la liste (« ⚠︎ » devant l'iPhone ?).

**Échecs :**
- `timeout 10 ideviceinfo …` → « command not found: timeout » : `timeout` n'existe pas sur macOS (GNU coreutils). Refait avec `perl -e 'alarm 10; exec @ARGV'`.
- **Correction de la suite 31 :** la vérification des notifications de la batterie (`timeout 90 /usr/bin/log stream …`) n'a pas tourné, pour la même raison : sa sortie vide ne prouve rien. « Pas de notification pendant 90 s […] attendu » est faux. La vérification reste à faire (débrancher et rebrancher le chargeur avec le message de débogage « Power source changed »).

**Testé sur appareil réel :** lecture seule, sans action de Côme.
**Pistes ouvertes :** lire l'iPhone dès que `usbmuxd` l'attache (abonnement aux événements, `usbmuxd_events_subscribe` / `idevice_event_subscribe` : nouvel outil à compiler, accord de Côme nécessaire), ou interroger `idevice_id -n` plus souvent tant que l'iPhone n'a pas été lu.
**Prochaine étape :** Côme regarde si son iPhone porte un « ⚠︎ » dans la liste ; décision sur la piste.
## 2026-10-26 — Journal des lectures d'iPhone, iPad et Watch

**Contexte :** macOS 27.0.1 (26A434), Xcode 27.1, `main` @ `446a228`. Branche `feat/idevice-read-log`. Relevé des plantages en début de session : rien de nouveau (dernier rapport : `AirBattery Plus-2026-10-25-185757.ips`, lancement depuis le shell, suite 23 ; dernier `comptest` le 2026-10-22).
**Objectif :** savoir si l'iPhone de Côme reste vraiment plus de 10 à 20 min sans lecture en Wi-Fi (suite 33) avant de choisir un correctif. Côme n'a jamais remarqué de « ⚠︎ », sans certitude.

**Fait :**
- Inconvénients des deux correctifs possibles exposés à Côme : outil séparé abonné aux événements de `usbmuxd` (binaire et processus permanent en plus) ou dialogue direct de l'app avec `/var/run/usbmuxd` (protocole non documenté par Apple, pas de binaire). Dans les deux cas : remplace les ~480 lancements d'`idevice_id` par heure, on lit l'iPhone pendant ses fenêtres de réveil sans le réveiller, lectures toujours plafonnées à une par intervalle. Choix de Côme : mesurer d'abord.
- `IDeviceBattery.writeBatteryInfo` : message `notice` à chaque lecture réussie (« Read iPhone <nom> over Wi-Fi: 85% », Watch comprise) et à chaque échec de connexion (« Could not reach a device over Wi-Fi »). Nom privé dans les journaux, type, connexion et niveau publics.
- Les journaux de l'app ne permettaient pas de mesurer l'ancienneté de la dernière lecture : les « Could not parse Watch battery info » (03:58, 06:46, 07:38, 09:22, 11:39) ne sont émis que si la Watch échoue, donc les écarts ne sont que des majorants. Pas de lecture via AppleScript : elle aurait déclenché une demande d'autorisation (Automatisation) chez Côme, et le dictionnaire n'expose pas la date de lecture.
- Copie de test (Release) à la place de l'app de Côme, 5 min (13:39:48 → 13:44:48) : « Could not reach a device over Wi-Fi » au lancement, puis iPhone (85 %) et Watch (56 %) lus en Wi-Fi à 13:40:49 et 13:42:18, plus rien jusqu'à la fin. 1.11.1 relancée, widget de `/Applications` seul enregistré.

**Testé sur appareil réel :** oui (lecture seule, iPhone et Watch de Côme).
**Prochaine étape :** une journée d'observation avec une version qui contient ce journal (release à faire), puis relevé : `log show --last 1d --predicate 'subsystem == "io.github.msieurpafi.AirBattery" AND category == "idevice"'`.

## 2026-10-26 (suite 1) — Release 1.12.0 préparée

**Contexte :** PR #58 fusionnée après son CI, avec l'accord de Côme (`main` @ `79e1254`). Conflit de journal sur #59 (deux entrées ajoutées en fin de fichier) : `origin/main` fusionné dans `feat/idevice-read-log` (`c18701c`), les deux entrées gardées dans l'ordre. Branche `release/1.12.0` partie de `feat/idevice-read-log`.

**Fait :**
- `cad45b6` : version 1.12.0 (`CURRENT_PROJECT_VERSION` 1120). *Unreleased* → `## 1.12.0`, avec la note sur l'accès au réseau local (le code change : nouvel UUID d'exécutable, COMPAT note 8).
- Build Release propre, DMG `AirBattery-Plus-1.12.0.dmg`, `hdiutil verify` OK, SHA-256 `2b57f73544cc07f655c4ac4a5284f83324bc18e4aca8c840e7bdf33179255965`. App : 1.12.0 (1120), widget 1120, flux et clé du fork, `codesign --verify --deep --strict` OK, **exigence de signature de la 1.11.1 installée satisfaite** (`codesign -v -R=…`), pas de mode démo, nouveaux messages de journal présents.
- `appcast.xml` : 1.12.0 ajoutée (signature identique à `sign_update`), 1.11.1 et 1.11.0 conservées. Copies de build désenregistrées, `build/DerivedData-release` supprimé.

**Échecs :**
- `hdiutil create -quiet … 2>/dev/null && …` : pas de DMG ni d'erreur visible au premier essai (cause non identifiée, sortie masquée) ; le deuxième essai, sortie filtrée, l'a créé ; le troisième a échoué sur « create failed - Le fichier existe ». DMG vérifié (`hdiutil verify`, contenu inspecté) avant usage. Ne plus masquer la sortie d'`hdiutil`.

**Testé sur appareil réel :** pas encore (checklist dans la PR de release).
**Prochaine étape :** fusion de #59, accord de Côme pour publier, mise à jour par Sparkle chez lui, puis une journée d'observation.

## 2026-10-27 — 1.12.0 testée ; lectures de l'iPhone sur une journée

**Contexte :** macOS 27.0.1 (26A434). 1.12.0 (1120) installée par Sparkle, lancée le 26/10 à 13:56:56. Côme a pris le train et utilisé son Mac à destination entre-temps. Relevé des plantages : rien de nouveau (dernier `comptest` le 22/10).

**Test de Côme (checklist de la PR #60) :**
- Mise à jour par Sparkle : OK. **Pas de demande d'accès au réseau local** : normal, Nearcast désactivé (COMPAT note 8, précision du jour).
- Chargeur débranché puis rebranché : l'icône de la barre des menus change tout de suite. **Lecture de la batterie sur notification validée.**
- Appareils et widget : OK.

**Lectures de l'iPhone** (`log show --start "2026-10-26 13:57:00" … category == "idevice"`, croisé avec les veilles de `pmset -g log` : `Sleep`/`DarkWake` = Mac en veille, `Wake` = réveillé) :
- 146 lectures de l'iPhone, **toutes en Wi-Fi** ; 136 de la Watch ; 10 « Could not parse Watch battery info » ; aucun « Could not reach » après le lancement.
- Mac réveillé 19,5 h, en 119 périodes. Écart médian entre deux lectures : 1,8 min.
- **47 écarts de plus de 10 min** (seuil du « ⚠︎ »), 246 min au-delà du seuil, soit 21 % du temps réveillé ; le plus long : 18 min. **Aucun écart de plus de 20 min** : l'iPhone n'a jamais pu disparaître de la liste (`disappearTime` = 20 min).
- Le soir à la maison (26/10 20:12 → 23:05, Mac réveillé sans interruption) : 105 lectures en 173 min.
- Limite : on ne sait pas quand l'iPhone était hors de portée (train, trajets) ; une partie des écarts y correspond peut-être.

**Conclusion provisoire :** pas de disparition chez Côme ; un « ⚠︎ » possible par moments. Correctif (lecture sur les événements de `usbmuxd`) facultatif, plus intéressant pour la conso (~480 lancements d'`idevice_id` par heure) que pour la fiabilité.
**Testé sur appareil réel :** oui, par Côme.
**Prochaine étape :** décision de Côme sur le correctif ; sinon, Nearcast v2 (#41).

## 2026-10-27 (suite 1) — iPhone, iPad et Watch lus sur les événements d'`usbmuxd` (D-028)

**Contexte :** `main` @ `505b6ab` (PR #61 fusionnée après son CI, avec l'accord de Côme ; doc remise à jour avant de commencer : guide EN/FR § Refresh, suivis de l'analyse, IDEAS, CLAUDE.md). Branche `feat/usbmuxd-events`.

**Fait :**
- Sonde en lecture seule (`listen.py` dans le scratchpad : socket `/var/run/usbmuxd`, requête « Listen ») : « Result 0 », « Attached » de l'iPhone en Wi-Fi (`ConnectionType` = `Network`, `SerialNumber` = UDID) puis « Detached » 94 s plus tard.
- `Shared/Core/Usbmuxd.swift` + `Tests/AirBatteryCoreTests/UsbmuxdTests.swift` (6 tests ; 18 au total, `swift test`).
- `UsbmuxdListener` et `readIfDue` dans `IDeviceBattery.swift` ; la minuterie de 15 s parcourt la liste des appareils attachés, ou retombe sur l'ancien scan.
- **Compter les lancements d'outils :** l'échantillonnage de `ps` toutes les 50 ms rate presque tout (0 `idevice_id` vu en 3 min sur la 1.12.0). Le noyau consigne une ligne par lancement : « vm: idevice_id[pid] triggered unnest of range … of DYLD shared region » ; PID distincts comptés avec `log show --predicate 'process == "kernel" AND eventMessage CONTAINS "triggered unnest"'` (script `launches.sh`, scratchpad).
- Mesure, 6 min : 1.12.0 installée (12:01:04 → 12:07:04) : `idevice_id` 32, `ideviceinfo` 3, `comptest` 1. Build Release de la branche, après 2 min de stabilisation (12:09:21 → 12:15:21) : `idevice_id` **0**, `ideviceinfo` 8, `comptest` 3 ; iPhone et Watch lus en Wi-Fi à 12:08:44, 12:10:01, 12:12:04, 12:13:05 et 12:14:12. « Listening to usbmuxd device events » 0 s après le lancement.
- L'iPhone annonce aujourd'hui une autre adresse privée (`fe:…`) qu'hier (`ee:34:…`) : sans effet, l'app suit l'UDID.
- 1.12.0 relancée, widget de `/Applications` seul enregistré, pas de nouveau rapport de plantage.

**Testé sur appareil réel :** oui, en lecture (iPhone et Watch de Côme en Wi-Fi). Pas testé : USB, iPad, Pencil, redémarrage d'`usbmuxd`.
**Décisions :** D-028
**Prochaine étape :** PR ; test de Côme en USB (brancher puis débrancher l'iPhone) avec la prochaine version.

## 2026-10-27 (suite 2) — Release 1.13.0 préparée

**Contexte :** branche `release/1.13.0`, partie de `feat/usbmuxd-events` (PR #62, CI en cours au moment de la préparation).

**Fait :**
- `1fb3eb1` : version 1.13.0 (`CURRENT_PROJECT_VERSION` 1130). *Unreleased* → `## 1.13.0`. Note sur le réseau local limitée aux utilisateurs de Nearcast (COMPAT note 8, précision du 2026-10-27).
- Build Release propre, DMG `AirBattery-Plus-1.13.0.dmg` (sortie d'`hdiutil` laissée visible, suite 1 du 26/10), `hdiutil verify` OK, SHA-256 `9f5a430d7bc3362e2cc7ed4beb40a7496b7ce5969380d220676111c1754fd303`. App : 1.13.0 (1130), widget 1130, flux et clé du fork, `codesign --verify --deep --strict` OK, exigence de signature de la 1.12.0 installée satisfaite, pas de mode démo, code d'écoute d'`usbmuxd` présent.
- `appcast.xml` : 1.13.0 ajoutée (signature identique à `sign_update`). Copies de build désenregistrées, `build/DerivedData-release` supprimé.

**Testé sur appareil réel :** pas encore (checklist dans la PR de release : USB surtout).
**Prochaine étape :** fusion de #62, accord de Côme pour publier, mise à jour par Sparkle, checklist.

## 2026-10-27 (suite 3) — 1.13.0 testée : USB, « ⚠︎ » de la Watch, icône de la MX

**Contexte :** 1.13.0 installée par Sparkle (lancée à 12:37:33). Relevé des plantages : rien de nouveau. Branche `fix/usb-read-and-ble-type`.

**Retours de Côme et analyse :**
- **iPhone branché en USB :** l'indicateur de charge est apparu « quelques dizaines de secondes » après. Journaux : dernière lecture en Wi-Fi à 13:16:54, lecture en USB à 13:18:05. Cause : la lecture sur événement respectait le délai d'une lecture par intervalle (D-028), donc le branchement juste après une lecture en Wi-Fi attendait la minute. **Corrigé :** lecture forcée à chaque arrivée en USB (`readIfDue(…, force: !network)`).
- **« ⚠︎ » devant la Watch au réveil, disparu aussitôt :** normal. Mac en veille de 12:43 à 13:16:50 (`pmset -g log`, avec un réveil complet de 10 s à 13:01:38) ; dernière lecture à 13:01:40, donc plus de 10 min au réveil ; nouvelle lecture 4 s après (13:16:54).
- **Souris MX Anywhere 3 avec l'icône Bluetooth :** `system_profiler` la donne bien en `Mouse`. La source BLE (PR #2) prend le type dans le dernier relevé de `system_profiler` au moment de créer l'appareil (`BLEBattery.getType`), et ne le corrige jamais ensuite. L'app a redémarré à 12:37 (mise à jour) et la MX s'est reconnectée à 12:41:35 : lue avant d'apparaître dans un relevé, elle a reçu `general_bt`. Bug antérieur à la 1.13.0. **Corrigé :** un appareil `general_bt` reprend le type du relevé à chaque lecture.

**Test (build Release de la branche à la place de la 1.13.0, 13:24:53 → 13:28:25) :** lecture en USB au lancement ; iPhone débranché vers 13:25:50 → « Could not reach a device over Wi-Fi » à 13:25:53, puis lectures en Wi-Fi à 13:26:09 et 13:27:24 ; rebranché → lecture en USB à 13:28:09, 45 s après la précédente (l'ancien délai l'aurait repoussée au-delà de 13:28:24). Correction de l'icône non vérifiée (le cas ne s'est pas reproduit dans la copie de test). 1.13.0 relancée, widget de `/Applications` seul enregistré.

**Testé sur appareil réel :** oui, par Côme (débranchement et rebranchement de l'iPhone).
**Prochaine étape :** PR, puis 1.13.1 si Côme le souhaite.

## 2026-10-27 (suite 4) — Release 1.13.1 préparée

**Contexte :** branche `release/1.13.1`, partie de `fix/usb-read-and-ble-type` (PR #64, CI en cours au moment de la préparation).

**Fait :**
- `29282ca` : version 1.13.1 (`CURRENT_PROJECT_VERSION` 1131). *Unreleased* → `## 1.13.1`.
- Build Release propre, DMG `AirBattery-Plus-1.13.1.dmg`, `hdiutil verify` OK, SHA-256 `3369212cd435d606fa73bc22c03bf234ca4c1cde01e63328adc06ce0e9bfc9c9`. App : 1.13.1 (1131), widget 1131, flux et clé du fork, `codesign --verify --deep --strict` OK, exigence de signature de la 1.13.0 installée satisfaite, pas de mode démo.
- `appcast.xml` : 1.13.1 ajoutée (signature identique à `sign_update`). Copies de build désenregistrées, `build/DerivedData-release` supprimé.

**Prochaine étape :** fusion de #64, accord de Côme pour publier ; après la mise à jour, l'icône de la MX doit redevenir une souris.

## 2026-10-27 (suite 5) — 1.13.1 testée ; état « branché » de l'iPhone

**Contexte :** 1.13.1 installée par Sparkle (lancée à 17:31:32). Relevé des plantages : rien de nouveau. Branche `fix/usb-charging-state`.

**Retours de Côme :**
- Icône de la MX Anywhere 3 redevenue une souris : **correctif de la 1.13.1 validé**.
- iPhone branché en USB : en charge dans l'app au bout de 65 à 69 s. Journaux : lecture en USB 14 s après la lecture en Wi-Fi (17:31:52), donc la lecture forcée part bien ; l'état de charge n'arrive qu'à la lecture suivante (17:33:03).

**Analyse :**
- Premier essai (build : deuxième lecture 10 s après le branchement, état de charge dans les journaux) : branché vers 17:43:39 → 85 % sans charge à 17:43:40 et à 17:43:50, en charge à 17:44:51 (+71 s). « 1 min 10 » vu par Côme.
- Relevé toutes les 2 s (`ideviceinfo -q com.apple.mobile.battery`, script en arrière-plan) : branché vers 17:47:12 → `ExternalConnected: true` dès 17:47:14, `BatteryIsCharging: true` à 17:47:31 (+17 s) ; débranché → les deux tombent aussitôt. **iOS annonce le câble tout de suite, la charge 15 s à plus d'une minute après.**

**Fait :**
- `BatteryParsing.ideviceBattery` renvoie aussi `state` : 1 en charge, 5 branché sans charge (`ExternalConnected`, valeur déjà prévue par l'app : icône de prise, alerte « batterie faible » suspendue, « ⚡︎ » dans la barre des menus), 0 sinon ; `comptest` (Watch) sans `ExternalConnected` → 0. Test unitaire ajouté (19 au total).
- Deuxième lecture 10 s après un branchement en USB ; appareil attaché en USB et en Wi-Fi lu en USB ; état (« charging », « plugged in ») dans les journaux.
- Test (build Release à la place de la 1.13.1, 17:50:04 → 17:53:24) : branché vers 17:52:55 → « Read iPhone over USB: 86%, plugged in » à 17:52:56 ; Côme : icône de prise en quelques secondes. La deuxième lecture (17:53:07) a échoué (« Could not reach a device over USB ») : l'iPhone finissait sans doute d'établir sa connexion USB ; sans conséquence, la suivante passera par l'intervalle.
- 1.13.1 relancée, widget de `/Applications` seul enregistré.

**Testé sur appareil réel :** oui, par Côme.
**Prochaine étape :** PR, puis 1.13.2 si Côme le souhaite.

## 2026-10-27 (suite 6) — Release 1.13.2 préparée

**Contexte :** branche `release/1.13.2`, partie de `fix/usb-charging-state` (PR #66, CI en cours au moment de la préparation).

**Fait :**
- `e78e8dd` : version 1.13.2 (`CURRENT_PROJECT_VERSION` 1132). *Unreleased* → `## 1.13.2`.
- Build Release propre, DMG `AirBattery-Plus-1.13.2.dmg`, `hdiutil verify` OK, SHA-256 `dacae2cd3164771793069fee3a03d3d173e34a387dcdc360ecaa52de64686473`. App : 1.13.2 (1132), widget 1132, flux et clé du fork, `codesign --verify --deep --strict` OK, exigence de signature de la 1.13.1 installée satisfaite, pas de mode démo.
- `appcast.xml` : 1.13.2 ajoutée (signature identique à `sign_update`). Copies de build désenregistrées, `build/DerivedData-release` supprimé.

**Prochaine étape :** fusion de #66, accord de Côme pour publier.

## 2026-10-27 (suite 7) — 1.13.2 publiée ; charge de la boîte des AirPods couvercle fermé

**Contexte :** question de Côme : la boîte des AirPods branchée n'apparaît pas en charge, contrairement à l'iPhone.

**Fait :**
- Tag `v1.13.2` sur `e78e8dd`, pre-release publiée avec l'accord de Côme : https://github.com/MsieurPafi/AirBattery-Plus/releases/tag/v1.13.2 (DMG retéléchargé : même SHA-256). PR #66 puis #67 fusionnées après leur CI (`main` @ `9b3e38b`) ; flux en ligne à jour après ~20 s.
- Copie de test (branche jetable `diag/airpods-messages`, supprimée ; diff gardé dans le scratchpad) : message de journal à chaque changement de ce que les AirPods annoncent, puis tout message Apple de type 7 ou 18, avec ou sans nom.
- Test de Côme (boîte fermée débranchée, puis branchée 2 min, ouverture ~10 s, débranchement) : 18:08:32 « open: case 68%, L 90% charging, R 99% charging » (écouteurs rangés) ; **aucun message de 18:08:32 à 18:11:32**, couvercle fermé ; 18:11:32 « open: case 72% charging » (ouverture, boîte branchée) ; 18:11:35 « case 72% » sans charge. Côme : pas de charge affichée couvercle fermé ; niveau de la boîte mis à jour à l'ouverture.
- Deuxième copie (tout type 7/18, avant le filtre sur le nom) : uniquement des messages Find My de 6 octets (`4c001202…`), sans nom ; le plus proche à −37 dBm, très probablement la boîte. Aucune information de batterie ou de charge dedans. COMPAT note 15.
- **Conclusion :** impossible couvercle fermé ; l'app affiche la charge dès l'ouverture, comme l'iPhone. Rien à changer dans le code. 1.13.1 de Côme relancée, widget de `/Applications` seul enregistré.

**Testé sur appareil réel :** oui, par Côme (AirPods Pro, boîte).
**Prochaine étape :** Côme installe la 1.13.2 ; au choix ensuite : Nearcast v2.

## 2026-10-27 (suite 8) — 1.13.2 validée ; étude de Nearcast v2

**Contexte :** macOS 27.0.1 (26A434), `main` @ `58c98ef`. Relevé des plantages : rien de nouveau. Branche `docs/nearcast-v2-study`.

**Fait :**
- **1.13.2 validée par Côme** (« ça fonctionne parfaitement ») : icône de prise dès le branchement en USB, puis l'éclair.
- **Étude de Nearcast v2** (`docs/dev/NEARCAST-V2.md`), demandée par Côme avec une question : faire coexister v1 et v2 ? Lu : `Multipeer.swift` et la dérivation de clé du fork, le client iOS AirBattery-Mobile 0.1.3 (archive, lecture seule : reçoit seulement les données, envoie `resend`, même dérivation), MultipeerKit 0.4.0 (`Security.default` = pas de chiffrement de transport, toute invitation acceptée ; `.custom` permet de filtrer les invitations).
- Réponse : **coexistence possible** (deux transceivers, deux types de service, deux codes), mais la sécurité des données retombe au niveau de v1 tant que v1 est active ; recommandation : v2 par défaut, option v1 désactivée par défaut, envoi seulement (pour le client iOS), aucune alerte v1 affichée.
- **Trouvé en passant :** l'`Info.plist` ne déclare pas `NSBonjourServices` (vérifié dans la 1.13.2 installée ; `NSLocalNetworkUsageDescription` est bien là, par `INFOPLIST_KEY_…`). Depuis macOS 15, la découverte Bonjour pourrait être bloquée sans cette clé : Nearcast v1 ne marche peut-être plus. **Non vérifié** (deux appareils nécessaires).
- `docs/dev/issues/nearcast-v2.md` renvoie à l'étude.

**Testé sur appareil réel :** non (étude).
**Prochaine étape :** réponses de Côme aux 5 questions de la section 4 de l'étude.

## 2026-10-27 (suite 9) — Nearcast v2 (D-029)

**Contexte :** réponses de Côme à l'étude : n'utilise ni Nearcast ni l'app iOS ; peut tester avec le MacBook Air de sa sœur et le MacBook Neo de ses parents ; pas de reprise de l'app iOS ; v2 seul lui semble idéal. Branche `feat/nearcast-v2`, partie de `docs/nearcast-v2-study` (PR #69).

**Fait :**
- D-029 consignée (`fd27732`).
- **Étape 1** (`7b757f9`) : `Shared/Core/NearcastProtocol.swift` + `NearcastProtocolTests.swift` (12 tests ; 31 au total) : codes de groupe (base32 de Crockford, saisie tolérante), clés HKDF (`encryption`, `authentication`), étiquette de groupe HMAC de 8 octets, enveloppe `{v, tag, box}`, AAD = version + étiquette, `Sequence` (horodatage en ms strictement croissant), `ReplayGuard` (±300 s, séquence croissante par expéditeur), jeton d'invitation (8 octets d'heure + 16 octets de HMAC, comparaison en temps constant). Première version du contrôle du jeton fautive (`isValidAuthenticationCode` attend un MAC complet de 32 octets, repli `==` non constant) : corrigée avant tout test.
- **Étape 2** : `Multipeer.swift` réécrit (v2 seul) : `encryptionPreference: .required`, invitation `.custom` avec jeton, contrôle à l'acceptation ; identifiant d'expéditeur aléatoire (`ncSenderID`) au lieu de l'UUID matériel ; données envoyées si elles changent ou toutes les 5 min ; à la connexion d'un pair, demande d'envoi et envoi de nos données ; alertes transmises par `sendNotification`. Supprimés : `isGroupIDValid`, `generateSymmetricKey`, `encryptString`, `decryptString`, `substring(from:)`, `systemUUID`, `NCMessage`. Réglages : code créé par `Nearcast.newGroupCode()`, forme canonique enregistrée. Lancement : un Group ID v1 désactive Nearcast et affiche une notification (traduite en français dans `Localizable.xcstrings`). `Info.plist` : `NSBonjourServices` = `_airbattery-n2._tcp`, `_airbattery-n2._udp`.
- **Tests locaux** (un seul Mac ; réglages relevés avant : `nearCast`, `ncGroupID`, `ncSenderID` absents ; remis à l'identique après) :
  - migration : `defaults write … nearCast -bool true` + Group ID v1 → au lancement de la copie de test, `nearCast = 0`, `ncGroupID` vide, « Nearcast turned off: the Group ID was a v1 one » ;
  - découverte : code v2 + Nearcast activé → « Nearcast is running » ; `dns-sd -B _airbattery-n2._tcp local.` voit le service sur 4 interfaces ; `ncSenderID` créé.
  - Pas de test entre deux Mac (à faire par Côme avec le Mac de sa sœur ou de ses parents).
- Reporté (IDEAS) : liste de blocage et délai d'expiration pour les appareils Nearcast.
- Docs : guide EN/FR (Nearcast : format du code, passage depuis une version précédente, incompatibilité avec l'app d'origine et l'app iOS), CHANGELOG (*Unreleased*, Sécurité et Changements), ARCHITECTURE, issue.

**Testé sur appareil réel :** en partie (un seul Mac).
**Prochaine étape :** PR ; version de test (1.14.0) à installer sur deux Mac du même réseau.

## 2026-10-27 (suite 10) — Release 1.14.0 préparée (Nearcast v2)

**Contexte :** PR #69 (étude) puis #70 (Nearcast v2) fusionnées après leur CI, avec l'accord de Côme (`main` @ `db50cf4`) ; issue #41 fermée automatiquement. Branche `release/1.14.0`.

**Fait :**
- `4afb200` : version 1.14.0 (`CURRENT_PROJECT_VERSION` 1140). *Unreleased* → `## 1.14.0`.
- Build Release propre, DMG `AirBattery-Plus-1.14.0.dmg`, `hdiutil verify` OK, SHA-256 `19da8d259d7a290f1840c7078437bf21bc2b7623825b14ce9f62b8a168e4b8e7`. App : 1.14.0 (1140), widget 1140, flux et clé du fork, `NSBonjourServices` présent, `codesign --verify --deep --strict` OK, exigence de signature de la 1.13.2 installée satisfaite, pas de mode démo ; le binaire ne contient que `airbattery-n2` (plus de `airbattery-nc`).
- `appcast.xml` : 1.14.0 ajoutée (signature identique à `sign_update`). Copies de build désenregistrées, `build/DerivedData-release` supprimé.

**Prochaine étape :** accord de Côme pour publier ; test entre deux Mac (checklist dans la PR de release).

## 2026-10-28 — Test de Nearcast v2 bloqué : alerte bloquée par macOS, bouton Réglages, collage

**Contexte :** macOS 27.0.1 (26A434), 1.14.0 installée chez Côme (lancée à 10:31:30). Relevé des plantages : rien de nouveau. Branche `fix/settings-and-alerts`.

**Retours de Côme (premier test à deux Mac) :**
- Mac de sa sœur, premier lancement de la 1.14.0 : le bouton Réglages ne faisait rien ; marche après avoir quitté et relancé. La question des mises à jour automatiques n'est venue qu'au deuxième lancement : **normal** (Sparkle ne demande qu'au deuxième lancement, comportement par défaut, D-026).
- Son Mac : l'interrupteur « Activer Nearcast » ne restait pas activé, sans aucun message.

**Analyse :**
- Journaux : 5 « Nearcast has stopped » (10:31:10 → 10:31:36), jamais « running », `ncGroupID` vide. AppKit : « Suppressing invocation of -[NSAlert runModal]. -[NSAlert runModal] cannot run inside a transaction begin/commit pair… », pile `NearcastView … onChange`. Côme avait activé Nearcast **avant** de créer un code : l'alerte « identifiant non valide » était bloquée par macOS 27, l'interrupteur revenait à « désactivé » et le champ était vidé. COMPAT note 16. Même défaut pour les astuces Dock et « Discover more BLE devices ».
- Réglages (#175) : `item(at: 2)` du menu de l'app. Menu relevé sur le Mac de Côme (copie de test temporaire, retirée) : À propos, -, Réglages… (⌘,), …, donc l'index tombe juste chez lui ; au premier lancement chez sa sœur, menu sans doute incomplet. Le menu Édition (Coller ⌘V) existe bien.

**Fait :**
- Alertes ouvertes après le changement (`DispatchQueue.main.async`) ; le code saisi n'est plus effacé.
- `openSettingPanel` : élément trouvé par son raccourci ⌘,, nouvel essai 0,5 s plus tard s'il manque. Vérifié avec la copie de test : 0 fenêtre → fenêtre de 600 × 472 à la réouverture de l'app.
- Test de Côme sur la copie de test : sans code, l'alerte s'affiche ; après « + », Nearcast reste activé. (Son réglage garde ce code et Nearcast activé.)
- **Pas encore traité** : collage impossible dans le champ sur le Mac de sa sœur (champ `TextField` standard, cause non confirmée : menu Édition peut-être incomplet au premier lancement, comme Réglages) ; parcours peu clair (Côme pensait pouvoir saisir n'importe quel code). IDEAS, à concevoir avec Côme.

**Testé sur appareil réel :** oui, par Côme (alerte Nearcast).
**Prochaine étape :** PR ; décider avec Côme du parcours de Nearcast (créer / rejoindre, bouton Coller) avant de refaire le test à deux Mac.

## 2026-10-28 (suite 1) — Parcours Nearcast « créer / rejoindre »

**Contexte :** PR #72 fusionnée après son CI (`main` @ `14512f5`). Maquette du nouveau parcours montrée à Côme (trois états) et validée. Branche `feat/nearcast-flow`.

**Fait :**
- `NearcastView` réécrite : pas de groupe → « Créer un groupe » (code créé, Nearcast activé) ou « Rejoindre un groupe » (champ prérempli si le presse-papiers contient un code valide, bouton Coller qui lit `NSPasteboard` directement, validation en place, « Rejoindre » activé seulement si le code est valide) ; dans un groupe → interrupteur, code masqué (œil pour l'afficher), Copier, Partager (`NSSharingServicePicker` : AirDrop, Messages…), Mac connectés, « Quitter le groupe » avec confirmation en place. Plus aucune alerte modale dans ce panneau. Encadré « Ce Mac / Identifiant local » remplacé par la liste des Mac connectés.
- `MultipeerService.connectedNames` (`@Published`), mis à jour par `availablePeersDidChange`, `peerConnected`, `peerDisconnected`, vidé à l'arrêt. Premier essai : conflit de nom avec la fonction `connectedPeers()` (« invalid redeclaration »), renommé.
- 20 chaînes traduites en français. Premier essai d'ajout au catalogue par `json.dump` : tout le fichier retrié (5 136 lignes de différence, ordre de Xcode différent) ; annulé, entrées ajoutées à la fin sans toucher au reste (220 lignes), au format `"clé": valeur` du fichier.
- Message de migration v1 et guide EN/FR alignés sur « créer / rejoindre ». CHANGELOG : par erreur, le titre `## 1.14.0` avait été retiré (section fusionnée dans *Unreleased*) ; rétabli et vérifié.
- Non vérifié : affichage du panneau (pas de clic possible de mon côté) ; à voir par Côme dans la version de test.

**Prochaine étape :** PR, puis 1.14.1 pour refaire le test à deux Mac.

## 2026-10-28 (suite 2) — Release 1.14.1 préparée

**Contexte :** branche `release/1.14.1`, partie de `feat/nearcast-flow` (PR #73, CI en cours au moment de la préparation).

**Fait :**
- `663be5d` : version 1.14.1 (`CURRENT_PROJECT_VERSION` 1141). *Unreleased* → `## 1.14.1`.
- Build Release propre, DMG `AirBattery-Plus-1.14.1.dmg`, `hdiutil verify` OK, SHA-256 `50421e59de1398d9b68adc0daebc040beff9ff29e12b8151be79a233cc7b7bf5`. App : 1.14.1 (1141), flux et clé du fork, `NSBonjourServices`, `codesign --verify --deep --strict` OK, exigence de signature de la 1.14.0 installée satisfaite, pas de mode démo.
- `appcast.xml` : 1.14.1 ajoutée (signature identique à `sign_update`). Copies de build désenregistrées, `build/DerivedData-release` supprimé.

**Prochaine étape :** fusion de #73, accord de Côme pour publier, nouveau test à deux Mac.

## 2026-10-28 (suite 3) — Nearcast v2 validé entre deux Mac ; mises à jour bloquées par la quarantaine (D-030)

**Contexte :** 1.14.1 publiée (tag `v1.14.1` sur `663be5d`, DMG `50421e59…`, retéléchargé à l'identique), PR #73 puis #74 fusionnées après leur CI avec l'accord de Côme (`main` @ `1ca88d6`). Branche `fix/quarantine-notice`.

**Nearcast v2 : validé entre deux Mac** (Mac de Côme, 1.14.1 par Sparkle ; MacBook Air de sa sœur Éléonore, 1.14.1 installée à la main) : capture de Côme, la liste de son Mac affiche une section « MacBook Air de Eléonore » (63 %) avec ses appareils (iPhone « Éléonore », AirPods Pro et boîtier). Côme : « ça marche très bien ». Détail relevé : l'iPhone d'Éléonore porte l'icône Bluetooth (type générique sur son Mac, IDEAS).

**Mise à jour par Sparkle en échec sur le Mac d'Éléonore** (« An error occurred while running the updater, please try again later ») ; aucun souci sur le Mac de Côme. Commandes lancées par Côme sur le Mac d'Éléonore :
- `xattr -p com.apple.quarantine "/Applications/AirBattery Plus.app"` → `01c3;6ae1c03b;Safari;247AEB18-…` : **app en quarantaine** (DMG téléchargé avec Safari) ;
- `syspolicyd` : seulement le premier lancement (invite, « Open Anyway ») ;
- `Updater` (11:50:01) : « failed to do a bootstrap look-up: xpc_error=[3: No such process] » sur `…-spkp`, puis « Agent failed.. » / « Agent Invalidating without having the chance to reply to installer » : l'installeur ne démarre pas. Message d'erreur retrouvé dans `SPUInstallerDriver.m` (invalidation de la connexion à l'installeur). COMPAT note 17.
- Recherche sur les pratiques des autres apps (Sparkle, apps non notarisées, Homebrew 5.0) : D-030. Choix de Côme : commande guidée.

**Fait :**
- `UpdateBlocker` + `UpdateBlockerNotice` (`Supports/Sparkle.swift`) : quarantaine (`getxattr`) ou translocation détectée ; message et commande (chemin réel de l'app) avec bouton Copier dans Réglages › Général › Mise à jour ; ligne de journal au lancement. 5 chaînes traduites en français.
- Vérification de la détection (script Swift sur deux dossiers `.app` de test dans le scratchpad, dont un marqué avec `xattr -w com.apple.quarantine …`) : « quarantined » / « not quarantined » ; l'app de Côme : « not quarantined » (pas de message chez lui). Affichage du message non vu (copie en quarantaine non lancée, pour éviter une invite de Gatekeeper chez Côme).
- Guide EN/FR (installation étape 4, dépannage), CHANGELOG, COMPAT note 17, D-030, IDEAS.

**Testé sur appareil réel :** oui (Nearcast, par Côme) ; correctif de quarantaine : à confirmer sur le Mac d'Éléonore (commande `xattr -dr …` puis prochaine mise à jour par Sparkle).
**Prochaine étape :** PR ; Éléonore lance la commande une fois ; la prochaine version confirmera la cause.

## 2026-10-28 (suite 4) — Correction : changement de certificat et Sparkle

**Question de Côme :** avec un compte payant, le problème de quarantaine disparaît-il ? Oui, à condition de **notariser** chaque version (Developer ID + notarisation + ticket agrafé) : Gatekeeper accepte alors l'app et ses outils inclus, même en quarantaine. Tous les exécutables doivent être signés Developer ID avec le runtime renforcé (app, widget, helper, `abtp`, outils libimobiledevice, outils de Sparkle).

**Correction de la suite 26 du 2026-10-25** (« si un jour Xcode signe avec un autre certificat, les mises à jour seront refusées par la version installée (la clé EdDSA seule ne suffit pas quand les deux apps sont signées) ») : **faux.** `Sparkle/SUUpdateValidator.m` (2.6.2) : une mise à jour d'app est acceptée si la signature EdDSA est valide **ou** si la signature de code correspond (« We allow failure of one of them, because this allows key rotation without breaking chain of trust ») ; seule une signature de code présente mais corrompue est refusée. Passer du certificat gratuit au Developer ID est donc accepté tant que la clé EdDSA ne change pas (et inversement). Il ne faut pas changer les deux dans la même version.

**Reste vrai :** pour la première version notarisée, c'est l'installeur de la version déjà installée qui tourne : une copie encore en quarantaine ne pourra pas l'installer seule (commande `xattr` une dernière fois, ou installation à la main). macOS redemandera sans doute une fois les autorisations liées à l'identité de signature (Bluetooth, réseau local).

## 2026-10-28 (suite 5) — Release 1.14.2 préparée

**Contexte :** PR #75 fusionnée après son CI (vérifié sur son dernier commit `5173537`), avec l'accord de Côme (`main` @ `2d2ff63`). Branche `release/1.14.2`.

**Fait :**
- `14532a9` : version 1.14.2 (`CURRENT_PROJECT_VERSION` 1142). *Unreleased* → `## 1.14.2`.
- Build Release propre, DMG `AirBattery-Plus-1.14.2.dmg`, `hdiutil verify` OK, SHA-256 `6443b3bc627a8b84fb64c9cb4381628522291a2d338012f386ba8ac1ae0c6b11`. App : 1.14.2 (1142), widget 1142, flux et clé du fork, `NSBonjourServices`, `codesign --verify --deep --strict` OK, exigence de signature de la 1.14.1 installée satisfaite, pas de mode démo, détection de la quarantaine présente.
- `appcast.xml` : 1.14.2 ajoutée (signature identique à `sign_update`). Copies de build désenregistrées, `build/DerivedData-release` supprimé.

**Plan de test :** le Mac d'Éléonore (1.14.1, en quarantaine) ne peut pas recevoir la 1.14.2 par Sparkle sans la commande : la lancer d'abord, puis la mise à jour confirmera la cause (COMPAT note 17). L'affichage du message sera vérifié sur le Mac de Côme en marquant temporairement son app comme en quarantaine (attribut seul sur le paquet, retiré juste après, app déjà lancée donc pas de nouvelle évaluation par Gatekeeper).

**Prochaine étape :** accord de Côme pour publier ; tests ci-dessus.

## 2026-10-28 (suite 6) — Invite du coupe-feu ; messages Nearcast reçus dans le désordre

**Contexte :** `main` @ `c787c89` (PR #77, encadré quarantaine du README EN/FR, fusionnée après son CI avec l'accord de Côme). Côme est encore en 1.14.1. Branche `fix/nearcast-reorder-and-firewall`.

**Invite du coupe-feu** (« Voulez-vous que l'application AirBattery Plus.app accepte les connexions réseau entrantes ? », après un retour de veille) :
- `socketfilterfw --getglobalstate` : coupe-feu activé ; « Automatically allow downloaded signed software ENABLED » (vaut pour les signatures Developer ID, pas pour le certificat gratuit) ; AirBattery Plus absente de `--listapps`.
- Journal d'ALF : premier flux entrant à 19:38:48 (« Enqueuing new inbound flow… Prompting for a filtering decision »), pendant un réveil bref. Pourquoi seulement maintenant : le coupe-feu ne réagit qu'aux connexions entrantes ; au test de midi, c'est le Mac de Côme qui s'était connecté à celui de sa sœur (« Peer connected » à 12:02:15, connexion sortante).
- Conseil : « Autoriser ». Guide EN/FR : ligne « Connexions entrantes (coupe-feu) » dans le tableau des autorisations, phrase dans la page Nearcast.

**Bogue trouvé :** « Ignored a replayed or out-of-date Nearcast message » à 12:02:15. À la connexion d'un pair, chaque Mac envoie une demande d'envoi puis ses données, parfois en même temps qu'une diffusion : deux messages scellés sur des fils différents peuvent partir dans l'ordre inverse de leurs séquences, et `ReplayGuard` exigeait une séquence strictement croissante. **Corrigé :** dans la fenêtre de ±300 s, un message n'est refusé que s'il a déjà été vu (ensemble des séquences récentes par expéditeur, purgé hors fenêtre). Test unitaire ajouté (32 au total) ; premier essai du test en échec à cause de l'arrondi de `Double` (`now + 0.001 s` et `+ 0.002 s` donnaient la même séquence), refait avec des séquences explicites.

**Testé sur appareil réel :** non (le correctif se vérifiera au prochain test entre deux Mac).
**Prochaine étape :** PR ; tests de la 1.14.2 en attente (message de quarantaine, Mac d'Éléonore).

## 2026-10-30 — Fenêtre des Réglages vide ; message de quarantaine sur une ligne ; description du dépôt

**Contexte :** macOS **27.2 (26B123)** sur le Mac de Côme (mis à jour depuis le 28/10). 1.14.2 installée par Sparkle, sans quarantaine. Relevé des plantages : rien de nouveau. `main` @ `26352aa`. Branche `fix/settings-window-reopen`.

**Fait :**
- **Dépôt GitHub** (accord de Côme) : description « AirBattery Plus: the battery of all your devices (Mac, iPhone, iPad, Apple Watch, AirPods, Bluetooth accessories) in the menu bar, Dock and widgets. A maintained fork of AirBattery. », sujets `macos`, `battery`, `menu-bar`, `widget`, `airpods`, `apple-watch`, `swiftui`, lien vers la page des versions (au lieu de `lihaoyun6.github.io/airbattery`). Site GitHub Pages ajouté à IDEAS (plus tard).
- **Test du message de quarantaine** : `xattr -w com.apple.quarantine "0081;…;Safari;"` sur l'app installée en cours d'exécution → rien dans Réglages (valeur lue dans `body` à la première construction de la page) ; fermer et rouvrir les Réglages → **fenêtre entièrement vide**. Marque retirée → toujours vide (la fenêtre restait cassée jusqu'au relancement).
- Pistes : aucun message d'erreur, 0 % de CPU. Correctifs essayés sur une copie de test : `WindowAccessor` n'est plus le délégué de la fenêtre (observateurs de notifications) ; état `updateBlocker` relu à l'apparition de la page et quand une fenêtre devient active. Copie marquée → **vide dès la première ouverture** ; copie non marquée → normale à l'ouverture, après Nearcast → Général, et après fermeture/réouverture. **Cause : le message lui-même** (trop haut pour la fenêtre). COMPAT note 18.
- Message réduit à une ligne : icône, « Mises à jour bloquées » / « Updates Blocked », ⓘ (explication dans une feuille), bouton « Copier la commande ». Test de Côme sur la copie marquée : ligne visible, fenêtre normale, explication et copie de la commande OK. Titre français d'abord tronqué (« Mises à jour bloquées p… »), raccourci. 2 chaînes retirées du catalogue, 3 ajoutées.
- Copies de test désenregistrées et supprimées, marque retirée, 1.14.2 relancée, widget de `/Applications` seul enregistré.

**Testé sur appareil réel :** oui, par Côme.
**Prochaine étape :** PR, puis les petites corrections de la liste (icône des iPhone lus en Bluetooth, liste de blocage et délai d'expiration des appareils Nearcast).

## 2026-10-30 (suite 1) — Petites corrections : icône des iPhone en Bluetooth, filtre des appareils Nearcast

**Contexte :** PR #79 fusionnée après son CI, avec l'accord de Côme (`main` @ `a7b5c26`). Branche `fix/small-fixes`.

**Fait :**
- **Icône des iPhone/iPad lus en Bluetooth** (iPhone d'Éléonore vu par Nearcast, iPhone de Côme quelques secondes au lancement) : le type venait de `getType(nom)` (liste de `system_profiler`, où l'iPhone n'est pas) → `general_bt`, puis n'était corrigé à la lecture du modèle (`2A24`) que si le fabricant (`2A29`) était déjà connu, ordre non garanti. Désormais : pour une connexion iOS, type « iPhone » (ou « iPad » si le nom le dit) dès la création, et type tiré du modèle à sa lecture, quel que soit l'ordre. Premier jet : le `return` ajouté sautait `completeIOSRead(peripheral)` en fin de fonction (la connexion serait restée ouverte jusqu'au délai) : corrigé avant tout test.
- **Appareils Nearcast** (analyse 2026-10-25, priorité 4) : `AirBatteryModel.ncGetAll` applique la liste de blocage ou d'autorisation ; le Mac distant reste l'en-tête de sa section tant qu'un de ses appareils est affiché. Le widget, sandboxé, n'avait ni la liste ni le délai (20 min fixes) : l'app écrit `nearcastFilter.json` (délai, liste, mode autorisation) à côté de `data.json`, lu par le widget. Délai « Jamais » calculé en `Double` (pas de dépassement).
- Build Release et `swift test` (32) OK. Copie de test lancée 15 s : aucune « Write JSON error » ; le contenu du conteneur du widget n'est pas lisible depuis le shell (« Operation not permitted », TCC). 1.14.2 relancée, widget de `/Applications` seul enregistré.

**Testé sur appareil réel :** non (il faut un iPhone lu en Bluetooth et un second Mac Nearcast) : checklist de la prochaine version.
**Prochaine étape :** PR, puis release (avec #78 et #79).

## 2026-10-30 (suite 2) — Release 1.14.3 préparée

**Contexte :** branche `release/1.14.3`, partie de `fix/small-fixes` (PR #80, CI en cours au moment de la préparation). Contient aussi #78 (messages Nearcast dans le désordre) et #79 (fenêtre des Réglages vide).

**Fait :**
- `64040ca` : version 1.14.3 (`CURRENT_PROJECT_VERSION` 1143). *Unreleased* → `## 1.14.3`.
- Build Release propre, DMG `AirBattery-Plus-1.14.3.dmg`, `hdiutil verify` OK, SHA-256 `6dd540ebdddd899896b2393709db43a9558ffce050234cc9d5f2e109dd417067`. App : 1.14.3 (1143), widget 1143 (lit `nearcastFilter.json`), flux et clé du fork, `NSBonjourServices`, `codesign --verify --deep --strict` OK, exigence de signature de la 1.14.2 installée satisfaite, pas de mode démo.
- `appcast.xml` : 1.14.3 ajoutée (signature identique à `sign_update`). Copies de build désenregistrées, `build/DerivedData-release` supprimé.

**Prochaine étape :** fusion de #80, accord de Côme pour publier, checklist.

## 2026-10-30 (suite 3) — Modèle des iPhone lus en Bluetooth ; PR upstream #191, #164, #202

**Contexte :** macOS 27.2 (26B123), 1.14.3 installée par Côme. Branche `fix/ios-ble-model` depuis `main` @ `c057e22`.

**Fait :**
- **Icône générique de l'iPhone Duo après la mise à jour** (Côme : icône d'iPhone « genre 16 ou 17 », puis la bonne) : depuis la 1.14.3 (suite 1), un iPhone lu en Bluetooth reçoit le type « iPhone » dès la création, mais l'icône exacte dépend du modèle (`getDeviceIcon` : `iphone.duo` pour `iPhone19,4`). Le niveau (`2A19`, service `180F`) et le modèle (`2A24`, service `180A`) arrivent dans un ordre non garanti : **si le modèle arrive en premier, l'appareil n'est pas encore dans la liste et le modèle était perdu** jusqu'à la lecture suivante (ou une lecture USB / Wi-Fi). Désormais gardé par nom (`iosModels`), appliqué à la création et à la mise à jour ; `iosType` en tire le type. Le `return` du chemin iOS de `2A24` appelle toujours `completeIOSRead`.
- **PR upstream évaluées** (UPSTREAM.md) : #202 déjà couverte (`d17f054`) ; #191 rejetée (numéros d'attribut GATT `0x0011` / `0x0014` propres à la souris de l'auteur : sur ce Mac, `0x0011` porte une valeur d'un octet et `0x0014` la déclaration de `0x2A2B` ; `system_profiler` relancé à chaque lecture) ; #164 rejetée telle quelle (réécriture de `LogReader` en conflit, workflow qui pousserait sur `main`). Deux idées dans IDEAS : nom de secours `PrNm` (macOS 27.2 consigne `Nm <private>` sur les lignes « Device found », **non vérifié** sur les lignes « Battery » : aucune en 6 h), commande `abt supported`.
- Build Debug, `scripts/ci-checks.sh` et `swift test` (32) OK. Copie de build désenregistrée, widget de `/Applications` seul enregistré.

**Testé sur appareil réel :** non (il faut quitter l'app, la relancer et regarder l'icône de l'iPhone lu en Bluetooth) : checklist de la prochaine version.
**Prochaine étape :** PR, puis choix de Côme dans la liste (IDEAS).

## 2026-10-30 (suite 4) — Feuille de route (D-031), maquette d'interface, mesure de `CBPowerSource`

**Contexte :** macOS 27.2 (26B123), `main` @ `daaaf81`. Branche `docs/cbpowersource-roadmap`.

**Fait :**
- **Correctif de l'icône (PR #82) testé par Côme :** l'iPhone Duo a sa bonne icône.
- **D-031 (Côme) :** 1.x = correctifs, confort et maintenance ; Phase 3 réservée aux 2.x, après la sortie des pre-releases ; site GitHub Pages avant la 2.0. Santé de la batterie du Mac jugée hors sujet par Côme (au mieux une ligne dans les Réglages).
- **Maquette avant/après du popover** (affichée dans la conversation, pas de fichier) : 3 à 18 appareils et une section Nearcast, chaque retouche activable (barre d'outils 18 pt sans cercle, texte 13 pt, séparateurs en retrait, sans carte). Lignes de 36 pt conservées. En attente de l'avis de Côme.
- **`CBPowerSource` :** `scripts/measure-cbpowersource.sh` (lecture seule, noms remplacés par la catégorie sauf `--names`). Premier relevé : `samples/2026-10-30_26B123_cbpowersource.md`. `log show --last 7d` ne renvoie que ~17 h ; requête de 2 min ≈ 0,3 s de CPU (lecture actuelle des appareils tiers : 0,23 s sur 10 min) ; jusqu'à ~370 lignes par heure pour un appareil ; AirPods sous trois entrées (LE / classique, Headset / Headphone) ; signe `-` des niveaux non compris (hypothèse : décharge). Brouillon d'issue en anglais prêt, **pas publié** (accord de Côme attendu).

**Testé sur appareil réel :** oui pour l'icône (Côme) ; la mesure porte sur les appareils de Côme.
**Prochaine étape :** avis de Côme sur la maquette ; publication de l'issue après fusion de cette branche (le lien vers le script vise `main`) ; relancer la mesure les jours suivants.

## 2026-10-30 (suite 5) — Issue `CBPowerSource` publiée, retours sur la maquette

**Contexte :** macOS 27.2 (26B123), `main` @ `fdf7ce6` (PR #83 fusionnée avec l'accord de Côme, CI vert). Branche `docs/session-2026-10-30`.

**Fait :**
- **Issue [#84](https://github.com/MsieurPafi/AirBattery-Plus/issues/84)** publiée (accord de Côme), en anglais, étiquettes `enhancement` et `help wanted` : appel à mesures avec `scripts/measure-cbpowersource.sh`.
- **Retours de Côme sur la maquette** (IDEAS) : taille du texte et liste sans carte plutôt en options ; onglet « Apparence » (avec épinglage du Mac en tête) réservé aux 2.x. Séparateurs : le retrait asymétrique de la maquette était voulu (aligné sur le texte, comme les listes macOS), Côme le trouvait décentré. Couleurs : la maquette reprenait le réglage par défaut (« Icône de batterie en couleur » désactivé, `colorfulBattery`, onglet Barre des menus et Dock), le niveau ≤ 10 % en rouge.
- **Bouton en haut à droite du popover** (antenne, visible seulement avec Nearcast) : redemande les données des autres Mac (`refreshAll`) et recharge la liste 0,5 s après. Sans bulle d'aide ni retour visuel, d'où l'impression qu'il ne fait rien. Correctif 1.x proposé à Côme.

**Testé sur appareil réel :** non.
**Prochaine étape :** décision de Côme sur les bulles d'aide du popover ; relancer la mesure `CBPowerSource` les jours suivants.

## 2026-10-31 — Diagnostic : Watch affichée quatre fois avec deux iPhone nommés « iPhone »

**Contexte :** macOS 27.2 (26B123), `main` @ `fdf7ce6`, app installée 1.14.3 (PID 21771). Branche `docs/session-2026-10-30`.

**Fait :**
- **Capture de Côme** (ancien iPhone rallumé pour être réinitialisé avant la vente) : iPhone, Watch, Watch, iPhone, Watch, Watch. Logs `idevice` de 12:25 à 13:06 : l'iPhone actuel (91 → 90 %) lit la Watch (94 → 93 %) ; l'ancien (89 → 85 %, lu en Wi-Fi à partir de 12:50) n'a pas de montre (« Could not parse Watch battery info » à chaque lecture). **Un seul enregistrement de Watch** : la duplication vient de l'affichage. Le lien enfant → parent passe par le nom ; les deux iPhone s'appellent « iPhone » : `getAll` duplique la Watch sous chacun (×2), `sortForDisplay` (tri `levelDesc` chez Côme) regroupe à nouveau la liste déjà dupliquée (×2). **Rien de corrigé** : Côme a demandé de ne pas foncer.
- Bouton Nearcast du popover : les cinq pistes de retour visuel sont consignées dans IDEAS, mises de côté par Côme.
- Couleurs de la capture : le MacBook Pro est en jaune à 77 % parce que le mode économie d'énergie est actif (`pmset -g` : `lowpowermode 1` ; `getPowerColor` renvoie jaune en mode économie).

**Testé sur appareil réel :** capture de Côme ; aucun changement de code.
**Prochaine étape :** décision de Côme sur le correctif minimal des doublons (1.x).

## 2026-11-14 — Doublons de la Watch, Mac en tête, diagnostic de l'Apple Vision Pro

**Contexte :** macOS 27.2 (26B123), app installée 1.14.3, aucun nouveau rapport de crash. Branche `fix/device-list-order` (partie de `docs/session-2026-10-30`, PR #85 incluse), PR #86.

**Fait :**
- **Doublons de la Watch (correctif minimal, accord de Côme) :** ordre de la liste déplacé dans `Shared/Core/DeviceOrder.swift` (`nested` pour `getAll`, `sorted` pour `sortForDisplay`) : chaque appareil n'est placé qu'une fois, sous le premier parent de ce nom. Commentaire en anglais sur l'issue #56 (lien par identifiant, `parentID`, pour le correctif complet).
- **Ce Mac en tête quel que soit le tri** (demande de Côme) : groupe dont la tête a l'ID `@MacInternalBattery` et le nom de ce Mac (`deviceName`, « Mac » par défaut comme `ib2ab` ; nom de démo en mode démo). Les autres Mac (Nearcast) restent triés. Guide EN/FR et CHANGELOG mis à jour.
- `swift test` : 38 tests OK (6 nouveaux). Build Debug OK, copie de build désenregistrée, widget de `/Applications` seul enregistré.
- **Apple Vision Pro affiché avec l'icône Bluetooth (capture de Côme) : cause trouvée, rien de corrigé** (Côme voulait la cause d'abord). `system_profiler` le liste comme connecté en BLE (`device_services = 0x400000 < BLE >`), sans `device_minorType` ni identifiant de produit. Il est donc lu par `BLEBattery.readConnectedPeripherals()` (périphériques BLE que macOS garde connectés, ajouté pour la MX Anywhere 3) : type `getType(nom)` → `general_bt` faute de type dans `system_profiler`. Ce chemin ne découvre que le service `180F` (ligne `discoverServices([CBUUID(string: "180F")])` pour `systemConnectedPeripherals`), jamais `180A` : ni fabricant (`2A29`) ni modèle (`2A24`). Or le chemin `2A24` existant transformerait un modèle Apple en type (« RealityDevice14,1 » → `RealityDevice`), et `getDeviceIcon` a déjà l'icône `visionpro`. Le modèle exact que renvoie le Vision Pro n'est **pas vérifié**. « En charge » vient de l'heuristique BLE (niveau en hausse depuis la lecture précédente).
- Le diagnostic des doublons a été retiré d'IDEAS à la demande de Côme (il le voulait dans la conversation) ; les cinq pistes de retour visuel du bouton Nearcast y restent.

**Testé sur appareil réel :** non (à vérifier dans le menu avec le tri « batterie la plus élevée d'abord »).
**Pistes ouvertes :** Vision Pro : découvrir aussi `180A` pour les périphériques déjà connectés, et garder le modèle s'il arrive avant le niveau ou le fabricant (même course que l'iPhone, PR #82).
**Prochaine étape :** fusion de la PR #86 (CI), puis décision de Côme sur le correctif du Vision Pro.

### Suite : correctif du Vision Pro (accord de Côme)

- `BLEBattery` : les périphériques que macOS garde connectés lisent aussi le service `180A` (`connectedPeripheralServices`, à la connexion et quand le niveau n'est pas en cache). Modèle gardé par nom (`bleDevicesModel`) ; `applyReportedModel` donne le type du modèle Apple une fois le fabricant et le modèle connus et l'appareil listé, appelé après `2A24`, `2A29` et chaque lecture de niveau (même course que l'iPhone, PR #82). Les autres fabricants ne passent plus par là : l'ancien chemin `2A24` leur redonnait `getType`, qui ne pouvait que les ramener au type générique ; `2A19` rafraîchit déjà un type générique.
- Build Debug et `scripts/ci-checks.sh` OK, copie de build désenregistrée. **Non testé avec le Vision Pro** : la valeur de `2A24` (« RealityDevice… » attendu) et celle de `2A29` (« Apple Inc. » attendu) ne sont pas vérifiées. Un Vision Pro déjà connecté garde les services en cache jusqu'au relancement de l'app.

## 2026-12-24 — État des lieux, espace insécable dans les pourcentages, 1.14.4 préparée

**Contexte :** macOS **27.2.1 (26B131)**, **Xcode 27.3 (27C47)**, 1.14.3 installée et lancée depuis 37 jours, aucun rapport de crash. `main` @ `a213298`. Branches `fix/battery-percent-nbsp` (PR #87) et `release/1.14.4`.

**Fait :**
- **Bogue trouvé** (piste : PR upstream #221) : `system_profiler SPBluetoothDataType -json` écrit les niveaux avec une espace insécable (`62` `c2 a0` `%`, vérifié avec `xxd` sur les AirPods de Côme). `MagicBattery.getOtherBTBattery()` et `BLEBattery.getLevel()` ne retiraient que l'espace simple : `Int("62\u{a0}")` → `nil`, appareil ignoré. Effet de la version de macOS ou de la langue du système : **non tranché**. Correctif : `BatteryParsing.percentage`, 2 tests (40 au total).
- **Release 1.14.4 préparée** (1144), avec #82 et #86 : DMG `AirBattery-Plus-1.14.4.dmg`, `hdiutil verify` OK, SHA-256 `46fb3484ae85d46f79402e41614404553c9809930ef62023d9da4d157aa68d09`. App et widget 1144, flux et clé du fork, `NSBonjourServices`, `codesign --verify --deep --strict` OK, exigence de signature de la 1.14.3 installée satisfaite, pas de mode démo. `appcast.xml` : 1.14.4 ajoutée (signature identique à `sign_update`). Copies de build désenregistrées, `build/DerivedData-release` supprimé. Première version construite avec Xcode 27.3.
- **Veille :** fork MorpheusBattery (créé le 2026-12-01, notarisé, macOS 15 minimum : historique, Raccourcis/Siri, récepteurs Logitech). PR upstream #227 : lit `CBPowerSource`, avec une souris Xiaomi que les autres sources manquent (à relier à l'issue #84).

**Échecs :** premier jet des tests dans un nouveau fichier `BatteryParsingTests.swift` → « invalid redeclaration of 'BatteryParsingTests' » (la classe existe dans `DeviceIdentityTests.swift`) ; tests ajoutés à cette classe.
**Contournements :** aucun.
**Décisions :** D-032.
**Testé sur appareil réel :** non.
**Pistes ouvertes :** source qui lit la DualSense ; « comptest timed out after 15 s », 3 fois en 24 h, sans crash.
**Prochaine étape :** test du DMG par Côme, puis son accord pour publier, puis fusion de l'appcast.

### Suite : tests de la 1.14.4 par Côme, tri, DualSense

- **Testé par Côme :** Mac en tête OK, Watch affichée une seule fois OK. Vision Pro non testé (déchargé). Icône de l'iPhone : pas de retour.
- **« Aucun tri ne semble fonctionner » : pas de régression trouvée.** Dans la 1.14.4 installée, réglage `sortDevices` changé temporairement par `defaults` puis remis à `levelDesc`, et `data.json` relu : « par défaut », « par nom » et « la plus faible d'abord » donnent Mac, AirPods (61 / 94 %), iPhone (90 %) + Watch (74 %) ; « la plus élevée d'abord » donne Mac, iPhone + Watch, AirPods. Trois tris sur quatre donnent donc le même ordre par coïncidence. Les groupes sont triés par leur niveau **le plus bas** (74 contre 61), comme avant la PR #86. Le menu lui-même n'a pas été regardé : seul le fichier exporté l'a été.
- **DualSense absente :** voir IDEAS. Échec : un script lisant `IOBluetoothDevice` depuis le shell est arrêté par macOS (TCC, pas d'autorisation Bluetooth).
- **CI de la PR #87 en échec sans avoir démarré :** « The job was not acquired by Runner of type hosted even after multiple attempts » (aucune machine `xcode-27` attribuée par GitHub). Relancé.

### Suite : Vision Pro, tri, CI

- **Vision Pro testé par Côme** avec la 1.14.4 (macOS 27.2.1) : sa propre icône s'affiche (capture, 6 %). Notes de version remises à l'affirmative, `appcast.xml` régénéré, DMG inchangé.
- **Tri confirmé par Côme** (AirPods groupés avec leur boîtier). Affichage en retrait des appareils liés : maquette validée, PR #89, pour la version suivante.
- **CI bloqué par GitHub** : jobs `xcode-27` abandonnés après 15 min sans machine, aucune étape exécutée. Pénurie de machines macOS (actions/runner-images, issue 15291). À relancer en espaçant les essais.

### Suite : 1.14.4 publiée, batterie des manettes

- **1.14.4 publiée** : pre-release `v1.14.4` (tag sur `1eb368c`), DMG testé par Côme, SHA-256 du fichier téléchargé identique (`46fb3484…`), même `CDHash` que l'app installée. PR #88 fusionnée (`main` @ `89108b3`) avec un CI vert ; elle contenait les commits de la #87, dont le CI n'a jamais obtenu de machine. Flux vérifié sur `main`.
- **Batterie des manettes** (`feat/game-controllers`, PR #90) : `GamepadBattery.swift`, règles pures dans `Shared/Core/GamepadReading.swift`. Mesure (programme séparé, 20 s, DualSense connectée) : la batterie est lue avec `shouldMonitorBackgroundEvents` à vrai comme à faux, 0,002 s de CPU dans les deux cas ; laissé à faux. Corrige la note précédente, qui le croyait nécessaire.
- **Doublons** (revue) : l'adresse Bluetooth, trouvée dans `system_profiler`, sert d'identifiant commun avec les autres sources ; `system_profiler` lancé au plus une fois par minute et par manette à la connexion.
- **Vérifié :** 44 tests, `ci-checks.sh`, build Debug ; DualSense lue à 75 % dans une copie de test signée, adresse trouvée. **Non vérifié :** charge en USB, extinction automatique, autres manettes, macOS 12.

**Prochaine étape :** CI des PR #89 et #90, l'une après l'autre ; test de la manette par Côme.

### Suite : test de la DualSense par Côme

- **Testé par Côme** (copie de test, `fa3baeb`) : manette dans la liste et le widget à 75 %, une seule fois ; éclair en moins d'une minute en USB ; extinction automatique normale une fois débranchée.
- **Défaut :** débranchée et éteinte, elle restait « en charge » (8 min au moins). Journal : déconnexion reçue par GameController à 20:03:34, que l'app ne traitait pas. Correctif : à la déconnexion, l'éclair disparaît ; le dernier niveau reste, comme pour les autres appareils (« ⚠︎ » après 10 min, retrait après « Remove Offline Device », 20 min par défaut).

## 2026-12-24 (suite) — Assistant de démarrage qui rouvre l'app, icône perdue avec Thaw

**Contexte :** macOS 27.2.1 (26B131), `main` @ `89108b3`. Côme teste la copie de `build/test-manette` (PR #90). Branche `fix/login-helper-exit`.

- **« Je n'arrive pas à quitter l'ancienne » :** l'app installée s'était fermée normalement ; c'était déjà la copie de test (même icône, même numéro). Fermetures forcées depuis le Moniteur d'activité : `AirBatteryHelper` tué aussi, relancé par launchd (`launchctl print gui/501/io.github.msieurpafi.AirBatteryHelper` : `semaphores = { successful exit => 0 }`), et il rouvre l'app s'il ne la voit pas. Correctif : l'assistant se termine une fois l'app ouverte (sortie normale, donc pas de relance), sauf sur macOS 12.
- **Icône absente de la barre des menus :** Thaw. Journal : « relaunched under a live restriction and has no menu bar item after 4.0 seconds; rebuilding the restriction to adopt it » (19:55:26), puis après une nouvelle relance « still stranded, but an adoption rebuild ran recently; deferring » (19:55:37), sans autre tentative vue. Pas un bogue de l'app ; relancer Thaw proposé à Côme, non vérifié.
- **À retenir :** une copie de test doit être reconnaissable (numéro ou nom différent), et l'élément d'ouverture peut pointer vers elle : la supprimer après le test.

**Testé :** 40 tests, `ci-checks.sh`, build Debug ; assistant lancé seul avec l'app déjà ouverte : il se ferme sans rien ouvrir. **Non testé :** ouverture de l'app à l'ouverture de session (redémarrage, par Côme), macOS 12.

## 2026-12-26 — 1.15.0-beta1 validée par Côme, PR #89 et #90 fusionnées

- **DMG de test 1.15.0-beta1** (build 1145, #89 + #90 + #91, branche locale `test/1.15.0-beta1`, ni poussée ni publiée) : installé par Côme, étapes de test suivies le 2026-12-25 et validées en bloc (« Tout fonctionne ! »). La liste comprenait l'ouverture après redémarrage, l'absence d'`AirBatteryHelper`, la fermeture forcée sans retour de l'app, les appareils en retrait et l'éclair de la DualSense qui disparaît une fois débranchée. **Non testé :** macOS 12, autres manettes.
- **Fusions**, avec l'accord de Côme et un CI vert : #89 (`main` @ `f03a69c`), #90 (`main` @ `550eb35`).

**Prochaine étape :** CI puis fusion de la #91 ; DMG 1.15.0 final (build supérieur à 1145), publication après accord de Côme.

## 2026-12-25 — Site web : maquette validée, version du dépôt

**Contexte :** travail fait dans un conteneur Linux, pas sur le Mac. `main` @ `89108b3`, branche `feature/project-thread-5ct4l0`. L'app n'est pas touchée.

**Fait :**
- Maquette en trois versions avec Côme : idée validée, fausse barre des menus corrigée (le curseur clique sur la batterie du Mac, ouvre la liste, puis épingle l'iPhone). Côme ne connaissait pas l'épinglage : la fonction existe (`refreshPinnedBar`), non retestée ce jour.
- `site/` : pages anglaise et française, images de partage, police hébergée (D-033).
- Vérifié avec Chromium (Playwright) en 1280 et 390 px, dans les deux langues : aucune erreur JavaScript, pas de défilement horizontal, aucune requête externe avant le clic sur Télécharger, DMG le plus récent choisi en ignorant une bêta (réponse de l'API simulée).

**Échecs :** aucun.
**Contournements :** aucun.
**Décisions :** D-033.
**Testé sur appareil réel :** non. Safari et Firefox non testés, ni la lecture de la vraie batterie du visiteur (Chrome et Edge), ni un vrai téléchargement.
**Prochaine étape :** relecture par Côme, 1.15.0, vraie capture de l'app, puis workflow de déploiement et activation de Pages avec son accord.

### Suite : corrections de la revue (PR #92)

- **Titre français cassé :** `T.fr.h` valait « Vite, setPlugz-la » (reste d'un rechercher-remplacer), non vu car les captures de l'étape d'installation n'avaient été relues qu'en anglais. Corrigé.
- Téléchargement : délai maximal de 4 s sur l'API, message différent quand on se replie sur la page des versions, Cmd/Ctrl-clic laissé au navigateur. Alerte à 10 % affichée après la fermeture de la liste.
- Textes alignés sur le guide : iPhone (Se fier, Wi-Fi dans le Finder), alertes à régler, tailles des widgets, relance après `xattr`, en-tête de la sortie d'`abtp`.
- Vérifié avec Chromium : API muette, erreur 403, API simulée correcte, Ctrl-clic, largeur de 320 px.

## 2026-12-27 — 1.15.0 publiée

- **PR #91 fusionnée** (`main` @ `b74d2ba`), CI vert et accord de Côme. `gh pr merge` est resté figé sur le Mac alors que GitHub avait fusionné : le Mac était en veille sur batterie, réveillé 2 à 4 s toutes les 15 min (`pmset -g log`, « DarkWake »). Même cause pour les tests et la compilation, très lents. **À retenir :** vérifier l'état sur GitHub (`gh api …/pulls/<N>`) avant de relancer une fusion.
- **DMG 1.15.0** (build 1150), même code que la 1.15.0-beta1, installé et validé par Côme (« On est tout bon pour la 1.15.0 ! »). App installée identique à celle du DMG (`CDHash` `4fc3ce4d…`).
- **Publiée** : pre-release `v1.15.0` (tag sur `0c0fc5f`), SHA-256 du fichier téléchargé identique (`5ab8e780…`). Flux de mise à jour dans la PR de la branche `release/1.15.0`.

**Prochaine étape :** CI puis fusion de la PR du flux ; ensuite identifiants stables (#56) pour la 1.16.

## 2026-12-27 — Registre d'identifiants (#56), étape 1 ; maquette du blocage

**Contexte :** macOS 27.2.1 (26B131), `main` @ `b74d2ba`, 1.15.0 installée. Branche `feat/device-registry`, locale : la PR attend que le CI ait traité les #93 et #92 (pénurie de machines macOS). Aucun rapport de crash.

**Fait :**
- `Shared/Core/DeviceRegistry.swift` (D-034) : règles de rattachement, parties des AirPods, fichier JSON (écrit si quelque chose a changé, sinon au plus une fois par heure ; fichier abîmé mis de côté ; fichier d'une version plus récente jamais écrasé). **L'app ne s'en sert pas encore.**
- Ajouts par rapport au plan : au plus 8 UUID CoreBluetooth par fiche ; en cas de doute sur un UUID, une seule fiche « non identifiée » par nom et type, pour ne pas en créer une à chaque changement ; un Apple Pencil est distingué par son iPad.
- Maquette du blocage (rien n'est codé) : https://claude.ai/artifact/Q4g8kPXVC8ZGVgYJT4wmvQ. Proposé à Côme : un interrupteur par appareil, un choix « nouveaux appareils : afficher ou bloquer » à la place du mode liste d'autorisation, Masquer et Bloquer distincts.

**Testé :** 66 tests (`swift test`), dont 19 nouveaux ; `ci-checks.sh` ; build Debug non signé. **Testé sur appareil réel :** non, rien n'est branché.
**Prochaine étape :** étape 2, brancher les sources ; avis de Côme sur la maquette.

### Suite : étape 2, sources branchées sur le registre

- **Avis de Côme sur la maquette :** fonctions validées. Le style lui plaît, comme option de personnalisation : la page « Appareils » gardera l'apparence actuelle, le nouveau style relève de l'onglet Apparence (2.x).
- `Device` gagne `stableID` et `parentID`, optionnels (données d'une version plus ancienne lisibles). `updateDevice` cherche la ligne par identifiant permanent ; la Watch, le Pencil et les écouteurs pointent vers leur parent par identifiant.
- **Changements visibles attendus :** deux appareils de même nom avec des adresses différentes ont chacun leur ligne ; la Watch suit le bon iPhone même si deux ont le même nom ; une lecture Bluetooth d'un « iPhone » ambigu est ignorée, au lieu de modifier le premier de la liste.
- Correction de l'étape 1 : un « ap_case » sans suffixe (AirPods Max, Beats) est l'appareil entier, pas un boîtier ; sinon il serait apparu deux fois à côté de la ligne « Headphones » des journaux.
- `system_profiler` (dernier rapport en mémoire) sert à savoir si une ancienne adresse est encore connue ; aucun lancement en plus.

**Testé :** 74 tests, `ci-checks.sh`, build Debug non signé. **Non testé :** l'app n'a pas été lancée ; à vérifier sur appareils réels avec un DMG de test.
**Prochaine étape :** étape 3, réglages (alertes, épingles, masqués) par identifiant, avec reprise des anciens.

### Suite : étape 3, alertes, épingles et masqués par identifiant

- `Shared/Core/DeviceEntry.swift` : une entrée a un nom et un identifiant permanent ; reprise des anciens réglages sans action de l'utilisateur, seulement s'il n'y a pas de doute ; un registre perdu ramène à la comparaison par nom.
- Les anciennes clés gardent les noms : revenir à la 1.15 ne perd rien.
- Barre des menus : les éléments épinglés sont suivis par identifiant (ils l'étaient par leur bulle d'aide, donc par nom). **Limite :** la position de l'icône est enregistrée par macOS sous le nom de l'appareil, un appareil renommé peut donc changer de place au lancement suivant.
- « Reporter de 30 min » vaut pour l'appareil, plus pour son nom.

**Testé :** 82 tests, `ci-checks.sh`, build Debug non signé. **Non testé :** l'app n'a pas été lancée.
**Prochaine étape :** étape 4 (widget, Nearcast, `abtp`) ; canal bêta dans une branche à part (H7, accord de Côme le 2026-12-27 pour la 1.16).

### Suite : étape 4, widget, Nearcast, `abtp`

- Widget à un seul appareil et AppleScript : le nom saisi reste valable après un changement de nom. Le réglage du widget reste un texte libre, pour ne pas perdre ceux déjà configurés.
- Nearcast : deux iPhone de même nom sur deux Mac ne se masquent plus l'un l'autre ; le même appareil renommé d'un côté n'apparaît plus deux fois (même identifiant de source).
- `abtp --json` : champ `id`, absent pour la batterie du Mac.
- **Correction (2026-12-27) de « la page "Appareils" gardera l'apparence actuelle »** (suite « étape 2 ») : Côme a choisi « Menu actuel, fenêtres unifiées », la page prendra le style commun avec les autres pages de réglages.

**Testé :** 85 tests, `ci-checks.sh`, build Debug non signé, `abtp --help`. **Non testé :** l'app n'a pas été lancée.
**Prochaine étape :** DMG de test avec `feat/beta-channel` et `feat/help-and-welcome`.

### Suite : DMG d'essai 1.16.0-beta1

- Branche locale jetable `test/1.16.0-beta1` (`e467a6d`) : `feat/device-registry` + `feat/beta-channel` + `release/1.15.0` + `feat/help-and-welcome`. Ni poussée, ni à publier. `build/AirBattery-Plus-1.16.0-beta1.dmg` (build 1151), SHA-256 `7a30ff0d14bfd59d3157c02a5e3ff063a69a64889add5dc126a9a219afc8c5b9`, `CDHash` `b75a0a44…`.
- **À reprendre dans les vraies fusions** (fait seulement sur la branche d'essai) : `DeviceVisibility` (`HelpFacts.swift`) passe par `DeviceList.hidden`, sinon « Afficher » laisse l'identifiant dans `blackListIDs` ; `pairedAddresses` est réglé avant `FirstLaunch.whenReady` ; les lignes du changelog tombent sous 1.15.0 à la fusion automatique, à remettre sous *Unreleased*.
- **Échec :** premier DMG de 17 Ko, vide : sous zsh, `rm -rf dossier/*` sur un dossier vide échoue (« no matches found ») et a interrompu la chaîne `&&` avant la copie. `hdiutil verify` le déclarait pourtant valide : toujours monter le DMG et contrôler l'app.

**Testé :** 99 tests, `ci-checks.sh`, signature de l'app dans le DMG. Même code lancé 100 s à côté de la 1.15.0 installée : pas de crash, réglages intacts. **Aucun appareil Bluetooth ni iPhone n'était connecté** : le registre n'a donc encore reçu aucun appareil réel.
**Prochaine étape :** test du DMG par Côme.

### Suite : premier test réel du DMG 1.16.0-beta1 (Côme, 2026-12-27)

- **AirPods Pro renommés par Côme :** nouveau nom « quasi instantané », épingle et alerte conservées. Vérifié dans les fichiers : même identifiant permanent, ancien nom gardé dans `formerNames`, `pinnedListIDs` et `alertList` à jour avec le nouveau nom.
- Registre : 3 fiches (iPhone, Apple Watch, AirPods), sans doublon ; l'iPhone réunit son UDID et son UUID CoreBluetooth dans la même fiche. Aucun rapport de crash.
- **Pas encore vu :** souris MX Anywhere 3 et clavier Air75 V3 (leurs alertes n'ont pas encore d'identifiant, normal tant qu'ils ne sont pas connectés), manette, page Général, aide.

### Suite : DMG 1.16.0-beta1 validé par Côme (2026-12-27)

- « Tout est bon visiblement ! ». Vérifié ensuite sur le Mac : la souris MX Anywhere 3 a sa fiche, une seule ligne par appareil dans `abtp --json`, aucun rapport de crash. L'épingle et l'alerte d'essai des AirPods ne sont plus dans les réglages : sans doute retirées par Côme (aucun code ne les retire tout seul), à lui confirmer.
- **Pas vu dans le registre :** le clavier Air75 V3 et la DualSense, pas connectés au moment du contrôle.

### Suite : PR ouverte (2026-12-28)

- `main` @ `552f624` (#93 et #92 fusionnées) repris dans la branche par une fusion, pas un rebase : les branches suivantes sont bâties dessus. Conflits seulement dans DECISIONS et JOURNAL, les deux côtés gardés ; lignes du changelog remises sous *Unreleased*.
- Côme confirme avoir retiré lui-même l'épingle et l'alerte des AirPods : pas de bug.
- Rapport de crash du 2026-12-28 à 11:19 : copie de test d'un autre chantier (`io.github.msieurpafi.shot.AirBattery`, code de captures), pas l'app.
- CI : GitHub manque de machines macOS, les vérifications se font sur le Mac de Côme (`mac-check`), à sa demande, pour un temps.

### Suite : corrections après relecture de la #94 (2026-12-28)

- **Nom figé en Bluetooth LE** (régression) : la ligne retrouvée par identifiant gardait l'ancien nom. Corrigé ; le modèle est aussi appliqué par identifiant.
- **iPhone remplacé par un neuf de même nom :** plus de double ligne enregistrée, et reprise des réglages après 30 jours (D-034, précisions).
- **Accessoires lus dans les journaux :** suivis par adresse, plus par nom. Le second de deux appareils de même nom disparaissait après 20 min.
- Appareil Magic lu sans adresse : garde son identifiant permanent. `pairedAddresses` : nil si le rapport n'a aucune liste.
- **Non testé sur appareil réel :** ces corrections, y compris le changement de nom d'un appareil lu seulement en Bluetooth LE.
- **À reprendre dans les branches suivantes de la 1.16 :** `bindRules` (page « Appareils ») ne doit **pas** passer `successor` à `bound` : comme pour les masqués, un iPhone bloqué ferait disparaître celui de même nom dont on se sert.
- **Seconde relecture :** la reprise des réglages est limitée aux appareils à UDID, et ne vaut plus pour les masqués.

## 2026-12-28 — Site : vraies captures et déploiement automatique

**Contexte :** PR #92 fusionnée (`main` @ `552f624`). Côme choisit la mise en ligne « avec une vraie capture ». Branche `feature/project-thread-5ct4l0`.

**Fait :**
- **Captures** prises sur le Mac de Côme, code de la 1.15.0 (`552f624`), mode démo : `site/assets/app-{fr,en}-{light,dark}.png`, 704 × 728 px. L'app installée (1.16.0-beta3, 1153) n'a pas été quittée : copie temporaire avec un identifiant à part, sans scan réel, ni Nearcast, ni widget, supprimée ensuite. Son icône n'apparaissait pas dans la barre des menus (Thaw probable, non vérifié) : la copie a ouvert la liste elle-même, sur un fond uni.
- Nouveau bloc « Et en vrai, ça donne ça » dans les deux langues. Lien vers le site dans les README.
- `.github/workflows/pages.yml` : publie `site/` quand il change sur `main` (machine Linux, sans build), actions épinglées par commit.

**Échecs :** l'API GitHub Pages n'est pas accessible depuis le conteneur : Côme choisit la source « GitHub Actions » lui-même dans les réglages du dépôt, **avant** la fusion, sinon le premier déploiement échoue.
**Testé :** Chromium en 1280, 720 et 390 px : images chargées, aucune erreur JavaScript, pas de défilement horizontal. Le workflow ne peut être essayé qu'après la fusion.
**Crashs :** aucun rapport de l'app installée.
**Prochaine étape :** `mac-check`, activation de Pages, fusion, contrôle du site en ligne, puis lien du dépôt vers le site.

## 2026-12-27 — Canal bêta (H7)

**Contexte :** macOS 27.2.1 (26B131), `main` @ `b74d2ba`. Branche `feat/beta-channel`, locale, indépendante du registre d'identifiants ; PR après les #93 et #92.
**Fait :** D-035. Réglage, script du flux, contrôle du CI, guide EN/FR, `CONTRIBUTING.md`.
**Testé :** build Debug non signé, `ci-checks.sh` (et son échec voulu avec une bêta hors du canal) ; flux généré avec une clé jetable et une app factice : la bêta reçoit `<sparkle:channel>beta</sparkle:channel>`, les versions existantes ne changent pas. Hauteur d'une ligne de réglage mesurée : 16 pt, contre 24 pt pour le message de quarantaine qu'elle remplace.
**Non testé :** la page Général à l'écran ; une vraie mise à jour vers une bêta (il faut en publier une) ; `update-appcast.sh` de bout en bout.
**À savoir :** la ligne du changelog est sous *Unreleased* : la remettre dans la 1.16 si la #93 a transformé cette section en 1.15.0.

### Suite : PR ouverte (2026-12-28)

- `main` @ `cbd7e71` (#94 fusionnée) repris par une fusion. Ligne du changelog remise sous *Unreleased*.
- Ce code est dans les DMG 1.16.0-beta1 et beta2, validés par Côme dans l'ensemble ; il n'a rien dit de ce réglage en particulier. Une vraie mise à jour vers une bêta reste à essayer.

### Suite : contrôle des versions bêta (2026-12-28)

- Un simple tiret servait à reconnaître une bêta : « 1.16.0b1 » serait partie à tout le monde. Corrigé (D-035, précision), branche `fix/beta-version-names`.
- **Testé :** le vrai flux passe ; refusés comme voulu : `1.16.0b1`, `1.16.0 beta 1`, bêta hors du canal, version finale dans le canal, version non signée. Étiquettes du dépôt relues avec le filtre du site. **Non testé :** le bouton du site dans un navigateur.

## 2026-12-27 — Page « Appareils » (blocage)

**Contexte :** branche `feat/devices-page`, locale, au-dessus de `feat/device-registry`. PR à part, après celle des identifiants.
**Fait :** D-037. Règles pures dans `Shared/Core/DeviceRules.swift`, page dans `SettingsView.swift`, menu Masquer / Bloquer, filtre Nearcast des widgets, guide EN/FR (avec la correction : les appareils masqués ne sont pas dans la liste de blocage, mais en bas du menu).
**Écart avec la maquette :** « batterie non lue » n'est vrai que pour les appareils cherchés en Bluetooth ; ceux que macOS signale tout seul, et l'iPhone (nécessaire pour lire la Watch), sont lus mais ignorés. La page dit donc seulement « Bloqué ».
**Testé :** 92 tests, `ci-checks.sh`, build Debug ; page rendue en image avec les vrais appareils de Côme, dans les deux modes (code de rendu temporaire, retiré), hauteur 418 pt pour une fenêtre de 440.
**Non testé :** les clics, le menu de l'œil, le mode « Les bloquer » en usage réel.
**À reprendre à la fusion avec `feat/help-and-welcome` :** `DeviceVisibility` et les textes de l'aide parlent encore de liste de blocage ; utiliser `AirBatteryModel.setBlocked` et `rules`.

### Suite : PR préparée (2026-12-28)

- Repris : #94 (corrections de la relecture), #96, et `fix/beta-version-names` (#97). Conflits dans les traductions, DECISIONS et JOURNAL : tout est gardé des deux côtés.
- `bindRules` ne passe pas `successor` : un iPhone bloqué ne transmet pas son blocage à celui de même nom qui le remplace.
- Côme a essayé la page et « Masquer / Bloquer » dans le DMG 1.16.0-beta2 (2026-12-27) : bloquer un appareil puis le réactiver fonctionne. Ce DMG date d'avant les corrections de la #94.
- **Limite :** quand deux iPhone ont le même nom, la fiche « non identifiée » lue en Bluetooth (D-034) a sa propre ligne dans la page.

### Suite : corrections après relecture de la #98 (2026-12-28)

- **Deux appareils de même nom, une ancienne règle par nom :** changer l'un changeait aussi l'autre. `DeviceRules.set` reçoit les appareils connus, et l'autre garde son choix par une règle à lui.
- Appareil Bluetooth LE renommé pendant qu'il est bloqué : une seule ligne, avec le nouveau nom, et l'interrupteur agit bien sur lui.
- Menu de l'œil : la ligne cachée est retrouvée par appareil, plus par position. `import Combine` manquant (deux avertissements).
- **Non testé dans l'app.**

## 2026-12-27 — Lot « aide et accueil » de la 2.0 codé en local

**Contexte :** macOS 27.2.1 (26B131), Xcode 27.3, départ `b74d2ba`, branche locale `feat/help-and-welcome` dans le worktree `worktrees/help-welcome` (pas poussée : #93 et #92 d'abord).
**Fait :** H1, H4, H5, H6 (D-036). Entrées : bouton « ? » du menu, clic droit sur l'icône du Dock, Réglages › Général › Aide.
**Vérifié :** 61 tests unitaires, `ci-checks.sh`, builds Debug (signé) et Release (non signé). Écrans rendus en PNG hors écran, en français (code temporaire, retiré). Vérifications et rapport exécutés sur ce Mac en ~2 s ; aucun nom d'appareil du rapport Bluetooth ni nom de Côme dans le texte produit. Copie Debug lancée avec `-demoWelcome YES` : aucune source démarrée avant la fermeture ; avec `-demoWhatsNew YES` : tout démarre normalement.
**Échecs :** premier rendu bloqué, à cause du code de test (attente dans un bloc de la file principale), pas de l'app.
**Pas testé :** clics réels, vrai premier lancement (réglages vides), iPhone branché non autorisé, accessoire connecté sans niveau, bouton « ? » dans le menu, macOS 12.
**Pour tester sans effacer les réglages (Debug seulement) :** arguments `-demoWelcome YES` et `-demoWhatsNew YES`.
**Prochaine étape :** test par Côme, fusion avec `feat/device-registry` (AirBatteryApp, ContentView), puis PR.

### Suite : page « Appareils » reprise dans la branche (2026-12-28)

- Fusion de `feat/devices-page` (`f8dee96`, puis `fcb55bb`, PR #98, avec #92 à #97). Conflits : `AirBatteryApp.swift` (`pairedAddresses` réglé avant `FirstLaunch.whenReady`), CHANGELOG, DECISIONS, JOURNAL. Tout est gardé des deux côtés.
- `DeviceVisibility` suit les règles et les identifiants. Textes de `c5da539` (`feat/unified-ui`) repris tels quels ; le code va plus loin : un appareil bloqué n'est plus lu, donc son type vient de `deviceChoices()`, et deux appareils de même nom sont distingués (`DeviceRules.blockedTargets`, testé). **Au rebase de `feat/unified-ui`, garder cette version de `HelpFacts.swift`.**
- Rapport de bogue : masque aussi les noms du registre (anciens noms compris) et les appareils bloqués vus à proximité ; la ligne des réglages dit « blocked » et « new devices blocked ».
- Rapport de crash `AirBattery Plus-2026-12-28-111950.ips` (1.14.4, lancée depuis `/private/tmp`) : exception dans `Harness.swift`, un code de rendu temporaire absent du dépôt, pas dans l'app.
- **Testé :** 118 tests unitaires, `ci-checks.sh`, builds Debug (signé) et Release (non signé). **Pas testé :** l'app n'a pas été lancée depuis la fusion, pour ne pas gêner l'essai de la beta4 ; le bouton « Afficher » sur un appareil bloqué est à cliquer.
- **Prochaine étape :** PR une fois la #98 fusionnée.

### Suite : retours de relecture de la PR #99 (2026-12-28)

- **Conclusion trop hâtive après une correction :** « Afficher » ou « Activer » relançait les vérifications avant toute lecture, d'où « Cette souris ne donne pas sa batterie ». `DeviceReading.refresh()` relit les appareils Bluetooth (dont 2 h de journaux) après un déblocage, dans l'aide comme dans Réglages › Appareils. Pendant 60 s, un niveau manquant est gris (« pas encore reçu »), sans rapport proposé ; de même pour « Aucun autre Mac connecté » juste après l'activation de Nearcast.
- **Premier lancement :** `LogReader.run(.bootstrap)` et `IOBluetoothDevice.register` partaient sans attendre la fermeture de l'accueil ; ils passent par `whenReady`. La lecture au réveil de l'écran attend aussi. `startTime` est remis à zéro à ce moment-là, car macOS signale alors les appareils déjà connectés.
- Un appareil bloqué n'affiche plus « Aucun niveau reçu ».
- **Testé :** 120 tests unitaires, `ci-checks.sh`, builds Debug et Release. **Pas testé :** l'app n'a pas été lancée (beta4 en cours d'essai).
- **Deuxième retour :** `DeviceReading` ne fait qu'une relecture à la fois, et une seule autre ensuite si on l'a demandée entre-temps (comme `LogReader`). `BTDBattery.allDevices`, modifié sans verrou depuis plusieurs threads, est protégé par un `NSLock`. Mêmes vérifications, app toujours pas lancée.

## 2026-12-27 — Interface unifiée des fenêtres (D-038)

**Contexte :** macOS 27.2.1 (26B131), Xcode 27.3. Branche locale `feat/unified-ui`, worktree `worktrees/unified-ui`. Base `c5da539` : `main` (`b74d2ba`) + `feat/device-registry` + `feat/beta-channel` + `feat/help-and-welcome` + `feat/devices-page` (`1c090cb`), puis l'adaptation de l'aide aux règles de la page Appareils. Pour isoler l'interface plus tard : `git rebase --onto main c5da539 feat/unified-ui`.

**Fait :**
- Composants communs (`Interface.swift`), qui remplacent `GroupForm.swift` et `HelpStyle.swift`.
- Réglages (toutes les pages, dont Appareils et la fiche des appareils iOS), fenêtre d'alerte, fenêtres d'aide. « Copié » s'affiche 2 s dans la ligne du menu.
- Changelog, guides EN et FR.

**Échecs :**
- Première version des pages : dans la vraie fenêtre des Réglages, le haut passait sous la barre de titre, barre latérale comprise. `idealHeight: 0` sur le `ScrollView` n'y changeait rien. Cause : `NavigationView` suit la taille minimale ou idéale de la page (hypothèse, non vérifiée : elle est mesurée très étroite, où l'en-tête se replie et devient très haut). Corrigé en fixant un minimum et un idéal nuls sur la page entière. **Même symptôme que la fenêtre vide corrigée en 1.14.3**, reproduit avec un témoin (COMPAT note 18).
- Premières captures avec `cacheDisplay` : barre latérale vide et interrupteurs gris, défauts de l'outil et non de l'app. Remplacé par une image de la fenêtre prise par macOS.

**Contrôle visuel :** copie jetable de l'app (autre bundle ID, appareils de démo, sans Bluetooth ni Sparkle), jamais les réglages de Côme. Images dans `build/captures` (non versionné).
**Testé sur appareil réel :** non. Aucun clic ni VoiceOver essayé.
**Prochaine étape :** test par Côme, puis PR après celles dont cette branche dépend.

### Suite : DMG d'essai 1.16.0-beta2

- Branche locale jetable `test/1.16.0-beta2` (`2a546e9`, worktree `worktrees/beta2`) : `feat/unified-ui` (`c869a2b`) + `release/1.15.0`. Ni poussée, ni à publier. `worktrees/beta2/build/AirBattery-Plus-1.16.0-beta2.dmg` (build 1152), SHA-256 `cf87f0a551bf16a5fc61d22ce6092bd43e457ea22503ba5bc7a7567a3837b0f8`. Monté et contrôlé : versions de l'app et du widget, signature, `abtp` présent, mêmes fichiers que la beta1.
- Relecture du code depuis `c5da539` : clés, valeurs par défaut, `onChange` et seuils d'alerte inchangés. Toutes les captures relues.
- Fenêtre d'alerte ouverte 30 fois dans la copie de test, avec de vrais événements clavier : Échap annule, Entrée enregistre, 29 fermetures sans crash. « Supprimer » et VoiceOver pas essayés (l'arbre d'accessibilité est resté vide dans ce test). Libération de la mémoire après fermeture : pas observée pendant l'essai, non conclusif.

**Prochaine étape :** test du DMG par Côme.

### Suite : beta2 validée, branche remise à jour (2026-12-28)

- **Testé par Côme (2026-12-27) :** 1.16.0-beta2, 9 étapes OK, blocage puis réactivation d'un appareil compris. VoiceOver pas testé.
- `git rebase --onto 4f9d045 c5da539 feat/unified-ui` : la base est maintenant `feat/help-and-welcome`, avec `main` (#94, #96, #97) et la page « Appareils » (#98). `c5da539` est abandonné, l'aide le remplace. Les hachages cités plus haut sont ceux d'avant ; ancienne pointe gardée sous `backup/unified-ui-a5d4fd1`.
- **Conflits :** traductions (fusion par clé, des deux côtés), ligne d'un appareil dans `SettingsView.swift` (notre mise en page, avec `known:` de la relecture de la #98), JOURNAL (tout gardé). `HelpFacts.swift` identique à `4f9d045`. Le correctif de la fenêtre des Réglages était tombé sous la 1.15.0 dans le CHANGELOG : remis sous « Unreleased ».
- **Vérifié :** build Debug signé, 118 tests, `ci-checks.sh`, captures refaites avec des appareils de démo. Seule différence avec la beta2 : la barre de défilement, que macOS masque ou non.
- **Crash du 2026-12-28 à 11:19 :** code de captures d'un autre chantier (`Harness.swift`), pas l'app.
- **Pas testé :** ce code dans l'app avec de vrais appareils et de vrais clics, VoiceOver, macOS 12 à 26.

**Pour `feat/personalization` :** elle part de l'ancienne pointe `a5d4fd1` (vérifié avec `merge-base`). Une fois cette branche figée :
`git rebase --onto feat/unified-ui a5d4fd1 feat/personalization`
Conflits vus dans une fusion à blanc : `AirBatteryModel.swift`, `BugReportView.swift`, `ContentView.swift`, `SettingsView.swift`, guides `command-line.md` et `settings.md` (EN et FR). Un rebase passe commit par commit et peut en montrer d'autres (traductions, JOURNAL). Vérifier aussi que ses lignes du CHANGELOG restent sous « Unreleased ».

**Prochaine étape :** PR une fois la #98 et l'aide fusionnées.

### Suite : PR préparée (2026-12-28)

- `git rebase --onto origin/main 4f9d045 feat/unified-ui`, avec `main` @ `99de6a9` (#98 et #99 fusionnées). Seul conflit : JOURNAL, tout gardé. `HelpFacts.swift` identique à `main`. Ancienne pointe : `backup/unified-ui-7468b56`.
- **Vérifié :** build Debug signé, 120 tests, `ci-checks.sh`. Écrans d'aide de la #99 refaits en images avec des faits simulés (attente d'une réponse, niveau pas encore reçu, autre Mac, appareil bloqué), français et anglais, clair et sombre : rien de coupé.
- **Pas testé dans l'app :** les clics, dont « Afficher » puis la relecture après un déblocage.
- `feat/personalization` part toujours de `a5d4fd1` : la commande donnée plus haut ne change pas.

## 2026-12-27 — Personnalisation : nom et icône, ordre, widgets (D-039 à D-041)

**Contexte :** macOS 27.2.1 (26B131), Xcode 27.3 (27C47). Branche locale `feat/personalization`, worktree `worktrees/personalization`, depuis `feat/unified-ui` (`a5d4fd1`). `test/1.16.0-beta2` n'a en plus que la fusion de `release/1.15.0` (versions, changelog, flux, journal) : même code, donc base la plus simple à rebaser. Pour isoler le lot : `git rebase --onto main a5d4fd1 feat/personalization`.
**Objectif :** E2, E3 et E1 du lot « personnalisation » de la 2.0, maquette validée par Côme.

**Fait :** un commit par sujet (`78a5c2f` nom et icône, `9a1d810` ordre, `a30c77e` widgets), puis la documentation (`a63a794`). Guides et changelog à jour.

**Échecs :**
- Glisser simulé : les événements de souris créés par le test ne déclenchent aucun `DragGesture`, même sur un témoin d'une ligne (`postEvent`, `sendEvent`, `CGEvent`, fenêtre déclarée active). Le même test ouvre bien la fiche avec un clic sur le crayon. Cause probable, non vérifiée : l'app n'est pas au premier plan. Pas activée, Côme utilisait le Mac. La suite du geste (seuils, déplacement, enregistrement) a été pilotée directement.
- Trouvé à la relecture : un glisser sans déplacement passait à « Mon ordre ». Corrigé.
- Un appareil bloqué, choisi dans un widget, aurait perdu son nom. Corrigé : l'app écrit aussi les appareils bloqués, marqués masqués, et le widget ne les affiche pas.

**Testé :** 115 tests, `ci-checks.sh`, builds Debug et Release. Copie jetable (autre bundle ID, faux appareils, sans Bluetooth) :
- fiche ouverte par le crayon, nom enregistré avec Entrée ; flèche bas ; tris ; menu du clic droit ;
- après renommage, un appareil relu garde son épingle et son alerte ; les données pour Nearcast ne contiennent ni le nom choisi ni l'icône ;
- widgets : liste proposée, appareil absent, appareil bloqué, recherche par ancien et nouveau nom ; vues moyenne et grande rendues dans une fenêtre ordinaire.
- Le paramètre `deviceName` du petit widget est identique dans les métadonnées App Intents de la beta2 installée et du nouveau build.

**Non testé :** glisser à la souris et défilement automatique ; VoiceOver ; vrais widgets posés, et un widget réglé par nom avant la mise à jour ; macOS 12 à 26 ; un vrai Nearcast.
**Testé sur appareil réel :** non.

### DMG d'essai 1.16.0-beta3

Branche locale jetable `test/1.16.0-beta3` (`dbb3a51`) : `a63a794` + numéros de version. `worktrees/personalization/build/AirBattery-Plus-1.16.0-beta3.dmg` (build 1153), SHA-256 `7a14ce405127fa21a35ffa04b227f41bdd830a88d1d034b86af9f8e8b3aee7d2`. Ni poussé, ni publié. Monté et contrôlé : app et widget 1153, signature, exigence de signature de la beta2 installée satisfaite, `abtp` présent, mêmes fichiers que la beta2, pas de mode démo. Copies de build désenregistrées : le widget enregistré est celui de `/Applications`.

**Prochaine étape :** test du DMG par Côme, en réglant un petit widget par nom avant l'installation.

## 2026-12-28 — Retours de la beta3 : widgets, survol, Dock (D-042 à D-044)

**Contexte :** macOS 27.2.1 (26B131), Xcode 27.3 (27C47). Branche locale `feat/personalization`, depuis `bdb472b`. Feu vert de Côme sur les trois sujets.
**Test de la beta3 par Côme :** étapes 4 à 10 validées. Étape 11 (appareil éteint, 20 min) en cours. Étape 12 impossible (pas de second Mac).

**Causes trouvées (journaux de `chronod` et de l'app) :**
- Petit widget vide avec la beta2 : la beta3 avait été installée avant (10:47), puis la beta2 remise (10:51). macOS refusait le rendu : `bundleStubNotSupported`, « Bundle version did not match; LaunchServices DB may need to be rebuilt ». Pas un défaut de l'app.
- « Recherche : iPhone » avec la beta3 : données réécrites 2 s après l'ouverture (10:53:38), iPhone relu à 10:54:43, 7 s après le rechargement périodique, donc visible à 10:55:36. Sur les ouvertures du 27 et du 28, l'iPhone est relu entre 5 s et 2 min après.

**Fait :** `5031980` widgets, `fd2fc53` survol, `a92c7d3` Dock, `0729ec6` documentation. La couleur du bouton « … » est dans le commit du Dock.

**Échecs :**
- Dock, première version fondée sur `isVisible` : une fenêtre qui sort du Dock n'est un instant ni visible ni réduite, l'app repassait en arrière-plan et perdait le clavier. Corrigé en suivant les fenêtres de l'ouverture à la fermeture.
- Passage au mode « Aucun » avec les Réglages ouverts : fenêtre envoyée derrière ; réactiver l'app aussitôt ne fait rien, il faut attendre (0,2 s).
- `Menu` en `.borderlessButton` ignore la couleur de son icône ; `.button` + `.plain` la respecte (macOS 13 et plus).
- Outil de test : fermer un menu dès `didBeginTracking` empêche SwiftUI de le rouvrir ; le fermer 0,4 s après. Le pointeur réel au-dessus de la fenêtre de test change la ligne survolée. Le rapport `AirBattery Plus-2026-12-28-111950.ips` vient de cette copie (fenêtre créée hors du fil principal), pas de l'app.

**Testé :** 122 tests, build Debug. Copie jetable (autre bundle ID, faux appareils) :
- widgets : niveaux gardés avec leur heure, retirés à 20 min, « – » ensuite ; menu et `abtp` sans ces niveaux ; appareil masqué ou bloqué non proposé ; appareil Nearcast gardé ; un seul signal de retour pour deux lectures ;
- menu : captures claires et sombres, menu identique par « … » et par clic droit, 8 ouvertures sur 8 ;
- Dock : ouverture, deux fenêtres, fermeture, réduction, retour, réouverture immédiate, ⌘H, changement de mode ; clavier et premier plan relevés à chaque étape.

**Non testé :** vrais widgets posés, vrai Nearcast, icône vue dans le Dock et ⌘-Tab, vrai clic sur cette icône, VoiceOver, macOS 12 à 26.
**Testé sur appareil réel :** non.

### DMG d'essai 1.16.0-beta4, avec la PR #94

Branche locale jetable `test/1.16.0-beta4` (`10a69d5`) : `0729ec6` + fusion de `7c177e6` (tête de la PR #94, déjà fusionnée dans `main`) + numéros de version. `worktrees/personalization/build/AirBattery-Plus-1.16.0-beta4.dmg` (build 1154), SHA-256 `192469da0ce6ed06184503c1c825ea0e9278b50cba0fe5790fdea9f6b89b5f16`. Ni poussé, ni publié. 127 tests, `ci-checks.sh`, builds Debug et Release sur cette branche. App et widget 1154, signature, exigence de signature de la beta3 installée satisfaite, mêmes fichiers que la beta3. Essai des widgets refait sur le code fusionné.

**À reporter dans les vraies branches, quand elles passeront sur `main` :**
- `AirBatteryModel.updateDevice` : garder à la fois l'identité d'un appareil Magic lu sans adresse (#94) et le signal `deviceReturned` (D-042).
- `command-line.md` EN et FR : `realName` (D-039) et l'`id` propre à chaque Mac (#94), les deux phrases.
- Changelog : retirer d'*Unreleased* ce qui est sorti en 1.15.0 (manettes, appareils liés, assistant de démarrage).
- `bindRules` : rien à changer, il ne passe pas `successor` ; ne pas l'ajouter (un iPhone bloqué ferait bloquer celui de même nom dont on se sert).

**Reste à décider :** un iPhone remplacé par un neuf de même nom transmet ses alertes et son épingle (#94), mais pas son nom et son icône choisis, sa place dans « Mon ordre », ni son choix dans un widget.
**Prochaine étape :** test du DMG par Côme.

### Suite : bouton jaune des Réglages (D-045)

**Correction :** la liste « Testé » du 2026-12-28 ci-dessus cite la réduction et le retour d'une fenêtre. C'est faux. L'essai appelait `miniaturize()` sur les Réglages, que macOS ignore sans `.miniaturizable` : le relevé disait `réduite=false`, mal lu. L'étape 9 du test de la beta4 était donc impossible (boutons grisés, vu par Côme). **À retenir :** relever `isMiniaturized`, pas seulement l'état de l'app.

**Test de la beta4 par Côme :** étapes 1 à 8, 10 et 11 validées ; étape 12 (20 minutes) en cours.
**Fait :** bouton jaune et ⌘M sur les Réglages, sauf en mode « Aucun ».
**Testé :** 123 tests, `ci-checks.sh`, builds Debug et Release. Copie jetable, avec `isMiniaturized` relevé à chaque étape :
- « Barre des menus », « Dock », « Les deux » : réduite par le bouton, ramenée en rouvrant l'app ; ⌘M aussi ; réduite puis ramenée par l'ouverture des Réglages (« Les deux ») ;
- « Dock » et « Les deux » : Réglages à l'écran, rouvrir l'app ouvre puis ferme la liste, comme avant ;
- « Aucun » : bouton et ⌘M inactifs ; en y passant avec la fenêtre réduite, elle revient ;
- bouton toujours bon après chaque page, et après fermeture puis réouverture, même fermée réduite.

**Échec :** au premier passage, l'app a perdu le premier plan par moments (fenêtre revenue sans clavier, ⌘M sans effet), cause non relevée. Second passage, sans personne au clavier et app au premier plan : 5 fois sur 5, réduite puis ramenée avec le clavier.
**Non testé :** vrai clic sur l'icône du Dock (simulé en rouvrant l'app avec `open`), clic réel sur le bouton jaune (`performClick`), option « Réduire les fenêtres dans l'icône de l'application » désactivée, macOS 12 à 26.
**Prochaine étape :** beta5, après la mise à jour de l'interface unifiée.

### Suite : branche mise à jour pour la PR (2026-12-28)

- **Test de la beta4 par Côme :** étape 12 validée (accessoire connecté toujours dans la liste après 20 minutes). Il ne restait que l'étape 9, voir ci-dessus.
- `git rebase --onto feat/unified-ui a5d4fd1 feat/personalization`, avec `feat/unified-ui` @ `73603eb` (PR #100, fusionnée depuis dans `main` @ `95b7e55`). Les hachages cités plus haut sont ceux d'avant ; ancienne pointe : `backup/personalization-eb24b0d`.
- **Conflits :** `updateDevice` (identité d'un appareil Magic sans adresse et signal de retour, les deux gardés) ; rapport de bogue (noms de `main`, plus les noms choisis) ; interrupteur de la page « Appareils » (`known:` de la #98, avec le crayon) ; boutons du menu (remplacés par « … », la ligne retirée étant retrouvée par appareil comme dans la #98) ; IDEAS, DECISIONS, JOURNAL, guides `command-line.md` et `settings.md` (les deux côtés). `git range-diff` et les traductions, clé par clé : rien de perdu. Les adaptations notées pour la beta4 sont faites. `bindRules` ne passe toujours pas `successor`.
- **Premier plan perdu à la réduction des Réglages :** 24 passages, fenêtre réduite par le bouton ou ⌘M, avec ou sans autre app devant. Chaque échec a une autre app au premier plan, celle dont Côme se servait au même moment ; ⌘M sans effet, seulement quand l'app n'est pas devant. Les 11 derniers passages, sans interruption, sont bons. Conclusion : le Mac était utilisé pendant l'essai (déduit, pas prouvé). Rien à corriger.
- **Testé :** 137 tests, `ci-checks.sh`, builds Debug et Release. Copie jetable, faux appareils : les 6 pages des Réglages ; alerte annulée, créée, modifiée au curseur, supprimée ; « Copié », « Masquer » et « Bloquer » depuis « … » ; interrupteur de la page « Appareils » ; « Les bloquer » garde les appareils connus et bloque un nouveau ; aide : « Afficher » débloque, sans rapport proposé dans la minute ; rapport de bogue sans nom d'appareil ni adresse ; données des widgets.
- **Accueil sans effacer les réglages, aussi en Release :** app quittée, puis `open -a "AirBattery Plus" --args -welcomePending YES`. Les sources attendent bien la fermeture.
- **Non testé :** la relecture Bluetooth après « Afficher » (coupée dans la copie, pour ne pas demander l'accès au Bluetooth), vrai Dock et vrais widgets avec ce code, VoiceOver, macOS 12 à 26.

### Suite : corrections de la relecture de la PR #101 (2026-12-28)

Branche locale `fix/personalization-review`, partie de `017baad`. Les trois points de la relecture sont confirmés dans le code.

- **Ordre des widgets :** en ordre « Par défaut », une souris ou un clavier Magic passait au-dessus du Mac tant qu'il restait des niveaux gardés (`nested` recevait la liste avec le Mac). Le Mac est maintenant ajouté après (`KeptLevels.list`).
- **Appareil d'un autre Mac, bloqué ici mais choisi dans un widget :** il restait affiché avec « – ». `WidgetDevices` applique maintenant les règles de ce Mac (`WidgetChoice.isBlocked`), y compris à l'autre Mac lui-même, qui gardait son niveau comme en-tête de ses appareils. Le choix est gardé.
  - Petit widget réglé par la liste : cercle vide et « Clic droit pour configurer » ; réglé par nom : « Recherche : nom ».
  - Widget à plusieurs appareils : l'appareil est retiré ; si c'était le seul choisi, le widget montre la liste automatique.
  - Comme pour un appareil local bloqué. Un appareil local masqué garde son nom, avec « – ».
- **`deviceReturned`** est affecté avant le démarrage des sources : une lecture arrivée avant `Scheduler.start()` ne demandait pas le rechargement des widgets.
- **Testé :** 139 tests, `ci-checks.sh`, builds Debug et Release. Données des widgets (ordre, choix par liste et par nom, blocage) relevées sur une copie jetable, avec de faux appareils.
- **Non testé :** vrais widgets, vrai groupe Nearcast ; l'ordre de démarrage est seulement relu, sans test.
- **Remarque, pas corrigée :** « Bloquer » dans le menu n'écrit pas tout de suite les données des widgets. Pour un appareil d'un autre Mac, ils suivent à la prochaine écriture, 5 minutes au plus si rien d'autre ne change.

### Suite : blocage et widgets (2026-12-28)

Même branche. Remplace deux points de l'entrée précédente : le retard de « Bloquer » est corrigé, et un petit widget réglé par nom n'affiche plus « Recherche » pour un appareil bloqué.

- **Mise à jour immédiate :** `Scheduler.updateWidgetsNow()` écrit les données et demande un seul rechargement (l'intervalle suivant n'en refait pas). Utilisé par « Bloquer » et « Masquer » du menu (même code), la page « Appareils », qui rechargeait deux fois, et « Afficher » dans l'aide, qui écrivait sans recharger. Au déblocage, l'arrivée du niveau relu provoque son propre rechargement.
- **Petit widget réglé par nom, appareil bloqué :** nom et « – », jamais le niveau (D-041 précisée, guides EN et FR). Vaut aussi pour un nom bloqué que l'app n'a jamais lu. En mode « Les bloquer », un nom inconnu et sans règle reste sur « Recherche » : rien ne dit qu'un appareil le porte.
- **Testé :** 140 tests, `ci-checks.sh`, builds Debug et Release. Copie jetable, faux appareils, par le vrai code du menu et de l'aide : manette locale, iPad d'un autre Mac et cet autre Mac bloqués, puis réaffichés ; Watch masquée ; noms bloqués à la main. Données justes aussitôt, un rechargement demandé à chaque action (compté à la place de l'appel à WidgetKit).
- **Non testé :** vrais widgets (macOS choisit le moment où il les redessine), vrai Nearcast, clic dans la page « Appareils » (même fonction que le menu).
- **Pas changé :** réafficher un appareil masqué, en bas du menu, attend encore la prochaine écriture (autre bouton).

### Suite : réafficher un appareil masqué, et beta6 (2026-12-28)

- **Réafficher un appareil masqué** (icône en bas du menu) passe aussi par `updateWidgetsNow()`. C'était le dernier bouton de ce genre : il n'y a pas de « tout réafficher », et « Afficher » dans l'aide est déjà corrigé.
- **Testé :** 140 tests, `ci-checks.sh`, builds Debug et Release. Copie jetable, faux appareils, par de vrais clics sur les icônes : niveau de retour aussitôt dans les données, un seul rechargement demandé par clic ; de même pour masquer, bloquer et débloquer.
- **Essai sur de vrais widgets :** à faire par Côme avec la beta6. L'ordre corrigé (Mac au-dessus de ses accessoires) ne se voit qu'avec un accessoire Magic connecté : seul `MagicBattery` donne le Mac comme parent.

## 2026-12-28 — Traduction chinoise complète (D-046)

**Contexte :** macOS 27.2.1 (26B131), départ `main` @ `918bdd9` (PR #101 fusionnée). Branches locales, pas poussées : `feat/chinese-translation` (app), puis `feat/chinese-website` (site), posée dessus.
**Objectif :** chinois complet dans la 1.16, que Côme ne peut pas vérifier.

**Fait :**
- App : 178 textes sans chinois dans `Localizable.xcstrings`, 127 dans `Help.xcstrings`, traduits en simplifié et en traditionnel. Il n'en manque plus aucun. Les anciennes traductions retirées avec #100 ont servi de base au vocabulaire, mais les phrases anglaises ont changé : aucune n'est reprise telle quelle.
- Corrections dans l'existant : « Reload » disait « surcharge » en traditionnel, « Bluetooth » avait deux graphies en traditionnel, « Réglages » et « Général » suivent macOS.
- Libellés de macOS relevés dans ses fichiers `.loctable` (Finder, Réglages Système), pas de mémoire.
- `HelpText.swift` : « 3 points à corriger » s'écrit avec un chiffre en chinois (en toutes lettres, « deux » serait faux devant un nom).
- `Credits.rtf` chinois : crédit à lihaoyun6, qui manquait, et lien pour signaler une erreur.
- Relecture séparée des trois catalogues, dans les deux écritures : « vu à l'instant », nom exact, enregistrer et rechercher corrigés.
- Site : `site/zh/`, image de partage, liens entre les trois langues. Sur téléphone, le nom de l'app laisse la place au deuxième lien de langue (il chevauchait le pourcentage).

**Testé :** 140 tests, `ci-checks.sh`, build Debug, marqueurs `%@`/`%d` comparés à l'anglais par script. Site rendu dans Chrome en 1200, 375 et 320 px.
**Non testé :** l'app affichée en chinois (textes coupés éventuels) ; aucun lecteur chinois n'a relu. Les captures de l'app sur la page chinoise sont celles de la page anglaise (« Case »).
**Échecs :** Chrome sans interface écrit l'image puis ne se ferme pas : l'arrêter dès que le fichier existe.
**Prochaine étape :** accord de Côme pour pousser et ouvrir la PR de l'app ; celle du site à fusionner quand la 1.16 est publiée.

### Suite : fusion, écrans en chinois et beta7 (2026-12-28)

- **PR #102 fusionnée** (`main` @ `5f4bcc7`) avec l'accord de Côme, `mac-check` publié sur `b8d812b`. Le site chinois reste sur `feat/chinese-website`, local.
- **DMG d'essai `build/AirBattery-Plus-1.16.0-beta7.dmg` (1157)**, SHA-256 `c618a40bbbff1e3dc59bae07a66c5427499ffab974da15de499ad490452203b9`, branche locale jetable `test/1.16.0-beta7` (numéros de version seulement). Contrôlé : signature, exigence de signature de l'app installée, flux et clé du fork, deux architectures, deux écritures chinoises. Pas publié, pas encore testé par Côme.
- **Écrans regardés en chinois**, simplifié et traditionnel, dans une copie jetable (autre identifiant, faux appareils, fenêtres hors écran) : 7 pages des Réglages en entier, groupe Nearcast (rejoindre, code, quitter), accueil, nouveautés, aide et 15 diagnostics, rapport, alerte, nom et icône, menu, iPhone autorisés. **Aucun texte coupé.**
- **À corriger (proposé) :** « min » de « Actualiser toutes les » est écrit en dur (`SettingsView.swift:188`), à traduire en 分钟 / 分鐘 ; le lien « En savoir plus » peut se couper au milieu (进 / 一步了解), défaut d'aspect seulement.
- **Non regardé :** widgets, menus déroulants ouverts, bulles d'aide, notifications.
- **Piège :** les Réglages ont une hauteur fixe ; pour capturer une page entière, l'augmenter dans la copie. Un code Nearcast inventé est refusé : utiliser `Nearcast.newGroupCode()`.

### Suite : beta7 validée, « min » et lien en chinois (2026-12-28)

- **beta7 essayée par Côme** en français et en chinois : tout est bon.
- **Corrigé**, branche `fix/chinese-details` : « min » traduit (分钟 / 分鐘) ; le lien « En savoir plus » ne se coupe plus au milieu en chinois (caractère invisible U+2060 entre les signes, dans `Interface.swift`). Vérifié en captures dans les deux écritures ; le français ne change pas.
- **Piège :** les `.xcstrings` du dépôt s'écrivent avec `json.dumps(…, ensure_ascii=False, indent=2)`, séparateurs par défaut. Avec les séparateurs d'Xcode (`" : "`), tout le fichier change.

### Suite : relecture de la PR #103 (2026-12-28)

- **Correction de l'entrée précédente :** « le français ne change pas » était faux pour le commit `70c4568`. « En savoir plus » contient des espaces insécables (U+00A0), que `contains(" ")` ne reconnaît pas : le lien français recevait un U+2060 entre chaque lettre, invisible sur une capture. Trouvé à la relecture.
- **Corrigé :** la règle est dans `Shared/Core/LinkText.swift` et reconnaît toute espace (`isWhitespace`). Un test (`LinkTextTests`) compare, caractère par caractère, le texte produit dans chaque langue du catalogue.
- **Pas connu :** la façon dont VoiceOver lit les U+2060 dans le lien chinois.

### Suite : préparation de la 1.16.0 (2026-12-28)

- **PR #103 fusionnée** (`main` @ `09cc803`) avec l'accord de Côme, `mac-check` vert sur `ec0352c`.
- **Version 1.16.0 (1160)** préparée sur la branche `release/1.16.0`, **pas poussée** : commit de version `caba124` (c'est lui que le tag `v1.16.0` doit viser), changelog daté, notes de version dans `build/release-notes-1.16.0.md`.
- **DMG final `build/AirBattery-Plus-1.16.0.dmg`**, SHA-256 `32e7b00ba3d6c7e1eda944ac54f82530de250e43509a9cb506c6f571e2446a40`, 14 340 229 octets. Build Release refait à neuf depuis `caba124`. Contrôlé : signature, exigence de signature de l'app installée, widget 1160, flux et clé du fork, deux architectures, pas de mode démo, « min » en chinois. 141 tests et `ci-checks.sh` passent.
- **Reste :** essai de Côme, puis, chaque fois avec son accord : pousser la branche, release et tag avec ce DMG exact, `scripts/update-appcast.sh` et PR de version, puis le site chinois (`feat/chinese-website`, à poser d'abord sur `main`).

### Suite : 1.16.0 publiée (2026-12-28)

- **Essayée par Côme**, puis installation contrôlée : 1.16.0 (1160) dans `/Applications`, même contenu et même empreinte de code que l'app du DMG final.
- **Release [v1.16.0](https://github.com/MsieurPafi/AirBattery-Plus/releases/tag/v1.16.0)** (pre-release, tag sur `caba124`), avec l'accord de Côme. DMG retéléchargé : somme SHA-256 identique.
- **Flux :** `appcast.xml` reçoit la 1.16.0, canal normal, signature EdDSA vérifiée sur le DMG retéléchargé. La mise à jour n'est proposée qu'une fois la PR de version fusionnée.
- **Non testé :** la mise à jour depuis la 1.15.0 par Sparkle.
- **Prochaine étape :** fusion de la PR de version (accord de Côme), contrôle du flux en ligne, puis site chinois (`feat/chinese-website`).

### Suite : 1.16.0 proposée en mise à jour, site chinois prêt (2026-12-28)

- **PR #104 fusionnée** (`main` @ `f6b9103`) avec l'accord de Côme, `mac-check` vert sur `b833e86`. Flux en ligne identique à `main`, première entrée 1.16.0 (1160), DMG téléchargé depuis l'adresse du flux : somme identique.
- **Site chinois :** `feat/chinese-website` posée sur ce `main`, sans conflit. Pages anglaise, française et chinoise rendues dans Chrome, `ci-checks.sh` passe.
- **CI GitHub :** toujours pas de machine `xcode-27` (« The job was not acquired by Runner »), ce ne sont pas des échecs de build. La publication du site utilise une autre machine (`ubuntu-latest`) et a marché ce matin.
- **Piège :** une capture Chrome prise trop tôt montre une page sans niveaux ni appareils ; ajouter `--virtual-time-budget=5000`.
