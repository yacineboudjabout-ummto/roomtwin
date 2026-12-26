# Light, checked

2026-12-26. Not yet seen on a real phone.

![A bedroom in Algiers through 26 December](through-a-day.png)

From the emulator, with the window facing south: before a place is set, 9:05, 12:50, 16:50 and 23:00. The sun comes from the south-east in the morning and falls on the west side, and from the south-west in the evening and falls on the east wall. At night a floor lamp and a purple strip behind the monitor shine.

| What | Result | Checked against |
|---|---|---|
| Sun position | within 0.03 degrees | 37 positions from NREL's own program, and the example in its report |
| Sunrise and sunset | within 2 minutes, or 0.15 degrees where the sun skims the horizon | 24 days of US Naval Observatory tables |
| Light of a lamp | 155 of 255, expected 161 | 1000 lumens, 1 m above a grey floor |
| One slider step | 0.07 ms to calculate, on this computer | limit 50 ms, without drawing |
| Glare hours | right in 7 simple rooms | worked out by hand |

285 app tests pass, and the whole-app test on the emulator.

## Not shown

- Speed with sun, lamps and shadows on a phone.
- The compass on a phone. It has never run on one.
- Whether a real room looks the same at the same hour.
