# Short discussion post

**Title:** RFC: optional floating/master-stack workspaces and a floating titlebar

I maintain a personal niri fork that adds three opt-in things, and I would like
to know whether any of this is in scope before opening code PRs:

1. Per-named-workspace `layout-mode "scrolling" | "floating" | "master-stack"`,
   plus runtime actions to switch modes.
2. Floating workspaces (new normal windows open floating) and a master-stack
   mode (one master column + one stack column, focused window promoted to
   master, keyboard stack ordering).
3. A thin, themeable titlebar for floating windows only: title,
   minimize/maximize/close, drag, double-click roll-up, reserved frame space,
   corner radius following, and floating maximize inside the working area.

Everything is default-off. The default scrolling layout, existing floating
windows, fullscreen, maximize, and stock configurations are unchanged. With
`titlebar.height` at `0` and no `layout-mode`, the fork behaves like upstream.
No new default keybindings are installed.

The implementation reuses `ScrollingSpace` and `FloatingSpace` rather than
adding a second layout engine. It also includes virtual-pointer integration
tests for edge resize and titlebar roll-up, plus 302 library tests and the
existing config/doc tests.

I am explicitly **not** asking for a review of a 2.4k-line PR. I would first
like feedback on the design and scope:

- Is an optional alternative workspace layout in scope for niri?
- Is an opt-in server-side titlebar acceptable, or is this intentionally left
  to client-side decorations?
- Should focus-follows-mouse raising of floating windows be a separate option?
- If any part is interesting, how would you prefer it split?

I can keep the whole thing as a documented fork if the answer is that it does
not fit niri's direction. A clear “out of scope, keep it as a fork” is a useful
answer too.

Full RFC with configuration, behavior, compatibility, risks, and screenshots:
`0001-optional-workspace-layouts.md`

Demo screenshots:

- `images/master-stack.png`
- `images/floating-titlebar.png`
