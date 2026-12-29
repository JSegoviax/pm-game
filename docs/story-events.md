# Scripted events and lines

The story spine's events and the compound's lines live in two data files, so a beat can change
without touching code:

- `data/story/events.json`: the scripted events (R01 to R11 (all ten since v0.9.11; R11, the Keeper's rule on coming back up, in v0.9.33), L01 to L07, C01 to C04, X01 to X04
  as they are built).
- `data/story/lines.json`: every line an event shows or says. Events name lines by key, never by
  their words.

`scripts/story_events.gd` runs them. main.gd makes one per night (`main.story`) and calls
`story.trigger(kind, ctx)` at its hooks. The runner is the core of the Night Director: it spaces
events, keeps them out of safe rooms and puzzle screens, and remembers what has fired.

`tests/test_story_events.gd` runs the validator in CI, and fails if any event or line is unsound.

## An event

```json
{
  "id": "R04_the_bell_below",
  "purpose": "reveal",
  "anchor": {"alert": "uneasy"},
  "trigger": "alert_raised",
  "when": {"reporter_at_least": 1},
  "repeat": "once_per_reporter",
  "min_gap_seconds": 0,
  "safe_room_ok": true,
  "safe_room_why": "It answers opening the Records Room.",
  "steps": [
    {"do": "wait", "seconds": 1.2},
    {"do": "message", "line": "narration.bell_below", "seconds": 5.0},
    {"do": "lights_dip"}
  ],
  "if_abandoned": "nothing_to_undo",
  "test": "tests/test_story_events.gd"
}
```

| Field | What it means |
| --- | --- |
| `id` | The spec's event id and name. |
| `purpose` | One of teach, reveal, scare, pay_off, stake, dread. |
| `anchor` | What it hangs on: `{"story_room": "Records Room"}` (one of the 16 story rooms), `{"alert": "uneasy"}`, or `{"slot": "tag"}` in a room template. A story-room anchor can add `"moment"`. |
| `trigger` | `room_entered`, `room_exited`, `alert_raised`, `dispatch_sent`, `moment` (main.gd or story_beats.gd names one: hymn_wrong, skull_wrong, seal_set, drawer_opened, lift_ride, gate_examined, gate_reached, sleeper_stirred, gate_lifted, wellhead_reached) or `night_time` (with `at_seconds`). |
| `when` | Conditions that must all hold. See below. |
| `repeat` | `once_per_reporter` (the default), `once_ever` (kept in the compound's memory) or `recurring`. |
| `min_gap_seconds` | How long since the last spaced event, 90 by default. 0 marks an event the catalogue lets fire at once (the alert beats). |
| `if_spaced` | `defer` (the default: wait for the gap, then fire if the conditions still hold) or `skip`. |
| `safe_room_ok` | Events are kept out of the Records Room and the Staff Lounge unless this is true, and then `safe_room_why` must say why. |
| `steps` | Done in order. See below. |
| `ends_on_leave` | If true, walking out of the room stops the event between steps. |
| `if_abandoned` | What the event leaves behind when the player walks out. |
| `test` | The test file that covers it. It must exist and name the event's id. |

### Conditions

`reporter_at_least`, `reporter_at_most`, `reporter_is`, `alert_at_least` and `alert_below`
(calm, uneasy, roused), `office_has` and `office_lacks` (lead ids the office holds), `carrying`
and `not_carrying` (items), `fired_this_night`, `not_fired_this_night`, `fired_ever` and
`not_fired_ever` (event ids), `june_at_least` and `june_at_most` (the June counter, 0 to 3,
starting at 2), `world` and `not_world` (the compound's memory), `flag` and `not_flag` (tonight's
flags), `room`, `moment`, `event` (for lines: the event being played), `modes`,
`night_time_at_least`, `calm_member_here` (a calm member stands in the room), `dispatches_at_most`
and `dispatches_at_least` (dispatches the office has had), `dispatch_has` (lead ids in the dispatch
just sent), `why_mentions` (words in the reason the alert was raised, such as "Infirmary"),
`hurt` and `running` (the reporter), `near_clock` (a wall clock within a few metres),
`visited_tonight` (a room) `office_has_file` (a lore file the office holds) and `can_ask_for_lauds` (the Lauds Key is carried and the reporter has read why it matters: the third ending is open).

Timing: a `night_time` event fires at `at_seconds`. Any event may also have `or_at_seconds`: it
fires at that time if its own trigger hasn't come first (R03: the Welcome Hall, or six minutes in).

### Steps

| Step | Fields | Does |
| --- | --- | --- |
| `wait` | seconds | Waits (paused with the game). |
| `sound` | cue, volume_db, lead_seconds | Plays a sound, then waits lead_seconds (the "heard first" rule). |
| `stinger` | name | A music stinger. |
| `message` | line, seconds | A line at the bottom of the screen. |
| `caption` | line, seconds | A line typed out in brass. |
| `say` | line | A line of dialogue; the game waits for the action button. |
| `lights_dip` | | The lights dip, as the compound wakes. |
| `hold_player` | seconds | Takes the stick, 3 seconds at most. |
| `flag` | key | Sets a flag for tonight. |
| `remember` | key | Sets a flag in the compound's memory. |
| `fire` | event | Chains to another event (it skips the gap). |
| `beat` | name | Plays a longer beat, `beat_<name>()` in `scripts/story_beats.gd` (R01's watch, R02's tray, R03's count, R04's look down, R06's turn, R07's nurse, R10's gate, S01's man in the raincoat, in `scripts/stringer.gd`). The validator checks the beat exists. |

## A line

```json
{
  "id": "ashgrove.speakers.infirmary.later",
  "speaker": "ashgrove_speakers",
  "when": {"reporter_at_least": 2},
  "priority": 20,
  "once": false,
  "text": "Reporter number {n}. Number {n_prev} wrote clearly and stopped at the {last_room}."
}
```

A step names a key, such as `ashgrove.speakers.infirmary`. The runner looks at the line with that
id and at every line whose id starts with it and a dot, keeps those whose conditions hold, and
picks the highest priority, then the one with the most conditions. A line marked `once` is said
once to each player. Placeholders: `{n}` (the reporter's number), `{n_prev}`, `{last_room}` (the
last room the reporter before reached), `{time}` and `{name}` (tonight's reporter's name),
`{next_name}` (the next reporter's), `{prev_surname_caps}` (the last reporter's surname, in
capitals, for the telex) and `{list}` (filled by the beat that shows the line). Lines that tie on
priority and conditions are a pool: the night picks one, the same one for the same seed.

Numbers and names: only the Courier says a reporter's name. A line may use `{name}` only when its
speaker is `courier`, `editor`, `telex` or `press` (`COURIER_SPEAKERS` in story_events.gd), and no
other speaker's line may contain a surname from the name table. The validator refuses both.

The line table stands in for a translation table: the game has no translations yet, and every
event already names its text by key, so a Godot translation file can be made from it later.

## The time

It's always 11:52 P.M. inside the compound (Jaime, Dec 22: "Yes, always 11:52"). When writing a line or a file:

- **Inside, every clock and every note says 11:52.** `GameState.clock_time()` (`{time}`, `{clock}`) never changes. A log kept in the house gives 11:52 once, not against every entry: five in a row read like a mistake (Jaime, Dec 23).
- **It's always the Quiet Hour.** Nobody says it's nearly here, over, or due.
- **The bell calls the services, not a clock:** Vespers, Compline, Matins. "Come back when the bell rings for Compline" is fine; "at ten" isn't. Lauds, the morning one, hasn't been rung since 1930.
- **The calendar goes on.** Dates, "last Sunday" and "every night" are fine. It's never morning in there.
- **Outside, time runs:** the newsroom, the road and the gate in the intro, and the Courier's front pages.
- **How long something took** is said by whoever has a working clock: the office ("22 minutes by our clock, none by theirs") or the Observer's tape. Use `GameState.minutes_of(seconds)`.
- **Where morning may come:** the Long Night (its bell rings Lauds) and an ending where the bell is rung.

`tests/test_stopped_clocks.gd` reads every string in the game for these.

## The first reporter

Reporter 1 is the first the Courier sends, so they have no colleagues before them (Jaime, Dec 26: "I'm the first one the courier sent so he has nothing to read"). Only Walter Penn went up before, in 1964, and he's history: the letter, the editor and the house may name him. When writing a line or a file:

- **Nothing reporter 1 can hear or read speaks of an earlier reporter**: no colleagues, no "the last one", no numbers before theirs. Give such a line `"reporter_at_least": 2`, and reporter 1 a line of their own if the moment needs one (`"reporter_at_most": 1`).
- **A file** (`lore.gd`) or **a room find** (`room_finds.gd`) that needs other words for reporter 1 has them in `first`: `[words, other words]`. A file that makes no sense before reporter 2 is `"when": "later"`.
- **Whoever says they've read the reporters' words has to have been sent some.** `GameState.sent_tonight()` says whether this reporter has sent anything, `GameState.sent_before_tonight()` whether anyone before them did. Father Ashgrove's greeting (`main.founder_opening`) follows both.
- **The man in the raincoat** is the Gazette's, the other paper in town: the Stringer. Nobody else may wear the raincoat or carry the Gazette's card.

## The man in the raincoat (S01)

Reporter 1's last scene before the house wakes (Jaime, Dec 28: "it should be as close to the point where the kept become hostile. it should be one of the last scripted events"). It has no room of its own: it plays behind whichever of the first three locked doors is opened first.

| Door | Where he lies | Carried out to |
|---|---|---|
| Records Room (Brass Key) | the Records Room | the Basement Stairs. Outside the room, it's Ames who is waiting (R06) |
| Infirmary (Infirmary Key) | the Infirmary | the lift if it has its fuse, or the other door |
| The Grounds (Vespers Key) | the first room out there that isn't a safe one | the way to the works |

**They come for him** (`scripts/stringer_carry.gd`; Jaime: "this scene should include the Kept coming and taking the body down to the lab"). Two of the members come in by the door that leads to the lab the shortest way, lift him and carry him out. It starts when there's nothing left to ask Ames, after 40 seconds, or when the reporter tries a door, so nobody misses it. The house wakes a moment after the door shuts behind them. What drips from him stays on the floor, there and in the Lab Corridor, as far as the door marked OUT OF SERVICE.

- **The alarm waits for him.** `main._rouse` asks `stringer.hold` first. Turning the key would have woken the house on the spot; on this one night it's kept back until he has been found, and never longer than that room. Attack Ames and it sounds at once, and nobody comes for the man: he's gone when the reporter comes back.
- **Ames gets there first.** Once the Brass Key is in hand and R02 (the tray) has played he leaves the East Hallway, out of sight. Until then it's an ordinary hallway, and he says his ordinary lines.
- **If Ames was fought or killed before**, the man is found alone, and is gone once the reporter has left.
- **After it, nothing calm.** R03 (the count) is held back once he's been found (`not_flag: man_found`). What can still play on that night is the house waking (R04, R09), the editor's wire (R05), the turn (R06), the nurse and the sleeper (R07, R08) and the Grounds' own three (G01 to G03).
- **A night saved before the move** that had seen the scene in the hallway counts it as done; one where the house was already awake goes on without it.

`tests/test_first_reporter.gd` reads every line, file and find for these.


## The Stringer (Bath No. 3)

Where they carried him, and what comes of it (Jaime, Dec 28: "the player should then have to fight this npc in a boss battle", "he turns and becomes a monster"). The lab's painted-over door marked OUT OF SERVICE is the old sanatorium's treatment bath (`scripts/bath_hall.gd`). He's face down in it; he gets up (`scripts/stringer_boss.gd`).

| What he does | The tell | How not to be hit |
|---|---|---|
| The flash | He stops, his head comes up, his arms go back, and something whines higher and higher. "Look this way." | Turn your back, or put a pillar between you. Caught, the picture goes white and he rushes you. |
| The sweep (1) | The long arm goes back behind him | Step back: it reaches 2.35 m |
| The club (2) | The swollen arm goes up over his head | Step to the side, then hit him while it's down |

- **He blinks.** The first time he's seen there's no line for his getting up. Then the picture goes close on the camera in his face, its shutter comes down and goes up again like an eyelid, and the reporter asks whether he's winking (Jaime, Dec 28: "Go with blinking"). It stays a habit through the fight: one soft click every few seconds while he walks, never while the flash whines, so it's no warning of anything.
- **Water is what's wrong with him.** Two switches on the walls put a current through the bath, and later through the puddles he leaves. It takes 16 of his 108, holds him for three seconds, and everything else counts for more meanwhile. Each switch takes 13 seconds to build again (its lamp goes green). It bites the reporter too if they're standing in water. The switches alone are enough to beat him; so nobody needs a gun, and nobody can run out of a way.
- **Bullets are the long way round** (Jaime, Dec 28: "Yes, make him tougher"). It takes about thirty-six revolver rounds or twenty shells and no switch at all, more than anyone has on them down there; a switch is worth five rounds. Every four rounds or two shells that hit bring him, with a scream, out of the bath for whoever is shooting: standing still to shoot costs ten pieces of health. Seven hits and no switch thrown yet, and the picture says what's on the wall; fourteen, and a hint says it plainly.
- **Two halves.** He keeps to the bath until he has lost half, unless he has blinded you or been shot at too often. Then he climbs out and comes faster. Nothing takes him past half before that, so nobody can miss it.
- **He has the Trial Keycard**, so he's on the road to the end. It lies in the lab as it always did until they take him down, and is on him from then. Beaten, he drops it with his **flashgun** (three bulbs: everyone hostile in the room stops where they stand), and his raincoat stays, with a page in the pocket that has nothing after BY.
- **Who meets him.** The first reporter, once he's been carried off. Every later one, from the start of the night, until one of them beats him. Never a compound whose Monitor Room was open before v0.9.62, nor Hardcore, the Randomizer or the endgame's modes: there the door stays painted over and the card is where it was.
- **The night decides.** `GameState.flags.bath` ("below" or "beaten") is saved with the night, and `settle` puts the compound's memory right with it, so a night picked up from its typewriter never has the card on a man who's gone.
- **Modern** saves nothing while the fight is on: the last save is the corridor outside, with him still in the water.
- **Flashes.** Settings > **Reduce flashing** turns every full-screen flash into a slow dimming, and the current's threads are drawn once and don't jump. Without it a flash is one flash that fades; nothing in the fight flickers.
- **Debug > Fight the Stringer** goes straight there, beaten already or not.

## Reactive lines

A resident who is spoken to, or who turns at Uneasy, asks the runner for a line: `talk.<speaker>`
or `turn.<speaker>`, where the speaker is `ames` (the hallway member), `kell`, or the resident's
kind (`member`, `nurse`, `worshipper`, `benefactor`). The line is picked like any other, from those
nobody has said yet tonight, and one resident says two of them at most. Every kind of evidence has a
member's line (`office_has`) and a wire back from Frank (`telex.reply.*`), and reporters three to ten
have lines of their own. When the reporter speaks to them
it comes after their answer, in place of a parting line, and when they speak first it is the one
line they say.

## Talk lines (v0.9.27)

What residents say when the reporter talks to them, or when they speak first, comes from the
`chat.<speaker>.<part>.<name>` lines, so nobody repeats one fixed conversation. The speakers are
`member`, `ames`, `nurse`, `kell`, `worshipper`, `benefactor` and `choir`; the parts are:

- `first`: the first time the reporter talks to them. The line's `ask` is the reporter's question
  and `text` is the answer (the choir has no `ask`: they never answer). Only `first` lines take `ask`.
- `again`: one short line each time after that.
- `notice`: what they say when they speak first, often followed by a `tell`.
- `tell`: what the reporter sees them do (narration, no quotes).
- `parting`: added after the answer about 7 times in 10.

A first talk is the question, the answer, then a reactive line if one holds or else maybe a parting.
Picks come from the night's `chat` stream. A line nobody has heard tonight comes first; when a whole
pool has been heard it starts over, without the line that resident said last. Lines with a `when`
weigh more (1 + 2 per condition + priority), so a room's own line usually wins there. `kell` also
draws from the `nurse` lines. Besides the usual conditions, `region` matches the resident's home
room's region (`residence`, `grounds`, `lab`, `crypt`), and `room` matches their home room.
`{He}`, `{His}`, `{he}`, `{his}` and `{him}` become the resident's pronoun.

The validator checks the ids, the parts, `ask` only on `first` lines, the regions, and at least 4
plain `first` and `again` lines for each speaker. `tests/test_talk_lines.gd` checks the rotation,
the areas and that a seed always says the same.

## The evidence board

`story_events.gd` keeps `BOARD`: the three things the true ending needs (the consent forms, the
trial tapes, and one of the sermon reel, the cornerstone or the congregation photograph), the same
test as the founder's verdict. `board_text()` writes the page in every reporter's folder (the
`evidence_board` lore file), and `board_text(true)` the short line shown after the night's opening
or added to the briefing screen. Its words are the `board.*` lines.

## Jaime's decisions (v0.9.30)

- **L08_her_water** hangs on `{"slot": "wellhead", "moment": "wellhead_reached"}`. The Well Shaft template carries the `wellhead` tag and is a special room of the Crypt (regions.gd), so it is planned every night; its build leaves a `wellhead` Marker3D on the water. story_beats.gd announces the moment when the reporter comes within 1.7 m of it, and `beat_well` plays the hum (`well_hum`), the line `lenore.well.heard`, the glimpse (a pale shape built at run time, never in the merged room mesh) with `well_splash`, and `lenore.well.glimpsed`.
- **The last reporter's things:** `end_night` keeps `meta.last_carried` (their stacks and unsent leads) when they were caught, and drops it when they got out. While it waits, the turned reporter in Cold Storage is always placed. Finishing them calls `main._recover_last_carried`, which takes everything back (`GameState.recover_last_carried`), leaves what doesn't fit on the floor, and says `former.recovered` and `former.recovered_left`.
- **The founder on Clara's letter** is gone (`ashgrove.sanctum.clara`): it stays unspoken.
- **The tonic** is an item (`tonic` in GameState.ITEMS, `costs_name`). `GameState.drink_tonic` adds the reporter's number to `meta.nameless`, and `reporter_name` gives "Number N" for them from then on.

## Below, and outside (package 7)

`scripts/story_beats_below.gd` extends `story_beats.gd` (the runner makes one of these) and holds the
beats of the Lab, the Crypt and the Grounds. New moments: `keeper_hunts` (a stretch of the Keeper's
hunt opens), `forms_taken` (the consent forms, once read), and `seal_set` and `lift_ride`, which now
fire. New condition: `kind_here` (someone of that kind is in the event's room).

- **L01_going_down** asks `_travel` for a longer ride through `main.ride_hold` and draws the shaft over the black.
- **L02_on_the_screen** holds the second live screen (`_feeds[1].held`) on the Lab Corridor and walks a stand-in Keeper down it.
- **L03_red_lamp** and the barred door (**X03**) shut a door with `main.shut_door(d, kind)`, whatever its lock says, and open it with `open_door`. `L03` never takes the only way out of a room, and lasts 40 seconds. `X03` is `place_bar()`, from reporter three: one of the Infirmary's two doors, from the `barred` stream, kept in `flags.keeper_bar`; the other door is always the way round.
- **C02_keep_singing** says the line; `music.gd` lowers the choir a tone for each seal by itself (`tone_for`). **C03_the_door_takes_three** calls `Music.hush_choir(1.0)`.
- **G01_the_river**, **G02_the_small_stone** and **G03_the_rope** belong to rooms that don't stand every night, so their anchor is a slot and `when.room` names the room.
- Once the strays have been let out (`egg_strays`), the gap under the Kennel's boards goes through to the Grounds' safe room on every later night (`_build_dogs_way`).

## The way out (packages 8 and 9)

`scripts/last_walk.gd` (`main.last_walk`) holds what happens after the last word is said to him. All three endings are now reached on foot, at the front door:

- **expose** and **his_story**: his conversation in `main.gd` ends in `last_walk.begin(kind, then)`. Nobody attacks, the typewriters have nothing left to send, one way out is open (`way_out`: up the Founder's Stair, through the Chapel, the Welcome Hall and the Foyer) and every other door says it isn't the way. People stand along it, each with one line (`walk.*` in `lines.json`). The ending itself (front page, credits, post-mortem) runs from `_go_out`.
- **morning** ("The morning rung in"): with the Lauds Key carried and one of the files in `WHY` read, his conversation has "She wanted to ring Lauds." (`LAUDS_ASK`). He gets up. Two of the Kept come into the Chapel and the warden follows. In the Belfry the rope is untied, the pin comes out of the tower clock, and the bell is rung: the minute goes by, it's 11:53, `_break_day` puts the sun in the windows and the clocks go. The ending is recorded as `morning`; the story that ran is still to be written.

**The time.** 11:53 may be said or shown only after the bell (and by the Sanctum's clock on nights after the story has run). Everything else in "The time" stands.

**The first reporter.** Nobody on the walk mentions an earlier reporter to number one. `press_photo.gd` puts the ones who stayed in his front page's photograph from reporter five on.

Two rooms are always there: the Founder's Stair (behind his desk, and up to the Chapel) and the Belfry (up from the Chapel). Both open with the Lauds Key.

`tests/test_last_walk.gd` plays all of it (`ONLY=rooms|his_story|expose|morning|after` for one part), and `tests/verify_play.gd -- --ending morning` does it with real key presses from the title screen.

## Tests of other systems

Main rebuilds the runner each night, so a test that isn't about the story sets
`load("res://scripts/story_events.gd").muted = true` before it loads main. A muted runner fires no
event and gives no reactive line.

## What the runner keeps

- Tonight's events: `GameState.flags.story_fired`, `{id: seconds into the night}`. A typewriter
  save keeps it with the night's other flags.
- Between reporters: `GameState.meta.story`, the compound's memory: `ever` (once-ever events, by
  reporter), `lines` (once lines heard) and `june` (the June counter). No event writes a save. Modern's
  autosaves wait while an event plays, and keep the ones waiting their turn (`waiting`, `take_up`).

## Firing one by hand

Builds with the Debug menu only (see the README): pause menu > Debug > Fire a scripted event. It fires the event in the room
you are in, whatever its trigger, conditions, count and spacing say. From a script:
`main.story.debug_fire("R04_the_bell_below")`. The shot tool uses this for clips.

## The shot tool

`tools/shots/shoot_events.sh <folder> <event id>...` (under `xvfb-run` on a machine without a
screen) starts a night, marks the events before this one as played, puts the reporter where the
event plays, fires it with `debug_fire`, and saves a frame every 0.2 s. It makes
`<id>_sheet.png` (one frame a second) and `<id>.gif` (the clip at 5 frames a second).
`SEED=n` picks the night. The improvement plan's shot tool would also record the sound; this one
records pictures only.
