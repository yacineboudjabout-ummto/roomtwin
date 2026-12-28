// The real SDK talks to a stand-in for the Claude API on this computer. So these
// tests show what is sent and how answers are handled, but not what a real model
// answers.
import assert from "node:assert/strict";
import { createServer, type Server } from "node:http";
import type { AddressInfo } from "node:net";
import { after, afterEach, before, beforeEach, test } from "node:test";
import Anthropic from "@anthropic-ai/sdk";
import { ClaudeAssistant } from "../src/assistant.ts";
import { createProxy, type Limits } from "../src/server.ts";
import { readSettings } from "../src/settings.ts";

const CODE = "a-code-for-tests-only";
const KEY = "key-that-must-stay-on-the-server";

type Reply = { status?: number; body: unknown };
let replies: Reply[] = [];
let requests: { headers: Record<string, unknown>; body: any }[] = [];
let logged: string[] = [];
let claude: Server;
const open: Server[] = [];

const listen = (server: Server) =>
  new Promise<string>((done) => {
    server.listen(0, "127.0.0.1", () => {
      open.push(server);
      done(`http://127.0.0.1:${(server.address() as AddressInfo).port}`);
    });
  });

let claudeUrl = "";
before(async () => {
  claude = createServer(async (request, response) => {
    const parts: Buffer[] = [];
    for await (const part of request) parts.push(part);
    requests.push({ headers: request.headers, body: JSON.parse(Buffer.concat(parts).toString()) });
    const { status = 200, body } = replies.shift() ?? { status: 500, body: {} };
    response.writeHead(status, { "content-type": "application/json", "x-should-retry": "false" });
    response.end(JSON.stringify(body));
  });
  claudeUrl = await listen(claude);
});
after(() => open.forEach((server) => server.close()));

let url = "";
const start = async (limits: Partial<Limits> = {}) => {
  const client = new Anthropic({ apiKey: KEY, baseURL: claudeUrl, maxRetries: 0 });
  const proxy = createProxy({
    assistant: new ClaudeAssistant(client, "claude-opus-5-6"),
    accessCode: CODE,
    limits: { perMinute: 100, perDay: 100, ...limits },
    log: (line) => logged.push(line),
  });
  url = await listen(proxy);
};
beforeEach(async () => {
  replies = [];
  requests = [];
  logged = [];
  await start();
});
afterEach(() => assert.equal(replies.length, 0, "a prepared answer was not used"));

const says = (value: unknown, stop = "end_turn"): Reply => ({
  body: {
    id: "msg_1",
    type: "message",
    role: "assistant",
    model: "claude-opus-5-6",
    content: [{ type: "text", text: typeof value === "string" ? value : JSON.stringify(value) }],
    stop_reason: stop,
    stop_sequence: null,
    usage: { input_tokens: 10, output_tokens: 5 },
  },
});

const usual = {
  ergonomics: "usual",
  movement: "usual",
  light: "usual",
  airflow: "usual",
  appearance: "usual",
};
const room = { width: 4.2, depth: 3.6, windows: 1, doors: 1 };
const items = [
  { kind: "bed", width: 1.6, depth: 2, height: 0.5, spot: "wall", locked: false },
  { kind: "desk", width: 1.4, depth: 0.7, height: 0.74, spot: "corner", locked: false },
];
const cozy = { language: "en", wish: "make it cozy with more floor space", room, items };

const post = (path: string, body: unknown, code: string | null = CODE) =>
  fetch(url + path, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      ...(code === null ? {} : { authorization: `Bearer ${code}` }),
    },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });

test("a wish becomes weights and facts", async () => {
  replies = [
    says({
      weights: { ...usual, movement: "much_more", appearance: "more", light: "less" },
      wishes: [
        { kind: "at", item: 1, spot: "window", other: null },
        { kind: "apart", item: 1, spot: null, other: 0 },
      ],
      not_possible: null,
    }),
  ];
  const response = await post("/v1/wishes", cozy);
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), {
    weights: { ergonomics: 1, movement: 4, light: 0.5, airflow: 1, appearance: 2 },
    wishes: [
      { kind: "at", item: 1, spot: "window" },
      { kind: "apart", item: 1, other: 0 },
    ],
    notPossible: null,
  });
});

