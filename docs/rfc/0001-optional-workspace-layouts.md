# RFC: Optional floating and master-stack workspaces, with a floating titlebar

- **Status:** Draft for discussion — not a request to merge all of this at once
- **Area:** layout, configuration, input, rendering
- **Implementation:** `feature/workspace-floating` in a personal fork
- **Base:** niri main at `0e0d706` (2026-11-28)
- **Size:** 13 commits, ~2.4k added lines including tests and documentation

## Summary

This RFC proposes three opt-in additions to niri:

1. A per-named-workspace `layout-mode` with `scrolling`, `floating`, and
   `master-stack` values, plus runtime actions to switch modes.
2. A floating workspace mode where new normal windows open floating, and a
   master-stack mode with one master column and one stack column.
3. A thin, themeable titlebar for floating windows only: title, minimize,
   maximize, close, drag, and double-click roll-up.

All behavior is default-off. With the stock configuration, niri behaves
exactly as it does today. Existing scrolling workspaces, floating windows,
fullscreen, maximize, and client-side decorations are unchanged.

## Motivation

niri's scrollable tiling is excellent for a keyboard-driven, spatial workflow.
Some users still want a small amount of “classic” window management for
specific workspaces or moments:

- A floating workspace for mixed-size tools, previews, and reference windows.
- A master/stack workspace for code + terminal + docs arrangements.
- A visible drag handle and controls on floating windows, without forcing a
  titlebar onto tiled windows or changing every client.

The goal is not to replace niri's layout model. The goal is to make these
workflows possible as explicit, opt-in workspace modes.

## Goals

- Add workspace layout modes without changing the default behavior.
- Keep niri's existing scrolling layout as the default and the primary model.
- Make mode changes explicit, reversible, and scriptable over IPC.
- Keep floating windows as a separate layer from tiled windows.
- Make the titlebar opt-in, themeable, and limited to floating windows.
- Preserve client-side decorations for clients that draw their own titlebar.
- Keep the implementation testable, including automated input tests.

## Non-goals

- Replacing scrollable tiling as niri's default layout.
- Adding a global “tiling window manager” mode that changes all workspaces.
- Forcing server-side decorations on tiled windows.
- Reworking the existing floating layer, fullscreen, maximize, or column logic.
- Adding a plugin system.
- Matching every feature of AwesomeWM, dwm, or i3.

## Proposal

### 1. Named-workspace layout modes

`layout-mode` is added to named workspaces:

```kdl
workspace "float" {
    layout-mode "floating"
}

workspace "code" {
    layout-mode "master-stack"
}
```

Accepted values:

- `scrolling` (default): current niri behavior.
- `floating`: new normal windows are placed in the floating layer.
- `master-stack`: normal tiled windows use one master column and one stack
  column.

The mode affects new normal windows and can be changed at runtime. Existing
windows keep their current layer when the mode changes unless the runtime
action explicitly moves them. Dialogs, popups, and windows whose window rules
request floating remain floating in all modes.

Runtime actions:

```kdl
binds {
    Mod+Shift+F { toggle-workspace-floating; }
    Mod+Shift+M { toggle-workspace-master-stack; }
}
```

Both actions operate on the focused workspace. They are intentionally opt-in
bindings, not defaults, so users do not get unexpected mode changes.

### 2. Floating workspaces

With `layout-mode "floating"`:

- New normal windows open in the floating layer.
- The floating layer becomes active when the first floating window appears.
- `toggle-window-floating` continues to move an individual window between the
  scrolling and floating layers.
- Switching the workspace to scrolling merges floating windows back into the
  scrolling layout, preserving their order as much as practical.
- Switching to floating moves all scrolling windows into the floating layer.
- Focus-follows-mouse raises the newly focused floating window. Floating
  windows can overlap arbitrarily, so the focused one must be on top to be
  usable without an extra click.

### 3. Master-stack workspaces

With `layout-mode "master-stack"`:

- The first normal tiled window is the master.
- The master column takes 58% of the working area, and the stack column takes
  42%. niri subtracts gaps from proportional widths, so the two columns fill the
  working area with the normal gaps.
- A focused stack window is promoted to master. This applies to keyboard focus,
  clicks, and focus-follows-mouse.
- The stack holds at most three windows by default. When it is full, new normal
  windows open in a new column to the right of the stack instead of making the
  stack taller. Focusing an overflow column does not disturb the master.
- Closing the master promotes the first stack window.
- Only normal tiled windows participate. Dialogs and explicitly floating
  windows stay in the floating layer.
- Switching back to scrolling keeps the current column/tile order.
- The stack limit and automatic promotion are configurable:

