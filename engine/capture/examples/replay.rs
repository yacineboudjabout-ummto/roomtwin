//! Runs a recorded scan again and prints what happened.
//!
//! `cargo run -p capture --example replay -- scan.jsonl [ceiling height in cm]`

use std::process::ExitCode;

use capture::{replay, straighten};
use geometry::{OutlineUncertainty, measure_outline};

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
        ("Straightened", straighten(&room.corners)),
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
