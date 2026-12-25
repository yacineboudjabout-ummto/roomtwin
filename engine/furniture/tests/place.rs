//! Dragging, turning, resizing and adding furniture.

mod common;

use common::*;
use furniture::{
    Item, ItemKind, Size, add_item, check_fit, pick_item, place_item, remove_item, resize_item,
    turn_item,
};
use geometry::RoomShape;
use glam::{DVec2, DVec3};
use proptest::prelude::*;

fn near(a: f64, b: f64) -> bool {
    (a - b).abs() < 1e-6
}

fn at(item: &Item) -> (f64, f64) {
    (item.position.x, item.position.z)
}

fn drag(items: &[Item], to: (f64, f64)) -> (Vec<Item>, bool) {
    let placed = place_item(&room(), items, 0, DVec2::new(to.0, to.1), 0.08);
    (placed.items, placed.snapped)
}

#[test]
fn an_item_near_a_wall_snaps_flush_to_it() {
    let (items, snapped) = drag(&[cube((1.0, 0.6, 0.7), (2.0, 1.5))], (2.0, 0.35));
    assert!(snapped);
    assert!(near(items[0].position.z, 0.3));
}

#[test]
fn in_a_corner_it_snaps_to_both_walls() {
    let (items, _) = drag(&[cube((1.0, 0.6, 0.7), (2.0, 1.5))], (0.55, 0.27));
    let (x, z) = at(&items[0]);
    assert!(near(x, 0.5) && near(z, 0.3));
}

#[test]
fn it_snaps_to_the_side_of_other_furniture() {
    let other = cube((1.0, 0.6, 0.7), (3.5, 0.3));
    let (items, snapped) = drag(&[cube((1.0, 0.6, 0.7), (1.0, 1.5)), other], (2.45, 0.3));
    assert!(snapped && near(items[0].position.x, 2.5));
}

#[test]
fn it_lines_up_with_the_edge_of_other_furniture() {
    let other = cube((1.0, 0.8, 0.7), (1.0, 1.0));
    let (items, snapped) = drag(&[cube((0.6, 0.4, 0.7), (3.0, 2.0)), other], (2.6, 0.83));
    // Back edges at z = 0.6.
    assert!(snapped && near(items[0].position.z, 0.8));
}

#[test]
fn in_the_open_it_lands_on_whole_centimetres() {
    let (items, snapped) = drag(&[cube((1.0, 0.6, 0.7), (2.0, 1.5))], (1.8034, 1.4961));
    assert!(!snapped);
    assert_eq!(at(&items[0]), (1.80, 1.50));
}

#[test]
fn a_deep_overlap_is_kept_so_the_user_sees_the_answer() {
    let other = cube((1.0, 1.0, 0.7), (2.0, 1.5));
    let (items, _) = drag(&[cube((1.0, 1.0, 0.7), (0.6, 0.6)), other], (2.1, 1.4));
    assert!(near(items[0].position.x, 2.1) || near(items[0].position.x, 2.0));
}

#[test]
fn things_on_a_desk_move_and_turn_with_it() {
    let desk = item(ItemKind::Desk, (1.4, 0.7, 0.74), (2.0, 1.5));
    let screen = raised(item(ItemKind::Monitor, (0.6, 0.2, 0.45), (2.4, 1.4)), 0.74);
    let (items, _) = drag(&[desk, screen], (1.5, 1.2));
    let offset = (
        items[1].position.x - items[0].position.x,
        items[1].position.z - items[0].position.z,
    );
    assert!(near(offset.0, 0.4) && near(offset.1, -0.1));

    let turned = turn_item(&room(), &[desk, screen], 0, 1);
    // A quarter turn counter-clockwise from above: right becomes back.
    let offset = (
        turned[1].position.x - turned[0].position.x,
        turned[1].position.z - turned[0].position.z,
    );
    assert!(near(offset.0, -0.1) && near(offset.1, -0.4), "{offset:?}");
    assert!(near(turned[1].rotation, turned[0].rotation));
}

