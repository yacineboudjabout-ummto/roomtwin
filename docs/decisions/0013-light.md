# 0013: Sun, lamps and glare

Status: accepted, 2026-12-26.

## The sun

- `engine/sun` uses the `solar-positioning` crate, which implements NREL's algorithm. Tests compare it with the example in NREL's report, 37 positions from NREL's own program, and 24 days of US Naval Observatory sunrise tables.
- The room stores a place and the compass direction of the top of its plan. Until both are known, the 3D view shows soft light only, and says why. No sun is invented.
- The place is picked from a list of cities or typed. The app never asks for GPS. Cities bring their time zone (`timezone` package, 10 years of data). Typed places use the clock of the phone.
- The direction is set by looking straight at one wall. The compass can fill it in, corrected to true north. The user can always change it, because compasses are often wrong indoors.
- Sunlight enters only through windows. Doors and passages are closed for light.

## What the picture means

It shows how light falls and changes. **It is not a measurement of brightness**, and the app never shows lux values.

- Sun and sky follow the clear-sky formulas of the Illuminating Engineering Society. There are no clouds. The extinction of 0.21 was found in a cited paper; the sky formula (0.8 + 15.5 √sin h, in kilolux) is quoted from memory and was not checked at its source.
- Light that bounces around the room uses the average daylight factor of the Building Research Establishment, with 70% glass and 50% reflection. Also from memory.
- The camera exposure follows the light like eyes do, but not completely, so evenings stay darker than days.
- The tone mapper is Khronos PBR Neutral: it keeps colours, and only softens what is too bright.

- Direct light and light from all sides use different units in Filament. Without a factor of pi between them, sun and lamps were three times too weak. `lamp_test.dart` shows it: 1 m under 1000 lumens, a grey floor should come out at about 161 of 255, and does at 155.

## Lamps and strips

- Lamps shine from dusk to dawn, when the sun is lower than 4 degrees.
- Lamps are small lights in lumens and kelvin. Until the user changes them, they have a common brightness for their kind (design assumption).
- Filament has no light with a length. An LED strip is a glowing bar, bloom, and up to 4 small lights.
- At most 8 small lights, and only the sun casts shadows. When two checks in a row find more than 30 ms per frame, the view drops to 3 lights, half the shadow detail and no bloom.

## Glare

Checked every 5 minutes of the chosen day, for 9 spots on each screen:

- **Direct sun:** a line from the screen to the sun passes a window and no furniture.
- **Reflection:** for eyes straight in front, the screen mirrors a window, while the sun is up.

Curtains, outside buildings and trees are not known, so real glare can only be less than shown.

## Storage

Database version 4 adds the city of a room, and brightness, whiteness, colour and on/off of a lamp.
