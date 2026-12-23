# VantaOS

Configuration personnelle de Wayblue Hyprland : un bureau minimaliste orienté navigateur, développement, création et jeux. Fedora et Wayblue assurent la maintenance du système ; VantaOS fournit les configurations et scripts locaux.

**Pas d'image système personnalisée, pas de serveur de compilation, pas de secrets GitHub.**

## Installation

### 1. Installer Wayblue Hyprland

Wayblue est un projet communautaire de l'écosystème Fedora Atomic / Universal Blue. Ses images sont considérées comme bêta par le projet.

- [Télécharger Fedora Sway Atomic (ISO officielle)](https://fedoraproject.org/fr/atomic-desktops/sway/download/)
- [Instructions Wayblue](https://github.com/wayblueorg/wayblue#installation)
- [Image Hyprland](https://github.com/wayblueorg/wayblue/pkgs/container/hyprland)

Wayblue documente une installation par rebase plutôt que par une ISO dédiée. Installer Fedora Sway Atomic sur la machine, sauvegarder les données, puis suivre les instructions amont. Pour le Dell Latitude 5400 équipé de graphiques Intel, utiliser l'image Hyprland standard, sans variante NVIDIA.

Premier rebase (phase d'amorçage de la confiance ; l'image n'est pas vérifiée par la politique de signature locale à cette étape) :

```bash
sudo rpm-ostree rebase ostree-unverified-registry:ghcr.io/wayblueorg/hyprland:latest
sudo reboot
```

Après le premier redémarrage, activer le canal signé :

```bash
sudo rpm-ostree rebase ostree-image-signed:docker://ghcr.io/wayblueorg/hyprland:latest
sudo reboot
```

Les deux redémarrages sont nécessaires selon Wayblue. Vérifier ensuite `rpm-ostree status`. Pour un autre matériel, consulter les variantes et instructions officielles avant le rebase.

### 2. Appliquer VantaOS

Prérequis : Wayblue Hyprland avec rpm-ostree et Hyprland >= 0.57 (API Lua), compte utilisateur avec sudo. Exécuter depuis la session de l'utilisateur, pas en root.

```bash
git clone https://github.com/codeurdeter/ventaos.git
cd ventaos
./install.sh
```

Si des RPM manquent, le script ajoute les dépôts officiels de Chrome et VS Code et prépare une nouvelle génération locale via rpm-ostree. Redémarrer puis relancer `./install.sh`. Après application des configurations, fermer la session et se reconnecter à Hyprland.

Options : `--packages-only` (dépendances natives) et `--config-only` (configuration sans nouvelle transaction RPM).

## Logiciels

### Fournis par Wayblue

Inventaire indicatif issu des recettes amont, et non d'une inspection de la machine installée. Les paquets hérités de Fedora et les recettes peuvent évoluer.

| Catégorie | Applications et composants |
| --- | --- |
| Bureau | Hyprland, Waybar, SDDM |
| Terminal | Kitty |
| Fichiers et archives | Thunar, Xarchiver, p7zip |
| Images | imv |
| Lanceurs | Rofi (Wayland), Wofi |
| Notifications | Dunst |
| Session | Hyprlock, Hypridle, Hyprpaper |
| Audio | PipeWire, WirePlumber, Pavucontrol |
| Bluetooth | Blueman, BlueZ |
| Réseau | NetworkManager, OpenVPN, OpenConnect |
| Capture | Grim, Slurp |
| Écran | Wlsunset, Kanshi, Brightnessctl |
| Disques | GNOME Disks |
| Conteneurs | Distrobox |
| Éditeur | Vim |
| Énergie | TuneD, tuned-ppd |

Sources : [recette Hyprland](https://github.com/wayblueorg/wayblue/blob/live/recipes/recipe-hyprland.yml), [modules communs](https://github.com/wayblueorg/wayblue/blob/live/recipes/common/common-modules.yml), [modules Hyprland](https://github.com/wayblueorg/wayblue/blob/live/recipes/common/hyprland-modules.yml).

### Ajouts VantaOS

| Usage | Logiciels |
| --- | --- |
| Interface | VantaBar (Quickshell/QML), pont Chrome, raccourcis et contrôles système |
| Navigation | Google Chrome natif |
| Développement | VS Code natif, Git, Godot, Node.js, Python |
| Conteneurs | Podman rootless, podman-compose, Buildah, Skopeo |
| Jeux | Steam, Lutris, Gamescope, MangoHud, GameMode, Waydroid |
| Création | Blender, Kdenlive, OBS, GIMP, Krita, Audacity, Inkscape |
| Utilitaires | rclone, Tailscale, Foot, PCManFM, tmux, wf-recorder |

Godot, Steam, Lutris et les applications de création sont installés en Flatpak utilisateur. Les listes de référence sont [packages/native.txt](packages/native.txt) et [packages/flatpaks.txt](packages/flatpaks.txt).

Le script ne réinstalle pas les RPM déjà présents. Il n'ajoute ni Firefox, ni LibreOffice, ni Thunderbird, ni Chromium. Il ne supprime pas de force les applications héritées de Wayblue : les retirer par override pourrait compliquer les mises à jour. Foot et PCManFM sont encore utilisés par la configuration actuelle ; une simplification possible serait de réutiliser Kitty et Thunar, déjà fournis par Wayblue. Ce remplacement n'est pas encore implémenté.

## Gestion de l'énergie

Wayblue fournit TuneD avec tuned-ppd, compatible avec l'API des profils d'énergie utilisée par les bureaux Linux. Fedora a adopté cette approche à partir de Fedora 41.

| Critère | TuneD | TLP |
| --- | --- | --- |
| Intégration dans Wayblue | Native | Remplacement à configurer |
| Profils | Économie, équilibré, performance ; personnalisables | Profils configurables |
| Réglages CPU, PCIe, périphériques | Oui, selon le profil | Contrôle détaillé orienté portables |
| Seuils de recharge | Dépend du matériel et des réglages disponibles | Prise en charge sur matériels compatibles |
| Maintenance | Suit Fedora/Wayblue | Configuration spécifique à maintenir |
| Autonomie réelle sur Latitude 5400 | À mesurer | À mesurer |

**Choix VantaOS : conserver TuneD.** VantaBar utilise le gestionnaire présent via `powerprofilesctl` ou, en secours, `tlpctl` si TLP est déjà installé. Il ne lance pas un second gestionnaire concurrent.

| Bouton VantaBar | Profil demandé | Usage |
| --- | --- | --- |
| Silencieux | `power-saver` | Batterie, réduction de la consommation et de la chauffe |
| Normal | `balanced` | Navigation et travail courant |
| Performance | `performance` | Compilation, jeux, montage |

Ces boutons sélectionnent les profils existants ; les réglages TuneD spécifiques au Dell ne sont pas encore implémentés. Le profil performance dépend du matériel. Il n'est pas démontré que TuneD consomme moins que TLP sur ce portable. Évaluer à charge, luminosité et conditions comparables avant d'affiner les profils. Fedora 44 signale un conflit de paquets entre TLP et le système TuneD/tuned-ppd ; ne pas les superposer.

```bash
powerprofilesctl list
powerprofilesctl get
tuned-adm active
```

Documentation : [Fedora — TuneD](https://fedoraproject.org/wiki/Changes/TunedAsTheDefaultPowerProfileManagementDaemon), [Fedora 44 — conflits de gestionnaires](https://fedoramagazine.org/whats-new-fedora-workstation-44/), [TLP — documentation](https://linrunner.de/tlp/).

## Dossiers personnels et Google Drive

```text
~/
├── downloads/
├── media/
├── projects/
└── drive/
```

Les photos, vidéos, musiques, captures d’écran et enregistrements sont enregistrés directement dans `media/`, sans sous-dossiers créés par VantaOS. Les répertoires XDG visibles classiques ne sont pas recréés automatiquement. Les fichiers existants ne sont jamais supprimés. `projects` reste entièrement local, sans synchronisation.

Configurer Google Drive :

```bash
rclone config
# Créer un remote nommé google, de type Google Drive.
systemctl --user start rclone-drive.service
findmnt --mountpoint "$HOME/drive"
```

Ne pas écrire dans drive si le montage n'est pas actif. Les identifiants rclone restent locaux.

## Utilisation

### Onglets en mosaïque (expérimental)

VantaBar liste les onglets de toutes les fenêtres Chrome normales. Un clic sélectionne la page et sa fenêtre ; la barre d'adresse et les commandes arrière/avant/recharger ciblent la dernière fenêtre Chrome active. Le bouton `+` ouvre un onglet classique, `⊞` un nouveau panneau, `▥` (ou clic droit sur un onglet) détache un onglet existant sans rouvrir son URL, et `⊟` regroupe les fenêtres Chrome dans la dernière fenêtre active. Les panneaux sont des fenêtres natives, assemblées par le layout Dwindle de Hyprland, sans iframe ni nouveau moteur web. Les fenêtres d'autres applications peuvent partager la mosaïque. Le mode plein écran client `0 2` de Hyprland vise à masquer l'interface Chrome sans prendre la surface réservée par VantaBar. `Super+T` crée un panneau ; `Super+Maj+T` regroupe les onglets ; `Super+flèches` déplace le focus et `Super+Maj+flèches` déplace les fenêtres. `Super+F` maximise dans la zone de travail. Le comportement réel de Chrome/Wayland, les limites de redimensionnement et la fluidité restent à tester sur Wayblue. Le regroupement concerne toutes les fenêtres Chrome normales, y compris celles d'autres workspaces.


VantaBar gère les onglets Chrome, les raccourcis d'applications, la luminosité, la température de couleur, l'audio, les profils d'énergie et les captures.

| Raccourci | Action |
| --- | --- |
| Super + B | Déployer/réduire VantaBar |
| Super + L | Adresse/recherche |
| Super + N | Éclairage nocturne |
| Super + Entrée | Terminal |
| Super + F | Maximiser dans la zone de travail |
| Impr. écran | Capture de zone |

Waydroid nécessite une initialisation séparée via `vanta-waydroid` et un noyau compatible. Tailscale est activé mais nécessite une connexion. SSH, hibernation, pare-feu et gestionnaire de connexion restent sous le contrôle du système amont.

## Mises à jour et restauration

Wayblue fournit les mises à jour du système, du noyau et de la pile graphique. Le timer utilisateur Vanta actualise les Flatpaks. Les couches RPM locales peuvent nécessiter une adaptation en cas de changement de version Fedora.

Pour mettre à jour VantaOS :

```bash
cd ventaos
git pull
./install.sh
```

| Emplacement | Rôle |
| --- | --- |
| `~/.local/state/vantaos/original` | Sauvegarde des configurations utilisateur remplacées |
| `/var/lib/vantaos/original` | Sauvegarde des fichiers système remplacés |
| `/usr/local/bin`, `/usr/local/share` | Scripts et ressources persistants |
| `/etc/vanta` | Configuration commune |
| `/var/lib/vantaos/chrome.key` | Clé privée Chrome locale, réservée à root |

En cas de problème de session, passer sur une TTY, restaurer le fichier Hyprland d'origine depuis la sauvegarde ou déplacer le fichier Lua Vanta pour revenir à la configuration précédente, si disponible. Restaurer les fichiers user-dirs si nécessaire et démasquer `xdg-user-dirs-update.service`. Arrêter les services Vanta avec :

```bash
systemctl --user disable --now rclone-drive.service vanta-flatpak-update.timer
```

Un rollback rpm-ostree ne restaure pas automatiquement les fichiers persistants. Conserver la clé Chrome locale pour préserver l'identité de l'extension ; ne jamais la publier.

## Structure et validation

```text
install.sh       Installation locale
packages/        Listes RPM et Flatpak
files/system/    Configurations, VantaBar et pont Chrome
tools/           Installation système/utilisateur et tests
tests/           Tests du pont Chrome
.github/         Vérifications du code source
```

GitHub Actions vérifie uniquement la syntaxe Bash/JS, les XML et le pont Chrome. L'installation réelle des RPM, l'intégration de Chrome dans /opt, le démarrage Hyprland/Quickshell, la politique CRX et les fonctionnalités matérielles restent à valider sur la machine cible. Certains anciens fichiers système sont conservés comme références, sans application automatique.

L'ancienne version avec construction d'image est conservée sur [archive/image-build](https://github.com/codeurdeter/ventaos/tree/archive/image-build).