```kdl
layout {
    master-stack {
        max-stack-windows 3
        auto-promote true
    }
}
```

Set `auto-promote false` to stop stack focus from swapping with master. This
also makes the layout less sensitive to focus-follows-mouse; keyboard ordering
still works.

Keyboard ordering:

- `move-window-down` on the focused master moves it to the top of the stack and
  keeps focus on it, so repeated presses can place it further down.
- `move-window-up` moves it back up; at the top of the stack it promotes the
  window back to master.
- Focusing another window, clicking, or switching workspaces resumes automatic
  master promotion.
- Existing `move-window-up`/`move-window-down` bindings are reused; no new
  default keybindings are required.

The temporary “focus stays on a stacked window while arranging it” behavior is
deliberate. It allows a keyboard-only user to position a window without
fighting automatic promotion. It ends as soon as focus changes.

### 4. Floating titlebar

The titlebar is opt-in through `layout.titlebar`:

```kdl
layout {
    titlebar {
        height 22

        background-color "#303d3add"
        text-color "#fffff0"
        border-color "#faca30"

        close-color "#861a22"
        close-symbol-color "#fffff0"
    }
}
```

- `height 0` (the default) disables the titlebar and preserves current niri
  behavior.
- A non-zero height enables a thin titlebar for floating normal windows.
- Tiled and master-stack windows never get a titlebar.
- The titlebar shows the current window title and minimize, maximize, and close
  buttons.
- Minimize rolls the window up to the titlebar. Pressing minimize again, or
  running `restore-minimized`, unrolls it. Switching the workspace to scrolling
  or master-stack also unrolls floating windows.
- Double-clicking the titlebar toggles roll-up/unroll.
- Dragging the titlebar moves the floating window.
- Maximize fills the floating window to the working area and keeps it floating.
  Clicking maximize again restores its previous size and position. It does not
  cover panels or the Noctalia bar.
- The titlebar reserves frame space above the client, so popups and menus are
  not covered by it.
- The titlebar's top corners follow the window's
  `geometry-corner-radius`. Changing the radius or title rebuilds the titlebar
  texture.
- Colors accept alpha and can be overridden per named workspace through its
  `layout {}` block.
- Active and inactive floating windows use the same bar height. Focus is shown
  through the normal focus ring and titlebar interaction, not by leaving an
  empty strip above inactive clients.

### 5. Floating resize and focus behavior

- Floating windows can be resized by dragging their outer edge or corner with
  the left mouse button. Only a narrow edge band starts a resize, so normal
  client clicks still reach the client.
- The outer corners and side edges of the titlebar are included.
- `Mod` + right-drag near an edge remains available.
- Normal width and height actions also apply to floating windows.
- Focus-follows-mouse raises floating windows. Scrolling windows keep their
  existing non-raising behavior.

## Configuration compatibility

All new keys and actions are opt-in:

- `titlebar.height` defaults to `0`.
- Named workspaces default to `layout-mode "scrolling"`.
- No default keybindings are added for workspace mode switching.
- A stock niri configuration remains valid.

The flip side is that a configuration using these keys or actions requires the
custom binary. Stock niri does not know `layout-mode`, `titlebar`, or the new
actions. If any of this were upstreamed, the parser and IPC schema would need
the corresponding additions.

## Implementation notes

The implementation is deliberately built on niri's existing layout primitives:

- `ScrollingSpace` already provides columns, tiles, widths, focus, and
  interactive resize.
- `FloatingSpace` already provides floating positions, interactive resize, and
  stacking order.
- The master-stack mode uses two columns: the master column and a single stack
  column. It does not introduce a second layout engine.
- The titlebar is rendered as part of the floating tile. niri renders windows
  in reverse order, so the titlebar is pushed before the client surface.
- The frame height is reserved in the tile geometry so the client cannot draw
  under the titlebar.
- The titlebar texture cache is keyed by title, theme, scale, active state, and
  the window's top corner radii.
- Focus-follows-mouse uses the existing activation path, with floating windows
  raised and scrolling windows preserving `NoButRaised` behavior.

### Main touched areas

- `niri-config`: layout mode, titlebar config, bind actions, tests.
- `niri-ipc`: new actions.
- `src/layout`: workspace modes, master-stack promotion/ordering, titlebar
  geometry/rendering, floating resize, tests.
- `src/input`: titlebar buttons, drag, double-click roll-up, edge resize,
  focus-follows-mouse raising.
- `docs/wiki`: layout and named-workspace documentation.
- `resources/default-config.kdl`: commented example and opt-in keybindings.

## Tests

- 302 library tests (including proptests and layout invariants).
- 39 + 1 configuration tests, including docs parsing.
- Virtual-pointer integration tests for:
  - floating edge drag resize,
  - titlebar corner drag resize,
  - double-click roll-up without leaving a stuck drag grab.
