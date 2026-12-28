// Starts the server.
import Anthropic from "@anthropic-ai/sdk";
import { ClaudeAssistant } from "./assistant.ts";
import { createProxy } from "./server.ts";
import { readSettings } from "./settings.ts";

const { accessCode, model, host, port, limits } = readSettings(process.env);
// Finds the key by itself. "warn" never writes what was sent.
const client = new Anthropic({ timeout: 20_000, maxRetries: 1, logLevel: "warn" });
const assistant = new ClaudeAssistant(client, model);
createProxy({ assistant, accessCode, limits, log: console.log }).listen(port, host, () => {
  console.log(`RoomTwin server on http://${host}:${port} with ${model}`);
});