#[test]
fn a_monitor_dragged_over_a_desk_stands_on_it() {
    let desk = item(ItemKind::Desk, (1.4, 0.7, 0.74), (2.0, 0.35));
    let screen = item(ItemKind::Monitor, (0.6, 0.2, 0.45), (3.0, 2.0));
    let (items, _) = drag(&[screen, desk], (2.0, 0.3));
    assert!(near(items[0].position.y, 0.74));
    let (items, _) = drag(&items, (2.0, 2.0));
    assert!(near(items[0].position.y, 0.0));
}

#[test]
fn raising_a_desk_raises_what_stands_on_it() {
    let desk = item(ItemKind::StandingDesk, (1.4, 0.7, 0.72), (2.0, 1.5));
    let screen = raised(item(ItemKind::Monitor, (0.6, 0.2, 0.45), (2.0, 1.4)), 0.72);
    let raised = resize_item(
        &room(),
        &[desk, screen],
        0,
        Size {
            height: 1.2,
            ..desk.size
        },
    );
    assert!(near(raised[1].position.y, 1.2));
}

#[test]
fn removing_a_desk_puts_its_things_on_the_floor() {
    let desk = item(ItemKind::Desk, (1.4, 0.7, 0.74), (2.0, 1.5));
    let screen = raised(item(ItemKind::Monitor, (0.6, 0.2, 0.45), (2.0, 1.4)), 0.74);
    let left = remove_item(&[desk, screen], 0);
    assert_eq!(left.len(), 1);
    assert!(near(left[0].position.y, 0.0));
}

#[test]
fn a_shelf_hangs_on_the_nearest_wall_and_faces_the_room() {
    let shelf = raised(
        item(ItemKind::WallShelf, (1.0, 0.25, 0.03), (2.0, 1.5)),
        1.5,
    );
    let (items, _) = drag(&[shelf], (3.6, 1.4));
    assert!(near(items[0].position.x, 4.0 - 0.125));
    assert!(near(items[0].position.y, 1.5));
    // Its front, local z, points to -x.
    assert!(near(items[0].rotation.sin(), -1.0));
}

#[test]
fn resizing_keeps_the_side_that_touches_a_wall() {
    let desk = item(ItemKind::Desk, (1.4, 0.7, 0.74), (0.7, 0.35));
    let bigger = resize_item(
        &room(),
        &[desk],
        0,
        Size {
            width: 1.8,
            depth: 0.8,
            height: 0.74,
        },
    );
    let (x, z) = at(&bigger[0]);
    assert!(near(x, 0.9) && near(z, 0.4));
}

#[test]
fn turning_beside_a_wall_does_not_push_the_item_into_it() {
    let desk = item(ItemKind::Desk, (1.6, 0.6, 0.74), (2.0, 0.3));
    let turned = turn_item(&room(), &[desk], 0, 1);
    assert_eq!(check_fit(&room(), &[], &turned, 0, EXACT).overlap, None);
    assert!(near(turned[0].rotation, QUARTER));
}

#[test]
fn turning_lines_up_with_a_slanted_wall() {
    let slanted = room().with_corner_moved(1, DVec2::new(4.0, 1.0)).unwrap();
    let cube = turned(cube((0.5, 0.5, 0.5), (2.0, 1.2)), 0.3);
    let result = turn_item(&slanted, &[cube], 0, 1);
    let wall = (1.0f64 / 4.0).atan();
    let off = (result[0].rotation + wall).rem_euclid(QUARTER);
    assert!(off < 1e-6 || QUARTER - off < 1e-6, "{off}");
}

#[test]
fn locked_furniture_stays_where_it_is() {
    let mut desk = item(ItemKind::Desk, (1.4, 0.7, 0.74), (2.0, 1.5));
    desk.locked = true;
    assert_eq!(drag(&[desk], (1.0, 1.0)).0, [desk]);
    assert_eq!(turn_item(&room(), &[desk], 0, 1), [desk]);
}

#[test]
fn a_new_desk_goes_against_a_wall_clear_of_doors_and_windows() {
    let mut r = room();
    r.openings = vec![door(0, 0.2), window(2, 1.0)];
    let doors = [swing(0, true, true)];
    let mut items = vec![];
    for _ in 0..3 {
        let added = add_item(
            &r,
            &doors,
            &items,
            item(ItemKind::Desk, (1.2, 0.6, 0.74), (0.0, 0.0)),
        );
        assert!(added.found);
        items = added.items;
        let report = check_fit(&r, &doors, &items, items.len() - 1, EXACT);
        assert_eq!(report.overlap, None);
        assert_eq!(report.blocks_door, None);
        assert!(
            near(report.gaps[2].distance, 0.0),
            "its back is against a wall"
        );
    }
}

