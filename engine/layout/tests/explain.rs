//! Reasons must come from what really changed.

mod common;

use std::{f64::consts::PI, sync::atomic::AtomicBool};

use common::*;
use furniture::ItemKind;
use layout::{Aspect, Spot, SunPath, explain, judge, spot, suggest};
use sun::Place;

#[test]
fn glare_that_disappears_is_a_reason() {
    let mut brief = bedroom();
    let place = Place {
        latitude: 36.75,
        longitude: 3.06,
    };
    brief.sun = Some(SunPath::new(place, PI, 2026).unwrap());
    // Back to the window: the screen mirrors it all day.
    for (i, (x, z)) in [(1, (2.1, 1.7)), (2, (2.1, 1.0)), (3, (2.1, 1.9))] {
        brief.items[i].position.x = x;
        brief.items[i].position.z = z;
        brief.items[i].rotation = if i == 2 { 0.0 } else { PI };
    }
    let before = judge(&brief, &brief.items);
    let after = &suggest(&brief, &AtomicBool::new(false)).unwrap()[0];
    let changes = explain(
        (&before.scores, &before.measures),
        (&after.scores, &after.measures),
    );
    let glare = changes.iter().find(|c| c.aspect == Aspect::Glare).unwrap();
    assert_eq!(glare.before, before.measures.glare_minutes.unwrap());
    assert_eq!(glare.after, after.measures.glare_minutes.unwrap());
    assert!(glare.after < glare.before && glare.points > 0.0);
    // The most important first.
    for pair in changes.windows(2) {
        assert!(pair[0].points.abs() >= pair[1].points.abs());
    }
}

#[test]
fn the_same_layout_has_no_reasons_and_worse_things_are_told_too() {
    let brief = bedroom();
    let layout = &suggest(&brief, &AtomicBool::new(false)).unwrap()[0];
    let same = (&layout.scores, &layout.measures);
    assert!(explain(same, same).is_empty());
    let mut better = layout.measures;
    better.open_floor = 1.0;
    let changes = explain((&layout.scores, &better), same);
    assert_eq!(changes.len(), 1);
    assert_eq!(changes[0].aspect, Aspect::OpenFloor);
    assert!(changes[0].points < 0.0);
}

#[test]
fn places_have_names() {
    let mut brief = bedroom();
    let mut at = |x: f64, z: f64| {
        brief.items = vec![item(ItemKind::Desk, (1.0, 0.6, 0.74), (x, z))];
        spot(&brief, &brief.items[0])
    };
    assert_eq!(at(2.1, 0.32), Spot::Window);
    assert_eq!(at(0.52, 3.28), Spot::Corner);
    assert_eq!(at(3.6, 2.0), Spot::Wall);
    assert_eq!(at(2.1, 2.2), Spot::Middle);
}
