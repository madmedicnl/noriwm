### Overview

<sup>Since: 0.1.6</sup>

You can declare named workspaces at the top level of the config:

```kdl
workspace "browser"

workspace "chat" {
    open-on-output "Some Company CoolMonitor 1234"
}
```

Contrary to normal dynamic workspaces, named workspaces always exist, even when they have no windows.
Otherwise, they behave like any other workspace: you can move them around, move to a different monitor, and so on.

Actions like `focus-workspace` or `move-column-to-workspace` can refer to workspaces by name.
Also, you can use an `open-on-workspace` window rule to make a window open on a specific named workspace:

```kdl
// Declare a workspace named "chat" that opens on the "DP-2" output.
workspace "chat" {
    open-on-output "DP-2"
}

// Open Fractal on the "chat" workspace, if it runs at niri startup.
window-rule {
    match at-startup=true app-id=r#"^org\.gnome\.Fractal$"#
    open-on-workspace "chat"
}
```

Named workspaces initially appear in the order they are declared in the config file.
When editing the config while niri is running, newly declared named workspaces will appear at the very top of a monitor.

If you delete some named workspace from the config, the workspace will become normal (unnamed), and if there are no windows on it, it will be removed (as any other normal workspace).
There's no way to give a name to an already existing workspace, but you can simply move windows that you want to a new, empty named workspace.

<sup>Since: 0.1.9</sup> `open-on-output` can now use monitor manufacturer, model, and serial.
Before, it could only use the connector name.

<sup>Since: 25.01</sup> You can use `set-workspace-name` and `unset-workspace-name` actions to change workspace names dynamically.

<sup>Since: 25.02</sup> Named workspaces no longer update/forget their original output when opening a new window on them (unnamed workspaces will keep doing that).
This means that named workspaces "stick" to their original output in more cases, reflecting their more permanent nature.
Explicitly moving a named workspace to a different monitor will still update its original output.

<sup>Since: next release</sup> You can now write multiple `open-on-output` lines.
If the first output is not connected, the workspace will open on the second output, and so on.

```kdl
workspace "browser" {
    open-on-output "DP-9"
    open-on-output "DP-4"
}
```

The output order is reevaluated whenever outputs connect or disconnect.
Connecting a higher-priority output will move the workspace there.

### Layout config overrides

<sup>Since: 25.11</sup>

You can customize layout settings for named workspaces with a `layout {}` block:

```kdl
workspace "aesthetic" {
    // Layout config overrides just for this named workspace.
    layout {
        gaps 32

        struts {
            left 64
            right 64
            bottom 64
            top 64
        }

        border {
            on
            width 4
        }

        // ...any other setting.
    }
}
```

It accepts all the same options as [the top-level `layout {}` block](./Configuration:-Layout.md), except:

- `empty-workspace-above-first`: this is an output-level setting, doesn't make sense on a workspace.
- `insert-hint`: currently we always draw these at the output level, so it's not customizable per-workspace.

In order to unset a flag, write it with `false`, e.g.:

```kdl
layout {
    // Enabled globally.
    always-center-single-column
}

workspace "uncentered" {
    layout {
        // Unset on this workspace.
        always-center-single-column false
    }
}
```

### Floating workspaces

A named workspace can open new normal windows in the floating layout:

```kdl
workspace "float" {
    layout-mode "floating"
}
```

`layout-mode` accepts `"scrolling"` (the default), `"floating"`, or
`"master-stack"`. In floating
mode, new normal windows are added to the workspace's floating layer, while
existing windows keep their current layout. `toggle-window-floating` still
works for moving individual windows between the two layers.

Bind `toggle-workspace-floating` to switch the focused workspace at runtime:

```kdl
binds {
    Mod+Shift+F { toggle-workspace-floating; }
}
```

`toggle-workspace-master-stack` switches between the master-stack and scrolling
layouts. Both actions move all existing windows on the workspace between the
scrolling, floating and master-stack arrangements. Changing `layout-mode` in the config and reloading applies the new arrangement to
existing windows. If the config has no `layout-mode`, a runtime toggle stays in
effect.

### Master-stack workspaces

Set `layout-mode "master-stack"` to keep one master column on the left and a
vertical stack of the remaining windows on the right:

```kdl
workspace "code" {
    layout-mode "master-stack"
}
```

New normal windows open in the stack, but the focused stack window is moved into
the master slot. Focusing a stack window (by keyboard, click or
focus-follows-mouse) swaps it with the current master. The master column uses
58% of the view and the stack uses 42%, together filling the working area with
the normal gaps. Closing the master promotes the first stack window. Only normal
tiled windows participate; dialogs and windows that request floating stay in the
floating layer.

By default the stack holds at most three windows. When it is full, new normal
windows open in a new column to the right of the stack, so they do not make the
stack taller. The limit and automatic promotion are configurable:

```kdl
layout {
    master-stack {
        max-stack-windows 3
        auto-promote true
    }
}
```

Set `auto-promote` to `false` if focusing a stack window should not immediately
swap it with master. Keyboard ordering still works; focusing an overflow column
does not disturb the master unless you explicitly move it with
`move-window-up`.

For keyboard ordering, `move-window-down` sends the focused master to the top
of the stack and keeps focus on it. Repeated presses move it further down;
`move-window-up` moves it back, and pressing up at the top of the stack promotes
it to master again. Focusing another window or clicking it resumes automatic
master promotion. Your existing `move-window-up`/`move-window-down` bindings
work for this, so no separate master-stack bindings are needed.

Bind `toggle-workspace-master-stack` to switch between master-stack and
scrolling at runtime:

```kdl
binds {
    Mod+Shift+M { toggle-workspace-master-stack; }
}
```

The action moves existing windows into the selected arrangement. The master
ratio is currently fixed and can still be adjusted with the normal width
actions.