#[test]
fn when_there_is_no_place_it_says_so() {
    let added = add_item(&room(), &[], &[], cube((3.5, 3.2, 1.0), (0.0, 0.0)));
    assert!(!added.found);
    assert_eq!(added.items.len(), 1);
}

#[test]
fn nothing_is_added_under_a_desk_that_is_too_low_for_it() {
    // A narrow room that the desk fills: the only free floor is under it.
    let narrow = RoomShape::rectangle(1.4, 0.8, 2.5);
    let desk = item(ItemKind::Desk, (1.4, 0.7, 0.74), (0.7, 0.35));
    let unit = |h: f64| item(ItemKind::Drawers, (0.4, 0.5, h), (0.0, 0.0));
    assert!(add_item(&narrow, &[], &[desk], unit(0.6)).found);
    assert!(!add_item(&narrow, &[], &[desk], unit(0.72)).found);
}

#[test]
fn a_place_is_found_even_if_the_item_only_fits_turned() {
    let narrow = RoomShape::rectangle(1.0, 5.0, 2.5);
    let added = add_item(&narrow, &[], &[], cube((3.0, 0.8, 1.0), (0.0, 0.0)));
    assert!(added.found);
}

#[test]
fn a_new_monitor_goes_on_the_desk() {
    let desk = item(ItemKind::Desk, (1.4, 0.7, 0.74), (2.0, 0.35));
    let added = add_item(
        &room(),
        &[],
        &[desk],
        item(ItemKind::Monitor, (0.6, 0.2, 0.45), (0.0, 0.0)),
    );
    assert!(added.found);
    assert!(near(added.items[1].position.y, 0.74));
}

#[test]
fn a_ray_picks_the_nearest_item() {
    let items = [
        cube((1.0, 1.0, 1.0), (2.0, 1.0)),
        cube((1.0, 1.0, 1.0), (2.0, 2.5)),
    ];
    let eye = DVec3::new(2.0, 0.5, 9.0);
    assert_eq!(pick_item(&items, eye, DVec3::NEG_Z), Some(1));
    assert_eq!(pick_item(&items, eye, DVec3::Y), None);
    assert_eq!(
        pick_item(&items, DVec3::new(2.0, 5.0, 1.0), DVec3::NEG_Y),
        Some(0)
    );
}

proptest! {
    #[test]
    fn small_overlaps_are_always_pushed_out(
        (x, z) in (0.0f64..4.0, 0.0f64..3.0), turns in 0usize..4,
    ) {
        let a = turned(cube((0.8, 0.5, 0.7), (2.0, 1.5)), QUARTER * turns as f64);
        let placed = place_item(&room(), &[a], 0, DVec2::new(x, z), 0.08);
        let report = check_fit(&room(), &[], &placed.items, 0, EXACT);
        if let Some(overlap) = report.overlap {
            // Rounding to centimetres can take up to 5 mm off.
            prop_assert!(overlap.by > 0.08 - 0.0051);
        }
        // Never further from the finger than the snapping distance.
        let p = placed.items[0].position;
        prop_assert!((p.x - x).abs() <= 0.0851 && (p.z - z).abs() <= 0.0851);
    }

    #[test]
    fn a_place_that_was_found_is_really_free(
        w in 0.3f64..3.0, d in 0.3f64..2.0, h in 0.3f64..2.4,
    ) {
        let mut r = RoomShape::l_shape(4.0, 4.0, 2.0, 1.5, 2.5);
        r.openings = vec![door(0, 0.3)];
        let doors = [swing(0, false, true)];
        let start = [item(ItemKind::Bed, (1.6, 2.0, 1.0), (3.0, 1.0))];
        let added = add_item(&r, &doors, &start, cube((w, d, h), (0.0, 0.0)));
        if added.found {
            let report = check_fit(&r, &doors, &added.items, 1, EXACT);
            prop_assert_eq!(report.overlap, None);
            prop_assert_eq!(report.blocks_door, None);
        }
    }
}
