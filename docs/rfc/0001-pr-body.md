# Draft PR: optional floating/master-stack workspaces and a floating titlebar

> **Note:** this is a draft body for an opt-in feature branch, not a request to
> merge the whole branch immediately. The scope may be better suited to a
> Discussion/RFC first; see `0001-optional-workspace-layouts.md`.

## Summary

Adds opt-in named-workspace layout modes and a thin titlebar for floating
windows. Default behavior is unchanged: scrolling remains the default layout,
the titlebar is disabled by default, and no new keybindings are installed.

## What changed

- Named workspaces accept `layout-mode "scrolling" | "floating" |
  "master-stack"`.
- New runtime actions:
  - `toggle-workspace-floating`
  - `toggle-workspace-master-stack`
  - `restore-minimized`
- Floating workspaces open new normal windows in the floating layer.
- Master-stack workspaces keep one master column and one stack column. A focused
  stack window becomes master; closing the master promotes the first stack
  window. The stack holds three windows by default; extra windows open in a new
  column to the right. The limit and auto-promotion are configurable.
- `move-window-up` / `move-window-down` arrange the master/stack order from the
  keyboard. At the top of the stack, moving up promotes the window back to
  master.
- `layout { titlebar { height 22 } }` enables a themeable titlebar for floating
  windows only, with title, minimize, maximize, close, drag, and double-click
  roll-up.
- The titlebar reserves space above the client, follows the window's top corner
  radius, and maximizes floating windows inside the working area.
- Floating windows raise with focus-follows-mouse and can be resized by dragging
  their outer edge/corner or with `Mod` + right-drag.

## Configuration

```kdl
workspace "float" {
    layout-mode "floating"
}

workspace "code" {
    layout-mode "master-stack"
}

layout {
    master-stack {
        max-stack-windows 3
        auto-promote true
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

## Compatibility

- The titlebar is disabled at `height 0`.
- Workspaces remain `scrolling` unless configured otherwise.
- No new default bindings.
- Existing configurations continue to work with the stock binary.
- Configurations using the new keys/actions require this build.

## Tests

- 302 library tests.
- 39 + 1 configuration tests, including docs parsing.
- Virtual-pointer integration tests:
  - floating edge drag resize;
  - titlebar corner drag resize;
  - double-click roll-up/unroll without leaving a stuck grab.
- Manual testing of floating workspaces, master/stack promotion and ordering,
  titlebar buttons, drag, roll-up, maximize, focus-follows-mouse, and resize
  from each edge.

## Screenshots

![Master-stack workspace](images/master-stack.png)

*Master-stack workspace: one master on the left and three stack windows on the right.*

![Floating window titlebar](images/floating-titlebar.png)

*Nemo floating over a tiled workspace, with the opt-in thin titlebar and its title, minimize, maximize and close controls.*

A short GIF of keyboard stack ordering and roll-up/unroll is still to be
recorded.

## Design notes / review focus

The implementation reuses `ScrollingSpace` for master-stack and
`FloatingSpace` for floating windows; it does not add a second layout engine.
The titlebar is rendered as part of the floating tile and reserves frame space.
The main review questions are:

- Is per-workspace alternative layout modes in scope?
- Is an opt-in server-side titlebar acceptable?
- Should focus-follows-mouse raising be a separate option?
- Which parts should be split into smaller PRs?
