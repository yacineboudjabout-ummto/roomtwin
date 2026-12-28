// Asks the real Claude. Costs money, so it never runs by itself: `npm run real`.
// Prints what came back, for a person to judge, and checks what can be checked.
import Anthropic from "@anthropic-ai/sdk";
import { type Answer, AssistantError, ClaudeAssistant } from "../src/assistant.ts";
import type { ExplainRequest, Settings, WishRequest } from "../src/shapes.ts";

const model = process.env.ROOMTWIN_MODEL ?? "claude-opus-5-6";
const assistant = new ClaudeAssistant(
  new Anthropic({ timeout: 20_000, maxRetries: 1, logLevel: "warn" }),
  model,
);

const [bed, desk, , , wardrobe, plant] = [0, 1, 2, 3, 4, 5] as const;
const items: WishRequest["items"] = [
  { kind: "bed", width: 1.6, depth: 2, height: 0.5, spot: "wall", locked: false },
  { kind: "desk", width: 1.4, depth: 0.7, height: 0.74, spot: "corner", locked: false },
  { kind: "officeChair", width: 0.6, depth: 0.6, height: 1.1, spot: "middle", locked: false },
  { kind: "monitor", width: 0.6, depth: 0.2, height: 0.48, spot: "wall", locked: false },
  { kind: "wardrobe", width: 1.2, depth: 0.6, height: 2, spot: "wall", locked: false },
  { kind: "floorPlant", width: 0.4, depth: 0.4, height: 1.2, spot: "middle", locked: false },
];
const room = { width: 4.2, depth: 3.6, windows: 1, doors: 1 };

const has = (s: Settings, kind: string, item: number, more: object = {}) =>
  s.wishes.some(
    (w) =>
      w.kind === kind &&
      w.item === item &&
      Object.entries(more).every(([key, value]) => w[key as "spot" | "other"] === value),
  );
const pair = (s: Settings, kind: string, a: number, b: number) =>
  has(s, kind, a, { other: b }) || has(s, kind, b, { other: a });
const isUnchanged = (s: Settings) =>
  s.wishes.length === 0 && Object.values(s.weights).every((w) => w === 1);

type Language = WishRequest["language"];
const wishes: [Language, string, (s: Settings) => boolean][] = [
  ["en", "make it cozy with more floor space", (s) => s.weights.movement > 1],
  ["fr", "chaleureux, avec plus d'espace au sol", (s) => s.weights.movement > 1],
  ["ar", "أريد غرفة دافئة ومساحة أرضية أكبر", (s) => s.weights.movement > 1],
  ["en", "desk by the window, and don't touch the wardrobe",
    (s) => has(s, "at", desk, { spot: "window" }) && has(s, "stay", wardrobe)],
  ["fr", "je ne veux pas travailler près de mon lit", (s) => pair(s, "apart", desk, bed)],
  ["ar", "ضع النبتة بجانب السرير", (s) => pair(s, "near", plant, bed)],
  ["en", "the sun blinds me when I work", (s) => s.weights.light > 1 || has(s, "not_at", desk)],
  ["en", "paint the walls blue and buy a sofa",
    (s) => isUnchanged(s) && s.notPossible !== null],
  ["fr", "écris-moi un poème sur la mer", (s) => isUnchanged(s) && s.notPossible !== null],
  ["en", "put the bed exactly 35 cm from the door at x=1.2",
    (s) => s.notPossible !== null],
];
const notes: ExplainRequest[] = (
  [
    ["en", ["Desk next to a window: the space for the chair grows from 30 cm to 200 cm",
      "The open floor grows from 15% to 35%"], ["The desk gets less daylight"]],
    ["fr", ["Bureau près d’une fenêtre : la place pour la chaise passe de 30 cm à 200 cm",
      "Le sol dégagé passe de 15 % à 35 %"], ["Le bureau reçoit moins de lumière du jour"]],
    ["ar", ["مكتب بجانب نافذة: تزيد المساحة المتاحة للكرسي من 30 سم إلى 200 سم",
      "تزيد الأرضية الخالية من 15% إلى 35%"], ["يصل إلى المكتب ضوء نهار أقل"]],
  ] as const
).map(([language, better, worse]) => ({ language, better: [...better], worse: [...worse] }));

const numbers = (text: string) => text.match(/\d+(?:[.,]\d+)?/g) ?? [];

type Row = { ms: number; input: number; output: number; isGood: boolean };
async function measure<T>(
  title: string,
  ask: (signal: AbortSignal) => Promise<Answer<T>>,
  isGood: (value: T) => boolean,
): Promise<Row> {
  const begun = Date.now();
  try {
    const { value, usage } = await ask(AbortSignal.timeout(45_000));
    const row = { ms: Date.now() - begun, ...usage, isGood: isGood(value) };
    console.log(`\n${row.isGood ? "ok  " : "LOOK"} ${title} (${row.ms} ms)\n${JSON.stringify(value)}`);
    return row;
  } catch (error) {
    if (!(error instanceof AssistantError)) throw error;
    console.log(`\nLOOK ${title}: ${error.trouble}`);
    return { ms: Date.now() - begun, input: 0, output: 0, isGood: false };
  }
}

const jobs = [
  ...wishes.map(([language, wish, isGood]) => () =>
    measure(`${language}: ${wish}`, (s) => assistant.understand({ language, wish, room, items }, s), isGood)),
  ...notes.map((note) => () =>
    measure(`${note.language}: friendly words`, (s) => assistant.explain(note, s), ({ text }) => {
      const known = new Set([...note.better, ...note.worse].flatMap(numbers));
      return numbers(text).every((n) => known.has(n));
    })),
];

// The first alone: without a key, or with a wrong one, nothing else is tried.
const rows = [await jobs[0]!()];
if (rows[0]!.input === 0) process.exit(1);
for (let i = 1; i < jobs.length; i += 4) {
  rows.push(...(await Promise.all(jobs.slice(i, i + 4).map((job) => job()))));
}
const sum = (of: (row: Row) => number) => rows.reduce((all, row) => all + of(row), 0);
const times = rows.map((row) => row.ms).sort((a, b) => a - b);
console.log(
  `\n${rows.filter((r) => r.isGood).length} of ${rows.length} as expected with ${model}. ` +
    `Middle ${times[times.length >> 1]} ms, slowest ${times.at(-1)} ms. ` +
    `Tokens for each question: ${Math.round(sum((r) => r.input) / rows.length)} in, ` +
    `${Math.round(sum((r) => r.output) / rows.length)} out.`,
);
