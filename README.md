# VantaOS — configuration for Wayblue

VantaOS is now a collection of configuration files, a Quickshell desktop bar and installation scripts. It does **not** build or publish a custom OS image. The previous BlueBuild/ISO project is preserved on [archive/image-build](https://github.com/codeurdeter/ventaos/tree/archive/image-build).

## Installation

Install the upstream [Wayblue Hyprland edition](https://github.com/wayblueorg/wayblue) using its official instructions. Wayblue is a community Universal Blue derivative, not an official Universal Blue edition. The scripts target an existing **rpm-ostree-compatible Fedora Atomic Wayblue system** with Hyprland >= 0.57 (Lua configuration API). Do not run these scripts on Windows, a generic Ubuntu system or a bootc-only system without rpm-ostree package layering.

In a terminal as your normal desktop user:

```bash
git clone https://github.com/codeurdeter/ventaos.git
cd ventaos
./install.sh
```

If native packages are missing, the script adds Chrome and VS Code's vendor repositories and layers the missing RPMs in one rpm-ostree transaction. **Reboot and run the same command again** to apply the configuration. The installer fails if a required package is unavailable; do not install unofficial repositories at random to make it pass. Chrome and VS Code are installed from their official repositories locally, not redistributed in an image. Upstream package availability and the Chrome RPM's /opt integration still need testing on the target machine.

The second phase installs scripts into persistent /usr/local/bin, data into /usr/local/share, shared settings into /etc/vanta, a locally generated Chrome signing key into /var/lib/vantaos/chrome.key (root-only) and user configs into ~/.config. It enables Tailscale without signing in and installs the chosen Flatpaks. Log out and back into the existing Hyprland session after installation. No new login manager, boot configuration, kernel, OS registry or rebase is imposed. No signing secrets on GitHub are needed.

Options: `./install.sh --packages-only` to prepare packages only; `./install.sh --config-only` to reapply config without layering. Run as the intended desktop user with sudo access.

## What is included

- VantaBar (Quickshell/QML), Chrome bridge, browser navigation and tabs, app shortcuts, brightness, night mode, audio, battery, capture and recording.
- Chrome native, VS Code native, Git, Podman rootless and Compose, Waydroid, Gamescope, Tailscale and rclone.
- User Flatpaks: Godot, Blender, Kdenlive, OBS, GIMP, Krita, Audacity, Inkscape, Steam and Lutris.
- The intended visible home directories are downloads, media, projects and drive. Automatic XDG user-directory creation is disabled for this user; existing files and folders are never deleted.
- Projects stay local; no project sync. Configure Drive as follows:

```bash
rclone config # create remote google of type Google Drive
systemctl --user start rclone-drive.service
findmnt --mountpoint "$HOME/drive"
```

Do not write to drive if it is not mounted. The user Flatpak timer updates the selected user apps. Waydroid must be initialized separately using vanta-waydroid; binder/SELinux support depends on the upstream kernel. SSH, hibernation, firewall and display manager are not changed automatically. Power profile controls use the upstream daemon (powerprofilesctl or TLP if already present); the old Dell-specific TLP configuration is retained as reference but is not installed as an active system override. Hibernation is only available if the existing system supports it and its swap/resume configuration is correct.

## Minimalism without breaking the base

No Firefox, LibreOffice, Thunderbird or additional Chromium is installed by VantaOS. Existing apps supplied by Wayblue are not forcibly removed: removing base RPMs requires rpm-ostree overrides and can complicate upgrades. Remove unwanted existing user/system Flatpaks through your usual app manager if desired. All media creation apps above are intentional.

## Updates and recovery

Keep using the official upstream update mechanism. VantaOS does not alter it or publish its own OS updates. Native layered RPMs are resolved during upstream updates; incompatible layers can still block an upgrade. To update the Vanta configuration itself, inspect changes, run git pull and re-run ./install.sh. The upstream OS remains responsible for its kernel, graphics stack and security patches.

Original user files overwritten by the installer are backed up under ~/.local/state/vantaos/original, and original system files replaced by Vanta are backed up under /var/lib/vantaos/original. To restore the old Hyprland configuration, log out to a TTY, restore the original ~/.config/hypr/hyprland.lua if backed up (or move the Vanta Lua file aside to use the original config), then log back in. Restore user-dirs files if desired and unmask xdg-user-dirs-update.service. To stop the Vanta services: systemctl --user disable --now rclone-drive.service vanta-flatpak-update.timer. No automatic deletion of user files or removal of packages is performed. rpm-ostree rollback only rolls back the OS deployment, not these persistent configs.

The Chrome extension signing key is generated once on each machine; back it up securely if you want to preserve the same extension ID across reinstalls. Never publish it. The bridge's local CRX installation policy and hidden browser chrome must be tested on a real Wayland session.

## Validation

GitHub Actions runs source checks only: Bash syntax, JS syntax, CRX/HTTP bridge test and XML. No image, ISO, registry or signing pipeline. Live package installation, Wayland session startup and hardware-specific functionality have not yet been validated. Some original system configuration files are retained as reference, not automatically applied.
