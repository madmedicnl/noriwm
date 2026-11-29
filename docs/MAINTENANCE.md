# Keeping noriwm in sync with niri

noriwm is a fork, not a plugin. It must be rebased onto upstream niri regularly.
Treat the upstream project as the source of truth for everything that is not
listed as noriwm-specific.

## Branches

- `upstream/main` — fetched from <https://github.com/niri-wm/niri>.
- `main` — the rebased noriwm branch published to
  <https://github.com/madmedicnl/noriwm>.
- feature branches — short-lived work that is rebased before merging into
  `main`.

Do not build releases from a stale `main`. Do not merge upstream into `main` if
you can avoid it; a clean rebase keeps the noriwm commits reviewable and makes it
easy to drop individual features later.

## One-time setup

```sh
git remote add upstream https://github.com/niri-wm/niri.git
git config rerere.enabled true
```

`rerere` remembers conflict resolutions, which helps when rebasing repeatedly.

## Sync procedure

From a clean worktree:

```sh
scripts/sync-upstream.sh
```

The script fetches upstream, rebases `main`, runs formatting, config tests and
the niri library tests. If it stops, resolve the conflict, `git add` the files,
and continue with `git rebase --continue`.

A manual run looks like:

```sh
git switch main
git fetch upstream --tags
git rebase upstream/main
cargo +nightly fmt --all -- --check   # upstream uses nightly rustfmt
cargo test -p niri-config
cargo test -p niri --lib
cargo build --release -p niri
```

After a successful rebase:

```sh
git push --force-with-lease origin main
```

Use `--force-with-lease`, never a plain `--force`.

## Conflict hotspots

The fork-specific changes are concentrated in:

- `src/layout/workspace.rs` — workspace modes, master-stack, titlebar state.
- `src/layout/scrolling.rs` — master-stack widths and pinned view.
- `src/layout/tile.rs` — titlebar rendering, frame geometry, hit-testing.
- `src/layout/floating.rs` — floating resize and stacking behavior.
- `src/input/mod.rs` — titlebar buttons/drag/roll-up, focus-follows-mouse,
  floating edge resize.
- `niri-config/src/layout.rs` — `master-stack` and `titlebar` configuration.
- `niri-config/src/workspace.rs` — named-workspace `layout-mode`.
- `niri-config/src/binds.rs` and `niri-ipc/src/lib.rs` — actions.
- `docs/wiki/Configuration:-Layout.md` and
  `docs/wiki/Configuration:-Named-Workspaces.md` — documentation.
- `resources/default-config.kdl` — commented examples.
- `README.md` — noriwm landing page. The upstream README is kept as
  `README.niri.md`; on a README conflict, keep the noriwm landing page and copy
  any relevant upstream README changes into `README.niri.md`.

The titlebar is the most invasive rendering/input change. Rebase it early and
test a real floating window after every upstream bump.

## Upstream changes to watch

- Layout and column-width changes in `ScrollingSpace`.
- Input pointer grabs and button handling.
- Window opening/focus policy.
- `niri-config` parser macros and snapshot tests.
- Rendering order and `Tile` geometry.
- IPC action names and serialization.

If upstream introduces a native feature that overlaps with a noriwm feature,
prefer the upstream implementation and remove the fork-specific code or reduce
it to configuration.

## Release checklist

1. Rebase onto `upstream/main` or the desired niri release tag.
2. Run `cargo +nightly fmt --all -- --check`.
3. Run `cargo test -p niri-config`.
4. Run `cargo test -p niri --lib`.
5. Build `cargo build --release -p niri`.
6. Test a real session: floating titlebar buttons, roll-up, edge resize,
   focus-follows-mouse, master-stack promotion, keyboard ordering, overflow
   columns.
7. Update screenshots if the UI changed.
8. Bump the package version/tag and update the AUR draft if needed.
9. Push `main` and create a GitHub release.

## AUR

`packaging/aur/PKGBUILD` builds `noriwm-git` from the repository. A tagged
release package (`noriwm-bin` or `noriwm`) can be added later once binaries are
published. Keep the runtime dependencies in sync with the Arch `niri` package;
noriwm uses the same dependency set.
