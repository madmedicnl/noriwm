use niri_config::{Config, Layout, Titlebar};
use wayland_client::protocol::wl_pointer;
use wayland_client::protocol::wl_surface::WlSurface;

use super::*;
use crate::tests::client::ClientId;

fn set_up(config: Config) -> (Fixture, ClientId, WlSurface) {
    let mut f = Fixture::with_config(config);
    f.add_output(1, (1920, 1080));

    let id = f.add_client();
    let window = f.client(id).create_window();
    let surface = window.surface.clone();
    window.commit();
    f.roundtrip(id);

    let window = f.client(id).window(&surface);
    window.attach_new_buffer();
    window.set_size(100, 100);
    window.ack_last_and_commit();
    f.double_roundtrip(id);

    f.niri().layout.toggle_window_floating(None);
    f.double_roundtrip(id);

    (f, id, surface)
}

fn floating_tile_pos_size(
    f: &mut Fixture,
) -> (
    smithay::utils::Point<f64, smithay::utils::Logical>,
    smithay::utils::Size<f64, smithay::utils::Logical>,
) {
    let workspace = f.niri().layout.active_workspace().unwrap();
    let (tile, pos) = workspace
        .floating()
        .tiles_with_render_positions()
        .next()
        .unwrap();
    (pos, tile.tile_size())
}

fn pointer_absolute(f: &mut Fixture, id: ClientId, x: f64, y: f64) {
    let pointer = f.client(id).state.virtual_pointer();
    pointer.motion_absolute(0, x as u32, y as u32, 1920, 1080);
    pointer.frame();
    f.roundtrip(id);
}

fn pointer_button(f: &mut Fixture, id: ClientId, state: wl_pointer::ButtonState) {
    let pointer = f.client(id).state.virtual_pointer();
    pointer.button(0, 0x110, state);
    pointer.frame();
    f.roundtrip(id);
}

#[test]
fn axis_discrete_overflow() {
    let mut f = Fixture::new();
    let id = f.add_client();

    let client = f.client(id);
    let pointer = client.state.virtual_pointer();
    pointer.axis_discrete(0, wl_pointer::Axis::VerticalScroll, 0., i32::MAX);
    f.roundtrip(id);
}

#[test]
fn floating_edge_drag_resizes() {
    let config = Config {
        layout: Layout {
            titlebar: Titlebar {
                height: 22.,
                ..Default::default()
            },
            ..Default::default()
        },
        ..Default::default()
    };
    let (mut f, id, surface) = set_up(config);
    let _ = f.client(id).window(&surface).recent_configures();

    let output = f.niri_output(1);
    let output_origin = f
        .niri()
        .global_space
        .output_geometry(&output)
        .unwrap()
        .loc
        .to_f64();
    let (tile_pos, tile_size) = floating_tile_pos_size(&mut f);

    let x = output_origin.x + tile_pos.x + tile_size.w - 2.;
    let y = output_origin.y + tile_pos.y + tile_size.h / 2.;
    pointer_absolute(&mut f, id, x, y);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Pressed);
    pointer_absolute(&mut f, id, x + 80., y);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Released);
    f.double_roundtrip(id);

    let width = f
        .client(id)
        .window(&surface)
        .recent_configures()
        .last()
        .map(|c| c.size.0)
        .unwrap_or(100);
    assert!(
        width > 150,
        "expected the window to grow, got width {width}"
    );
}

#[test]
fn titlebar_corner_drag_resizes() {
    let config = Config {
        layout: Layout {
            titlebar: Titlebar {
                height: 22.,
                ..Default::default()
            },
            ..Default::default()
        },
        ..Default::default()
    };
    let (mut f, id, surface) = set_up(config);
    let _ = f.client(id).window(&surface).recent_configures();

    let output = f.niri_output(1);
    let output_origin = f
        .niri()
        .global_space
        .output_geometry(&output)
        .unwrap()
        .loc
        .to_f64();
    let (tile_pos, tile_size) = floating_tile_pos_size(&mut f);

    let x = output_origin.x + tile_pos.x + tile_size.w - 2.;
    let y = output_origin.y + tile_pos.y + 2.;
    pointer_absolute(&mut f, id, x, y);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Pressed);
    pointer_absolute(&mut f, id, x + 80., y + 40.);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Released);
    f.double_roundtrip(id);

    let width = f
        .client(id)
        .window(&surface)
        .recent_configures()
        .last()
        .map(|c| c.size.0)
        .unwrap_or(100);
    assert!(
        width > 150,
        "expected the window to grow, got width {width}"
    );
}

#[test]
fn double_clicking_the_titlebar_rolls_up_without_dragging() {
    let config = Config {
        layout: Layout {
            titlebar: Titlebar {
                height: 22.,
                ..Default::default()
            },
            ..Default::default()
        },
        ..Default::default()
    };
    let (mut f, id, _surface) = set_up(config);

    let output = f.niri_output(1);
    let output_origin = f
        .niri()
        .global_space
        .output_geometry(&output)
        .unwrap()
        .loc
        .to_f64();
    let (tile_pos, tile_size) = floating_tile_pos_size(&mut f);

    let x = output_origin.x + tile_pos.x + tile_size.w / 2.;
    let y = output_origin.y + tile_pos.y + 10.;

    pointer_absolute(&mut f, id, x, y);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Pressed);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Released);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Pressed);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Released);
    f.double_roundtrip(id);

    {
        let workspace = f.niri().layout.active_workspace().unwrap();
        assert!(workspace.has_rolled_up_window());
    }

    // Let the double-click interval expire so the next pair is a fresh double click.
    std::thread::sleep(std::time::Duration::from_millis(600));

    // Use the current titlebar position; the rolled-up window may have moved.
    let (tile_pos, _tile_size) = floating_tile_pos_size(&mut f);
    let x = output_origin.x + tile_pos.x + 50.;
    let y = output_origin.y + tile_pos.y + 10.;

    // A second double click unrolls it again.
    pointer_absolute(&mut f, id, x, y);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Pressed);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Released);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Pressed);
    pointer_button(&mut f, id, wl_pointer::ButtonState::Released);
    f.double_roundtrip(id);

    let workspace = f.niri().layout.active_workspace().unwrap();
    assert!(!workspace.has_rolled_up_window());
}
