use std::fmt;

use reconstruct::{Break, Continuity};
use serde::{Deserialize, Serialize};

use crate::{
    frame::{Frame, Tracking},
    scan::{Hint, Marked, Refusal, TapScan},
};

/// Written first, so old recordings can be recognised.
const HEADER: &str = "{\"roomtwin_scan\":1}";

/// Something that happened during a scan.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Event {
    /// The phone reported a camera image. Its position, never the image.
    Frame(Frame),
    /// The user marked something.
    Mark,
    /// The user took the last mark back.
    Undo,
}

/// Writes one JSON value per line.
#[derive(Debug)]
pub(crate) struct Recorder {
    text: String,
}

impl Default for Recorder {
    fn default() -> Self {
        Self {
            text: format!("{HEADER}\n"),
        }
    }
}

impl Recorder {
    pub(crate) fn add(&mut self, event: &Event) {
        // Numbers that are not finite become null, which replay reports.
        if let Ok(line) = serde_json::to_string(event) {
            self.text.push_str(&line);
            self.text.push('\n');
        }
    }

    pub(crate) fn take(&mut self) -> String {
        std::mem::take(&mut self.text)
    }
}

/// Why a recording cannot be replayed.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum RecordingError {
    /// It does not start like a recording of this version.
    NotARecording,
    /// A line in the middle is damaged.
    BadLine {
        /// Counted from 1.
        line: usize,
        /// What the reader said.
        reason: String,
    },
}

impl fmt::Display for RecordingError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::NotARecording => write!(f, "this is not a RoomTwin scan recording"),
            Self::BadLine { line, reason } => write!(f, "line {line} is damaged: {reason}"),
        }
    }
}

impl std::error::Error for RecordingError {}

/// A scan that was run again from its recording.
#[derive(Debug)]
pub struct Replay {
    /// The scan in its final state.
    pub scan: TapScan,
    /// Number of camera images.
    pub frames: usize,
    /// Seconds from the first image to the last.
    pub duration: f64,
    /// Every new instruction and when it appeared.
    pub hints: Vec<(f64, Hint)>,
    /// Every mark, when it happened, and what came of it.
    pub marks: Vec<(f64, Result<Marked, Refusal>)>,
    /// When the phone lost its place, on the clock of the recording.
    pub breaks: Vec<(f64, Break)>,
}

/// Runs a recorded scan again. A half-written last line, from an app that was
/// stopped, is ignored.
pub fn replay(recording: &str) -> Result<Replay, RecordingError> {
    let mut lines = recording.lines().enumerate();
    if lines.next().map(|(_, line)| line.trim()) != Some(HEADER) {
        return Err(RecordingError::NotARecording);
    }
    let complete = recording.ends_with('\n');
    let last = recording.lines().count() - 1;
    let mut replay = Replay {
        scan: TapScan::new(false),
        frames: 0,
        duration: 0.0,
        hints: Vec::new(),
        marks: Vec::new(),
        breaks: Vec::new(),
    };
    let mut continuity = Continuity::default();
    let mut start = None;
    let mut now = 0.0;
    for (index, line) in lines {
        let event = match serde_json::from_str::<Event>(line) {
            Ok(event) => event,
            Err(_) if index == last && !complete => break,
            Err(error) => {
                return Err(RecordingError::BadLine {
                    line: index + 1,
                    reason: error.to_string(),
                });
            }
        };
        match event {
            Event::Frame(frame) => {
                now = frame.time - *start.get_or_insert(frame.time);
                let camera = (frame.tracking == Tracking::Good)
                    .then_some((frame.camera.position, frame.camera.rotation));
                if let Some(why) = continuity.follow(frame.time, camera) {
                    replay.breaks.push((frame.time, why));
                }
                let view = replay.scan.on_frame(&frame);
                replay.frames += 1;
                replay.duration = now;
                if replay.hints.last().map(|h| h.1) != Some(view.hint) {
                    replay.hints.push((now, view.hint));
                }
            }
            Event::Mark => {
                let result = replay.scan.mark();
                replay.marks.push((now, result));
            }
            Event::Undo => {
                replay.scan.undo();
            }
        }
    }
    Ok(replay)
}
