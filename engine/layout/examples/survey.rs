//! Fills random rooms and counts what the search answers.
//! `cargo run --release -p layout --example survey -- 200 [folder for pictures]`

use std::{collections::BTreeMap, fmt::Write as _, sync::atomic::AtomicBool, time::Instant};

#[path = "../tests/common/mod.rs"]
mod common;

use common::{bedroom, item, on};
use furniture::{Item, ItemKind as K};
use geometry::RoomShape;
use layout::{Layout, NoLayout, suggest};

fn main() -> std::io::Result<()> {
    let mut args = std::env::args().skip(1);
    let count: u64 = args.next().and_then(|n| n.parse().ok()).unwrap_or(100);
    let folder = args.next();
    let mut answers: BTreeMap<String, usize> = BTreeMap::new();
    let mut slowest = 0.0_f64;
    for n in 0..count {
        // Simple steps through all sizes; no need for good random numbers.
        let part = |k: u64| (((n + 1) * k) % 97) as f64 / 97.0;
        let (width, depth) = (2.8 + 2.4 * part(31), 2.6 + 2.0 * part(57));
        let mut brief = bedroom();
        let openings = brief.room.openings.clone();
        brief.room = RoomShape::rectangle(width, depth, 2.5);
        brief.room.openings = openings;
        brief.room.openings[0].offset = (width - 1.7) * part(13);
        brief.room.openings[1].offset = 0.1 + (width - 1.2) * part(71);
        brief.seed = n;
        let more = [
            item(K::Bookcase, (0.8, 0.3, 1.9), (0.5, 1.0)),
            item(K::Drawers, (0.8, 0.45, 0.8), (1.0, 1.2)),
            item(K::Armchair, (0.8, 0.8, 0.8), (1.4, 1.6)),
            on(item(K::DeskLamp, (0.2, 0.2, 0.4), (3.0, 0.4)), 0.74),
        ];
        brief.items.extend(more.into_iter().take((n % 5) as usize));
        let filled: f64 = brief
            .items
            .iter()
            .filter(|i| i.position.y == 0.0)
            .map(|i| i.size.width * i.size.depth)
            .sum::<f64>()
            / (width * depth);
        let start = Instant::now();
        let found = suggest(&brief, &AtomicBool::new(false));
        slowest = slowest.max(start.elapsed().as_secs_f64());
        let answer = match &found {
            Ok(found) => format!("{} layouts", found.len()),
            Err(NoLayout::Impossible { item, rule }) => {
                format!("none: {:?} {rule:?}", brief.items[*item].kind)
            }
            Err(why) => format!("none: {why:?}"),
        };
        let tight = if filled < 0.35 { "under" } else { "over" };
        *answers
            .entry(format!("{tight} 35% filled, {answer}"))
            .or_default() += 1;
        if let (Some(folder), Ok(found)) = (&folder, &found)
            && n < 8
        {
            std::fs::write(format!("{folder}/{n}.svg"), picture(&brief.room, found))?;
        }
    }
    for (answer, times) in answers {
        println!("{times:4} {answer}");
    }
    println!("slowest: {slowest:.2} s");
    Ok(())
}

fn picture(room: &RoomShape, found: &[Layout]) -> String {
    let mut svg = String::from(
        "<svg xmlns='http://www.w3.org/2000/svg' viewBox='-0.2 -0.5 16.8 5.6' width='1500' \
         font-size='0.16'><rect x='-1' y='-1' width='20' height='9' fill='white'/>",
    );
    for (i, layout) in found.iter().enumerate() {
        let x = i as f64 * 5.6;
        let _ = write!(
            svg,
            "<g transform='translate({x} 0)'><text y='-0.2'>{:?} {:.0?}</text>",
            layout.focus,
            layout.scores.all().collect::<Vec<_>>()
        );
        for wall in 0..room.corners.len() {
            let (a, b) = room.wall(wall);
            let _ = write!(
                svg,
                "<path d='M{} {}L{} {}' stroke='black' stroke-width='0.05'/>",
                a.x, a.y, b.x, b.y
            );
        }
        for o in &room.openings {
            let (a, b) = room.wall(o.wall);
            let along = (b - a).normalize();
            let (s, e) = (a + along * o.offset, a + along * (o.offset + o.width));
            let colour = if o.sill > 0.0 {
                "deepskyblue"
            } else {
                "orange"
            };
            let _ = write!(
                svg,
                "<path d='M{} {}L{} {}' stroke='{colour}' stroke-width='0.1'/>",
                s.x, s.y, e.x, e.y
            );
        }
        for item in &layout.items {
            draw(&mut svg, item);
        }
        svg.push_str("</g>");
    }
    svg + "</svg>"
}

fn draw(svg: &mut String, item: &Item) {
    let (w, d) = (item.size.width, item.size.depth);
    let name = format!("{:?}", item.kind);
    let _ = write!(
        svg,
        "<g transform='translate({} {}) rotate({})'><rect x='{}' y='{}' width='{w}' height='{d}' \
         fill='#0001' stroke='#333' stroke-width='0.02'/><path d='M{} {}h{w}' stroke='red' \
         stroke-width='0.03'/><text text-anchor='middle'>{name}</text></g>",
        item.position.x,
        item.position.z,
        -item.rotation.to_degrees(),
        -w / 2.0,
        -d / 2.0,
        -w / 2.0,
        d / 2.0,
    );
}
