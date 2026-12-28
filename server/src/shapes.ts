// What the app may send, what Claude may answer, and what the app gets back.
import { z } from "zod";

const kinds = [
  "desk", "standingDesk", "cornerDesk", "cornerDeskRight", "table", "roundTable",
  "coffeeTable", "officeChair", "diningChair", "stool", "armchair", "sofa", "bed",
  "wardrobe", "bookcase", "wallShelf", "drawers", "tvStand", "monitor", "monitorArm",
  "pcTower", "laptop", "speaker", "rug", "floorPlant", "smallPlant", "floorLamp",
  "deskLamp", "ledStrip", "custom",
] as const;
const spots = ["window", "corner", "wall", "middle"] as const;

const language = z.enum(["en", "fr", "ar"]);
const metres = z.number().min(0).max(100);
const count = z.number().int().min(0).max(50);
const sentences = z.array(z.string().trim().min(1).max(300)).max(8);

/** Strict: a name, a place or a picture of a room is refused, not ignored. */
export const WishRequest = z.strictObject({
  language,
  wish: z.string().trim().min(1).max(500),
  room: z.strictObject({ width: metres, depth: metres, windows: count, doors: count }),
  items: z
    .array(
      z.strictObject({
        kind: z.enum(kinds),
        width: metres,
        depth: metres,
        height: metres,
        /** Where it stands now, in one word. */
        spot: z.enum(spots),
        locked: z.boolean(),
      }),
    )
    .min(1)
    .max(40),
});
export type WishRequest = z.infer<typeof WishRequest>;

export const ExplainRequest = z
  .strictObject({ language, better: sentences, worse: sentences })
  .refine((r) => r.better.length + r.worse.length > 0);
export type ExplainRequest = z.infer<typeof ExplainRequest>;

const weight = z.enum(["much_less", "less", "usual", "more", "much_more"]);

/** What Claude fills in. It has no place for a position. */
export const WishAnswer = z.object({
  weights: z.object({
    ergonomics: weight.describe("Screen distance, space for the chair, light from the side"),
    movement: weight.describe("Wide ways to walk and open floor"),
    light: weight.describe("Daylight at the desk and little glare"),
    airflow: weight.describe("A free way for air between openings"),
    appearance: weight.describe("Straight, balanced, grouped, calm to look at, cozy"),
  }),
  wishes: z.array(
    z.object({
      kind: z.enum(["stay", "at", "not_at", "near", "apart"]),
      item: z.number().int().describe("The number of the item"),
      spot: z.enum(spots).nullable().describe("Only for at and not_at, otherwise null"),
      other: z.number().int().nullable().describe("Only for near and apart, otherwise null"),
    }),
  ),
  not_possible: z
    .string()
    .nullable()
    .describe("The part of the request that these settings cannot express, or null"),
});
export type WishAnswer = z.infer<typeof WishAnswer>;

export const ExplainAnswer = z.object({ text: z.string() });

/** The numbers the layout engine takes. */
const factors = { much_less: 0.25, less: 0.5, usual: 1, more: 2, much_more: 4 } as const;
/** The layout engine takes no more. */
const mostWishes = 12;
const longestText = 600;

export type Wish = {
  kind: WishAnswer["wishes"][number]["kind"];
  item: number;
  spot?: (typeof spots)[number];
  other?: number;
};
export type Settings = {
  weights: Record<keyof WishAnswer["weights"], number>;
  wishes: Wish[];
  notPossible: string | null;
};

/** Null when the answer does not make sense for this many items. */
export function toSettings(answer: WishAnswer, items: number): Settings | null {
  const isItem = (i: number) => i >= 0 && i < items;
  const wishes: Wish[] = [];
  for (const { kind, item, spot, other } of answer.wishes) {
    if (!isItem(item)) return null;
    if (kind === "stay") {
      wishes.push({ kind, item });
    } else if (kind === "at" || kind === "not_at") {
      if (spot === null) return null;
      wishes.push({ kind, item, spot });
    } else {
      if (other === null || !isItem(other) || other === item) return null;
      wishes.push({ kind, item, other });
    }
  }
  if (wishes.length > mostWishes) return null;
  const { ergonomics, movement, light, airflow, appearance } = answer.weights;
  return {
    weights: {
      ergonomics: factors[ergonomics],
      movement: factors[movement],
      light: factors[light],
      airflow: factors[airflow],
      appearance: factors[appearance],
    },
    wishes,
    notPossible: toText(answer.not_possible ?? ""),
  };
}

/** Null when there is nothing in it, or far too much. */
export function toText(text: string): string | null {
  const trimmed = text.trim();
  return trimmed === "" || trimmed.length > longestText ? null : trimmed;
}
