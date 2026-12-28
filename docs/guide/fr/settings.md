# Réglages

[Guide](README.md) · [English](../en/settings.md)

Ouvrez les réglages avec ⚙︎ en haut de la liste des appareils. Les valeurs par défaut sont entre crochets.

## Général

- **Ouvrir à la connexion** [désactivé] : ouvrir l'app à l'ouverture de session.
- **Afficher AirBattery Plus** : Dock, Barre des menus, Les deux ou Aucun [Barre des menus]. Voir [Utiliser l'app](using-the-app.md#affichage).
- **Outil en ligne de commande** : installe ou supprime `abtp` ([Ligne de commande](command-line.md)).
- **Mises à jour › Rechercher automatiquement** : demandé au deuxième lancement de l'app. **Télécharger automatiquement** les installe sans demander d'abord. **Recevoir les versions bêta** [désactivé] propose aussi les versions d'essai : les nouveautés plus tôt, mais moins testées. Si vous le désactivez, vous gardez votre version jusqu'à la prochaine version finale. **Rechercher…**, à côté de la version, vérifie tout de suite. Voir [Prise en main](getting-started.md#mise-à-jour).

## Barre des menus et Dock

Barre des menus :

- **Icône de batterie dynamique** [activé] : l'icône de la barre des menus affiche la batterie de ce Mac.
- **Icône de batterie en couleur**, **Style de l'icône de batterie** (macOS ou iOS), **Afficher le pourcentage** (masqué, dans l'icône ou à côté).
- **Retirer les appareils hors ligne** [après 20 min] : les appareils qui ne se manifestent plus quittent la liste.
- **Masquer le pourcentage au-dessus de** [90 %] : à côté des icônes de batterie, le pourcentage est masqué au-dessus de ce niveau.

Dock :

- **Apparence** : automatique, clair ou sombre.
- **Batterie interne** : affiche la batterie de ce Mac dans l'icône du Dock sous forme d'icône ou de pourcentage, ou la masque.
- **Mode carrousel** [activé] : l'icône du Dock fait défiler tous vos appareils.

## Proximité

Les sources de lecture des batteries (détails dans [Appareils pris en charge](devices.md)) :

- **Rechercher sur le réseau** [activé] : iPhone, iPad, Apple Watch en USB ou en Wi-Fi.
- **Rechercher en Bluetooth** [désactivé], avec **Appareils autorisés › Gérer…**.
- **Rechercher les accessoires** [activé], **Autres marques** [activé], **Tous les appareils à portée** [désactivé, bêta].
- **Apple Pencil par votre iPad** [désactivé, bêta].
- **Actualiser toutes les** [1 min] : fréquence de lecture des batteries. Relancez l'app pour appliquer un changement.
- **Regrouper les écouteurs** [5 %] : en dessous de cet écart, les écouteurs gauche et droit s'affichent comme un seul appareil.

## Nearcast

Créer ou rejoindre un groupe, partager son code, voir les Mac connectés : voir [Nearcast](nearcast.md).

## Widget

- **Inverser l'ordre des appareils** : inverse l'ordre de la liste.
- **Fréquence d'actualisation** : « Comme Proximité » [par défaut] ou « Défini par macOS ». Avec « Comme Proximité », l'app demande à macOS de recharger les widgets aussi souvent que **Actualiser toutes les** dans Proximité (toutes les minutes par défaut). Il n'y a pas de fréquence propre aux widgets.
- **Widget à un seul appareil** (macOS 12 et 13 seulement).
- **Recharger tous les widgets** : si un widget semble figé.

## Appareils

Un interrupteur par appareil : désactivez-le pour bloquer l'appareil. Un appareil bloqué est ignoré partout (menu, Dock, widgets, alertes, Nearcast) et reste dans cette liste, pour pouvoir le réactiver. Les AirPods et leur boîtier partagent le même interrupteur.

- **Ordre** [Par défaut] : par nom, batterie la plus faible ou la plus élevée d'abord, ou **Mon ordre**. S'applique aussi au menu, au Dock et aux widgets. Votre Mac reste en tête.
- **Six points** au début d'une ligne : faites-les glisser pour ranger l'appareil. L'ordre devient **Mon ordre**, à partir de celui affiché. Au clavier, sélectionnez la poignée, puis utilisez les flèches haut et bas. Une Apple Watch suit son iPhone, un Apple Pencil son iPad, et les écouteurs leur boîtier. Un appareil qui n'est pas encore dans votre ordre va à la fin.
- **Crayon** : ouvre **Nom et icône** (voir [Utiliser l'app](using-the-app.md#nom-et-icône)).
- **Nouveaux appareils** [Les afficher] : avec **Les bloquer**, un nouvel appareil reste bloqué tant que vous ne l'activez pas ici. Les appareils que vous voyez déjà restent affichés. Un iPhone ou un iPad lu seulement en Bluetooth, et jamais autorisé, n'est pas dans la liste : autorisez-le d'abord par son nom, puis [en Bluetooth](devices.md).
- **Bloquer aussi par nom** (ou **Autoriser aussi par nom**) : pour un appareil qui n'est pas encore dans la liste. Saisissez son nom exact.

Les réglages faits avec l'ancienne **Liste de blocage** et son **Mode liste d'autorisation** sont conservés. Pour seulement ranger un appareil, [masquez-le](using-the-app.md#masquer-un-appareil) plutôt.
