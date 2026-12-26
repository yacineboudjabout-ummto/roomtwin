//! Bridge between Dart and the engine. Holds no geometry of its own.

#[cfg(target_os = "android")]
mod android;
pub mod api;
mod depth;
mod frb_generated;
