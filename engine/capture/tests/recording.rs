//! A recorded scan must give the same room again, on any computer.

mod common;

use capture::{Hint, Marked, RecordingError, TapScan, replay};
use common::*;

const RECTANGLE: [(f64, f64); 4] = [(-1.0, -2.0), (3.2, -2.0), (3.2, 1.1), (-1.0, 1.1)];

fn recorded() -> (Phone, String) {
    let mut phone = Phone::new();
    phone.scan = TapScan::new(true);
    phone.shake = 0.004;
    phone.walk(&RECTANGLE, 2.5);
    let text = phone.scan.take_recording();
    (phone, text)
}

#[test]
fn replaying_gives_exactly_the_same_room() {
    let (phone, text) = recorded();
    let again = replay(&text).unwrap();
    assert_eq!(again.scan.result(None), phone.scan.result(None));
    assert_eq!(again.frames, 15 * 6);
    assert!((again.duration - 89.0 / 30.0).abs() < 1e-9);
    assert_eq!(again.marks.len(), 6);
    assert_eq!(again.marks[4].1, Ok(Marked::Closed));
    assert_eq!(again.hints.last().map(|h| h.1), Some(Hint::MarkCeiling));
}

#[test]
fn refused_marks_and_undo_are_replayed_too() {
    let mut phone = Phone::new();
    phone.scan = TapScan::new(true);
    assert!(phone.scan.mark().is_err());
    phone.mark_corner(RECTANGLE[0], (1.0, -0.5));
    phone.mark_corner(RECTANGLE[1], (1.0, -0.5));
    phone.scan.undo();
    let again = replay(&phone.scan.take_recording()).unwrap();
    assert!(again.marks[0].1.is_err());
    assert_eq!(again.scan.corner_count(), 1);
}

#[test]
fn an_app_that_was_stopped_leaves_a_usable_recording() {
    let (_, text) = recorded();
    let cut = &text[..text.len() - 40];
    assert!(replay(cut).is_ok());
}

#[test]
fn damage_in_the_middle_is_reported_with_its_line() {
    let (_, text) = recorded();
    let mut lines: Vec<_> = text.lines().collect();
    lines[7] = "{\"frame\":oops}";
    let damaged = lines.join("\n") + "\n";
    assert!(matches!(
        replay(&damaged),
        Err(RecordingError::BadLine { line: 8, .. })
    ));
}

#[test]
fn other_files_are_recognised() {
    assert!(matches!(
        replay("hello\n"),
        Err(RecordingError::NotARecording)
    ));
    assert!(matches!(replay(""), Err(RecordingError::NotARecording)));
}

#[test]
fn nothing_is_kept_unless_asked_for() {
    let mut phone = Phone::new();
    phone.walk(&RECTANGLE, 2.5);
    assert!(phone.scan.take_recording().is_empty());
}

#[test]
fn a_recording_can_be_taken_in_pieces() {
    let mut phone = Phone::new();
    phone.scan = TapScan::new(true);
    phone.mark_corner(RECTANGLE[0], (1.0, -0.5));
    let mut text = phone.scan.take_recording();
    phone.mark_corner(RECTANGLE[1], (1.0, -0.5));
    text += &phone.scan.take_recording();
    assert_eq!(replay(&text).unwrap().scan.corner_count(), 2);
}
