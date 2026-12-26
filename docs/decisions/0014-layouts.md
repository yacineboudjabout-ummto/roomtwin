# 0014: Suggested layouts

Status: accepted, 2026-12-26.

## Rules that are never broken

No overlap, everything inside the room, doors open fully, tall furniture stays away from windows, locked things stay, and a way at least 55 cm wide leads from the door to everything people use.

- The search checks quick shapes that are never smaller than the real ones. At the end, `check_fit` (decision 0008) checks every item again. A layout that fails is not shown.
- Screens on a desk may stand in front of a window. Plants and lamps need no way to them.
- Without a door in the plan, everything must be reachable from the most open place.
- When something cannot be placed, the app names the item and the rule that failed most often. That is what the search met, not a proof.

## How it searches

- A desk moves with its chair, screen and what stands on it. Tables keep their chairs, sofas their coffee table and rug. A group with something locked in it stays.
- Simulated annealing: 3 rounds of 4 searches with 900 steps each, on 4 threads. The same seed gives the same layouts. "Try others" uses the next seed.
- Beds, cupboards and shelves always have a wall behind them. At the end, things almost at a wall are pushed against it.
- Each round looks for something else: balance, then work (or a tidy look without a desk), then room to move. It loses points for being like an earlier layout. Two layouts count as different only if the bed or the desk, or whatever is largest, moved at least 80 cm. A full room may give fewer than three.

## Scores

Every number and its source is in `engine/layout/src/config.rs`. With a source:

| What | Value | Source |
|---|---|---|
| Comfortable way | 91.5 cm | 2010 ADA Standards, 403.5.1 |
| Eyes to screen | 50 to 100 cm | OSHA eTool, Computer Workstations, Monitors |
| Light from the side of the screen | 90 degrees is best | OSHA eTool, Workstation Environment |
| Space for the chair | 91 cm | Planning guides of furniture shops. No standard was found |

The rest are design assumptions, including the weights and the 55 cm of the narrowest way.

- **Airflow** compares the ways between openings with those in the empty room. The app calls it an estimate. Radiators and vents are not in the room model, so they do not count.
- **Glare** is averaged over four clear days that stand for a year. It needs the place and direction of the room. Without them the app says it is not counted.
- Reasons come from measured differences, worst losses included. Numbers are rounded to what is known: ways to 5 cm, glare to 15 minutes. A change that rounding hides is not told.
- Items that fit only within the measuring error are named: "measure before you move".

## Kept layouts

The first layout of a room is what stands in it. Others are copies the user kept. Their scores are worked out again when shown, because the room may have changed, so the score columns in the database stay empty. No new schema version was needed.
