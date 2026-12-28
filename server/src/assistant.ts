// Asks Claude. The only file that knows how.
import Anthropic from "@anthropic-ai/sdk";
import { betaZodOutputFormat } from "@anthropic-ai/sdk/helpers/beta/zod";
import type { z } from "zod";
import {
  ExplainAnswer,
  type ExplainRequest,
  type Settings,
  toSettings,
  toText,
  WishAnswer,
  type WishRequest,
} from "./shapes.ts";

export type Trouble = "refused" | "busy" | "not_set_up" | "unusable_answer";

export class AssistantError extends Error {
  readonly trouble: Trouble;
  constructor(trouble: Trouble) {
    super(trouble);
    this.trouble = trouble;
  }
}

export type Usage = { input: number; output: number };
export type Answer<T> = { value: T; usage: Usage };

export interface Assistant {
  understand(request: WishRequest, signal: AbortSignal): Promise<Answer<Settings>>;
  explain(request: ExplainRequest, signal: AbortSignal): Promise<Answer<{ text: string }>>;
}

const languages = { en: "English", fr: "French", ar: "Arabic" } as const;

const wishPrompt = `You set up a program that arranges furniture in a room. A person says in their own words what they would like. Turn that into settings. The program decides every position by itself, checks what fits and finds the layouts, so you never give positions, distances or directions.

Weights say how much each score matters compared with usual. Change only what the request is about.
Wishes are facts about single items, named by their numbers:
- stay: the item is not moved.
- at / not_at: the item stands, or does not stand, at a spot. window is near a window, corner is against two walls, wall is against at least one wall, middle is free in the room.
- near / apart: two items stand close together, or well apart.

Add a wish only when the request asks for it or clearly means it. Many requests need weights alone. Chairs, monitors and lamps on a desk move together with it, so make a wish for the desk.
Use at most 12 wishes, and none that contradict each other. Locked items cannot move.

Say in not_possible, in one short sentence in the person's language, which part of the request these settings cannot express, such as buying, removing, painting or turning things, exact distances, or an item that is not in the list. Use null when all of it is covered. When the request is not about arranging this room, leave all weights at usual, give no wishes, and say in not_possible what you can help with.`;

const explainPrompt = `You rewrite notes about a furniture layout for the person who lives in the room. The notes were calculated and are exact. Write two or three short, warm, plain sentences that say the same: what gets better, and honestly what gets worse.

Use only what the notes say. Do not add reasons, advice, praise or facts. Write every number and unit exactly as it is in the notes, in digits, or leave it out. No lists, no headings, no emoji.`;

export class ClaudeAssistant implements Assistant {
  readonly #client: Anthropic;
  readonly #model: string;

  constructor(client: Anthropic, model: string) {
    this.#client = client;
    this.#model = model;
  }

  understand(request: WishRequest, signal: AbortSignal) {
    const { wish, room, items } = request;
    const facts = { room, items: items.map((item, number) => ({ number, ...item })) };
    const content =
      `The room and its furniture, in metres:\n${JSON.stringify(facts)}\n\n` +
      `The person's language: ${languages[request.language]}\n` +
      `The request:\n${JSON.stringify(wish)}`;
    return this.#ask(wishPrompt, content, WishAnswer, signal, (answer) =>
      toSettings(answer, items.length),
    );
  }

  explain(request: ExplainRequest, signal: AbortSignal) {
    const { better, worse } = request;
    const content =
      `Write in ${languages[request.language]}.\n` +
      `The notes:\n${JSON.stringify({ better, worse })}`;
    return this.#ask(explainPrompt, content, ExplainAnswer, signal, (answer) => {
      const text = toText(answer.text);
      return text === null ? null : { text };
    });
  }

  /** Asks a second time when the first answer cannot be used. */
  async #ask<S extends z.ZodType, T>(
    system: string,
    content: string,
    schema: S,
    signal: AbortSignal,
    accept: (answer: z.infer<S>) => T | null,
  ): Promise<Answer<T>> {
    const usage = { input: 0, output: 0 };
    for (let attempt = 0; attempt < 2; attempt++) {
      const message = await this.#send(system, content, schema, signal);
      usage.input += message.usage.input_tokens;
      usage.output += message.usage.output_tokens;
      if (message.stop_reason === "refusal") throw new AssistantError("refused");
      if (message.stop_reason !== "end_turn") continue;
      const text = message.content.findLast((block) => block.type === "text")?.text ?? "";
      const answer = schema.safeParse(fromJson(text));
      const value = answer.success ? accept(answer.data) : null;
      if (value !== null) return { value, usage };
    }
    throw new AssistantError("unusable_answer");
  }

  async #send(system: string, content: string, schema: z.ZodType, signal: AbortSignal) {
    try {
      return await this.#client.beta.messages.create(
        {
          model: this.#model,
          // Thinking counts too, and an answer that does not fit is written again.
          max_tokens: 4000,
          system,
          messages: [{ role: "user", content }],
          output_config: { effort: "low", format: betaZodOutputFormat(schema) },
          // If a safety check stops a harmless request, another model answers.
          fallbacks: "default",
          betas: ["server-side-fallback-2026-07-01"],
        },
        { signal },
      );
    } catch (error) {
      throw new AssistantError(troubleOf(error));
    }
  }
}

function troubleOf(error: unknown): Trouble {
  if (
    error instanceof Anthropic.RateLimitError ||
    error instanceof Anthropic.OverloadedError ||
    error instanceof Anthropic.APIConnectionError ||
    error instanceof Anthropic.APIUserAbortError
  ) {
    return "busy";
  }
  if (error instanceof Anthropic.APIError && error.status !== undefined) {
    return [401, 402, 403, 404].includes(error.status) ? "not_set_up" : "unusable_answer";
  }
  // The SDK found no key at all.
  if (error instanceof Anthropic.AnthropicError) return "not_set_up";
  throw error;
}

function fromJson(text: string): unknown {
  try {
    return JSON.parse(text);
  } catch (error) {
    // Cut short. The schema refuses undefined, and the question is asked again.
    if (error instanceof SyntaxError) return undefined;
    throw error;
  }
}
