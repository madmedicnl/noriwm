# noriwm

**A niri fork with optional floating and master-stack workspaces, keyboard stack ordering, and an opt-in floating titlebar.**

> **Status:** experimental personal fork. It is not upstream niri and is not a plugin.
> The default niri behavior stays the same unless you opt in.

noriwm keeps niri's scrollable-tiling model, but adds a few opt-in workspace modes
for people who occasionally want a more classic floating or master/stack setup.
Stock niri and an existing niri config remain usable; noriwm is installed as a
separate binary and session.

## Features

- **Named-workspace layout modes:** `scrolling`, `floating`, and `master-stack`.
- **Floating workspaces:** new normal windows open floating, without changing
  existing windows.
- **Master/stack workspaces:** one master column plus one stack column, with
  keyboard ordering and a configurable stack limit.
- **Overflow columns:** when the stack is full, new windows open in a column to
  the right instead of making the stack taller.
- **Opt-in floating titlebar:** title, minimize, maximize, close, drag, and
  double-click roll-up for floating windows only.
- **Floating quality of life:** focus-follows-mouse raises floating windows;
  drag an outer edge/corner to resize; maximized floating windows stay inside
  the working area.
- **Themeable titlebar:** colors and height come from the niri layout config and
  follow the window's `geometry-corner-radius`.
- **Stock-compatible defaults:** titlebar height `0`, workspace mode
  `scrolling`, and no new default keybindings.

## Screenshots

![Floating window titlebar](docs/rfc/images/floating-titlebar.png)

*Floating Nemo window with the opt-in thin titlebar.*

![Master-stack workspace](docs/rfc/images/master-stack.png)

*Master-stack workspace: one master on the left and three stack windows on the
right.*

## Configuration

Point noriwm at a profile that includes your normal niri config:

```kdl
include "./config.kdl"

layout {
    master-stack {
        max-stack-windows 3
        auto-promote false
    }

    titlebar {
        height 22
        background-color "#303d3add"
        text-color "#fffff0"
        border-color "#faca30"
        close-color "#861a22"
        close-symbol-color "#fffff0"
    }
}

binds {
    Mod+Shift+F { toggle-workspace-floating; }
    Mod+Shift+M { toggle-workspace-master-stack; }
    Mod+Shift+N { restore-minimized; }
}
```

Named workspaces choose a mode:

```kdl
workspace "float" {
    layout-mode "floating"
}

workspace "code" {
    layout-mode "master-stack"
}
```

### Master-stack options

```kdl
layout {
    master-stack {
        # Maximum number of windows in the stack column. Default: 3.
        max-stack-windows 3

        # Automatically swap a focused stack window with master.
        auto-promote true
    }
}
```

With `auto-promote false`, focusing a stack window does not change the master.
`move-window-up` / `move-window-down` still order the stack explicitly.

### Keybindings

No new bindings are installed by default. Suggested additions:

```kdl
binds {
    Mod+Shift+F { toggle-workspace-floating; }
    Mod+Shift+M { toggle-workspace-master-stack; }
    Mod+Shift+N { restore-minimized; }
}
```

For stack ordering, reuse the normal window movement bindings:

```kdl
binds {
    Mod+Ctrl+Down { move-window-down; }
    Mod+Ctrl+Up   { move-window-up; }
}
```

## Installation

### From source

Build niri/noriwm with Cargo:

```sh
cargo build --release -p niri
```

Install the binary under a separate name so stock niri remains available:

```sh
install -Dm755 target/release/niri ~/.local/bin/noriwm
```

If you want a session entry, install the wrapper and desktop file (adjust the
prefix if needed):

```sh
install -Dm755 packaging/noriwm-session ~/.local/bin/noriwm-session
sudo install -Dm644 packaging/noriwm.desktop /usr/share/wayland-sessions/noriwm.desktop
```

Create `~/.config/niri/noriwm.kdl` from the example above and make sure your
normal niri config is at `~/.config/niri/config.kdl`.

Start it directly:

```sh
noriwm --session --config ~/.config/niri/noriwm.kdl
```

or select **noriwm** at the login screen.

### Arch / CachyOS

A draft AUR `PKGBUILD` is in `packaging/aur/PKGBUILD`. Until it is published,
the source build above works; do not replace `/usr/bin/niri`, install noriwm as
a separate binary.

## Why a fork instead of a plugin?

niri does not expose hooks for alternative layouts, server-side decorations, or
input behavior. Tools such as [miri](https://github.com/MintyDoggo/miri) can
approximate master/stack through niri IPC and keybinding overrides, but they
cannot add a native titlebar, change focus-follows-mouse raising, or implement
floating resize behavior. noriwm changes the compositor itself, so it ships as a
separate binary/session.

## Relationship to niri

noriwm is based on [niri](https://github.com/niri-wm/niri) and follows its
configuration syntax and scrollable-tiling foundation. It is not affiliated with
the niri maintainers.

The following keys/actions are noriwm-specific and require this build:

- named-workspace `layout-mode "floating" | "master-stack"`
- `layout.master-stack { ... }`
- `layout.titlebar { ... }`
- `toggle-workspace-floating`
- `toggle-workspace-master-stack`
- `restore-minimized`

A stock niri binary will reject a config that uses them.

## Development

The upstream project is at [niri-wm/niri](https://github.com/niri-wm/niri). The
fork-specific implementation lives in the layout, input, and config crates.

Useful checks:

```sh
cargo fmt --all -- --check
cargo test -p niri --lib
cargo test -p niri-config
```

The implementation includes virtual-pointer tests for floating edge resize,
titlebar corner resize, and double-click roll-up.

## Ideas / known limitations

- Auto-promotion is currently on/off rather than delayed. A configurable delay
  would be a good follow-up.
- The master/stack split uses fixed 58% / 42% proportions; per-workspace width
  overrides are not exposed yet.
- Overflow columns require normal niri horizontal scrolling to reach.
- The titlebar is intentionally limited to floating normal windows; tiled and
  master-stack windows keep client-side decorations.
- Rebase regularly on new niri releases; this fork is experimental.

## License

noriwm follows niri's license. See [LICENSE](LICENSE).

## Credits

- [niri](https://github.com/niri-wm/niri) — the compositor this fork is based on.
- The niri community for configuration docs, testing, and feedback.
