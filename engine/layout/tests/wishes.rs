//! What a user asked for must be followed where the rules allow it, told
//! honestly where they do not, and never break a rule.
#![allow(clippy::unwrap_used)]

mod common;

use std::sync::atomic::AtomicBool;

use common::*;
use layout::{
    Brief, Layout, NoLayout, Spot, Weights, Wish, Wishes, WrongWish, is_granted, suggest,
};
use proptest::prelude::*;

static GO_ON: AtomicBool = AtomicBool::new(false);

const BED: usize = 0;
const DESK: usize = 1;
const CHAIR: usize = 2;
const WARDROBE: usize = 4;
const PLANT: usize = 5;

fn with(list: Vec<Wish>) -> Brief {
    let mut brief = bedroom();
    brief.wishes.list = list;
    brief
}

fn found(brief: &Brief) -> Vec<Layout> {
    let found = suggest(brief, &GO_ON).unwrap();
    assert!(!found.is_empty());
    for layout in &found {
        assert_sound(brief, layout);
        // What is reported is what is so.
        let truth: Vec<_> = brief
            .wishes
            .list
            .iter()
            .map(|w| is_granted(brief, &layout.items, *w))
            .collect();
        assert_eq!(layout.granted, truth);
    }
    found
}

/// Holds in every layout for several seeds, not by luck.
fn always(wish: Wish) {
    for seed in 0..4 {
        let mut brief = with(vec![wish]);
        brief.seed = seed;
        for layout in found(&brief) {
            assert_eq!(layout.granted, [true], "{wish:?} with seed {seed}");
        }
    }
}

#[test]
fn the_desk_goes_to_the_window() {
    always(Wish::At {
        item: DESK,
        spot: Spot::Window,
    });
}

#[test]
fn the_desk_stays_away_from_the_window() {
    always(Wish::NotAt {
        item: DESK,
        spot: Spot::Window,
    });
}

#[test]
fn the_bed_goes_into_a_corner() {
    always(Wish::At {
        item: BED,
        spot: Spot::Corner,
    });
}

#[test]
fn the_plant_stands_beside_the_bed() {
    always(Wish::Near {
        item: PLANT,
        other: BED,
    });
}

#[test]
fn the_desk_keeps_away_from_the_bed() {
    let wish = Wish::Apart {
        item: DESK,
        other: BED,
    };
    // Not every arrangement of so small a room has space for it.
    let mut brief = with(vec![wish]);
    brief.items.truncate(4);
    assert!(found(&brief).iter().any(|l| l.granted == [true]));
}

#[test]
fn what_should_stay_stays_and_is_not_locked_afterwards() {
    let brief = with(vec![Wish::Stay { item: BED }]);
    for layout in found(&brief) {
        assert_eq!(layout.items[BED], brief.items[BED]);
        assert!(layout.items.iter().all(|i| !i.locked));
        assert_eq!(layout.granted, [true]);
    }
}

#[test]
fn when_everything_should_stay_there_is_nothing_to_move() {
    let count = bedroom().items.len();
    let brief = with((0..count).map(|item| Wish::Stay { item }).collect());
    assert_eq!(suggest(&brief, &GO_ON), Err(NoLayout::NothingToMove));
}

#[test]
fn a_wish_that_cannot_come_true_is_reported_and_breaks_no_rule() {
    // No bed is in two places.
    let brief = with(vec![
        Wish::At {
            item: BED,
            spot: Spot::Corner,
        },
        Wish::At {
            item: BED,
            spot: Spot::Middle,
        },
    ]);
    for layout in found(&brief) {
        assert_eq!(layout.granted.iter().filter(|g| **g).count(), 1);
    }
}

#[test]
fn more_weight_on_movement_gives_more_open_floor() {
    let mut plain = 0.0;
    let mut wished = 0.0;
    for seed in 0..6 {
        let mut brief = bedroom();
        brief.seed = seed;
        plain += found(&brief)[0].scores.movement;
        brief.wishes.weights.movement = Weights::MOST;
        wished += found(&brief)[0].scores.movement;
    }
    assert!(wished > plain + 6.0, "{wished} against {plain}");
}

#[test]
fn wishes_are_repeatable() {
    let brief = with(vec![Wish::Near {
        item: WARDROBE,
        other: BED,
    }]);
    assert_eq!(found(&brief), found(&brief));
}

#[test]
fn a_wall_counts_even_under_a_window_and_in_a_corner() {
    let mut brief = bedroom();
    let wall = Wish::At {
        item: DESK,
        spot: Spot::Wall,
    };
    let middle = Wish::At {
        item: DESK,
        spot: Spot::Middle,
    };
    // Against the window wall.
    brief.items[DESK].position.x = 2.1;
    brief.items[DESK].position.z = 0.36;
    assert!(is_granted(&brief, &brief.items, wall));
    assert!(!is_granted(&brief, &brief.items, middle));
    // In a corner.
    brief.items[DESK].position.x = 4.2 - 0.71;
    assert!(is_granted(&brief, &brief.items, wall));
    // In the room.
    brief.items[DESK].position.x = 2.1;
    brief.items[DESK].position.z = 1.8;
    assert!(!is_granted(&brief, &brief.items, wall));
    assert!(is_granted(&brief, &brief.items, middle));
}

