# Supershell for NoriWM / niri

Patched Supershell (Quickshell) configuration used on top of NoriWM, kept
outside the NoriWM source tree so the compositor `main` stays clean.

## Changes in this copy

- Hyprland integration replaced with `Quickshell.Niri` / niri IPC.
- Wallpaper is drawn on a layer-shell background surface; the shell extracts
  the wallpaper palette and applies it to Quickshell and the Niri focus ring.
- Main Super overlay: 50% scale, top-centred with a 24 px margin.
- App launcher (and the shared clipboard view): 100% scale, centred on screen,
  with no overlay-tile ghosting and a centred search-bar animation.
- Super alone peeks the overlay after 500 ms; quick `Super+<key>` chords cancel
  the peek. The launcher itself opens immediately.
- `Super+Y` wallpaper wheel stays open after Super is released; arrows / j/k /
  scroll turn it, Enter applies, Esc cancels.
- Nemo/GTK3 apps follow the wallpaper palette live through alternating generated
  `Supershell-Dark-A/B` themes; Edge follows it through an unpacked theme
  extension reloaded over its loopback DevTools port.

## Files

- `quickshell/`, `hypr/`, `install.sh`, `README.md`: Supershell tree with the
  NoriWM/niri port. `demo/` is the upstream demo media.
- `niri-config/`: the matching active `~/.config/niri` configuration
  (`config.kdl`, `keybinds.kdl`, `cfg/`, `noriwm.kdl`, etc.). Paths in the
  keybindings/autostart refer to `/home/druid`; adjust them if cloning on
  another machine.

## Apply

Back up `~/.config/quickshell` and `~/.config/niri`, copy `quickshell/` to
`~/.config/quickshell`, and copy the relevant files from `niri-config/` to
`~/.config/niri/`. Start the shell with:

```sh
~/.config/quickshell/scripts/qsctl.sh start
```
