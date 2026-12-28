# 0015: Files, and using the app without dragging

Status: accepted, 2026-12-28.

## Files

| File | How it is made |
|---|---|
| PDF plan | `lib/src/export/pdf.dart`, our own small writer |
| Picture of the plan | The same drawing as PNG, 2400 dots on the long side |
| 3D model | `engine/export`, a GLB file in metres, one named node per item |
| Picture of the 3D view | Read back from the renderer, as shown |

- **One drawing.** The painter of the plan on screen also draws the paper. The PDF writer is a `Canvas` that knows only what plans need. Anything else is an error, never a gap.
- **Exact.** Walls are vector lines. The scale is the largest usual one that fits A4 (Letter for inches), upright or sideways. The page asks printers not to change its size, and a scale bar shows whether they did.
- **Text is a picture**, at 360 dots an inch. PDF does not join Arabic letters, and the packages that do are small and little used. The price: text in the PDF cannot be searched, copied or read by a screen reader. The list in the app has the same numbers as text.
- Every size keeps its margin, and every item its answer and warnings. Files always use light colours.
- `flutter_file_dialog` opens the save window of the phone and `share_plus` the share sheet. Neither needs a permission, and nothing leaves the app unless the user picks a place.

## Without dragging

WCAG 2.2, 2.5.7 asks for another way wherever something is dragged.

- **Furniture**: "Move" shows four arrows. One press is 5 cm (2 inches) and still clicks onto walls. In 3D, left is what the viewer sees as left. It also works from the list, with a screen reader.
- **3D view**: buttons turn it and come closer.
- **Corners**: typing wall lengths already did this.

## Wide screens

When the screen is wider than high, the panel stands beside the plan. Below it, a phone held sideways showed a room 14 pixels high.

## Speed test

`app/integration_test/speed_test.dart` installs beside the app under its own name, so it never sees the user's rooms. It shows its results on screen, because some phones refuse a cable.