#[test]
fn nonsense_is_refused() {
    let count = 3;
    let check = |list: Vec<Wish>| {
        Wishes {
            weights: Weights::default(),
            list,
        }
        .check(count)
    };
    assert_eq!(check(vec![Wish::Stay { item: 2 }]), Ok(()));
    assert_eq!(
        check(vec![Wish::Stay { item: 3 }]),
        Err(WrongWish::NoSuchItem(3))
    );
    assert_eq!(
        check(vec![Wish::Near { item: 0, other: 9 }]),
        Err(WrongWish::NoSuchItem(9))
    );
    assert_eq!(
        check(vec![Wish::Apart { item: 1, other: 1 }]),
        Err(WrongWish::ItemWithItself(1))
    );
    assert_eq!(
        check(vec![Wish::Stay { item: 0 }; Wishes::MOST + 1]),
        Err(WrongWish::TooMany(Wishes::MOST + 1))
    );
    for wrong in [0.0, -1.0, 100.0, f64::NAN, f64::INFINITY] {
        let wishes = Wishes {
            weights: Weights {
                light: wrong,
                ..Weights::default()
            },
            list: vec![],
        };
        assert!(matches!(
            wishes.check(count),
            Err(WrongWish::WeightOutOfRange(_))
        ));
    }
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(12))]
    /// Whatever is wished for, the rules hold and the answer is honest.
    #[test]
    fn no_wish_breaks_a_rule(
        seed in 0u64..1000,
        picks in prop::collection::vec((0usize..5, 0usize..6, 0usize..6, 0usize..4), 1..6),
        weights in prop::array::uniform5(Weights::LEAST..Weights::MOST),
    ) {
        let spots = [Spot::Window, Spot::Corner, Spot::Wall, Spot::Middle];
        let list = picks.into_iter().map(|(kind, item, other, spot)| {
            let other = if other == item { (item + 1) % 6 } else { other };
            match kind {
                0 => Wish::Stay { item },
                1 => Wish::At { item, spot: spots[spot] },
                2 => Wish::NotAt { item, spot: spots[spot] },
                3 => Wish::Near { item, other },
                _ => Wish::Apart { item, other },
            }
        }).collect();
        let mut brief = with(list);
        // Stands well now, so that everything may stay.
        brief.items[PLANT].position.x = 2.6;
        brief.items[CHAIR].position.z = 1.1;
        brief.seed = seed;
        let [ergonomics, movement, light, airflow, appearance] = weights;
        brief.wishes.weights = Weights { ergonomics, movement, light, airflow, appearance };
        prop_assert_eq!(brief.wishes.check(brief.items.len()), Ok(()));
        if suggest(&brief, &GO_ON).is_ok() { found(&brief); }
    }
}

#[test]
fn near_and_apart_measure_the_floor_between_edges() {
    let mut brief = bedroom();
    let near = Wish::Near {
        item: PLANT,
        other: WARDROBE,
    };
    let apart = Wish::Apart {
        item: PLANT,
        other: WARDROBE,
    };
    // The wardrobe is 1.2 by 0.6 m and stands at 1, 1. The plant is 0.4 m wide.
    let mut say = |x: f64, z: f64, turn: f64| {
        brief.items[WARDROBE].position.x = 1.0;
        brief.items[WARDROBE].position.z = 1.0;
        brief.items[WARDROBE].rotation = turn;
        brief.items[PLANT].position.x = x;
        brief.items[PLANT].position.z = z;
        [near, apart].map(|w| is_granted(&brief, &brief.items, w))
    };
    assert_eq!(say(1.6 + 0.59 + 0.2, 1.0, 0.0), [true, false]);
    assert_eq!(say(1.6 + 0.61 + 0.2, 1.0, 0.0), [false, false]);
    assert_eq!(say(1.6 + 1.49 + 0.2, 1.0, 0.0), [false, false]);
    assert_eq!(say(1.6 + 1.51 + 0.2, 1.0, 0.0), [false, true]);
    // Turned by a quarter, it reaches 0.3 m to the side instead of 0.6 m.
    let quarter = std::f64::consts::FRAC_PI_2;
    assert_eq!(say(1.6 + 0.59 + 0.2, 1.0, quarter), [false, false]);
    assert_eq!(say(1.3 + 0.59 + 0.2, 1.0, quarter), [true, false]);
    // Turned by an eighth, its corner points at the plant's side.
    let reach = (0.6 + 0.3) * std::f64::consts::FRAC_1_SQRT_2;
    let z = 1.0 - 0.3 * std::f64::consts::FRAC_1_SQRT_2;
    assert_eq!(
        say(1.0 + reach + 0.59 + 0.2, z, quarter / 2.0),
        [true, false]
    );
    assert_eq!(
        say(1.0 + reach + 0.61 + 0.2, z, quarter / 2.0),
        [false, false]
    );
}

#[test]
fn the_desk_stands_free_in_the_room() {
    always(Wish::At {
        item: DESK,
        spot: Spot::Middle,
    });
}
