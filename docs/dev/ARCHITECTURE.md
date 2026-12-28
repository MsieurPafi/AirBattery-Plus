# Architecture

Carte du code, à enrichir au fil des sessions. Point de départ : relevé du 19/10/2026 sur `134e02f` (voir aussi `CLAUDE.md` §4, qui garde ce relevé initial). **Mise à jour pour 1.10.0** (2026-10-25, `e4e973a`).

## Targets

| Target | Dossier | Rôle | Sandbox |
| --- | --- | --- | --- |
| AirBattery | `AirBattery/` | App principale (SwiftUI + AppKit) | non |
| widget | `widget/` | Extension WidgetKit (3 tailles) | oui |
| AirBatteryHelper | `AirBatteryHelper/` | Lancement au login : inscrit par `LoginItem` (`AirBatteryApp.swift`), via `SMAppService.loginItem` sur macOS 13+ et `SMLoginItemSetEnabled` sur macOS 12 ; se termine une fois l'app ouverte (macOS 13+ ; sur macOS 12 il reste actif, `LoginItem.isEnabled` s'y fie) | |
| abt | `abt/` | CLI, produit `abtp` (D-017) | |

Réglages : `MACOSX_DEPLOYMENT_TARGET = 12.0` (D-007), `SWIFT_VERSION = 5.0`, hardened runtime. Dépendances SPM : Sparkle 2.6.2 (D-026), MultipeerKit 0.4.0, swift-argument-parser 1.5.0.

Dossier `Shared/` (groupe synchronisé, compilé dans les 4 targets) :
- `AppIdentifiers.swift` (D-006) ;
- `Log.swift` (`os.Logger`, D-019) ;
- `Core/` : logique pure, en Foundation seule, testée par `swift test` grâce au `Package.swift` de la racine (D-025). Contenu : `DeviceIdentity`, `BatteryParsing`, `DeviceOrder` (ordre de la liste : enfants après leur parent, chacun une seule fois ; tri ; ce Mac en tête).

Ressources traduites : String Catalogs `AirBattery/Localizable.xcstrings` (app et widget) et `InfoPlist.xcstrings` (D-022) ; `*.lproj/Credits.rtf`.

## Sources de données (`AirBattery/BatteryInfo/`)

| Fichier | Lit | Mécanisme |
| --- | --- | --- |
| `InternalBattery.swift` | Batterie du Mac | IOKit `AppleSmartBattery` + `IOKit.ps` |
| `MagicBattery.swift` | Magic + autres BT | IOKit + `system_profiler SPBluetoothDataType -json` |
| `BTDBattery.swift` | BT tiers | logs `bluetoothd` via `log show` (`Supports/logReader.sh`, réparé en 1.10.0, COMPAT note 13) ; lecture incrémentale par `LogReader` (`Supports.swift`), fenêtre de 10 min au plus |
| `BLEBattery.swift` | AirPods/Beats, BLE GATT | CoreBluetooth (manufacturer data `0x004C`, service `180F`) |
| `GamepadBattery.swift` | Manettes de jeu | framework GameController (`GCController.battery`), 2 s après la connexion puis à chaque intervalle, sans `shouldMonitorBackgroundEvents` ; adresse Bluetooth retrouvée dans `SPBluetoothDataModel` pour partager la fiche des autres sources (`Shared/Core/GamepadReading.swift`) |
| `IDeviceBattery.swift` | iPhone/iPad/Watch/Pencil | binaires libimobiledevice embarqués |

