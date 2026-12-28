//! Where depth images arrive. They come straight from the camera thread and
//! never pass through Dart, which would have to copy them.

use std::{
    collections::BTreeMap,
    fs::File,
    io::BufWriter,
    sync::{
        Arc, Mutex, MutexGuard, PoisonError,
        atomic::{AtomicI64, Ordering},
    },
};

use glam::{DQuat, DVec3};
use reconstruct::{Continuity, DepthImage, DepthWriter, Pieces};

/// A camera that has not moved shows nothing new.
const MOVED_M: f64 = 0.02;
const TURNED: f64 = 0.03;

/// Images closer together than this are skipped, in seconds. Saves heat.
const PAUSE_S: f64 = 0.08;

/// The depth part of one scan.
pub(crate) struct DepthStore {
    pub(crate) seen: Pieces,
    pub(crate) images: u32,
    continuity: Continuity,
    recording: Option<DepthWriter<BufWriter<File>>>,
    /// Why the recording ended early.
    pub(crate) recording_problem: Option<String>,
    last: Option<(f64, DVec3, DQuat)>,
}

impl DepthStore {
    pub(crate) fn new(recording: Option<&str>) -> Self {
        let mut store = Self {
            seen: Pieces::new(),
            images: 0,
            continuity: Continuity::default(),
            recording: None,
            recording_problem: None,
            last: None,
        };
        if let Some(path) = recording {
            match File::create(path).and_then(|f| DepthWriter::new(BufWriter::new(f))) {
                Ok(writer) => store.recording = Some(writer),
                Err(error) => store.recording_problem = Some(format!("{path}: {error}")),
            }
        }
        store
    }

    /// Takes in where the camera is, with every camera image. None without
    /// tracking.
    pub(crate) fn follow(&mut self, seconds: f64, camera: Option<(DVec3, DQuat)>) {
        if let Some(why) = self.continuity.follow(seconds, camera) {
            self.seen.start_piece(why);
        }
    }

    pub(crate) fn add(&mut self, seconds: f64, image: &DepthImage<'_>) {
        if let Some((time, position, rotation)) = self.last {
            let still = position.distance(image.position) < MOVED_M
                && rotation.angle_between(image.rotation) < TURNED;
            if still || seconds - time < PAUSE_S {
                return;
            }
        }
        if !image.confidence.iter().any(|c| *c > 0) {
            // Depth from motion starts with empty images.
            return;
        }
        self.last = Some((seconds, image.position, image.rotation));
        self.images += 1;
        self.seen.add(image);
        if let Some(recording) = &mut self.recording
            && let Err(error) = recording.write(seconds, image)
        {
            // The scan goes on without.
            self.recording = None;
            self.recording_problem = Some(error.to_string());
        }
    }

    /// Puts the recording on disk.
    pub(crate) fn save(&mut self) {
        if let Some(recording) = &mut self.recording
            && let Err(error) = recording.flush()
        {
            self.recording = None;
            self.recording_problem = Some(error.to_string());
        }
    }
}

static STORES: Mutex<BTreeMap<i64, Arc<Mutex<DepthStore>>>> = Mutex::new(BTreeMap::new());
static NEXT: AtomicI64 = AtomicI64::new(1);

/// A panic elsewhere must not stop the camera; the data is still sound.
pub(crate) fn lock<T>(mutex: &Mutex<T>) -> MutexGuard<'_, T> {
    mutex.lock().unwrap_or_else(PoisonError::into_inner)
}

/// Makes a store known under a new number.
pub(crate) fn open(store: DepthStore) -> (i64, Arc<Mutex<DepthStore>>) {
    let id = NEXT.fetch_add(1, Ordering::Relaxed);
    let store = Arc::new(Mutex::new(store));
    lock(&STORES).insert(id, Arc::clone(&store));
    (id, store)
}

pub(crate) fn close(id: i64) {
    lock(&STORES).remove(&id);
}

/// Hands an image to the scan with this number. False when it has ended.
#[cfg_attr(not(any(target_os = "android", test)), allow(dead_code))]
pub(crate) fn push(id: i64, seconds: f64, image: &DepthImage<'_>) -> bool {
    let store = lock(&STORES).get(&id).cloned();
    store
        .map(|store| lock(&store).add(seconds, image))
        .is_some()
}

