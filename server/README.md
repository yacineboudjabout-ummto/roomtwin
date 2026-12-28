# RoomTwin server

A small server between the app and Claude. It exists so that the API key never
has to be on a phone. The app works without it.

It stores nothing. Its log has the time, address, result and token count of each
request, never the words. It refuses requests with anything but the sizes and
kinds listed in `src/shapes.ts`.

## Start it

```bash
npm ci --ignore-scripts
npm run build
export ROOMTWIN_ACCESS_CODE="$(openssl rand -hex 12)"; echo "$ROOMTWIN_ACCESS_CODE"
ant auth login   # or set ANTHROPIC_API_KEY, ant CLI: https://platform.claude.com/docs/en/cli-sdks-libraries/cli/quickstart
npm start
```

Type the access code into the app: Settings, AI assistant. Every request costs
money on the account behind the key.

| Variable | Meaning | Without it |
|---|---|---|
| `ROOMTWIN_ACCESS_CODE` | Opens the server. At least 16 characters. | Does not start |
| `ROOMTWIN_MODEL` | Which Claude model answers | `claude-opus-5-6` |
| `ROOMTWIN_PER_MINUTE`, `ROOMTWIN_PER_DAY` | Most requests, counted until a restart | 10, 200 |
| `HOST`, `PORT` | Where it listens | `127.0.0.1`, 8787 |

## Reach it from a phone

- **With a cable, for testing:** `adb reverse tcp:8787 tcp:8787`, then the
  address in the app is `http://localhost:8787`.
- **For real use:** put it on a host with HTTPS, with the key in that host's
  secret store. The app takes no other address, because the access code and the
  wish would be readable on the way.

## Good to know

- Claude Opus 5.6 requires Anthropic to keep requests for 30 days. The app says
  so before the user agrees. Change that text if you change the provider or the
  terms.
- If a safety check stops a request, another Claude model is asked in the same
  call (`fallbacks`, a beta).
- `npm test` needs no key. A stand-in answers in place of Claude, so it does not
  show how good real answers are.
- `npm run real` asks the real Claude 13 questions and prints the answers. It costs
  money.
