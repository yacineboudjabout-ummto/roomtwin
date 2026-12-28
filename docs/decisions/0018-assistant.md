# 0018: An optional assistant that never places anything

Status: accepted, 2026-12-28. Built and tested without a real AI answer: there is no key on this computer.

## What the AI may decide

- **Weights:** each of the five scores counts a quarter, half, as usual, twice or four times.
- **Wishes:** an item stays, is or is not at a window, wall, corner or in the middle, or two items are close (under 60 cm) or apart (over 150 cm). At most 12.
- **A sentence** about what these settings cannot do.

The answer has no field for a position. The Rust engine searches as before, and every hard rule comes first. A wish that does not come true costs 60 points in the search, and the app says which layout misses which wish. The three numbers are design assumptions.

Friendly words stand above the exact reasons, never instead of them. If they hold a number that is not in the reasons, the app refuses them.

## What is sent

The words the user typed, the length and width of the room, how many windows and doors, and for each item its kind, size, lock and one word for its place. "See what is sent" shows exactly that text. This is less than the "room geometry" the specification allows: the outline and positions are not needed to understand a sentence.

Names the user gave, places, directions, pictures and scans are not sent. So a wish that uses the user's own name for an item is not understood.

## Agreement

Off by default. The user reads what is sent, to whom, and for how long it is kept, then types the server's address and access code and agrees. Turning it off takes one tap. If more is ever sent, raising one number in `preferences_repository.dart` makes the app ask again.

## The server

`server/`, TypeScript with Anthropic's own SDK, because it has every feature used here and Dart has no official SDK. It keeps the key, checks both directions, limits requests, and logs no words. An access code keeps strangers out. The phone keeps that code in the app's private storage, which is not backed up.

The app only talks to `https`, or to `localhost` for testing over a cable.

Model: `claude-opus-5-6` at low effort, changeable with `ROOMTWIN_MODEL`. It requires 30 days of storage at Anthropic. A refused request goes to another Claude model in the same call, which is a beta.

## Open

- How good real answers are, how long they take and what they cost.
- One access code for everyone fits a private server. A public app would need accounts or proof that a request comes from the app.
