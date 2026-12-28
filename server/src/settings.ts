// Everything the server needs to know comes from environment variables.
import type { Limits } from "./server.ts";

export type ServerSettings = {
  accessCode: string;
  model: string;
  host: string;
  port: number;
  limits: Limits;
};

export function readSettings(env: Record<string, string | undefined>): ServerSettings {
  const number = (name: string, usual: number, most: number) => {
    const text = env[name] ?? String(usual);
    const value = Number(text);
    if (!Number.isInteger(value) || value < 1 || value > most) {
      throw new Error(`${name} must be a whole number from 1 to ${most}, not "${text}".`);
    }
    return value;
  };
  const accessCode = env.ROOMTWIN_ACCESS_CODE ?? "";
  if (accessCode.length < 16) {
    throw new Error("Set ROOMTWIN_ACCESS_CODE to at least 16 characters. See README.md.");
  }
  return {
    accessCode,
    model: env.ROOMTWIN_MODEL ?? "claude-opus-5-6",
    // Only this computer, unless told otherwise.
    host: env.HOST ?? "127.0.0.1",
    port: number("PORT", 8787, 65_535),
    limits: {
      perMinute: number("ROOMTWIN_PER_MINUTE", 10, 1000),
      perDay: number("ROOMTWIN_PER_DAY", 200, 100_000),
    },
  };
}