test("Claude is asked for JSON, with the key only in the header", async () => {
  replies = [says({ weights: usual, wishes: [], not_possible: "No." })];
  await post("/v1/wishes", cozy);
  const [{ headers, body }] = requests as [(typeof requests)[0]];
  assert.ok(`${headers["x-api-key"]} ${headers.authorization}`.includes(KEY));
  assert.ok(!JSON.stringify(body).includes(KEY));
  assert.equal(body.model, "claude-opus-5-6");
  assert.equal(body.output_config.format.type, "json_schema");
  assert.equal(body.output_config.effort, "low");
  assert.equal(body.fallbacks, "default");
  assert.ok(String(headers["anthropic-beta"]).includes("server-side-fallback-2026-07-01"));
  // Settings this model refuses.
  for (const key of ["temperature", "top_p", "top_k", "tool_choice"]) assert.ok(!(key in body));
  const sent = JSON.stringify(body.messages);
  assert.ok(sent.includes("make it cozy with more floor space"));
  // The answer has no place for a position.
  const schema = JSON.stringify(body.output_config.format.schema);
  for (const word of ["position", "coordinate", "rotation", '"x"', '"z"']) {
    assert.ok(!schema.includes(word), word);
  }
});

test("only what is listed may be sent", async () => {
  const [bed] = items;
  for (const extra of [
    { ...cozy, place: { latitude: 36.7, longitude: 3 } },
    { ...cozy, image: "aGVsbG8=" },
    { ...cozy, items: [{ ...bed, name: "Lina's bed" }] },
    { ...cozy, items: [{ ...bed, x: 1 }] },
    { ...cozy, room: { ...room, name: "Lina's room" } },
  ]) {
    const response = await post("/v1/wishes", extra);
    assert.equal(response.status, 400);
    assert.deepEqual(await response.json(), { error: "bad_request" });
  }
  assert.equal(requests.length, 0);
});

test("nonsense is refused before it costs anything", async () => {
  for (const wrong of [
    "not json",
    {},
    { ...cozy, wish: "  " },
    { ...cozy, wish: "a".repeat(501) },
    { ...cozy, language: "xx" },
    { ...cozy, items: [] },
    { ...cozy, items: Array(41).fill(items[0]) },
    { ...cozy, room: { ...room, width: -1 } },
  ]) {
    assert.equal((await post("/v1/wishes", wrong)).status, 400);
  }
  assert.equal((await post("/v1/wishes", { ...cozy, wish: "a".repeat(70_000) })).status, 413);
  assert.equal(requests.length, 0);
});

test("an answer that makes no sense is asked for once more", async () => {
  const answer = (wishes: unknown[]) => says({ weights: usual, wishes, not_possible: null });
  const good = answer([{ kind: "stay", item: 0, spot: null, other: null }]);
  for (const bad of [
    answer([{ kind: "stay", item: 2, spot: null, other: null }]),
    answer([{ kind: "stay", item: -1, spot: null, other: null }]),
    answer([{ kind: "at", item: 0, spot: null, other: null }]),
    answer([{ kind: "near", item: 0, spot: null, other: 0 }]),
    answer([{ kind: "near", item: 0, spot: null, other: null }]),
    answer(Array(13).fill({ kind: "stay", item: 0, spot: null, other: null })),
    says({ weights: { ...usual, light: "enormous" }, wishes: [], not_possible: null }),
    says('{"weights": {"ergo', "max_tokens"),
    // Looks complete, but Claude says that it is not.
    says({ weights: usual, wishes: [], not_possible: null }, "schema_enforcement_failed"),
  ]) {
    replies = [bad, good];
    const response = await post("/v1/wishes", cozy);
    assert.equal(response.status, 200);
    assert.deepEqual(((await response.json()) as any).wishes, [{ kind: "stay", item: 0 }]);
    replies = [bad, bad];
    const failed = await post("/v1/wishes", cozy);
    assert.equal(failed.status, 502);
    assert.deepEqual(await failed.json(), { error: "unusable_answer" });
  }
});

test("a refusal is told as one and not repeated", async () => {
  replies = [says("", "refusal")];
  const response = await post("/v1/wishes", cozy);
  assert.equal(response.status, 422);
  assert.deepEqual(await response.json(), { error: "refused" });
});