/// Tells the scan with this number where the camera is.
#[cfg_attr(not(any(target_os = "android", test)), allow(dead_code))]
pub(crate) fn follow(id: i64, seconds: f64, camera: Option<(DVec3, DQuat)>) {
    let store = lock(&STORES).get(&id).cloned();
    if let Some(store) = store {
        lock(&store).follow(seconds, camera);
    }
}

/// Copies one plane of a camera image, whose rows may have unused bytes at the
/// end. None when the numbers do not match the data.
#[cfg_attr(not(any(target_os = "android", test)), allow(dead_code))]
pub(crate) fn unpadded<const BYTES: usize>(
    data: &[u8],
    width: usize,
    height: usize,
    row_stride: usize,
) -> Option<Vec<[u8; BYTES]>> {
    let row = width.checked_mul(BYTES)?;
    if width == 0 || height == 0 || row_stride < row {
        return None;
    }
    let needed = row_stride.checked_mul(height - 1)?.checked_add(row)?;
    if data.len() < needed {
        return None;
    }
    Some(
        data.chunks(row_stride)
            .take(height)
            .flat_map(|line| line[..row].as_chunks::<BYTES>().0)
            .copied()
            .collect(),
    )
}

#[cfg(test)]
mod tests {
    use glam::DVec2;

    use super::*;

    fn image(x: f64) -> DepthImage<'static> {
        DepthImage {
            width: 2,
            height: 1,
            depth_mm: &[1000, 1000],
            confidence: &[255, 255],
            focal: DVec2::splat(10.0),
            centre: DVec2::ONE,
            position: DVec3::new(x, 0.0, 0.0),
            rotation: DQuat::IDENTITY,
        }
    }

    #[test]
    fn images_reach_their_scan_until_it_ends() {
        let (id, store) = open(DepthStore::new(None));
        assert!(push(id, 0.0, &image(0.0)));
        assert!(push(id, 1.0, &image(1.0)));
        assert_eq!(lock(&store).images, 2);
        close(id);
        assert!(!push(id, 2.0, &image(2.0)));
    }

    #[test]
    fn a_camera_that_stands_still_adds_nothing() {
        let mut store = DepthStore::new(None);
        store.add(0.0, &image(0.0));
        store.add(1.0, &image(0.001));
        store.add(1.01, &image(0.5));
        store.add(1.02, &image(0.9));
        assert_eq!(store.images, 2);
    }

    #[test]
    fn a_jump_starts_a_new_piece() {
        let (id, store) = open(DepthStore::new(None));
        let camera = |x: f64| Some((DVec3::new(x, 0.0, 0.0), DQuat::IDENTITY));
        for i in 0..10 {
            let time = f64::from(i) / 30.0;
            follow(id, time, camera(0.0));
        }
        push(id, 0.3, &image(0.0));
        assert_eq!(lock(&store).seen.pieces(), 1);
        follow(id, 0.34, camera(0.01));
        push(id, 0.4, &image(0.05));
        assert_eq!(lock(&store).seen.pieces(), 1);
        follow(id, 0.37, camera(0.4));
        push(id, 0.5, &image(0.4));
        assert_eq!(lock(&store).seen.pieces(), 2);
        close(id);
        follow(id, 0.4, None);
    }

    #[test]
    fn an_empty_image_is_not_counted_and_does_not_block_the_next() {
        let mut store = DepthStore::new(None);
        let empty = DepthImage {
            confidence: &[0, 0],
            ..image(0.0)
        };
        store.add(0.0, &empty);
        assert_eq!(store.images, 0);
        store.add(0.01, &image(0.0));
        assert_eq!(store.images, 1);
    }

    #[test]
    fn a_recording_that_cannot_be_written_says_why() {
        let store = DepthStore::new(Some("/no/such/folder/x.depth"));
        assert!(
            store
                .recording_problem
                .is_some_and(|p| p.contains("folder"))
        );
    }

    #[test]
    fn padding_is_removed_and_wrong_sizes_are_refused() {
        let data = [1, 2, 3, 4, 9, 9, 5, 6, 7, 8];
        assert_eq!(
            unpadded::<2>(&data, 2, 2, 6),
            Some(vec![[1, 2], [3, 4], [5, 6], [7, 8]])
        );
        assert_eq!(unpadded::<2>(&data, 2, 3, 6), None);
        assert_eq!(unpadded::<2>(&data, 4, 1, 6), None);
        assert_eq!(unpadded::<1>(&data, 0, 1, 6), None);
    }
}
