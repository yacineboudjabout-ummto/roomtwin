# Renderer spike (throwaway)

A lit cube with a sun slider, made to choose a renderer. It is not product code. The decision is in `docs/decisions/0001-renderer.md`.

## Test it on a phone

1. Turn on USB debugging and connect the phone.
2. From this folder, run `flutter run --profile`.
3. Read the frame interval and GPU time on screen, with one cube.
4. Tap **15 boxes, 4 lamps**, wait 10 seconds, and read them again.
5. Drag the slider. The shadow should follow without lag.
6. Tap **Add hidden wall**. A new shadow should fall from a wall you cannot see.

A frame interval of 16.7 ms is 60 fps. 33.3 ms is 30 fps, the lowest we accept.
