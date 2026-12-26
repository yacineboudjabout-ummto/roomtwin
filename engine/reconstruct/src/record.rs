//! Depth images in a file, for running a scan again on a computer. They show
//! distances only, never what anything looks like.

use std::io::{self, Read, Write};

use glam::{DQuat, DVec2, DVec3};

use crate::map::DepthImage;

const MAGIC: &[u8; 8] = b"RTDEPTH1";

/// Larger images are a sign of a damaged file.
const MAX_SIDE: u32 = 2048;

/// A depth image read back from a file.
#[derive(Debug, Clone, PartialEq)]
pub struct RecordedImage {
    /// On the same clock as the rest of the scan, in seconds.
    pub seconds: f64,
    width: usize,
    height: usize,
    depth_mm: Vec<u16>,
    confidence: Vec<u8>,
    /// Focal lengths, centre, position and rotation.
    lens: [f64; 11],
}

impl RecordedImage {
    /// For [`crate::DepthMap::add`].
    pub fn image(&self) -> DepthImage<'_> {
        let [fx, fy, cx, cy, x, y, z, qx, qy, qz, qw] = self.lens;
        DepthImage {
            width: self.width,
            height: self.height,
            depth_mm: &self.depth_mm,
            confidence: &self.confidence,
            focal: DVec2::new(fx, fy),
            centre: DVec2::new(cx, cy),
            position: DVec3::new(x, y, z),
            rotation: DQuat::from_xyzw(qx, qy, qz, qw),
        }
    }
}

/// Appends depth images to a file.
#[derive(Debug)]
pub struct DepthWriter<W: Write> {
    to: W,
}

impl<W: Write> DepthWriter<W> {
    /// Starts a new recording.
    pub fn new(mut to: W) -> io::Result<Self> {
        to.write_all(MAGIC)?;
        Ok(Self { to })
    }

    /// Adds one image.
    pub fn write(&mut self, seconds: f64, image: &DepthImage<'_>) -> io::Result<()> {
        let mut bytes = Vec::with_capacity(104 + image.depth_mm.len() * 3);
        bytes.extend((image.width as u32).to_le_bytes());
        bytes.extend((image.height as u32).to_le_bytes());
        let (p, q) = (image.position, image.rotation);
        for value in [
            seconds,
            image.focal.x,
            image.focal.y,
            image.centre.x,
            image.centre.y,
            p.x,
            p.y,
            p.z,
            q.x,
            q.y,
            q.z,
            q.w,
        ] {
            bytes.extend(value.to_le_bytes());
        }
        bytes.extend(image.depth_mm.iter().flat_map(|d| d.to_le_bytes()));
        bytes.extend(image.confidence);
        self.to.write_all(&bytes)
    }

    /// The file, with everything written so far.
    pub fn into_inner(self) -> W {
        self.to
    }

    /// Makes sure everything is on its way to the disk.
    pub fn flush(&mut self) -> io::Result<()> {
        self.to.flush()
    }
}

/// Reads depth images one by one. A half-written last image, from an app that
/// was stopped, ends the recording.
#[derive(Debug)]
pub struct DepthReader<R: Read> {
    from: R,
}

impl<R: Read> DepthReader<R> {
    /// Fails when this is not a depth recording.
    pub fn new(mut from: R) -> io::Result<Self> {
        let mut magic = [0; 8];
        from.read_exact(&mut magic)?;
        if &magic != MAGIC {
            let what = "this is not a RoomTwin depth recording";
            return Err(io::Error::new(io::ErrorKind::InvalidData, what));
        }
        Ok(Self { from })
    }

    fn read_one(&mut self) -> io::Result<RecordedImage> {
        let mut side = || {
            let mut bytes = [0; 4];
            self.from.read_exact(&mut bytes)?;
            match u32::from_le_bytes(bytes) {
                side @ 1..=MAX_SIDE => Ok(side as usize),
                side => Err(io::Error::new(
                    io::ErrorKind::InvalidData,
                    format!("an image cannot have a side of {side} pixels"),
                )),
            }
        };
        let (width, height) = (side()?, side()?);
        let mut numbers = [0.0; 12];
        for number in &mut numbers {
            let mut bytes = [0; 8];
            self.from.read_exact(&mut bytes)?;
            *number = f64::from_le_bytes(bytes);
        }
        let mut depth = vec![0; width * height * 2];
        self.from.read_exact(&mut depth)?;
        let mut confidence = vec![0; width * height];
        self.from.read_exact(&mut confidence)?;
        let mut lens = [0.0; 11];
        lens.copy_from_slice(&numbers[1..]);
        Ok(RecordedImage {
            seconds: numbers[0],
            width,
            height,
            depth_mm: depth
                .as_chunks::<2>()
                .0
                .iter()
                .map(|bytes| u16::from_le_bytes(*bytes))
                .collect(),
            confidence,
            lens,
        })
    }
}

impl<R: Read> Iterator for DepthReader<R> {
    type Item = io::Result<RecordedImage>;

    fn next(&mut self) -> Option<Self::Item> {
        match self.read_one() {
            Err(error) if error.kind() == io::ErrorKind::UnexpectedEof => None,
            other => Some(other),
        }
    }
}
