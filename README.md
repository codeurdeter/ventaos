# VantaOS — Wayblue edition

Une image Fedora Atomic personnalisée, dérivée de `ghcr.io/wayblueorg/hyprland:latest` (Intel/AMD x86_64), construite par BlueBuild. Ce dépôt n'est pas un fork de Wayblue et ne compile ni noyau ni Hyprland. Pas de Nix ni Docker Engine ajoutés. Podman rootless est installé dans l'image.

## 1. Configurer la publication GitHub (une seule fois)

Les sources sont publiées sur [codeurdeter/ventaos](https://github.com/codeurdeter/ventaos), branche `main`. L'image OCI prévue est `ghcr.io/codeurdeter/vantaos:latest`. Avant la première construction publiable, il faut créer deux clés de signature et configurer leurs secrets. Ne jamais mettre une clé privée dans le dépôt. Choisis une licence pour ton code original avant distribution ; les logiciels tiers gardent leurs propres licences. Vérifie également les conditions de redistribution de Chrome/VS Code, qui ne sont pas entièrement libres, avant de distribuer une image publique qui les contient.

### Configuration automatique (recommandée)

Avec GitHub CLI (`gh`), cosign, OpenSSL et Bash installés, exécuter `bash tools/setup-signing.sh` depuis ce dépôt. Le script crée les clés hors du dépôt, ajoute les secrets via GitHub CLI et publie uniquement `cosign.pub`. Il refuse de remplacer les secrets existants et conserve les clés locales dans `~/.config/vantaos-signing` (à sauvegarder dans un coffre sûr). La publication de la clé publique déclenche la construction. En cas de configuration partielle, restaurer les clés originales avant de relancer. Sous Windows, utiliser Git Bash.

### Configuration manuelle (alternative)

Pré-requis sur la machine de configuration : Git, GitHub CLI (`gh`), cosign et OpenSSL. Sous Windows, Git Bash avec ces outils convient.

```bash
gh auth login
git clone https://github.com/codeurdeter/ventaos.git
cd ventaos
# Suivre BlueBuild : laisser le mot de passe vide lorsque cosign le demande.
cosign generate-key-pair
gh secret set SIGNING_SECRET --repo codeurdeter/ventaos < cosign.key
# Clé distincte et stable pour le pont Chrome (CRX3).
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out chrome.key
gh secret set VANTA_CRX_KEY --repo codeurdeter/ventaos < chrome.key
# Sauvegarder ces deux clés dans un coffre sûr, hors du dossier Git.
git add cosign.pub
git status --short  # vérifier : cosign.pub oui, aucune clé privée
git commit -m 'Configure image signature verification'
git push origin main
```

La clé publique `cosign.pub` doit rester à la racine du dépôt. Les clés privées ne doivent pas être commitées. Les secrets ne sont utilisés que par le workflow de publication sur la branche principale. `VANTA_CRX_KEY` sert uniquement à signer le CRX sur le runner : seuls le CRX, la politique et l'identifiant publics entrent dans le contexte de build. L'identifiant reste stable si la clé est conservée. Les éventuels changements de l'extension doivent augmenter sa version dans `files/system/usr/share/vanta-tab-bridge-src/manifest.json`.

Le push déclenche **Build VantaOS**. Dans l'onglet Packages GitHub, vérifie que le package `vantaos` est **public** et lié au dépôt (un nouveau package GHCR peut être privé même si le dépôt est public). Le workflow ISO utilise un accès anonyme ; si le premier essai échoue parce que le package est privé, passe-le en public, puis lance **Generate VantaOS ISO** à la main. Aucun jeton personnel de registre n'est requis.

## 2. Automatisation

Le workflow `preview.yml` permet de tester une vraie construction OCI avant de configurer les secrets. Il génère des clés jetables sur le runner, ne publie aucune image ni ISO et ne remplace jamais la clé publique du dépôt. La compilation de production reste conditionnée à la signature permanente. Tant que les deux secrets et la clé publique ne sont pas présents, le job de publication est marqué comme ignoré, et la génération ISO n'est pas déclenchée par un build ignoré. La signature keyless GitHub OIDC n'est pas utilisée pour les mises à jour : la politique native `sigstoreSigned` ne permet pas de vérifier directement le SAN URI du workflow avec le champ `subjectEmail`.

- `.github/workflows/build.yml` : push sur main, reconstruction quotidienne à 07:30 UTC, déclenchement manuel. Vérifie le code, signe le CRX, construit et signe l'image avec BlueBuild, puis publie sur GHCR. Une construction échouée ne remplace pas l'image existante.
- `.github/workflows/iso.yml` : après le premier build réussi (tant qu'aucune release ISO n'existe), le premier du mois, ou manuellement. Construit l'ISO avec le CLI BlueBuild, depuis l'image publiée, et dépose les fichiers dans **Releases**. La génération n'est pas un test de boot. L'image de départ est `:latest` ; le digest de référence est consigné au début du job, mais une publication concurrente pourrait le changer.
- `.github/workflows/check.yml` : tests sans secrets pour les pull requests. Aucun code de PR n'est construit avec les secrets de publication.
- Dependabot propose les mises à jour des actions. Les mises à jour Fedora/Wayblue suivent le tag `latest`, donc incluent les changements de version majeure. Un changement incompatible peut bloquer le build ; consulter les logs plutôt que désactiver les vérifications.

Le runner GitHub public standard dispose de ressources limitées : le workflow libère du disque, mais la construction ou l'ISO peut dépasser l'espace, le temps ou les quotas disponibles. Dans ce cas utiliser un runner Linux plus grand (ou auto-hébergé). Aucun runner payant n'est sélectionné par défaut.

## 3. Installer VantaOS

Dans [GitHub > Releases](https://github.com/codeurdeter/ventaos/releases), prendre la dernière release ISO réussie. Si l'ISO a été découpée (limite GitHub de 2 Gio par fichier), télécharger **toutes** les parties, `SHA256SUMS` et le script de recomposition dans le même dossier.

Windows : `powershell -NoProfile -File .\join-iso.ps1` (autoriser l'exécution locale de ce script inspecté si nécessaire). Linux : `bash join-iso.sh`. Le script vérifie le SHA-256 final. Pour une ISO non découpée, vérifier le SHA-256 avec `sha256sum -c SHA256SUMS` ou `Get-FileHash VantaOS.iso` sous Windows.

Tester d'abord en VM UEFI. Écrire `VantaOS.iso` avec Fedora Media Writer ou Rufus (mode DD si proposé). Sauvegarder le disque cible. Démarrer en UEFI (F12 sur Latitude 5400), suivre Anaconda, créer un utilisateur et un mot de passe, choisir le clavier/fuseau horaire. Ne pas effacer un disque à conserver. Au premier écran SDDM, choisir **VantaOS** comme session. L'ancienne session Wayblue est conservée comme secours ; aucun autologin imposé. Les applications Flatpak sont installées au premier démarrage connecté, donc la clé ne contient pas nécessairement leurs données.

Alternative si Fedora Atomic est déjà installé : suivre la procédure officielle de rebase BlueBuild. Vérifier l'image et le digest signés avec la clé `cosign.pub` du dépôt avant le premier rebase, puis utiliser le mode signé.

```bash
# depuis Fedora Atomic, avec cosign installé et la clé publique authentifiée
cosign verify --key cosign.pub ghcr.io/codeurdeter/vantaos:latest
sudo rpm-ostree rebase ostree-unverified-registry:ghcr.io/codeurdeter/vantaos:latest
sudo reboot
# Après redémarrage, la politique et la clé de l'image sont présentes.
sudo rpm-ostree rebase ostree-image-signed:docker://ghcr.io/codeurdeter/vantaos:latest
sudo reboot
```

Après installation ISO, vérifier `rpm-ostree status` et la source du déploiement. Si l'installateur n'a pas configuré le canal signé GHCR, effectuer le rebase signé comme ci-dessus. Ne pas maintenir une installation sur `localhost` ou un OCI archive local : aucun téléchargement futur ne serait possible.

## 4. Utilisation et mises à jour

Le système conserve les mécanismes automatiques de Wayblue quand présents (`ublue-update.timer` ou `bootc-fetch-apply-updates.timer`), sinon le build active `rpm-ostreed-automatic.timer` avec la politique `stage`. Les Flatpaks utilisateur sont actualisés quotidiennement via `vanta-flatpak-update.timer`. Les installations initiales sont gérées par le module `default-flatpaks`. Les nouvelles générations du système s'appliquent au redémarrage. Vérifier les timers avec `systemctl list-timers --all` et `systemctl --user list-timers --all`.

Sur cette base Atomic, commandes de secours : `rpm-ostree status`, `sudo rpm-ostree upgrade`, `sudo rpm-ostree rollback` puis redémarrage. En cas d'image installée en mode bootc natif, utiliser `bootc status`, `sudo bootc upgrade`, `sudo bootc rollback`. Ne pas configurer les deux mécanismes de mise à jour simultanément. Conserver une génération fonctionnelle.

Applications natives : Chrome, VS Code, Quickshell/VantaBar, Podman/Compose/Buildah/Skopeo, Waydroid, Gamescope, outils de capture, Tailscale, rclone, TLP et utilitaires système. Flathub : Godot, Blender, Kdenlive, OBS, GIMP, Krita, Audacity, Inkscape, Steam et Lutris. Les raccourcis VantaBar lancent les Flatpaks correspondants. Aucun Firefox, Chromium, LibreOffice ou Thunderbird ajouté ; les RPM correspondants sont explicitement retirés si présents. Les autres utilitaires fournis par Wayblue sont conservés pour ne pas casser la base. Les Flatpaks déjà installés par un utilisateur ne sont jamais supprimés automatiquement.

Dossiers visibles créés par Vanta : `downloads`, `media`, `projects`, `drive`. Pas de Desktop ou dossiers XDG traditionnels créés ; les portails XDG restent disponibles. Aucun fichier existant supprimé. Les applications et Wayblue peuvent avoir leurs propres besoins de stockage. `projects` reste local, sans service de synchronisation.

```bash
rclone config # remote nommé google, type Drive
systemctl --user start rclone-drive.service
findmnt --mountpoint "$HOME/drive"
podman info
sudo tailscale up
# Optionnel : opérateur Tailscale pour les commandes de VantaBar
sudo tailscale set --operator="$USER"
```

Ne pas écrire dans `drive` s'il n'est pas monté. SSH est désactivé par défaut pour une image publique ; activer uniquement après installation de ta clé publique (`~/.ssh/authorized_keys`) et vérification du pare-feu, `sudo systemctl enable --now sshd`. Le profil Dell TLP est conditionnel au matériel ; hibernation non activée sans swap disque et configuration resume vérifiés. Waydroid est initialisé explicitement avec `vanta-waydroid` ; les fonctionnalités binder/GAPPS/SELinux et le lancement Hearthstone via Lutris nécessitent un test réel.

## 5. Validation et limites

`./tools/verify.sh` contrôle la syntaxe Bash/JS, le test CRX/HTTP et les XML. Une version de Hyprland >=0.57 est exigée par l'API Lua existante ; si Wayblue n'en fournit pas, le build échoue au lieu d'ajouter un COPR concurrent. Vérifier l'interface Chrome, Quickshell, la connexion SDDM, la capture et le partage d'écran, l'audio, les Flatpaks, Waydroid, TLP et le démarrage de l'ISO dans une VM. Vérifier les profils de puissance sur le Dell et la compatibilité des RPM. Les tests de source ne prouvent pas qu'un système démarre.

La construction OCI/ISO et les mises à jour sur matériel n'ont pas encore été exécutées. Le dépôt ne fournit pas une ISO prête à flasher. Les logiciels natifs propriétaires restent soumis aux licences de leurs éditeurs : avant publication publique, vérifier les droits de redistribution ou déplacer leur installation vers un bootstrap local si nécessaire. Une maintenance occasionnelle reste nécessaire si une API, un dépôt ou une action GitHub change.

Documentation : https://blue-build.org/how-to/setup/ ; https://blue-build.org/how-to/cosign/ ; https://blue-build.org/how-to/generate-iso/ ; https://github.com/wayblueorg/wayblue .
