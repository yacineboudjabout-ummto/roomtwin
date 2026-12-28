//! Called by `DepthLink.kt` in `packages/room_scanner`. Names and arguments must
//! match it.

use std::slice;

use glam::{DQuat, DVec2, DVec3};
use jni_sys::{JNIEnv, jboolean, jdouble, jint, jlong, jobject};
use reconstruct::DepthImage;

use crate::depth::{follow, push, unpadded};

/// The memory behind a direct `ByteBuffer`.
///
/// # Safety
/// `env` and `buffer` come from the JVM, and the buffer outlives the result.
unsafe fn bytes<'a>(env: *mut JNIEnv, buffer: jobject) -> Option<&'a [u8]> {
    // SAFETY: both functions exist since JNI 1.4 and accept any object. They
    // return null or -1 for anything but a direct buffer.
    let (start, length) = unsafe {
        let functions = &(**env).v1_4;
        (
            (functions.GetDirectBufferAddress)(env, buffer),
            (functions.GetDirectBufferCapacity)(env, buffer),
        )
    };
    if start.is_null() {
        return None;
    }
    let length = usize::try_from(length).ok()?;
    // SAFETY: the JVM guarantees `length` readable bytes at `start`.
    Some(unsafe { slice::from_raw_parts(start.cast(), length) })
}

/// Takes in where the camera is, with every camera image.
#[unsafe(no_mangle)]
#[allow(clippy::too_many_arguments)]
pub extern "system" fn Java_dev_roomtwin_scanner_DepthLink_follow(
    _env: *mut JNIEnv,
    _class: jobject,
    scan: jlong,
    seconds: jdouble,
    is_tracking: jboolean,
    x: jdouble,
    y: jdouble,
    z: jdouble,
    qx: jdouble,
    qy: jdouble,
    qz: jdouble,
    qw: jdouble,
) {
    let camera = (DVec3::new(x, y, z), DQuat::from_xyzw(qx, qy, qz, qw));
    follow(scan, seconds, is_tracking.then_some(camera));
}

/// Takes one depth image. False when the scan has ended or the image is damaged.
#[unsafe(no_mangle)]
#[allow(clippy::too_many_arguments)]
pub extern "system" fn Java_dev_roomtwin_scanner_DepthLink_push(
    env: *mut JNIEnv,
    _class: jobject,
    scan: jlong,
    seconds: jdouble,
    depth: jobject,
    depth_stride: jint,
    confidence: jobject,
    confidence_stride: jint,
    width: jint,
    height: jint,
    focal_x: jdouble,
    focal_y: jdouble,
    centre_x: jdouble,
    centre_y: jdouble,
    x: jdouble,
    y: jdouble,
    z: jdouble,
    qx: jdouble,
    qy: jdouble,
    qz: jdouble,
    qw: jdouble,
) -> jboolean {
    let pushed = || {
        let size = |n: jint| usize::try_from(n).ok();
        let (width, height) = (size(width)?, size(height)?);
        // SAFETY: Kotlin keeps both images open until this returns.
        let (depth, confidence) = unsafe { (bytes(env, depth)?, bytes(env, confidence)?) };
        let depth_mm: Vec<_> = unpadded::<2>(depth, width, height, size(depth_stride)?)?
            .into_iter()
            .map(u16::from_le_bytes)
            .collect();
        let confidence: Vec<_> =
            unpadded::<1>(confidence, width, height, size(confidence_stride)?)?
                .into_iter()
                .flatten()
                .collect();
        let image = DepthImage {
            width,
            height,
            depth_mm: &depth_mm,
            confidence: &confidence,
            focal: DVec2::new(focal_x, focal_y),
            centre: DVec2::new(centre_x, centre_y),
            position: DVec3::new(x, y, z),
            rotation: DQuat::from_xyzw(qx, qy, qz, qw),
        };
        Some(push(scan, seconds, &image))
    };
    pushed().unwrap_or(false)
}
