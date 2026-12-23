# Vanta / VantaOS — separation plan

Status: prototype, not a released product. The personal OS configuration and the general browser workspace application must be separated.

## Vanta

- Use the user's installed Chrome and existing profile. Never bundle Chrome, copy profiles, install extensions silently, or modify Chrome binaries.
- Keep one shared browser extension and protocol. Native tab moves preserve tab identity; the OS compositor handles tiling. No webviews, screenshot streaming, browser fork, or custom web renderer.
- Start with one window and normal tabs; split only on demand. A visible tab per pane; background tabs may sleep through Chrome's mechanisms. No automatic merging across OS workspaces.
- Store only explicitly saved pins, user settings and page groups locally. No telemetry or remote service. Restoring a saved group opens URLs, not a saved authenticated browser state or exact OS geometry.
- Keep the real URL/origin and browser security prompts accessible. Do not mask permission dialogs or security interstitials. Preserve normal Chrome as the recovery mode.
- Linux: Hyprland client-only fullscreen, Quickshell reserved sidebar. Windows: WPF AppBar, GlazeWM optional; fullscreen-resize is an opt-in experiment, not yet a production feature.
- Public distribution target: Chrome Web Store extension + desktop package (Linux user installation first; signed Windows installer later). Prefer Native Messaging over the current authenticated loopback prototype. Register the host per user; allow only the production extension ID. Implement message-size limits, schema validation and explicit error/reconnect behavior. The native host is a transport adapter, not a second application core.
- Avoid extra processes and dependencies where practical. Keep Python until profiling justifies a rewrite; use event subscriptions and debounced state changes instead of polling where supported. Test on hardware before advertising performance.

## VantaOS

- Wayblue base, personal application selection, flat home layout, rclone, Dell power preferences.
- Install a pinned release of Vanta, not a moving Git branch. Configure its preferences without modifying its source.
- No OCI images, custom ISO, Chrome redistribution or publishing keys.

## Migration

Archive the original repository unchanged. Extract the browser extension, core, general UI, platform adapters and tests to vanta. Move OS-only tools, preferences and package lists into vantaos. Replace cross-repo source copies with release dependencies. Maintain a single source of truth for the bridge. Do not migrate private tokens, browser profiles or signing keys. 
The current staging tree still shares files/system with the personal installer; standalone launchers exist, but the final split is pending creation of the two destination repositories. Existing Linux GUI, WPF GUI, Native Messaging migration and packaging are not yet validated.
