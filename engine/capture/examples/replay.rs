//! Runs a recorded scan again and prints what happened.
//!
//! `cargo run -p capture --example replay -- scan.jsonl [ceiling height in cm]`
//!
//! When there is a `scan.depth` beside it, the room is also found from depth.
//! `FROM_ABOVE=points.txt` keeps what was seen, as x and z, for drawings.

use std::{
    fs::File,
    io::{BufReader, ErrorKind},
    path::Path,
    process::ExitCode,
};

use capture::{Replay, replay};
use geometry::{OutlineUncertainty, measure_outline};
use reconstruct::{DepthReader, Pieces, Surroundings};

fn main() -> ExitCode {
    let mut args = std::env::args().skip(1);
    let Some(path) = args.next() else {
        eprintln!("usage: replay <scan.jsonl> [ceiling height in cm]");
        return ExitCode::FAILURE;
    };
    let ceiling = args
        .next()
        .and_then(|cm| cm.parse::<f64>().ok())
        .map(|cm| cm / 100.0);
    let text = match std::fs::read_to_string(&path) {
        Ok(text) => text,
        Err(error) => {
            eprintln!("{path}: {error}");
            return ExitCode::FAILURE;
        }
    };
    let replay = match replay(&text) {
        Ok(replay) => replay,
        Err(error) => {
            eprintln!("{path}: {error}");
            return ExitCode::FAILURE;
        }
    };
    println!(
        "{} images in {:.1} s ({:.0} per second)",
        replay.frames,
        replay.duration,
        replay.frames as f64 / replay.duration.max(0.001),
    );
    println!("\nInstructions");
    for (time, hint) in &replay.hints {
        println!("  {time:6.1} s  {hint:?}");
    }
    println!("\nMarks");
    for (time, result) in &replay.marks {
        println!("  {time:6.1} s  {result:?}");
    }
    from_depth(&path, &replay);
    let room = match replay.scan.result(ceiling) {
        Ok(room) => room,
        Err(error) => {
            println!("\nNo room: {error}");
            return ExitCode::SUCCESS;
        }
    };
    let uncertainty = OutlineUncertainty {
        corner_m: room.corner_uncertainty,
        scale: room.scale_uncertainty,
    };
    for (title, corners) in [
        ("Room as marked", room.corners.clone()),
        ("Straightened", room.clone().straightened().corners),
    ] {
        println!("\n{title}");
        match measure_outline(&corners, uncertainty) {
            Ok(measured) => {
                for (i, wall) in measured.walls.iter().enumerate() {
                    println!(
                        "  Wall {}: {:6.1} cm +- {:.1}",
                        i + 1,
                        wall.value * 100.0,
                        wall.uncertainty * 100.0
                    );
                }
                println!(
                    "  Floor: {:.2} m2 +- {:.2}",
                    measured.area.value, measured.area.uncertainty
                );
            }
            Err(error) => println!("  {error}"),
        }
    }
    println!(
        "\nCeiling: {:.1} cm +- {:.1}",
        room.ceiling_height * 100.0,
        room.ceiling_uncertainty * 100.0
    );
    ExitCode::SUCCESS
}

fn from_depth(path: &str, replay: &Replay) {
    let path = Path::new(path).with_extension("depth");
    let images = match File::open(&path).and_then(|f| DepthReader::new(BufReader::new(f))) {
        Ok(images) => images,
        Err(error) if error.kind() == ErrorKind::NotFound => return,
        Err(error) => {
            eprintln!("{}: {error}", path.display());
            return;
        }
    };
    println!("\nFrom depth");
    let Some(around) = replay.scan.surroundings() else {
        println!("  The floor was never found.");
        return;
    };
    let mut map = Pieces::new();
    let mut breaks = replay.breaks.iter().peekable();
    let mut count = 0;
    let mut start = None;
    for image in images {
        match image {
            Ok(image) => {
                while let Some((time, why)) = breaks.next_if(|(time, _)| *time <= image.seconds) {
                    println!("  {why:?} at {:.1} s", time - start.unwrap_or(*time));
                    map.start_piece(*why);
                }
                map.add(&image.image());
                count += 1;
                let time = image.seconds - *start.get_or_insert(image.seconds);
                if count % 50 == 0 {
                    println!(
                        "  {time:5.1} s, {count} images: {}",
                        describe(&map, &around)
                    );
                }
            }
            Err(error) => {
                println!("  Stopped at image {count}: {error}");
                break;
            }
        }
    }
    println!("  {count} images, {} points", map.len());
    println!("  Upright surfaces: {}", around.walls.len());
    println!("  {}", describe(&map, &around));
    if let Ok(path) = std::env::var("FROM_ABOVE") {
        let points: Vec<_> = map
            .from_above(around.floor)
            .iter()
            .map(|p| format!("{:.3} {:.3}", p.x, p.y))
            .collect();
        if let Err(error) = std::fs::write(&path, points.join("\n")) {
            eprintln!("{path}: {error}");
        }
    }
    if let Ok(found) = map.find_room(&around) {
        let corners: Vec<_> = found
            .corners
            .iter()
            .map(|c| format!("[{:.3},{:.3}]", c.x, c.y))
            .collect();
        println!("  Corners in the phone's world: [{}]", corners.join(","));
    }
}

fn describe(map: &Pieces, around: &Surroundings) -> String {
    match map.find_room(around) {
        Ok(found) => {
            let count = found.corners.len();
            let walls: Vec<_> = (0..count)
                .map(|i| {
                    let length = found.corners[i].distance(found.corners[(i + 1) % count]);
                    let wall = found.walls[i];
                    let guess = if wall.is_weak() { " guessed" } else { "" };
                    format!(
                        "{:.0} cm ({:.0}% seen{guess})",
                        length * 100.0,
                        wall.seen * 100.0
                    )
                })
                .collect();
            let ceiling = found
                .ceiling
                .map_or("not seen".to_owned(), |c| format!("{:.0} cm", c * 100.0));
            format!("{}, ceiling {ceiling}", walls.join(", "))
        }
        Err(error) => error.to_string(),
    }
}
