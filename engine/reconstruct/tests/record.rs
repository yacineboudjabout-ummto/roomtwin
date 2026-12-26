//! Depth recordings must come back exactly.
#![allow(clippy::unwrap_used)]

use glam::{DQuat, DVec2, DVec3};
use reconstruct::{DepthImage, DepthReader, DepthWriter};

fn recording() -> Vec<u8> {
    let depth: Vec<u16> = (0..12).map(|i| i * 401).collect();
    let mut writer = DepthWriter::new(Vec::new()).unwrap();
    for i in 0..3 {
        let image = DepthImage {
            width: 4,
            height: 3,
            depth_mm: &depth,
            confidence: &[7; 12],
            focal: DVec2::new(100.5, 101.25),
            centre: DVec2::new(2.0, 1.5),
            position: DVec3::new(0.1, 0.2, f64::from(i)),
            rotation: DQuat::from_rotation_y(0.3),
        };
        writer.write(f64::from(i) * 0.5, &image).unwrap();
    }
    writer.into_inner()
}

#[test]
fn images_come_back_exactly() {
    let bytes = recording();
    let images: Vec<_> = DepthReader::new(&bytes[..])
        .unwrap()
        .map(Result::unwrap)
        .collect();
    assert_eq!(images.len(), 3);
    assert_eq!(images[2].seconds, 1.0);
    let image = images[2].image();
    assert_eq!((image.width, image.height), (4, 3));
    assert_eq!(image.depth_mm[11], 4411);
    assert_eq!(image.confidence, [7; 12]);
    assert_eq!(image.position, DVec3::new(0.1, 0.2, 2.0));
    assert_eq!(image.focal, DVec2::new(100.5, 101.25));
    assert_eq!(image.rotation, DQuat::from_rotation_y(0.3));
}

#[test]
fn a_cut_off_recording_keeps_its_complete_images() {
    let bytes = recording();
    let cut = &bytes[..bytes.len() - 5];
    assert_eq!(
        DepthReader::new(cut).unwrap().map(Result::unwrap).count(),
        2
    );
}

#[test]
fn other_files_and_damage_are_reported() {
    assert!(DepthReader::new(&b"{\"roomtwin_scan\":1}"[..]).is_err());
    let mut bytes = recording();
    bytes[8] = 0xFF;
    bytes[11] = 0xFF;
    assert!(
        DepthReader::new(&bytes[..])
            .unwrap()
            .next()
            .unwrap()
            .is_err()
    );
}
