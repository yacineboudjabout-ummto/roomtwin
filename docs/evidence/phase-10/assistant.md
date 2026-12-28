# Phase 10: the assistant

2026-12-28. All of this ran on the computer. **No real AI has answered yet**: that needs an API key.

## Works without it

- With the assistant off, any use of it makes a test fail. All other app tests run that way.
- Without wishes, the layout engine gives the same answers as before this phase: compared for 4 seeds with 10 items.

## Consent

- Off after installing. An address and code alone turn nothing on. Leaving while the code is being checked is not agreement.
- Agreeing checks the code and sends nothing about any room.
- What "See what is sent" shows is what is sent, compared character by character. It holds no name, place or direction.

## Wishes

| Wish, bedroom of 4.2 by 3.6 m with 6 items | Came true |
|---|---|
| Desk at the window, away from it, or free in the room | every layout, 4 seeds each |
| Bed in a corner, plant beside the bed | every layout, 4 seeds each |
| Desk away from the bed, 4 items | in at least one layout |
| Two wishes that exclude each other | one, and the other is reported |

12 random sets of wishes and weights broke no rule.

## Server

- 16 tests with the real SDK against a stand-in for Claude: extra fields such as a name, place or picture are refused, and so are wrong codes, too many requests and answers that make no sense. The key is only in the header, and the log holds no words.
- App client, server, stand-in and layout engine ran together once: check, wish, three layouts that follow it, friendly words, and refused words with an invented number.

## Checks

- `tool/check.sh engine`, `server`, `core`, `scanner`, `app` and `generated` passed: 296 engine tests, 420 app tests, 16 server tests.
- The whole-app test passed on the emulator with the assistant off.

## Would the tests notice?

17 faults put in on purpose. 15 were noticed at once. For the other two, tests were added, and then they were noticed too.

## Not checked

The AI is left off for now. `npm run real` in `server` is ready for later: 13 questions in three languages, with traps.

- A real answer from Claude: whether it understands wishes well in three languages, its speed and its cost.
- The assistant on the phone.
- A server on the internet.

## The screens

The AI's answers in this picture were written for the tests. The layouts, reasons and scores are real results of the engine.

![Agreement and wishes](screens.png)
