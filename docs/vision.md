# Game brief

What the game is, who it is for, and what version 1.0 includes. Features are checked against this page.
It changes rarely; when a decision here changes, update this page in its own PR.

## The game

A turn-based golf game on a tile grid, seen from above, played in portrait with one finger. Each shot is a tap
on a target tile followed by a two-step swing: lock the direction, then the power.
The working title is "Golf"; the final name is still open.

**Audience:** casual players with a few minutes to spare, on a bus or in a queue. The game must be quick to learn,
forgiving, and easy to put down after a hole or two and pick up again later.

**Price:** free. No ads, no in-app purchases, no tracking and no data collection.

## Version 1.0

### Platforms

- **Android** on Google Play.
- **Web** on itch.io. It plays in a phone's browser with touch, and in a desktop browser with the mouse.
  The screen stays portrait; desktop browsers show it with bars on the sides.

### Content and progression

- **3 courses of 9 holes** (27 holes). Courses get harder in order: more hazards, tighter fairways, longer holes.
- **Stars:** each hole earns 1 to 3 stars, depending on the score. Enough stars unlock the next course.
  The first course is open from the start.
- **Personal bests** per hole and per course are the leaderboard. Everything is saved on the device.
- **Difficulty comes from course design only.** There is one set of rules and no difficulty setting.

### Screens

A start screen, a course select screen that shows stars, bests and locked courses, the round itself,
a course result screen, and settings (at least music and sound volume).

### Look and sound

- **Pixel art**, from free asset packs with a licence that allows a free release (CC0 preferred).
  Packs must match in style and pixel size.
- **Music and sound effects**, also from free packs.
- Every asset's source and licence is recorded, and an in-game credits screen lists what the licences require.

### Course design tool

A Godot editor plugin for the developer, not for players. It paints tiles on the grid, sets par, shows the
hole-format checks live (at least one tee, one cup, size) and saves the hole file. Making a new course should not
need hand-editing text files. The plugin is never exported with the game.

## Not in 1.0

- Accounts, online profiles, global leaderboards, cloud saves, multiplayer, or any server.
- iOS and downloadable desktop builds.
- Ads, purchases, analytics.
- Difficulty settings or aim assists.
- Courses made by players.

These can come later. Online features would need their own decisions on privacy and security first.

## What this means for the code

Notes that follow from the decisions above, for planning. Each becomes its own work item.

- **Pixel art** needs a low base resolution with integer scaling and nearest-neighbour filtering, so pixels stay
  sharp on every screen. Today the game draws shapes at 1080×1920; the change to sprites is a big step of its own.
- **Web builds** use Godot's Compatibility renderer, while Android uses Mobile. The game is 2D, so both should
  look the same, but each release checks both.
- **Courses of 9 holes** change the scoring rules: today's result screen splits 18 holes into Out and In.
  Stars, unlocking and saving are new rules as well. Those changes go through OpenSpec.
- **The 18 current holes** become courses 1 and 2, or the basis for them; the tool makes reworking them easy.
- **Google Play** still needs its Data safety form and a short privacy policy, both saying that no data is collected.

## Open questions

- The game's name.
- Several local profiles on one device, or one save per device.
- Whether a player can leave in the middle of a course and carry on later from the same hole.
- How many strokes earn 1, 2 or 3 stars, and how many stars unlock a course.
- Whether the game needs a short tutorial, or the first holes teach the controls on their own.
