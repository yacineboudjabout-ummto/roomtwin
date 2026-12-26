//! Can it be carried through the door?

mod common;

use common::*;
use furniture::{Accuracy, Size, Verdict, check_delivery};
use proptest::prelude::*;

fn size(width: f64, depth: f64, height: f64) -> Size {
    Size {
        width,
        depth,
        height,
    }
}

#[test]
fn a_long_desk_goes_through_end_first() {
    let mut r = room();
    r.openings = vec![door(0, 1.0)];
    let report = check_delivery(&r, size(1.8, 0.8, 0.74), EXACT).unwrap();
    assert_eq!(report.verdict, Verdict::Fits);
    // The end is 0.8 by 0.74. Upright it leaves 10 cm; on its side 16 cm.
    assert!((report.margin - 0.16).abs() < 1e-3, "{}", report.margin);
    assert_eq!(report.opening, 0);
}

#[test]
fn a_cube_wider_than_the_door_does_not() {
    let mut r = room();
    r.openings = vec![door(0, 1.0)];
    let report = check_delivery(&r, size(1.0, 1.0, 1.0), EXACT).unwrap();
    assert_eq!(report.verdict, Verdict::TooBig);
    assert!((report.margin + 0.1).abs() < 1e-3);
}

#[test]
fn a_thin_panel_goes_through_tilted() {
    // 2.1 m is higher than the 2.05 m door, but it leans across.
    let mut r = room();
    r.openings = vec![door(0, 1.0)];
    let report = check_delivery(&r, size(2.1, 0.02, 2.1), EXACT).unwrap();
    assert_eq!(report.verdict, Verdict::Fits);
    assert!(report.tilted);
}

#[test]
fn the_widest_way_in_is_used_and_windows_are_not() {
    let mut r = room();
    r.openings = vec![window(0, 1.0), door(1, 0.5), door(2, 0.5)];
    r.openings[2].width = 1.2;
    assert_eq!(
        check_delivery(&r, size(0.5, 0.5, 0.5), EXACT)
            .unwrap()
            .opening,
        2
    );
    r.openings.truncate(1);
    assert_eq!(check_delivery(&r, size(0.5, 0.5, 0.5), EXACT), None);
}

#[test]
fn a_close_call_is_tight() {
    let mut r = room();
    r.openings = vec![door(0, 1.0)];
    let accuracy = Accuracy {
        corner_m: 0.0,
        scale: 0.03,
        ceiling_m: 0.0,
        item_m: 0.005,
        typed_walls: &[],
        guessed_walls: &[],
    };
    let report = check_delivery(&r, size(2.0, 0.89, 0.89), accuracy).unwrap();
    assert_eq!(report.verdict, Verdict::Tight);
}

proptest! {
    #[test]
    fn a_smaller_item_never_does_worse(
        w in 0.2f64..2.5, d in 0.2f64..2.5, h in 0.2f64..2.5, less in 0.5f64..1.0,
    ) {
        let mut r = room();
        r.openings = vec![door(0, 1.0)];
        let big = check_delivery(&r, size(w, d, h), EXACT).unwrap().margin;
        let small = check_delivery(&r, size(w * less, d * less, h * less), EXACT).unwrap().margin;
        prop_assert!(small >= big - 1e-3);
    }

    #[test]
    fn how_the_item_is_described_does_not_matter(w in 0.2f64..2.5, d in 0.2f64..2.5, h in 0.2f64..2.5) {
        let mut r = room();
        r.openings = vec![door(0, 1.0)];
        let a = check_delivery(&r, size(w, d, h), EXACT).unwrap().margin;
        let b = check_delivery(&r, size(h, w, d), EXACT).unwrap().margin;
        prop_assert!((a - b).abs() < 1e-9);
    }
}
