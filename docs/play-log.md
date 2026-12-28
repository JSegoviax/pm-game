# The play log

P.M. keeps a short, readable log of every play session, so Claude can look at how a session went
the way a user research moderator would: what you did, where you spent your time, what went
wrong, and how the game ran. It's `scripts/play_log.gd` (the autoload `PlayLog`).

It's on by default. **Settings > Play log** turns it off. It never saves the game (that's
`autosave.gd` and the typewriters) and never sends anything anywhere: the file stays on your device until you
attach it yourself.

## What's in a log

One file per time you open the game, named for when you opened it, like
`PM-play-2026-12-11_203730.txt`. A long evening of play comes to tens of kilobytes.

- **The top:** game version, the device, the screen, controllers, the audio driver and output
  Godot picked, your volume settings and every audio bus's level, your other settings.
- **A summary**, kept up to date: nights played and how each ended, every room with the time you
  spent in it, items picked up, used and combined, files read, every puzzle with how many tries,
  fights and hits taken, typewriter sends and pauses, marked moments, the frame rate, whether the
  game made any sound, and how many errors and warnings there were.
- **The timeline**, one line per thing that happened, with the time since you opened the game and
  the time into the night: rooms entered and left, pickups (and things left or swapped), the item box, menus and what you chose, messages on
  screen, wrong puzzle tries, hits, deaths, typewriter use, setting changes, frame rate every 30
  seconds, every slow moment, and every Godot error or warning. The engine's own startup lines are
  copied in too, which is where a sound device that won't open shows up.

The file is rewritten every few seconds, so a crash or a force-quit still leaves everything up to
that moment. The newest 30 logs are kept.

## Marking a moment

When something feels wrong, press the **right stick in (R3)** on the Deck, or **F9** on a keyboard.
The log gets a MARK line with where you are, and a screenshot is saved next to the log. You can
also mark from **Menu > Play log > Mark this moment**. Then tell Claude what you saw.

In a build with the Debug menu, **Debug > Save a screenshot** saves a bigger, clean picture of the
screen without the menu over it, named for the time and the room (like
`PM-shot-2026-12-12_214503_Welcome-Hall.png`), in the same folder. The log gets a SHOT line.

## Where the logs are

| Where you play | Folder |
|---|---|
| Steam Deck and Linux | `~/PMLogs` (on the Deck that's `/home/deck/PMLogs`, the **PMLogs** folder in Home) |
| Windows and Mac | `Documents/PMLogs` |
| iPad (web build) | inside the page: **Menu > Play log > Send the log to Claude** puts it in the page's own data |

**Menu > Play log** in the game shows this session's file name.

## Sending a log to Claude

### From the Steam Deck (works today, nothing to install)

1. Play in Gaming Mode as usual. Press R3 at any moment you want Claude to look at.
2. When you're done, quit P.M. (Steam button > Exit game), then **Steam button > Power > Switch to
   Desktop**.
3. Open a web browser on the Deck and go to Claude Duet on the web (claude.ai/messages), signed in
   with your account.
4. In the chat, tap the attach button and pick **Home > PMLogs**. The newest file is the session
   you just played. Attach the screenshots too if you marked moments or saved any from the Debug menu (`PM-shot-...png`).
5. Say what you'd like looked at, or just "here's my session".

If the Deck has no browser, copy the file to your phone instead (a USB stick, a cloud folder you
already use, or anything you normally use to move files), then attach it in Claude Duet on the phone.

### From the iPad (the web build on its claude.ai page)

The page can't start plain downloads, so the menu offers two other ways:

1. **Menu > Play log > Send the log to Claude.** The log is saved into the page's own data
   (`playlogs/<file name>`, in parts of 100,000 characters under `parts/`). A notice at the top
   says when it's in. Then tell Claude in the chat. Claude reads it with the artifact data tools
   (`db_list` on `playlogs`, then `db_get` on each part, using the page's slug).
2. **Menu > Play log > Save the log.** The page asks to save the file (on iPad, the share sheet),
   to attach in Claude Duet like any file.

The same Save is how **Debug > Save a screenshot** hands out the picture on the web build.

### Later: Claude reads the logs directly (needs your OK, not set up)

Claude Code on the Deck, started with `claude remote-control` in the PMLogs folder, would let a
Claude session open the logs itself, with no attaching. That means installing Claude Code on the
Deck and signing in, and it only runs while the Deck is in Desktop Mode (P.M. runs fine there
too). It's a choice for Jaime to make, so it isn't set up.

## The run reports

`Settings > Save run reports` is the older, much bigger record of each night (positions five
times a second, in `~/PMRuns`). It's always on in test builds, which includes the Deck builds made
from the Godot editor binary. The play log is the one to send first; a run report helps when
Claude needs to see exactly where you and an enemy were.