- Manual testing in a nested niri session and in a real session:
  minimize/maximize/close, roll-up/unroll, titlebar drag, focus-follows-mouse,
  resize from every edge, master/stack promotion, keyboard ordering.

## Alternatives considered

### Keep the fork only

Lowest upstream risk, but users who want the workflow must run a fork. This is
the fallback if the design is out of scope.

### Master-stack as a column-width preset

Could approximate master/stack with existing columns and width presets, but
would not provide automatic master promotion, stack ordering, or a stable
two-column model. It would also require users to manage the arrangement
manually.

### Use client-side decorations only

Floating windows already have client-side decorations if the client draws them.
Some clients do not, and some environments hide them. An opt-in server-side bar
gives consistent controls and a drag target. The cost is another decoration
implementation to maintain.

### Make focus-follows-mouse raising configurable

Reasonable. The current fork raises floating windows because overlapping
floating windows otherwise become unusable without a click. If upstream prefers
the existing non-raising behavior, this could become a separate
`focus-follows-mouse` option.

## Risks

- **Design scope:** alternative layout modes and server-side titlebars are
  significant additions to a compositor whose identity is scrollable tiling.
- **Maintenance:** more layout states, input paths, and rendering code to keep
  in sync with upstream changes.
- **Behavior changes:** focus-follows-mouse raising and edge-drag resizing are
  visible behavior changes, even if opt-in.
- **Configuration surface:** `layout-mode`, `master-stack`, `titlebar`, and the
  new actions become API that must remain stable if upstreamed.
- **Duplicate decoration work:** clients with custom CSD may look inconsistent
  with the server-side bar.

## Open questions

1. Is optional per-workspace layout modes in scope for niri, or is this better
   kept as a fork?
2. Is a server-side floating titlebar acceptable, or is it intentionally out of
   scope because niri relies on client-side decorations?
3. Should the layout mode be a workspace property, a runtime action only, or a
   layout generator that can be composed with presets?
4. Should master promotion follow focus automatically, or only on explicit
   actions?
5. Should focus-follows-mouse raising be a separate configuration option?
6. Should the unmodified left-drag resize band be configurable?
7. Which pieces, if any, would maintainers consider reviewing as separate
   opt-in PRs?

## Suggested upstream strategy

Do not open one large code PR for the entire branch. A realistic path is:

1. Open a **Discussion / RFC** with this document and a short demo video/GIF.
2. Ask maintainers which parts are in scope before spending review time.
3. If there is interest, split into incremental, independently reviewable
   changes:
   - floating workspace mode + toggle action;
   - master-stack mode + ordering actions;
   - titlebar rendering + input;
   - floating resize/focus refinements;
   - tests and documentation.
4. Keep each PR default-off and include a migration/compatibility note.
5. If maintainers say the scope is out of bounds, keep the branch as a
   documented fork. That is a valid outcome, not a failure.

## Suggested PR description

> This PR adds optional named-workspace layout modes and an opt-in floating
> titlebar. The default scrolling layout and all existing behavior remain
> unchanged.
>
> `workspace "name" { layout-mode "floating" }` opens new normal windows
> floating. `layout-mode "master-stack"` creates one master column and one stack
> column; focus promotes a window to master, closing the master promotes the
> first stack window, and `move-window-up`/`move-window-down` can arrange the
> stack from the keyboard.
>
> `layout { titlebar { height 22 } }` enables a thin titlebar for floating
> windows only. It shows the title and minimize/maximize/close controls, supports
> drag and double-click roll-up, reserves frame space, follows the window's
> corner radius, and maximizes within the working area. With the default height
> of zero, nothing changes.
>
> Floating windows raise on focus-follows-mouse and can be resized by dragging
> their outer edge or by `Mod` + right-drag.
>
> Tests: 302 library tests, 39 + 1 config tests, and virtual-pointer integration
> tests for edge resize, titlebar controls, and double-click roll-up.
>
> Configuration is opt-in; stock configurations are unaffected.

## Demo

![Master-stack workspace](images/master-stack.png)

*Master-stack workspace: one master on the left and three stack windows on the right.*

![Floating window titlebar](images/floating-titlebar.png)

*Nemo floating over a tiled workspace, with the opt-in thin titlebar and its title, minimize, maximize and close controls.*

The titlebar screenshot comes from a real session and is cropped to the floating
window. The master-stack screenshot is from a clean nested session so the
layout is visible without personal desktop content. The branch also contains
virtual-pointer tests for edge resize and titlebar double-click roll-up, which
can be turned into a short demo recording.