Nearcast v2 (D-029, `docs/dev/NEARCAST-V2.md`) : protocole dans `Shared/Core/NearcastProtocol.swift` (code de groupe `nc2-` + 26 caractères, HKDF à sel fixe, étiquette de groupe HMAC, message scellé entier en AES-GCM, rejeu refusé, jeton d'invitation ; tests dans `Tests/AirBatteryCoreTests/NearcastProtocolTests.swift`) ; transport dans `Supports/Multipeer.swift` (MultipeerKit, type de service `airbattery-n2` déclaré dans `NSBonjourServices`, chiffrement obligatoire, invitations filtrées par le jeton). Envoi des données si elles changent (ou toutes les 5 min, minuterie de diffusion du `Scheduler`), demande d'envoi à chaque pair qui se connecte. Un Group ID v1 désactive Nearcast au lancement, avec une notification. Réglages (`NearcastView`) : trois états (pas de groupe : « Créer » / « Rejoindre » ; rejoindre : champ, bouton Coller qui lit `NSPasteboard`, validation en place ; dans un groupe : interrupteur, code masqué, copier, partager par `NSSharingServicePicker`, Mac connectés publiés par `MultipeerService.connectedNames`, quitter avec confirmation en place). Aucune alerte modale (COMPAT note 16).

## Ordonnancement

- **Minuteries d'interface** (`Supports.swift`) : `mainTimer` (1 s, batterie du Mac et icône de la barre des menus) et `dockTimer` (5 s, Dock et épingles), avec tolérance.
- **`Scheduler`** (`AirBatteryApp.swift`, démarré au lancement) : alertes (300 s), rechargement des widgets (intervalle de Proximité), `system_profiler` + accessoires Magic et Bluetooth (une fois par intervalle, 5 min au plus, file série hors du fil principal), données des widgets (0,4 × intervalle, écrites seulement si un champ affiché change), diffusion Nearcast. Intervalles lus au lancement.
- **`PowerSourceMonitor`** (`AirBatteryApp.swift`) : relit la batterie du Mac (`InternalBattery.status`) sur notification de macOS (`IOPSNotificationCreateRunLoopSource`, mode bas régime, sortie de veille), plus une lecture de secours toutes les 60 s, puis poste `.internalBatteryChanged`. L'icône de la barre des menus (`mainBatteryView`) se met à jour sur cette notification et quand un réglage d'affichage change, plus chaque seconde.
- **Sources** : chacune a sa minuterie. BLE (intervalle), BTD (59 × intervalle s), iPhone/iPad/Watch : `UsbmuxdListener` (`IDeviceBattery.swift`, D-028) écoute `/var/run/usbmuxd` (requête « Listen », protocole dans `Shared/Core/Usbmuxd.swift`) ; lecture dès qu'un appareil apparaît (USB ou Wi-Fi), puis une fois par intervalle tant qu'il reste attaché (minuterie de 15 s qui parcourt la liste, sans lancer d'outil) ; une lecture à la fois par appareil. Sans réponse d'`usbmuxd` : retour à l'ancien scan (`idevice_id -n`/`-l` toutes les 15 s), nouvelle tentative toutes les 30 s.
- **`process()`** (`Supports.swift`) : outils externes avec délai (20 s par défaut) ; à l'expiration, arrêt de l'arbre de processus (`terminateTree`) ; sortie d'erreur ignorée.

## Identité des appareils

**Registre (D-034) :** `Shared/Core/DeviceRegistry.swift` donne à chaque appareil physique un identifiant permanent, tiré au hasard une fois, et retient ses autres identifiants (UDID, adresse Bluetooth, UUID CoreBluetooth) comme alias. Les AirPods sont une seule fiche, avec un suffixe par partie (`:case`, `:pods`, `:left`, `:right`). `DeviceRegistryStore` lit et écrit `~/Library/Application Support/<bundle ID>/devices.json` ; seule l'app l'écrit (ni le widget, ni le mode démo).

`AirBatteryModel.updateDevice` demande au registre l'identifiant permanent (`Device.stableID`) et met à jour la ligne qui le porte (`DevicePlacement`). Une lecture Bluetooth qui ne permet pas de choisir entre deux appareils de même nom déjà listés est ignorée. Sans registre, la règle de D-025 reste : identifiant de la source, puis nom (`DeviceIdentity.matchIndex`).

Le lien enfant → parent (Watch → iPhone, Pencil → iPad, écouteurs → boîtier) passe par `parentID`, l'identifiant permanent du parent ; `parentName` sert pour l'affichage et pour les données sans `parentID` (Nearcast d'une version plus ancienne, accessoires de ce Mac). `DeviceOrder` place chaque enfant une seule fois.

**Réglages par appareil (`Shared/Core/DeviceEntry.swift`) :** alertes, épingles et masqués portent un nom **et** l'identifiant permanent. Une entrée sans identifiant (ancien réglage) se compare par nom ; `bindDeviceSettings()`, chaque minute, lui donne son identifiant dès qu'un seul appareil connu porte ce nom, et met à jour le nom d'un appareil renommé. Les clés `pinnedList` et `blackList` gardent les noms, pour une ancienne version ; les identifiants sont à côté (`pinnedListIDs`, `blackListIDs`). Les appareils d'un autre Mac (Nearcast) se comparent aussi par nom : leur identifiant vient du registre de cet autre Mac.

**Noms saisis par l'utilisateur** (widget à un seul appareil, AppleScript) : le nom actuel d'abord, sinon un ancien nom s'il n'a appartenu qu'à un appareil (`device(named:)`). L'app écrit les anciens noms dans les données du widget (`formerNames`). `abtp --json` donne l'identifiant permanent (`id`).

**Nearcast :** un appareil d'un autre Mac est masqué si ce Mac le liste déjà : même identifiant de source ou même nom, sauf deux UDID différents (`NearcastDuplicates`).

**Nom et icône choisis (`Shared/Core/DeviceLook.swift`, D-039) :** pour l'affichage, toujours `displayName` et `getDeviceIcon`. `deviceName` est le vrai nom : c'est lui que lisent le registre, les réglages et Nearcast.

**Ordre (`Shared/Core/DeviceOrder.swift`, D-040) :** `sortForDisplay` partout où la liste s'affiche. « Mon ordre » = `sortDevices` à `custom` + les identifiants de `deviceOrder`.

**Appareils bloqués (`Shared/Core/DeviceRules.swift`, D-037) :** une règle par appareil (affiché ou bloqué) et un choix pour les nouveaux. La règle suit l'identifiant permanent, ou le nom tant qu'il n'est pas connu ; les AirPods sont un seul appareil. `deviceRules` contient les règles ; `blockedDevices` et `whitelistMode` restent à jour pour une ancienne version, et l'emportent si elle les a modifiés. Un appareil bloqué vu en Bluetooth mais jamais lu est gardé en mémoire (`BlockedSightings`), pour que la page puisse le proposer. Les appareils que macOS signale tout seul (déjà jumelés) et l'iPhone sont encore lus, mais jamais montrés.

## Flux de données

1. Chaque source appelle `AirBatteryModel.updateDevice(_:)`.
2. `AirBatteryModel.writeData()` écrit `~/Library/Containers/<bundle-id-widget>/Data/Documents/data.json`, mais seulement si un champ affiché a changé, ou toutes les 5 min (`writeData(force: true)` pour les actions de l'utilisateur, le lancement, les URL et AppleScript).
   Avec lui, `knownDevices.json` : tous les appareils connus, sans niveau, pour le choix des appareils dans les widgets (D-041 ; `WidgetDevices` dans `widget/AppIntent.swift`, règles dans `Shared/Core/WidgetChoice.swift`).
   À l'ouverture de l'app, `writeData` ajoute à ses données les niveaux de la dernière session (`KeptLevels`, D-042), et les fichiers des autres Mac attendent dans `NearcastKept` : pour les widgets seulement.
3. Le widget relit ce fichier quand l'app demande un rechargement : seulement après une écriture.
4. Pour les outils locaux, l'app écrit une copie dans `~/Library/Application Support/<bundle-id-app>/` (`data.json`, et `nearcast.json` avec les appareils Nearcast déjà filtrés comme dans l'app), seulement sur demande (`writeData(force: true)`). Raison : depuis macOS 14, un processus lancé depuis un terminal ne peut plus lire le container sandboxé d'une autre app. `abtp` ouvre `<schéma>://writedata`, attend 500 ms, puis lit cette copie.
5. Données Nearcast reçues : `…/Documents/NearcastData/*.json` (container du widget). Filtrées par `AirBatteryModel.ncGetAll` (délai « Retirer l'appareil hors ligne », règles de la page « Appareils ») ; le widget, sandboxé, lit ces réglages dans `…/Documents/nearcastFilter.json`, écrit par l'app avec `data.json`.

## Identifiants codés en dur

Depuis `4737267` (D-006), plus aucun identifiant n'est codé en dur dans le code Swift :

- bundle IDs : réglage de build `APP_ID_PREFIX` (niveau projet) → `$(APP_ID_PREFIX).AirBattery`, `.AirBattery.widget`, `.AirBatteryHelper` ;
- côté Swift : `Shared/AppIdentifiers.swift` (dossier synchronisé, compilé dans les 4 targets) ;
- schéma d'URL `airbattery-plus` : `AirBattery/Info.plist` + `AppIdentifiers.urlScheme`. Commandes : `writedata` (utilisée par `abtp`) et `reloadwidgets` (l'ancienne forme `reloadwingets` reste acceptée).

Les crédits (`*.lproj/Credits.rtf`) et `wificonnection.c` mentionnent toujours lihaoyun6 : c'est voulu (AGPL, auteur d'origine).

## Mises à jour (Sparkle)

Réactivées par D-026 (désactivées de la 1.7.0 à la 1.10.0, D-004) :
- `Info.plist` : `SUFeedURL` = `https://raw.githubusercontent.com/MsieurPafi/AirBattery-Plus/main/appcast.xml`, `SUPublicEDKey` = clé du fork. Pas de `SUEnableAutomaticChecks` : Sparkle demande l'autorisation au deuxième lancement.
- `AirBattery/Help/` (groupe synchronisé, textes dans `Help.xcstrings`) : aide, rapport de bogue, accueil et nouveautés (D-036). Logique pure et testée dans `Shared/Core` (`MissingDevice.swift`, `BugReport.swift`, `WhatsNew.swift`) ; `HelpFacts.swift` réunit les faits et `DeviceVisibility` les listes masqué/bloqué ; `HelpWindow.swift` porte la fenêtre et le menu d'aide.
- `Supports/DockPresence.swift` : seul endroit qui change la politique d'activation et le contenu de l'icône du Dock (D-044).
- `Supports/Interface.swift` : composants et valeurs de mise en forme de toutes les fenêtres (`Page`, `Card`, `Row`, `ToggleRow`, `PickerRow`, `ButtonBar`, `StateSymbol`…, D-038). `Page` prend la taille qu'on lui donne et défile (COMPAT note 18). `Guide` porte les liens « En savoir plus » : les renommer avec les titres du guide.
- `Supports/Sparkle.swift` : `updatesEnabled` (désormais `true`) démarre l'updater (`AirBatteryApp.swift`) et affiche la carte « Mises à jour » des réglages généraux.
- `appcast.xml` à la racine, mis à jour par `scripts/update-appcast.sh <dmg>` (`generate_appcast` de Sparkle, clé lue dans le trousseau, notes tirées de `CHANGELOG.md`). Procédure : `CONTRIBUTING.md` § Releases.

## Outils de développement

- Mode démo (builds Debug, `-demoDevices YES`, D-023) pour les captures d'écran.
- Intégration continue (D-027) : `.github/workflows/ci.yml` (image `xcode-27`), contrôles rapides dans `scripts/ci-checks.sh`, `swift test`, builds Debug et Release non signés. Ne publie rien.
- Essais d'une copie de test : désenregistrer ensuite son widget (`pluginkit -r`, `lsregister -u`). Pour tester `abtp` ou les URL, l'enregistrer temporairement comme gestionnaire du schéma (JOURNAL 2026-10-25 suite 21).

