# 0003: How uncertainty decides a fit

Status: proposed, 2026-12-25

## The problem

The specification targets 3% wall error for a scan and 1% once calibrated. On a 4 m wall that is ±12 cm and ±4 cm. Desk and wardrobe decisions often turn on less than that. If we are honest, many uncalibrated scans will answer "Tight".

## Decisions

1. **Fit rule.** Let *margin* be free space minus item size, and *u* its combined uncertainty.
   - margin > u: **Fits**
   - margin < -u: **Doesn't fit**
   - otherwise: **Tight**. This includes small negative margins, because the item may still fit.
2. **Combining.** Independent errors add as the root of the sum of squares. Errors that share a cause, such as scan scale, add directly.
3. **Calibration fixes scale, not everything.** Uniform scaling removes scale error. It does not fix a corner tapped 2 cm off. Uncertainty therefore has a scale part, which calibration reduces, and a corner part, which it does not.
4. **Any wall can be measured by hand.** Beyond the single calibration wall, the user can type the length of any wall. A "Tight" result names the one measurement that would settle it.
5. **Typed values are not exact.** They default to ±0.5 cm. Design assumption.
6. **Display.** A length is never shown finer than its uncertainty supports. No "418.5 cm, ±2 cm".

## Consequence

The app asks for a tape measurement when it matters, instead of leaving calibration as an option people skip.
