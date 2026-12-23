# Vanta pour Windows — prototype

Le moteur web reste Chrome. Le même pont Python et la même extension sont utilisés sous Linux et Windows. La barre WPF réserve la zone gauche avec Win32 AppBar ; elle ne remplace ni Explorer ni le shell Windows.

## Essayer

Prérequis : Windows 10/11, Windows PowerShell 5.1, Python 3 dans PATH, Chrome et (facultativement) GlazeWM. Ne pas exécuter en administrateur.

1. Cloner le dépôt. Dans Chrome, ouvrir chrome://extensions, activer le mode développeur et charger le dossier non empaqueté `files/system/usr/share/vanta-tab-bridge-src`. Copier son identifiant à 32 lettres. Cette étape est manuelle ; aucune politique d'entreprise n'est imposée et aucun secret n'est nécessaire.
2. Depuis le dépôt, lancer :

```powershell
powershell.exe -STA -File .\windows\start.ps1 -ExtensionId ID_DE_L_EXTENSION
```

3. Utiliser les commandes de la barre. Double-clic sur un onglet/une épingle pour l'activer ; menu contextuel pour les autres opérations. Installer [GlazeWM](https://github.com/glzr-io/glazewm) séparément pour le tiling et configurer son exclusion de la fenêtre VantaBar, en conservant la zone de travail réservée par l'AppBar. Le tiling n'est pas fourni par ce script.

Le pont est limité à 127.0.0.1:9999, à l'ID d'extension configuré et à un jeton de session aléatoire. Les épingles et groupes sont locaux dans %LOCALAPPDATA%\Vanta. Quitter la barre libère l'AppBar et arrête le pont.

## Limites

Prototype non validé sur Windows réel. La barre utilise les fenêtres Chrome normales : leur barre native reste visible. Aucun hack de découpage Win32, injection ou faux plein écran n'est utilisé. L'intégration GlazeWM, le DPI/multi-écran, la coexistence avec la barre des tâches et les menus WPF restent à tester. Le mode compact et les groupes sauvegardés sont actuellement exposés dans l'interface Linux, pas dans la barre Windows. Les fonctions de gestion du système propres à Linux ne sont pas portées. 
