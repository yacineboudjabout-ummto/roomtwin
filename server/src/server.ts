// The small server between phones and Claude. It stores nothing.
import { createHash, timingSafeEqual } from "node:crypto";
import { createServer, type IncomingMessage, type Server } from "node:http";
import { type Assistant, AssistantError, type Trouble, type Usage } from "./assistant.ts";
import { ExplainRequest, WishRequest } from "./shapes.ts";

export type Limits = { perMinute: number; perDay: number };
export type ProxyOptions = {
  assistant: Assistant;
  /** What the app must know to be let in. It is not the API key. */
  accessCode: string;
  limits: Limits;
  log: (line: string) => void;
};

type Result = { status: number; body: unknown; usage?: Usage };

const longestBody = 32 * 1024;
const longestWaitMs = 45_000;
const statusOf: Record<Trouble, number> = {
  refused: 422,
  busy: 503,
  not_set_up: 503,
  unusable_answer: 502,
};

export function createProxy({ assistant, accessCode, limits, log }: ProxyOptions): Server {
  const allowed = [new Counter(limits.perMinute, 60_000), new Counter(limits.perDay, 86_400_000)];
  // Counted apart, so that someone who guesses does not lock out the owner.
  const wrong = new Counter(limits.perMinute, 60_000);

  async function answer(request: IncomingMessage, signal: AbortSignal): Promise<Result> {
    const path = `${request.method} ${request.url}`;
    if (path === "GET /health") return { status: 200, body: { ok: true } };
    const isKnown = ["POST /v1/wishes", "POST /v1/explain", "POST /v1/check"].includes(path);
    if (!isKnown) return failure(404, "not_found");
    if (!isSame(request.headers.authorization ?? "", `Bearer ${accessCode}`)) {
      return wrong.take() ? failure(401, "wrong_code") : failure(429, "too_many");
    }
    if (path === "POST /v1/check") return { status: 200, body: { ok: true } };

    const text = await read(request);
    if (text === null) return failure(413, "too_long");
    const isWish = path === "POST /v1/wishes";
    const parsed = (isWish ? WishRequest : ExplainRequest).safeParse(fromJson(text));
    if (!parsed.success) return failure(400, "bad_request");
    if (!allowed.every((counter) => counter.take())) return failure(429, "too_many");
    try {
      const { value, usage } = isWish
        ? await assistant.understand(parsed.data as WishRequest, signal)
        : await assistant.explain(parsed.data as ExplainRequest, signal);
      return { status: 200, body: value, usage };
    } catch (error) {
      if (error instanceof AssistantError) return failure(statusOf[error.trouble], error.trouble);
      throw error;
    }
  }

  return createServer(async (request, response) => {
    const begun = Date.now();
    const gone = new AbortController();
    response.on("close", () => gone.abort());
    const signal = AbortSignal.any([gone.signal, AbortSignal.timeout(longestWaitMs)]);
    let result: Result;
    try {
      result = await answer(request, signal);
    } catch (error) {
      // Only the kind of error: its message could hold what the user wrote.
      log(`${new Date().toISOString()} failed: ${error instanceof Error ? error.name : "?"}`);
      result = failure(500, "broken");
    }
    const { status, body, usage } = result;
    response.writeHead(status, {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
      // What is left of a body that is too long is not read.
      ...(status === 413 ? { connection: "close" } : {}),
    });
    response.end(JSON.stringify(body));
    if (status === 404 || request.url === "/health") return;
    const tokens = usage ? ` ${usage.input} in ${usage.output} out` : "";
    const time = `${Date.now() - begun} ms`;
    log(`${new Date().toISOString()} ${request.url} ${status} ${time}${tokens}`);
  });
}

const failure = (status: number, error: string): Result => ({ status, body: { error } });

/** Takes the same time however much is right. */
function isSame(a: string, b: string): boolean {
  const hash = (text: string) => createHash("sha256").update(text).digest();
  return timingSafeEqual(hash(a), hash(b));
}

/** Null when it is too long. */
async function read(request: IncomingMessage): Promise<string | null> {
  const parts: Buffer[] = [];
  let length = 0;
  for await (const part of request as AsyncIterable<Buffer>) {
    length += part.length;
    if (length > longestBody) return null;
    parts.push(part);
  }
  return Buffer.concat(parts).toString("utf8");
}

function fromJson(text: string): unknown {
  try {
    return JSON.parse(text);
  } catch (error) {
    // Every schema refuses undefined.
    if (error instanceof SyntaxError) return undefined;
    throw error;
  }
}

/** Lets a number of requests through, then none until the time is over. */
class Counter {
  readonly #most: number;
  readonly #spanMs: number;
  #begun = Date.now();
  #count = 0;

  constructor(most: number, spanMs: number) {
    this.#most = most;
    this.#spanMs = spanMs;
  }

  take(): boolean {
    const now = Date.now();
    if (now - this.#begun >= this.#spanMs) {
      this.#begun = now;
      this.#count = 0;
    }
    if (this.#count >= this.#most) return false;
    this.#count++;
    return true;
  }
}