test("trouble with Claude gives no details away", async () => {
  const error = (type: string) => ({ type: "error", error: { type, message: `secret ${KEY}` } });
  for (const [status, type, expected, name] of [
    [401, "authentication_error", 503, "not_set_up"],
    [403, "permission_error", 503, "not_set_up"],
    [402, "billing_error", 503, "not_set_up"],
    [429, "rate_limit_error", 503, "busy"],
    [529, "overloaded_error", 503, "busy"],
    [500, "api_error", 502, "unusable_answer"],
    [400, "invalid_request_error", 502, "unusable_answer"],
  ] as const) {
    replies = [{ status, body: error(type) }];
    const response = await post("/v1/wishes", cozy);
    assert.equal(response.status, expected, type);
    assert.deepEqual(await response.json(), { error: name });
  }
  assert.ok(!logged.join().includes(KEY));
});

test("sentences are said in friendly words", async () => {
  replies = [says({ text: "  Your desk now gets light from the side.  " })];
  const response = await post("/v1/explain", {
    language: "fr",
    better: ["Glare drops from 3 hours to 0."],
    worse: [],
  });
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { text: "Your desk now gets light from the side." });
  const sent = JSON.stringify(requests[0]!.body);
  assert.ok(sent.includes("Glare drops from 3 hours to 0."));
  assert.ok(sent.includes("French"));
});

test("there must be something to explain", async () => {
  const response = await post("/v1/explain", { language: "en", better: [], worse: [] });
  assert.equal(response.status, 400);
});

test("nobody gets in without the code", async () => {
  for (const code of [null, "", "wrong", `${CODE}x`, CODE.slice(1)]) {
    assert.equal((await post("/v1/wishes", cozy, code)).status, 401);
  }
  assert.equal(requests.length, 0);
});

test("wrong codes cannot be guessed quickly", async () => {
  await start({ perMinute: 3 });
  for (let i = 0; i < 3; i++) assert.equal((await post("/v1/wishes", cozy, "wrong")).status, 401);
  assert.equal((await post("/v1/wishes", cozy, "wrong")).status, 429);
  // Someone who guesses does not lock out the owner.
  replies = [says({ weights: usual, wishes: [], not_possible: null })];
  assert.equal((await post("/v1/wishes", cozy)).status, 200);
});

test("there is a limit for a minute and for a day", async () => {
  const good = says({ weights: usual, wishes: [], not_possible: null });
  for (const limits of [{ perMinute: 2 }, { perDay: 2 }]) {
    await start(limits);
    replies = [good, good];
    assert.equal((await post("/v1/wishes", cozy)).status, 200);
    assert.equal((await post("/v1/wishes", cozy)).status, 200);
    const third = await post("/v1/wishes", cozy);
    assert.equal(third.status, 429);
    assert.deepEqual(await third.json(), { error: "too_many" });
  }
});

test("other addresses do not exist", async () => {
  assert.equal((await post("/v1/other", cozy)).status, 404);
  assert.equal((await fetch(`${url}/v1/wishes`)).status, 404);
  const health = await fetch(`${url}/health`);
  assert.deepEqual([health.status, await health.json()], [200, { ok: true }]);
});

test("the code can be checked without asking Claude", async () => {
  assert.equal((await post("/v1/check", {})).status, 200);
  assert.equal((await post("/v1/check", {}, "wrong")).status, 401);
  assert.equal(requests.length, 0);
});

test("the log holds no words of the user", async () => {
  replies = [says({ weights: usual, wishes: [], not_possible: "Not that." })];
  await post("/v1/wishes", cozy);
  assert.equal(logged.length, 1);
  assert.match(logged[0]!, /^\S+ \/v1\/wishes 200 \d+ ms 10 in 5 out$/);
});

test("the server does not start without its settings", () => {
  const good = { ROOMTWIN_ACCESS_CODE: CODE };
  assert.deepEqual(readSettings(good), {
    accessCode: CODE,
    model: "claude-opus-5-6",
    host: "127.0.0.1",
    port: 8787,
    limits: { perMinute: 10, perDay: 200 },
  });
  assert.throws(() => readSettings({}), /ROOMTWIN_ACCESS_CODE/);
  assert.throws(() => readSettings({ ROOMTWIN_ACCESS_CODE: "short" }), /ROOMTWIN_ACCESS_CODE/);
  assert.throws(() => readSettings({ ...good, PORT: "many" }), /PORT/);
  assert.throws(() => readSettings({ ...good, ROOMTWIN_PER_DAY: "0" }), /ROOMTWIN_PER_DAY/);
});
