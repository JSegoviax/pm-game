# P.M.

A short survival horror game in the spirit of the original Resident Evil and P.T. A reporter investigates an occult group's compound and finds it nearly empty. It is not empty.

Built with Godot 4.7 (Compatibility renderer, GDScript) for desktop browsers first.

## Run it

1. Open Godot and click **Import**.
2. Choose this folder's `project.godot`, then **Import & Edit**.
3. Press **F5** (or the ▶ button, top right) to play.

## Desktop builds (Windows and Linux)

The project includes export settings for Windows and Linux (`export_presets.cfg`). Each build is one file with the game packed inside, and the tests are left out.

1. In Godot, open **Editor > Manage Export Templates** and click **Download and Install** (first time only).
2. Open **Project > Export**, pick **Windows Desktop** or **Linux**, and click **Export Project**.
3. Builds land in `build/windows/PM.exe` and `build/linux/PM.x86_64`. The `build/` folder isn't committed.

From a terminal:

```
godot --headless --path . --export-release "Windows Desktop" build/windows/PM.exe
godot --headless --path . --export-release "Linux" build/linux/PM.x86_64
```

The Linux build also runs on Steam Deck. A build has no debug menu unless `debug-tools.txt` sits beside the game (see Debug menu below). The title screen has a **Quit** option in desktop builds.

## Controls

| Action | Keyboard | Gamepad (Xbox / Steam Deck) |
|---|---|---|
| Walk the way you press on the screen | W, A, S, D or the arrows | Left stick |
| Tank controls: walk forward / back, turn | the same keys, with **Settings > WASD** on Tank | D-pad (and the stick, with **Stick movement** on Tank) |
| Run | Hold Shift | Hold B |
| Quick 180° turn | Tank only: hold back, tap Shift | Flick the right stick down, or hold back on the D-pad and tap B |
| Open doors, talk, pick up, shove | E, Space or Enter | A |
| Items | Tab or I | Y |
| Use the best medicine you carry (not with a weapon raised) | H | X |
| Raise a weapon | Hold Q or right-click | Hold L2 or R1 |
| Map (opens straight away, no pause menu) | M | L1 or View |
| Back / close | Esc | B |
| Performance stats on/off | F3 | |

The game shows this list too: **Controls** on the title screen, at the top of Settings and in the pause menu (v0.9.56).

The version number and performance stats (FPS, CPU and GPU frame time, draw calls, memory) show in the top right.

## How a night works

- Every night is one reporter's attempt. It starts at the front door, with a new seed that decides where the key, supplies and evidence are, and where the resident stands.
- Evidence (notes, ledgers, slips) goes in your notebook. It only counts once you send it home from a safe-room typewriter. Sending doesn't end the night.
- If the reporter dies or goes missing, there's no going back to a save. The post-mortem reviews the night, and the next reporter is sent, briefed on everything that reached the office.
- The compound remembers. Doors and locks you open stay open for every reporter after you. A code you send home stays the same, and the next reporter knows it.
- The typewriter can also pause the night so you can quit and pick it up later. Pausing never protects you from death.
- **Classic or Modern** (v0.9.59): New Game asks how the game saves, and **Settings > Game mode** changes it any time. Classic is the paragraph above: only a typewriter saves. Modern also saves by itself when you come into a room, pick something up, clear a room or send evidence home, so closing the game costs you a moment and not the night. Nothing else is different, and dying still ends the reporter. See "Classic and Modern" below.
- **Start over** on the title screen erases everything and begins again from the first reporter.

## The compound

- **Foyer** → East Hallway, Welcome Hall
- **Welcome Hall** (the benefactors' entrance: donor wall, the founder's portrait) → Chapel
- **Chapel** (pews, the front rows roped off for benefactors, the altar and speakers) → Infirmary (locked)
- **Infirmary / tonic lab** → Dormitory (locked; one Infirmary Key opens both doors)
- **Dormitory** (residents asleep in their bunks; walk too close and one stirs, back away and he settles) → East Hallway
- **East Hallway** → Records Room (locked)
- **Records Room** (safe room, typewriter) → Basement Stairs, down to a chained gate

## Below the gate (v0.6)

The Infirmary's south wall has a service lift down to Perennial's lab. Below the lab is the old crypt, and at the bottom is Father Silas Ashgrove.

- **Lab Corridor** → three side rooms and a sealed door, then **Cold Storage** at the far end
- **Trial Ward** (subjects asleep on gurneys; they stir like the dormitory sleepers) holds the consent forms
- **Monitor Room** (keycard door; two live screens, one of them showing you) holds the trial tapes, the iron key, and the Observer, the scientist who ran the trial and took the tonic himself. He only watches.
- **Staff Lounge** (safe room, telex to send evidence home)
- **Cold Storage** → the chained gate (lift the chain off once and it's a shortcut to the Basement Stairs for every reporter after you) and the iron door down to the crypt
- **Ossuary** (the cornerstone: *founded 1931 by Father Silas Ashgrove*) → **Choir Nave** → **Ashgrove's Sanctum**

**Every night is laid out differently, like Hades.** The floors always come in the same order, but the lab corridor's doors lead to different rooms each night (one is always sealed), and every room below draws one of two or three hand-built layouts: different furniture, blocked paths, partitions and hiding spots. The Sanctum never changes. It's a set piece, like a boss room. All of it comes from the night's seed, so a paused night comes back the same.

**Father Ashgrove wants the story printed.** A headline about a man who has lived since 1931 sells his tonic. He talks rather than fights, and what he does depends on what the office already has:

- **Both the consent forms and the trial tapes, plus proof of who he is** (his reel or the cornerstone rubbing): the story runs, and it's the one he can't use. This is the true ending.
- **Only part of that:** he rings a bell and the choir comes for you.
- **You carry the Lauds Key and know what his daughter asked for** (v0.9.55): tell him, then ring the bell in the Belfry. The minute goes by, and it's morning. This is the third ending.
- **Nothing about the trial:** he offers you his story. Write it and the night ends with his headline; refuse and the choir comes.

**The upstairs rooms vary too (v0.6.1).** The doors between rooms stay where they are, so the map is always the same, but each room draws a layout every night:

- **Foyer:** the meeting table, the table shoved against the east wall, or folding chairs in rows facing the sigil
- **East Hallway:** benches along the walls, or a cabinet toppled across half the hall
- **Records Room:** the typewriter desk on the west side or the east side, with the padlocked shelves opposite
- **Welcome Hall:** the armchairs by the donor wall, or across the hall with the lectern by the chapel doors
- **Chapel:** pews either side of the aisle, one block of pews down the middle, or pews stacked against the walls with chairs in a ring before the altar
- **Infirmary:** a ward of beds, or a bottling floor with two beds left
- **Dormitory:** rows of bunks, or crowded with bunks and singles

Residents stand, and items land, on spots that belong to each layout. The Basement Stairs never change.

Items and evidence land on marked spots that change every night. Keys always land where they can be reached.

Every door has a lamp above it. A red lamp means the door is locked.

**Cameras are checked automatically when the level loads.** Wherever you stand, the active camera must keep the reporter on screen, and when you walk up to a door, it must be in view. Where a hand-placed camera fails, the game picks a better angle from the room's corners and walls (splitting the area if needed) or adds a door camera. The plan is made once per room layout and reused whenever that layout comes up again. A door can be marked `hidden` in its lock settings when hiding it is deliberate.

**Dialogue waits for you.** Each line stays up, with the game paused, until you press the action button.

## Puzzles and the item screen (v0.8.3)

Five puzzles in the old survival horror way: the clue is in a document or on a wall nearby, the
answer changes every night (it comes from the night's seed), and once one is solved it stays
solved for every later reporter. Nothing attacks you for a wrong answer, except where the
puzzle says it will.

- **Chapel, the hymn board.** The Order of Service by the chapel doors in the Welcome Hall names tonight's three hymns. The hymnal on the shelf under the board numbers them, in a new order each night. Set the board and the reliquary on the altar opens on the **Infirmary Key** (it's no longer left lying around).
- **Welcome Hall, the donor wall.** The guest book on the check-in lectern seats the Founder's Sunday table by gift. Press the plaques of the three biggest givers, biggest first, and a drawer under them gives the **Seal of the Word**.
- **Cold Storage, the coolant panel.** Drawer 12's tag gives the temperature it has to be held at; the panel says what each of three valves does. Get it right and the drawer gives the **Seal of the Blood**.
- **Ossuary, the founders' niches.** The tomb's riddle names one of eight founders by their work and when they were kept; the nameplates say both. Turn that skull and the tomb opens on the **Seal of the Bone**. A wrong skull falls, and the blind Kept hear where.
- **Choir Nave, the Sanctum door.** Its three hollows take the three seals. Ashgrove's Sanctum stays shut until all three are set.
- A reward you found but didn't use comes back to where you found it on a later night. The map marks rooms with a puzzle still to work out.

**The item screen (rebuilt in v0.9.3).** The reporter's kit laid out: a viewfinder with the picked item turning in lamp light, its name and what it is (swings or rounds left), a press pass with the reporter's number, condition and ribbons, eight slots (since v0.9.31) each showing the item itself, the Files folder and any hour keys under them, and the description typed out at the bottom. Press interact on an item for its menu: use it (or ready it) or examine it. Examining fills the page with the item as a model you can turn with the stick or WASD. Some items keep a secret on their other side: their description always hints at it ("there's pencil on the other side of the tag"). Turn it over and look closer. One secret is a hollowed-out hymnal in the dormitory with rounds inside; the others are notes that help with the puzzles or tell the story.

**Rounds are an item (v0.9.11).** Revolver rounds used to be only a number on the press pass, so finding some put nothing in a slot. Now every round carried lies in one slot, as the originals had it: loose rounds on their paper sleeve, drawn one by one up to six (with a card box behind them past that), and the count in the slot's corner. Loose rounds, a Box of Rounds, the rounds in the hollow hymnal and the rounds from a second revolver all go into that one slot, and it empties with the last shot. With six other things carried and no rounds yet, there's no room to pick rounds up. The rounds' menu has Load (Combine with the revolver does the same): it readies the revolver and uses nothing up, since the revolver fires as long as a round is carried. A night paused before v0.9.11 gets its rounds a slot when it's picked up again (or, with a full case, as soon as a slot empties; until then the press pass counts them). `test_rounds` checks all of it.

**Combining (v0.9.4).** Some things are only half of something. Pick one, choose Combine, then pick what to put it with. Bandages soaked in iodine make a Field Dressing (it restores twice as much), and Friction Tape wound round a weapon's grip gives it four more swings (once per weapon; the letter opener never needs it). The iodine and the tape turn up on spots nothing else took that night. Rounds, ribbons and revolver parts still sort themselves out when you pick them up (rounds go into the one slot of rounds). `scripts/combine.gd` holds the recipes; `test_combine` checks them through the item screen.

**Puzzle close-ups (v0.9.5).** The hymn board, the donor wall and the coolant panel show a drawing of themselves beside their menu: the numbers slot in as you turn them, pressed plaques sink, the gauge's needle swings as the valves turn. The drawings are in `scripts/puzzle_art.gd`; any menu can show one with `hud.picture_next()`.

**Files.** Letters, logs, diary pages and notices lie around the compound (`scripts/lore.gd`). Since v0.9.7 none of them lies on the floor: each is put somewhere it belongs, on a table, desk, bed or shelf, pinned to a wall, on a brass plate, or in a drawer, box or trunk that one press opens (a nightstand in the house, a steel cabinet in the lab, a lidded box below), and two files in one room go on different things. Rooms with nowhere to put one get a small wall shelf. The evidence pages are lifted off the floor the same way. Press interact on one to read it; it goes in the Files folder under the item slots, where it can be read again (up from the top row of slots, then turn the pages left and right). Files are read on paper. Files take no slot. A reporter arrives with two papers: Nell Garrow's letter and the assignment sheet. There are 66 files: at least one in every fixed room, and more for the random rooms (the house rooms now, the grounds, lab and crypt rooms once those regions are built). Some are written fresh each night from what really happened: the Observer's log, the last reporter's notebook (from the second night on), the gate book and the roll of the Kept. The story they tell is in the P.M. story bible. Files follow the typewriter rule: what you read tonight goes home as copies the next time you use a typewriter or the telex, and every reporter after that starts with them. To add a file, add an entry to `FILES` in `scripts/lore.gd` (title, writer, date, room, text); another script can also call `lore.add_file()` and `lore.place()`.

**A picture for every file (v0.9.12).** The Files folder used to be a list of titles. Now every file has a picture of the thing itself, drawn in code like the rest of the art (`scripts/file_art.gd`): Nell's letter with its envelope, the boat log with its anchor and cord, June's diary open at the date, the child's prayer card with its lamb, the 1902 brochure, the headstone with NOT HERE scratched into it, and so on for all 66 files and the Easter egg papers, 75 drawings in all, each made for its file. Words on the pictures are set in a five-pixel face so a card can say what it says. In the folder the picked file's picture lies in the viewfinder where an item would, with what it is under it (Letter, Log book, Prayer card) and who wrote it and when under that; the list stands beside it with a small mark on each title (letter, book, notice, card, plaque, stone, music), and on the Deck eighteen titles fit before the list scrolls. Reading a file keeps its picture beside the page, and the pages are now cut by measuring the words in the pixel font against the paper, so nothing runs off it at any screen size. A file read where it lies shows its picture beside the words on any screen 400 pixels wide or more (the Deck and every 16:9 screen); at 320x240 it reads as before. The Easter egg things you read (the specimen jar, the whiteboard, the tall clock) get their drawing the same way. A new file with no drawing yet gets one picked from its title (a letter, a book, a notice, a card, a plaque or a sheet), but `test_file_art` fails until it has its own: add a `_f_<id>` drawing and a `KIND` entry in `scripts/file_art.gd`. To see every drawing on sheets: `godot --path . --rendering-driver opengl3 -s tests/render_file_art.gd -- <folder>`; the folder and the readers with their pictures: `tests/render_file_pictures.gd`.

Pictures of the title, menus, map, item screen, files and post-mortem at Steam Deck size (needs a screen):

```
godot --path . --rendering-driver opengl3 -s tests/render_screens.gd -- ~/Desktop/pm-screens
```

Pictures of every puzzle and the item screen (needs a screen):

```
godot --path . --rendering-driver opengl3 -s tests/render_puzzles.gd -- ~/Desktop/pm-puzzles
```

## Plants and soft things (v0.9.9)

Plants, straw, roots, sacks and coal are built in code by `scripts/plants.gd`, PS1 style: crossed leaf cards cut from one small painted atlas (fronds, broad leaves, herbs, lavender, the bitter herb, dead leaves, ivy and straw), lumpy textured bodies, clay pots, plank planters, ivy up the walls, topiary balls, hedge masses, straw beds and bales, the root knot under the crypt, feed sacks and coal heaps. Each one grows the same way every night from a seed, so a room looks the same each time it's built. Leaves use alpha scissor, so they merge into the room's cells like everything else and cost a few draw calls per room. `tests/test_plants.gd` builds every layout of the garden rooms, stables, root tunnel, cold press and boiler room and checks that no plain green block is left and no leaves cover a pickup. `tests/render_cameras.gd -- <folder> [seed]` pictures every room from its cameras on contact sheets.

## The people (v0.6.2)

Everyone is built in code, like a PS1 model: one low-poly body and a head bent by 13 bones, with a small texture painted in code (a face, cloth, buttons, shoes). Each person is two meshes on one material (v0.9.40; before that they were loose flat-shaded blocks, five or six meshes each).

- **Reporters all look different.** The reporter's number decides the coat (eleven kinds, from a tan trench to a yellow rain slicker, never the same two nights running), colours, hair, hat, glasses, scarf, camera, bag and build. Every reporter carries a notebook held up in front, so you can tell which way they face.
- **The reporter in Cold Storage is the one you played last night,** in the same clothes, soaked, with the smile.
- **The turned** have grey skin, sunken black eyes, a smile that's too wide, tonic at the corner of the mouth and dark veins up the neck, and they reach for you when they come at you.
- **Members** wear pale robes with Perennial's ring on the chest; the **worshipper** red vestments and a white stole; the **nurse** a white uniform, a cap with the green cross and a full syringe; **sleepers** pyjamas; **trial subjects** hospital gowns, a wristband and a dressing where the drip went in; the **choir** hooded robes, surplices and hymnals.
- **The benefactor** is the only one still lucid: a dark suit, a white pocket square and the gold pin.
- **The Observer** wears a lab coat over a shirt and tie, glasses, pens and an ID badge, and holds a clipboard.
- **Father Ashgrove** is tall, thin and stooped, in a buttoned black cassock with the white collar tab and a gold ring, with long white hair and a long white beard.

To see them without playing, render pictures of the whole cast (needs a screen):

```
godot --path . -s tests/render_characters.gd -- ~/Desktop/pm-cast
```

## Classic and Modern (v0.9.59)

A playtester closed the game for a meeting and lost her night. Jaime, 28 Dec 2026: Classic keeps the old games' rules and Modern adds autosaving on entering rooms, picking items up and clearing a room ("Yes, build both modes"). `scripts/autosave.gd`, and the setting `autosave` (off is Classic).

- **Old saves are Classic.** Settings from before there were two modes have no choice in them, and nothing about those nights changes.
- **It's the same one save.** An autosave writes the file a typewriter writes. The night's end removes it, so there is no way back from a death in either mode. Quit to title says where the night picks up.
- **What only a typewriter does** in both modes: send evidence, and keep an hour key or the satchel for later reporters.
- **When it waits.** Until the reporter is free (no door, menu or line holding the game), and until a scripted event, the crushing ceiling or an ending's walk is over. The last save stands meanwhile.
- **Coming back** with the Kept in the room: they're moved four metres off, as when you come through a door, nobody moves until the picture is up, and no blow lands for three seconds after. They're back at their own spots, and the ones you put down are still down. If the Keeper was hunting you he still is, from his first keys. A scripted event that was waiting its turn still comes.
- **Not in** Long Night, Unbroken (one reporter, once, with a Suspend of their own) or Hardcore (its typewriters cost a ribbon).
- **In a browser** each save goes to the browser's storage within a frame or two, so closing the tab loses only what came after the last one. If the browser isn't keeping saves (a private window can refuse), the game says so once.
- `tests/test_modes.gd` runs copies of the game, kills them where they stand and picks the night up in a new one.

## The endgame (v0.9.0)

Once the true ending is found (the story runs), the awake nights get new Kept, and the title screen gets an **Endgame** menu. Saving in the story is still typewriter-only in Classic.

New Kept on the awake nights (scripts/penitent.gd, mimic.gd, choir_pack.gd, shepherd.gd; placed by scripts/endgame.gd from its own random stream, so the story's placements never shift):

- **The Stringer:** the Gazette's man in the yellow raincoat, after the bath they put him in: stretched past seven feet, one arm too long and one swollen, the flash and the lens grown into where his face was. He's in the bath hall behind the lab's OUT OF SERVICE door, with the Trial Keycard on him, on the first night and every one after until he's beaten. The whine means turn your back or get behind a pillar; the long arm swings wide for one, the heavy one comes straight down for two. Throw a wall switch while he stands in water and the current holds him and doubles what you do to him. The switches are enough on their own. He leaves a **flashgun** with three bulbs.
- **The Penitent:** the old bell-ringer, the tower clock's iron face bolted over his chest and head, the pendulum chained to his ankles. The first awake night he kneels in the Choir Nave with his back to you; after that he's in the Choir Nave, Trial Ward or Cold Storage on about 60% of nights. Blows on the clock face do nothing: hit his back (+1 damage). Stand in front and a chime rings, then the slam takes two health and leaves him stuck for 1.5 s. Linger behind him and he sweeps. Each wound that doesn't drop him makes him faster; at three marks he only sweeps. He doesn't reel from shoves. About three axe blows or three rounds to the back put him down. Burn him, axe him or shoot him on the floor and he leaves the **Clock Hand** (4 damage, 8 uses, 2.4 m reach, cracks his face so front hits land) and his confession. Once one is put down, the Clock Hand waits where he knelt on later awake nights. His dragging chain covers your walking steps from the blind Kept in the same room.
- **Mimics:** bodies laid out in two of the Chapel, Trial Ward and Welcome Hall. One in each room is a Kept playing dead: close by you hear it take a breath and hold it. Walk past and it gets up behind you; stand over it and it gets up in your face. Stomp a body you don't trust, or burn it or shoot it, but some really are only bodies, and oil or a round spent on those is gone.
- **The loose choir:** the choir hunts as a pack now, quicker for every packmate near it. Two more join it in the Nave, and from the second awake night three hunt the Lab Corridor. When the pack is close, the humming stops: a second later they all charge.
- **The Shepherd:** a trial nurse with a lantern of green tonic, in the Trial Ward on some nights without the Penitent. The Kept in her light are quicker and get up sooner. She keeps her distance and shoves when cornered. Put her down and her flock reels, lost.

Endgame modes, each in a compound of its own (user://meta_<mode>.json), so the story's reporters and evidence are never touched. Their records (dawn seen, longest Long Night, Unbroken and Hardcore done) are kept in the story's memory and shown in the menu.

- **Long Night:** the awake compound with every door the story opened, and nothing to send. The Tireless are out from Vespers, and the bell rings the hours, each worse: Compline sends the Keeper and lays out Mimics, Matins brings the Penitent, Lauds brings a pack to the lab. Dawn comes 16 minutes in. Dying returns to the title.
- **Unbroken:** one reporter, from nothing to the true ending. The Keeper only staggers when hurt and never kneels. If they die (or write Father's story), the run is erased.
- **Hardcore:** the story again with tougher Kept (8 health, back up in 28 s) who still talk first. Each use of a typewriter, sending or pausing, takes an ink ribbon. Two or three lie in each safe room every night; ribbons stack and don't take a slot.
- **Randomizer:** the story again, in a compound of its own that carries on from reporter to reporter, with the keys, weapons and evidence placed anywhere. The Records key, the keycard and the crypt key go down in a random order, each on a spot you can reach with the doors already open, so every key can be reached before its door. The hymn board still gives the Infirmary Key, and the pipe is still somewhere in the open part of the house. The random rooms between the story rooms change every night as usual; the story rooms' doors stay where they are.
- **Suspend:** in Long Night and Unbroken, the pause menu can suspend the night. Continuing picks it up once, then the save is gone. Hardcore keeps Classic's rule: only a typewriter saves. Modern's autosaves don't apply in these three; they do in the Randomizer and the Inverted Compound.

## Build-up: the compound starts calm

Every night starts **Calm**: residents talk to you, watch you and let you pass. They only attack if you attack them (or fire near them). Story beats raise the alert for the rest of the night:

- **Uneasy** when you first unlock or enter the Records Room: a bell rings below. The hallway member and the dormitory sleepers now turn when they see you.
- **Roused** when you first unlock or enter the Infirmary, or go down the Basement Stairs: the founder speaks over the speakers. The worshipper and the nurse now turn too.
- **Roused** also as soon as you step into the lab or the crypt (the Staff Lounge excepted).
- **Roused spreads** (v0.9.33): the room where it woke turns at once, and the news reaches one more room (counted in doors) for every 20 seconds you spend on that floor. Upstairs and below keep their own time, so coming back up from the lab finds the house still waking, not all turned at once.
- The benefactor and the Observer never turn unless attacked. The choir only turns when Father Ashgrove tells it to.

## Fighting

- **Ready a weapon** from the inventory (picking one up readies it if your hands are empty). Hold **Aim** (Q, right-click, or R1) to raise it: your feet stay planted and you can still turn. Press **interact** to swing or fire.
- **Lead Pipe** (2 damage, 6 uses, 2 m reach) is always somewhere you can reach. **Fire Axe** (3 damage, 4 uses, 2.2 m reach) turns up on about half the nights. Weapons wear out and break.
- **Revolver** (3 damage) is in the house every night, in the Welcome Hall or the Dormitory (v0.9.53; before, it turned up on about a third of nights). It's empty: load it from the rounds you find. It's loud: sleepers in the same room wake up.
- **Extra rounds on unlucky nights** (v0.9.53, `scripts/supplies.gd`). Once a night is laid out, the game counts what its weapons could put down against who is there, part by part, for the whole compound and for the road down that skips the Grounds. A part that comes out short gets a few more revolver rounds, and there are always loose rounds in the open house for the revolver. That's three or six rounds on most nights, and none on about one in five. Not on the awake nights, nor in the Randomizer. `test_supplies` checks it and fights for the numbers it counts with.
- **Shotgun** (v0.9.18, 6 damage up close) hangs on a gun rack in the Grounds' safe room (the Gatehouse or the Groundskeeper's Cottage), past the Vespers door, every night, loaded with two shells. Its **shells** have their own slot, apart from the revolver's rounds: two out in the Grounds every night, more on luck further on (a Box of Shells holds five). It fires a spread: everyone in a wide cone in front, up to three, hardest within 3 m (6), less at 5.5 m (4) and least at its 8 m reach (2). Whoever it hits is stopped for 1.4 s and thrown back. Two shots, then you break it open and load (about 1.5 s standing still); only what fits goes in, the rest stays in the shells' slot (v0.9.31). It's loud like the revolver, and one shell finishes a body on the floor. `test_shotgun` checks all of it.
- **Shove** still stuns. Any hit on a stunned resident counts double, so shove-then-axe puts someone down in one blow.
- **They get back up.** A downed resident rises again after about 40 seconds, weaker. To stop that, burn the body with **Lamp Oil**, finish it with the **Fire Axe** or the **Shotgun**, or put a **Revolver** round into it from close (v0.9.23): stand over it and press interact, or aim at it from a couple of metres with nobody standing in the way. A round is as loud as any shot, so sleepers in the room wake. Oil is used first; then the gun in your hand; then the axe, the shotgun and the revolver.

## The Tireless and the Keeper

Two Kept who don't behave like the rest.

- **The Tireless** (Trial Seven, endurance): pale, long-armed, runs on its knuckles and doesn't stop. It lives in **Cold Storage**. On nights after someone has lifted the gate's chain, another waits in the **East Hallway**, and once the story has run a third prowls the **Lab Corridor**. Its tell: a few metres out it **drops flat and shrieks**, then springs in a straight line for 2 pieces of health. Step out of that line and it skids past, open to a hit. Up close it slashes for 1. It can be put down and finished like any Kept.
- **The Keeper**: the cult's oldest warden, huge, in a rust-brown habit, with a ring of every key in the compound. You **hear him first**: keys, then footsteps that shake the floor. He **comes looking for you** during his stretches and comes in through a door of your room. In **Hardcore** he also **follows you through doors** a few seconds after you; in the story and the other modes he doesn't (v0.9.33): leave the room and he stays behind, gives up after a few seconds, and comes looking again a while later. He walks at a little under your walking pace, and lifts the keys for a slow swing that takes 2 pieces of health. He **can't be killed**: enough damage puts him on one knee for about a minute, and each time in a night **something falls from his habit**, better each time: rounds, then bandages, then a **Heavy Hammer Spring** (fitted to the revolver at once: +2 damage for the night), then a **Box of Rounds** (6). After that, nothing.
- **He hunts in stretches**, not all night. None of it starts until someone has been below at least once. Then: **the house**, once you've been below tonight and come back up to a Roused compound (Father Ashgrove says so on the speakers first: "Nothing that has been below comes back up"), until you go down to the lab; **the lab**, once you have the Trial Keycard, reach the Monitor Room or have been down there a while, until you go down into the crypt; **the crypt**, once you reach the Choir Nave or have been there a while, until the Sanctum; and **the way out**, once you come back out of the Sanctum or the story runs, for the rest of the night. Between stretches he's gone.
- **Losing him** inside a stretch: he won't enter the Records Room or the Staff Lounge (he waits outside about 25 seconds, then leaves), the lift won't take his weight, he won't follow you into the Sanctum, and if you keep ahead of him for over a minute he gives up for a while. Each time he catches up, he follows sooner and walks a little faster.
- Both get tougher and quicker after the story runs (hard mode). `GameState.chase` (0 to 1) says how hard you're being hunted, for the music.

## Easter eggs (v0.9.1, spoilers)

Nods to the games that made P.M.: Resident Evil, Castlevania: Symphony of the Night, Super Metroid, Dead Cells, Blasphemous, P.T., and the day job behind the title. Each one alludes to a moment or a mechanic in P.M.'s own words and looks; nothing copies another game's names, lines, art or music. They live in `scripts/easter_eggs.gd`, with their documents in its `DOCUMENTS` table. The paper ones (the Door Book, the notebook, the sticky note) go in the Files folder once read, as `egg_<id>`. The full plan, with sources, is the Claude Doc "P.M. Easter egg plan".

- **Keeper's log** (Dormitory, the nightstand in the corner): the doorkeeper's book from 1931, his hand getting worse with every entry.
- **The first turn** (reporter 1 only): behind the first locked door you open, someone is crouched over a stringer from the other paper in town, the Gazette. The house wakes right after.
- **At peace** (reporter 1's briefing): the city editor's note says the city can sleep easy.
- **Little Ashgroves**: one plaster figurine of the founder a night, on a free item spot. Smash it with any weapon. After all twelve, the **Courier Letter Opener** waits on the Foyer desk: a quick weapon that never breaks.
- **Observer's lenses**: once you've met the Observer, his spare spectacles are in the Monitor Room. Carry them to Father Ashgrove for one more thing to see, and a lead.
- **Thirteen bells** (Welcome Hall): a tall clock with two ring hollows. The first wedding ring is in the Infirmary or the Chapel; once it's set, the second turns up in the Ossuary (the jar in Cold Storage says where). Both: the clock strikes thirteen and its drawer gives up a 1931 photograph, which also counts as proof of who he is.
- **Subject Zero's jar** (Cold Storage): the lid was pushed off from inside.
- **Ticket 1152** (Cold Storage, from reporter 2): the last reporter's notebook, written up as a bug report.
- **The tonic's roadmap** (Staff Lounge whiteboard) and the **sticky note** on the telex.
- **Eleven fifty-two**: some nights the telex prints 1152 on its own.
- **The long hallway** and **Behind you**: one night in eight after the story runs, the East Hallway's far door brings you back to the near end four times, one thing different each pass.
- **Post-mortem template**: What went well, What didn't, and an Action item for the next reporter. **Compound explored** counts every room any reporter has entered, and goes past 100% (to 111.52%) as eggs are found.
- **Filed in record time**: after the true ending, the file's last page has a photograph that depends on how long the whole investigation took.
- **Keep it or lose it**: turn an hour key over on the item screen.
- **Pressed flat** (Trophy Room, from reporter 2, some nights): the door locks and a false ceiling comes down. The crank under the plaques stops it; left alone, it stops a hat's height over your head with one knock. Someone scratched a note about it by the south door.
- **The strays** (Kennel, on its shut layout, once the grounds have random rooms): three dogs in the pens. Lift the latch and they slip out under the back boards, and the true ending's file remembers them.
- **The procession** (Old Chapel, after the story runs, once the crypt has random rooms): the 1931 founding-day float, with four of the Kept still at its poles. Touch it and they wake.
- **Under the float** (Old Chapel, once the bearers are up): the bell-ringer's first confession, from Founding Day 1931, filed with the other papers. He is the Penitent now.
- **What you left behind** (Hardcore): a reporter who goes missing with ink ribbons leaves a satchel where they fell (or in the last fixed room, if they fell in a room that moves). The next reporter can walk back for the ribbons. If they go missing first, it's gone. The ink ribbon's band carries its own line.
- **Drop-in** (Basement Stairs, some nights from reporter 2): a Kept stands on the steps with its back to the landing. Jump down onto it from the top and it goes down for a free hit. The first time, the post-mortem's "What went well" recommends it.
- **The last edition** (title screen, after the true ending): the Courier's photographer, whom the office never sent in, starts in Ashgrove's Sanctum with a revolver, twelve rounds and two bandages, and has to get out the Foyer's front doors in one go. No typewriter, nothing to pick up, and nothing the run does is saved. Finish it and a second run opens: a walking bottle of tonic with only a letter opener. Each run that gets out gets its own front page.
- The title screen and the credits say what P.M. stands for.

Still to come, once the grounds have random rooms: the strays' crawl-through shortcut to the Gatehouse.

## Steam (v0.9.2)

P.M. is ready to connect to Steam through [GodotSteam](https://godotsteam.com) once it has a Steam App ID. Without Steam (the editor, the plain Steam Deck build) it runs exactly as before. [docs/steam.md](docs/steam.md) has the details and the lists to enter in Steamworks.

- **Achievements:** 20, for the endings, the puzzles, the gate, the endgame modes, the secrets and more (`scripts/achievements.gd`).
- **Steam overlay:** opening it during a night brings up the pause menu.
- **Steam Cloud:** saves live in a folder of their own, `PM-Postmortem`, for Steam's Auto-Cloud. Saves from the old folder are copied over the first time.
- **Steam builds:** `tools/steam/build_steam.sh` downloads GodotSteam's official templates, checks them and builds `build/steam/linux` and `build/steam/windows`.
- **The App ID:** `APP_ID` in `scripts/steam_service.gd`, `0` until Steamworks gives one.

## Settings

On the title screen. Settings are saved separately, so **Start over** never resets them.

- **Reduce flashing** (off by default, v0.9.62): bright full-screen flashes come as a slow dimming to grey instead, and electricity is drawn still.
- **Aim assist** (on by default since v0.9.16): raising a weapon turns you toward the nearest resident who's already hostile, within 45°. Calm residents are never targeted. Settings saved by an older version are switched on once; switch it off and it stays off.

## Sound on the Steam Deck (v0.9.6)

All of P.M.'s music and sound is made in code as it starts, so there are no sound files to go missing. What can go missing is the way out to the speakers: Godot picks PulseAudio (on the Deck, PipeWire answering as PulseAudio) or ALSA once, at start, and if neither opens it plays everything into a silent "Dummy" output. Started by Steam as a non-Steam game, a program inherits `LD_LIBRARY_PATH` pointing into Steam's own runtime, whose older sound libraries can stop Godot from reaching the Deck's sound server.

So a silent start on Linux starts the game once more, with Steam's runtime folders taken out of that path and the sound server's address spelled out (`scripts/sound_check.gd`). It tries once (`PM_SOUND_RETRY` stops a loop), never in tests, the editor or headless runs, and never if a driver was picked with `--audio-driver`. Every start writes a line beginning `Sound:` to Godot's log, `~/.local/share/PM-Postmortem/logs/godot.log` on the Deck, and Settings says so when no output was found. `test_sound` checks when it tries again, what it changes, and that the title music and a footstep reach the main bus.

Since v0.9.22 a start by Steam also tries once more when it only reached ALSA: with Steam's libraries in the way, ALSA can still open a device nobody listens to (the Deck's HDMI port) and play into it with no error. Settings shows the sound output in its help line ("Sound output: PulseAudio"), so a silent Deck can be checked without a log. The web build asks iPads and iPhones to play its sound through Silent Mode and wakes the sound on the first tap (`docs/web.md`).

## The item screen on the Deck (v0.9.8)

The game opens the item screen from its physics step, and the screen reads its own buttons in its process step. Godot hands real button presses over between frames, so both steps of the next frame see a press as new: until v0.9.8, the Y (or Tab) that opened the screen also shut it again in the same frame, and on the Deck Y seemed to do nothing. The screen now ignores buttons in the frame it opens (`_opened_frame` in `scripts/inventory_ui.gd`). `test_controller` sends Deck buttons the way the hardware does (queued, not flushed mid-frame) and checks Y, A, B, Menu, View and Tab on the item screen, the files, the pause menu and the map.

## Scripted events (v0.9.10)

The story's scripted beats are data, not code: `data/story/events.json` lists each event (what it hangs on, what sets it off, what it does, step by step) and `data/story/lines.json` holds every line they show or say. `scripts/story_events.gd` plays them and keeps them 90 seconds apart, out of the safe rooms and puzzle screens, and remembers what has fired tonight and between reporters. The bell below (Uneasy) and the founder on the speakers (Roused) are the first two events moved into data. The format is in `docs/story-events.md`; the build spec's check of all 25 events against the code is `docs/story-spec-check.md`.

## The intro (v0.9.20)

Before a night, the Courier sends you. The first reporter gets the whole opening, about two and a half minutes: Nell Garrow's letter under a desk lamp, the title, Frank Dunleavy's briefing in the Courier's newsroom (the Fellowship, Ashgrove, the tonic, Perennial, Walter Penn and the river, the leased wire, the mission, the press pass), the drive up the Atlas City road with the tonic's ad on the radio, and the gate, where a member has you sign the book and gives you a number. Every reporter after gets the short one, about thirty seconds: Frank names who didn't come back, "Before you left" shows what they sent, and the gate. The action button moves it on, Menu skips the rest; the night still opens at the front doors at 11:52. **Settings > Intro** picks Short (the default), Full every time, or Off, and the title screen has **Watch the intro**. The endgame modes, The last edition, nights after the story ran and loaded nights never get one. Built in `scripts/intro.gd` on its own sets; the words are `intro.*` in `data/story/lines.json`. `test_intro` checks it, and `tools/shots/shoot_intro.gd` saves a still of every shot.

## The briefing and reactive lines (v0.9.15)

Story spec, package 5. `tests/test_briefing.gd` checks it.

- **X01 The briefing:** every reporter's folder has an evidence board from Frank Dunleavy: the three things Legal needs before the Garrow story runs (the consent forms, the trial tapes, proof of who he is), each IN or NOT YET, with a note. Its short form shows after the night's opening, or on the "Before you left" screen. The board uses the same test as the founder's verdict, so it never says the story is ready when it isn't.
- **X02 The post-mortem:** also lists what the reporter had on them.
- **Reactive lines:** residents answer what they see. Calm members speak to a hurt reporter or one near a wall clock, Uneasy ones to a running one; the hallway member (Ames) knows the reporter number and the ledger at the office; Sister Kell wants her key back. The founder never speaks of Clara's last letter; the slit envelope is all there is. June's lines are in the table and wait for package 6.
- **Y01 My gate:** lifting the basement gate's chain from Cold Storage puts the founder on the speakers, once ever.
- Tests of other systems set `story_events.gd`'s `muted` before loading main, so they test only their own system.

## The demo slice (v0.9.14)

All ten Residence events now play from data, from the front door to the chained gate (story spec, package 4). Their longer beats are in `scripts/story_beats.gd`; `tests/test_story_slice.gd` walks the route on 50 seeds and checks that each one fires and does its part.

- **R01 The threshold:** the wristwatch top right ticks from 11:51 to 11:52 and stops, and the lamp over the new front doors turns red behind you.
- **R02 Nobody's in a hurry:** in the first room with a calm member, he crosses with a tray of cups and says a line from the calm pool.
- **R03 The count:** in the Welcome Hall, or six minutes in, everyone stops and the speakers count "Forty. Forty-one. Forty-two." then "And one guest." Move and heads turn; the nearest says "We stand still for it."
- **R04 The bell below:** also, the residents in the room look at the floor.
- **R05 Word gets out:** the typewriter answers your dispatch with the editor's telex; what it says depends on what you sent.
- **R06 He stops smiling:** leaving the Records Room once Uneasy, the member with the tray is waiting. He talks, a close cut shows his smile go, the tray drops and, two seconds later, he comes for you.
- **R07 Sister Kell checks:** a wrong answer on the hymn board brings the nurse; she resets the board and leaves. If the compound is Roused she stays.
- **R08 One stirs:** from the second reporter on, the last reporter's coat hangs by an empty bunk.
- **R09 The founder speaks:** the speech depends on how the alert was raised, the reporter number and the evidence the office holds.
- **R10 The gate:** at the chained gate, the Tireless drops flat beyond the bars, shrieks and springs. The gate holds. In a demo build (the `demo` export feature) the night ends there: an interim report, the next reporter's press pass, and "The gate opens from the other side."

The shot tool makes a contact sheet and a GIF of any event: `xvfb-run tools/shots/shoot_events.sh <folder> R03_the_count R06_he_stops_smiling R10_the_gate`.

## Reporter names (v0.9.13)

Every reporter has a name, from the name table in `data/story/names.json` (`GameState.reporter_name(n)`). A number always gets the same name, a bearded face gets a man's name, no two reporters share a surname, and the names are kept with the compound's memory (`meta.names`). The Courier uses the name: the press pass at the start of the night and on the item screen, the editor's assignment, the post-mortem, the credits, the true ending's byline (tonight's reporter, then everyone the compound kept), the roll of the Kept and the gate book. The Fellowship only ever says the number: Ashgrove, the Observer and the Kept. `tests/test_names.gd` checks the table and that no Fellowship line, in the line table or the scripts, says a name.

## The review build (v0.9.16)

Twelve fixes from the second review (`fable-review.md` in the P.M. design folder), on top of the story build.

- **Saves can't be cut short.** The paused night, the compound's memory and the settings are written beside the old file and swapped in, with the last good copy kept. A file that won't read falls back to that copy.
- **Hits have weight.** A blow that lands stops the game for a few frames and kicks the camera; one that puts someone down, longer. A raised weapon marks who it will hit.
- **Doors are short once you know them.** The first time through a door plays the whole door; after that it is a beat.
- **The black waits say something.** A card while the night is built, and the sounds are made once and kept, so the game opens faster after its first start.
- **The Kept go round furniture** inside their own room instead of pushing at a desk. They still don't follow you through doors.
- **Five rooms are shot and lit by hand:** the Foyer, the East Hallway, the Records Room, the Welcome Hall and the Chapel each have a camera placed for the look of the room, one warm key light, quieter fill and a faint rim light on the reporter. Where that camera can't see you, the usual one takes over. Every other room keeps the formula.
- **Sounds come from where things are:** left or right of the camera, and muffled from the next room.
- **The Deck does less work.** One light a room casts shadows, cameras stop at their own room, and the play log is written off the game's thread. **Debug > Run the speed test** looks through every camera and puts frame times and draw calls on screen and in the play log; `tests/bench_walk.gd` does the same from a terminal.
- **Lines stay up as long as they take to read,** and a long one that is interrupted moves up instead of vanishing.
- **Menus run on a hold, X heals** with the best medicine you carry, the first Kept behind you teaches the quick turn, and the title has the compound's skyline.
- **A Kept on the floor when you pause at a typewriter** is still on the floor, with the time it had left, when you continue.
- **The Debug menu is a switch on the build** (below).

## Item boxes and the pick-up screen (v0.9.26)

Every safe room (each room with a typewriter or the telex) has an item box: a leather trunk with a brass hasp. Every box opens on the same store, so what you put in the Records Room comes out in the Gatehouse. The box holds as much as you like; the reporter still carries eight (ten with the satchel). Putting the weapon in hand away takes up the next one you carry. Rounds and shells go in as one stack each. The box is kept with the night, so it is only saved when you save at a typewriter, and the next reporter finds it empty.

Picking something up shows it turning on a small stage, with Pick up and Leave it. With full hands the choice is Swap: pick one of your things, and it stays on the floor where the new one lay, for you to come back for (a paused night keeps it). Files and leads go straight into your notes as before.

## Talk lines (v0.9.27)

Residents no longer say one fixed conversation. The first time you talk to someone, the reporter asks one of 40-odd questions and they answer, sometimes with a parting line; after that they give one short line each time. Nobody repeats a line until the others have been heard that night. What they say depends on where they are (house, grounds, the Infirmary and the lab, the Chapel and the crypt, and a few rooms of their own), on the alert, on the reporter's number and on what you carry. 210 lines in `data/story/lines.json`, see `docs/story-events.md`.

## Clear camera views (v0.9.28)

No fixed camera looks through something right in front of its lens any more. In the Service Tunnel one camera hung beside the ceiling cable tray, which filled half the screen as a flat dark band, and a Kept could reach you from behind it unseen. Cameras now check what is drawn in front of them: nothing closer than 1 m may cover more than 3% of the frame, a camera placed by formula may not have more than 20% covered closer than 2 m, and no camera may sit inside anything (cameras in the Mausoleum and at the Bell Tower Foot stood inside solid stone). A camera that fails is replaced by one that keeps you on screen and sees clearly. `tests/test_camera_lens.gd` checks every camera on six nights.

## The gold rings, redrawn (v0.9.29)

The Gold Ring and the Small Gold Ring were eight small glowing boxes in a circle, textured with gold. The glow and the item screen's lights pushed that texture to near white, and seen from the item screen's angle the boxes bunched into a lump. Each ring is now one low-poly band, twelve flat sides, in plain golds: a bright top, a deeper outside and a shadowed inside with the engraving scratched in it. It lies flat on the item screen and the pick-up screen, so you see a round band with its hole, and stands on its edge where you find it, as before. `tests/test_ring_look.gd` checks the shape and colours; `tests/render_keepsakes.gd` renders both rings and the spectacles.

## Jaime's story decisions (v0.9.30)

Four of Jaime's answers to the story spec's open decisions (12 Dec 2026). The fifth, the bell ending, is built (v0.9.55).

- **Clara's last letter stays unspoken.** The founder no longer mentions it in the Sanctum. The slit envelope in her letters is all the player finds.
- **The last reporter's evidence is everything they carried.** A reporter who goes missing is the turned reporter in Cold Storage the next night, and is always there while they have something on them. Put them down for good and everything comes back: the evidence they never sent, their weapons, rounds and medicine. What doesn't fit is left on the floor beside them. Once a night. Their notebook says so.
- **Lenore at the wellhead (L08).** The Well Shaft is in the Crypt every night, with her small chair facing the water, her shoes and a ring of cups on the rim. Leaning over it, a child is heard humming far down the shaft. Then something small and pale turns over just under the black water and is gone. She is never shown clearly. Once a reporter.
- **The tonic is an item.** Perennial Tonic, a green bottle in the Lab on about half the nights and every awake night. It heals everything, and it costs the reporter their name: from then on they are "Number N" on the press pass, the post-mortem and the credits. X never takes it; the item screen asks once before it is drunk.

## More slots, packs of bandages and fair reloading (v0.9.31)

- **Eight slots.** The reporter carries eight things, in two rows of four, instead of six.
- **The Canvas Satchel** lies on a free spot in the open part of the lab (in the Randomizer, anywhere). Picking it up gives two more slots, ten in two rows of five. It's worn, not carried, so it can be picked up with full hands. A paused night keeps it. Since v0.9.32 the compound keeps it for good once a reporter saves at a typewriter wearing it (as with the hour keys): every later reporter has ten slots from the start, and the satchel isn't put out again (its spot stays taken, so every other pick-up on a night stays where it was). A reporter caught before reaching a typewriter with it hasn't kept it, and the next one starts with eight. Start over takes it away again.
- **Packs of bandages.** Up to three rolls share a slot. Rolls picked up top up a pack before starting a new one; two packs combine up to three (two and two make three and one). Using a pack, or soaking one in iodine for a field dressing, takes one roll. The slot's corner shows the rolls. Quick heal takes from the smallest pack.
- **Guns hold their own.** The revolver's cylinder holds six, the shotgun's barrels two, apart from the rounds and shells in their slot. Loading (Load on the rounds, Combine either way round, or firing an empty gun with rounds carried) puts in only what fits and leaves the rest in the slot: an empty revolver and ten rounds make a revolver with six and four rounds left. A partly loaded gun takes only what it has room for. The revolver arrives empty and the shotgun loaded, as before; firing the last round in the cylinder loads it again by itself from what you carry (about 1.4 s). The gun's slot shows what's in it; the readout says "Revolver: 6 loaded, 4 rounds spare". A box, a swap or a second gun keeps what was loaded in it. A night paused before v0.9.31 puts what each gun can hold back into it.
- **Debug unlimited ammo covers both guns.** It used to cover only the revolver: the shotgun still counted down its two barrels and stopped to load after every second shot. Now neither gun ever empties or loads while it's on.

`test_packs`, `test_rounds`, `test_shotgun`, `test_item_box` and `test_debug` check all of it.

## Coming back up (v0.9.33)

Jaime's Deck play (13 Dec 2026): after the lift back up, the Keeper came out of nowhere, everyone turned at once, and it wasn't clear what to do next.

- **The Keeper's rule.** The first time you come back up from below on a Roused night, the speakers crackle and Father Ashgrove tells you the doorkeeper's rule, older than his: nothing that has been below comes back up. The lights dip, and only then does the Keeper start his house stretch. A later reporter hears a shorter line. Event `R11_nothing_comes_back_up`.
- **Roused spreads** room by room instead of all at once (see Build-up).
- **Your next lead.** The map shows "Next: ...", with the room it points to outlined in orange, and the item screen shows it under the notebook where the item's own description leaves room (the Files folder always does). It follows the road through the compound (hymns, the Infirmary, the lift, the consent forms, the tapes, the iron key, who he is, the three seals, sending it home, then him) and says "below" or "upstairs" when the next step is on the other floor. None on awake nights or a Long Night. `scripts/next_lead.gd`, lines `lead.next.*`.
- **When the Keeper stops.** While he hunts, the map and the item screen say where and what ends it: going back below ends the house stretch, going down to the crypt ends the lab stretch, the Sanctum ends the crypt stretch, and the way out lasts to the gate. Lines `lead.keeper.*`.
- **What he drops never shuts a door** (v0.9.67). He mostly goes down just inside the door he came in by, and with full hands a thing lying in a doorway can only be swapped, so it kept the door's button for good. It falls clear of the doors now, and never outside the room; a night paused with something already in a doorway opens with it moved.
- **Every typewriter room is safe.** He won't step into any room with a typewriter, the random rooms' included, not only the Records Room and the Staff Lounge. Nor into the Monitor Room (v0.9.66): the Observer always said so, and now it's true. `main.safe_rooms()` is the one list; the Keeper, the danger music, the music and the story runner all use it.
- **He only follows through doors in Hardcore.** Jaime (13 Dec 2026): with him always following, the story was close to unplayable. Outside Hardcore, leaving the room he's in loses him for a while.
- **Knock him down and he goes (like RE3).** Put him down and he drops his item; when he gets up he turns his back and leaves, and doesn't come for you again until the next stretch opens. On the way out, he's gone for the rest of the night. Walk away while he's down and he's gone the same way.
- **What the seals and rings are for.** Each seal's description names the Sanctum door in the Choir Nave; each gold ring's names the tall clock in the Welcome Hall.

## Fair doors, weapon hits and a tidy map (v0.9.34)

Jaime's Deck run of v0.9.33 (14 Dec 2026): enemies by the door hit him the moment he came in, entry text froze him while they closed in, every weapon looked the same on a hit, the map was all over the place, and he never found the Matins Key.

- **Coming through a door is fair.** For 1.5 s after you enter (0.6 s in Hardcore) nobody in the room may start an attack, and while entry text or any dialogue is up nobody attacks at all; the clock starts again for 1 s (0.5 s in Hardcore) once it closes. An enemy within 4 m of the door you came in by (2.6 m in Hardcore) is put back from it first. `GameState.hold_attacks`, `main.clear_doorway`, tests `test_fair_entry.gd`.
- **Each weapon hits differently.** A blade doubles them over where they stand. A club or pipe swings them sideways and pushes them aside. A revolver shot spins them at the shoulder. A shotgun blast bends them right back and throws them furthest. `resident.hit_pose`.
- **The shotgun can take a head off.** Within 1.5 m: 60%, within 3 m: 30%, within 5.5 m: 8%; point-blank shots also do 2 more damage. A headless body drops and never gets up. Tests `test_weapon_hits.gd`, `test_shotgun.gd`.
- **The map is on a grid.** Every room has a cell of its own beside the room it opens off, like a metroidvania map, and doors are straight lines along the gaps between rooms that never cross a room.
- **Keys on the map.** A room where you saw a key and left it is outlined in gold with a small key. Debug > Keys on the map marks every key's room. L1 now opens the map (View still does), and a one-time tip names the button.
- **Hour keys you can see.** The Matins Key in the Security Office (night shift) lay on a console the room's camera never shows; it's on the desk now. The Well Yard, Tonic Lab and Master Bedroom keys moved to spots the camera shows too, and every key is drawn bigger with a stronger glint. Hour keys always land in their region, and Debug > Tonight's answers lists each one's room.

## Sound on the iPad web build (v0.9.35)

Jaime (15 Dec 2026): no sound on the iPad page. A web-only change; the Deck build plays as before.

- **The web build mixes its own sound.** Godot's web default plays each sound effect as a browser "sample" that waits for a small helper script loaded as its own file; if that file can't load in the page, every sound waits forever without an error. The web build now mixes everything in the game, like the desktop does, and plays it through the browser's ScriptProcessor output, which needs no extra file (`project.godot` `[audio]`). The reverb and muffling on the buses now play on the web too.
- **Every tap starts the sound.** `tools/web/pm_audio.js` starts any stopped sound output on each tap, click or key and when the page comes back into view (iPadOS stops it when the app goes to the background), plays one silent sample on the first tap, and loads a copy of a helper script from the page if its file won't load. The play log's Audio line on the web says what it saw. Details in `docs/web.md`.

## Bodies, barks, the warden's cell (v0.9.36)

Jaime's Deck run of v0.9.34 (17 Dec 2026): the Keeper sank into the steps when he went down, a cultist's line paused the game while he was already coming at him, sleepers got out of bed stiff as a plank, the Seal Chamber's open stone led nowhere, the glasses secret was gone once the story ended, and a key's room could float on the Debug map with no way drawn to it.

- **Bodies lie on what's drawn.** The Basement Stairs' steps count as floor for anyone lying down: a body fits itself to the steps under it, tipped along the slope, and the Keeper kneels on the step under his knee. Elsewhere nothing changes. `resident.floor_fit`, `keeper._kneel_on`, the `lie_surface` group.
- **Hostile people talk without stopping the game.** When someone in the room is already after you (or about to be), a line shows as a subtitle and the night keeps running. Story moments with nobody hostile still pause as before. `main._say(line, bark)`, `main.hostile_here`.
- **Sleepers get out of bed.** A sleeper who wakes sits up, swings the legs over the side with the knees bent, and stands up beside the bed, on whichever side is clear (toward you if it can). One struck down in bed stays lying on it. `resident._bed_pose`.
- **The Warden's Cell.** When the Seal Chamber's stone has been rolled aside, the opening goes through to a small room: the warden's stone cot with his habit folded on it, a rail of thirty empty key hooks, the days scratched into the wall, the spring running green along the floor, a box of rounds on a ledge, and a card on the cot in his own hand (file "Card on the warden's cot"). Nobody waits in it. `main.tpl_annex`, `rooms_crypt.build_wardens_cell`, test `test_wardens_cell.gd`.
- **The glasses secret after the ending.** Once the story has run, the Founder isn't in the Sanctum any more; wearing the Observer's spectacles, the newspaper on his desk shows the same thing he would have. `easter_eggs.paper_lenses`.
- **Debug map hints.** With Debug > Keys on the map on, a key's room that no drawn door reaches gets faint gold dots along the way to it from the rooms you know. Normal play is unchanged. `map_screen.hint_links`.

## Title, briefing and Debug menu on the Deck (v0.9.37)

Jaime's Deck run of v0.9.36 (18 Dec 2026): after an ending the title sat off to the right with Quit cut off, the "Before you left" findings read as a wall of capital telegrams ending in STOP, and the Debug menu changed size when a switch was flipped or a screenshot was saved.

- **Menus fit the screen they're on.** A menu was laid out once, when it opened. On the Deck the game can start on a 1920x1080 picture and settle on 1280x800 a moment later, which left the title laid out for the wider screen. Now an open menu is laid out again whenever the screen changes size, so the title is centered and every option fits. `hud._screen_changed`, `hud._relayout`.
- **Menus keep their size.** A menu that comes straight back (the Debug menu after a switch or a screenshot) keeps the size and place it had, and a switch is measured at its longer state, so ON and OFF are the same width. `hud._menu_hold`, `hud._longest_state`.
- **The briefing reads as plain sentences.** Each finding the office has is a short sentence on its own line, the latest first to stay when space is short. The telegrams themselves are still kept (the Founder reads one out word for word). Every lead has a `said` line; older saves' telegrams are matched back to it. `GameState.briefing_notes`, `GameState.said_for`, `main.briefing_text`, test `test_deck_screens.gd`.

## Items you can read at a glance (v0.9.38)

Jaime's Deck run of v0.9.36 (18 Dec 2026): the things in the item screen's slots were too small and too plain to tell apart. The research behind the change (Resident Evil 2 and 4, Signalis, Tormented Souls and others) is in the doc "P.M. items and inventory screen: research and plan".

- **Every item rebuilt.** `item_models.gd` builds each item from flat-shaded parts with a shape of its own: seven keys with different bows (ring, plate, trefoil, star, eye, bell, sunburst) and tags, the pipe, letter opener, fire axe and clock hand, the revolver and the shotgun, rounds and shells one by one (with their box behind when there are many), bandage rolls, tonic and iodine bottles you can tell apart by colour and shape, the dressing, lamp oil, tape, satchel, spring, the three seals with their signs, ribbon, lenses, hymnal, note and the leads. The wedding rings keep their one-band model. `main._item_look` asks `item_models.gd` first.
- **Slots show icons.** `item_icon.gd` gives each item a pose that shows its outline best, an orthographic camera fitted to the slot, and a shader that draws a dark 1-pixel outline and a small shadow. On screens the models are lit by the screen's lamps, not from inside, so their shapes show; in the rooms they still glow a little so you can find them.
- **Slot states.** Empty, full and picked slots differ in fill and edge; the picked icon bobs a pixel. The weapon in hand wears a brass READY tab on the slot's top edge. A melee weapon's wear is a row of pips that turn amber, then red. Counts sit on a small plate.
- **A pulse on the press pass.** The condition line has a heartbeat trace that quickens and sharpens from Fine to Caution to Danger.
- **Item box and pick-up picture.** Both use the same models and lighting; the item box uses the same icons.
- **The wristwatch stays out of the way.** The opening's wristwatch hid a corner of the item screen if you opened it during the first minute; the HUD hides it under a full screen now.
- **Cheaper in the rooms.** An item lying in a room is welded into one mesh with a surface per colour, so its extra detail costs no extra draw calls.
- Tests: `tests/test_item_icons.gd`; pictures: `tests/render_items.gd`.

## Rooms that read at a glance (v0.9.39)

Jaime's Deck run of v0.9.36 (18 Dec 2026), with photos: a ceiling light that seemed to float, plaques and signs nobody could read, a sigil nobody could name, a Loading Dock that read as "a shelf of some sort" with a thing on the ground you couldn't walk on, and outdoor rooms with brick walls under an open starry ceiling.

- **Low flat things can be walked over.** His rule: "If something is on the ground and flat the player and enemies should be able to climb on it". Any solid that sits on the floor, is no taller than 30 cm and is at least 50 cm across gets a ramped collision shape instead of a box, so the reporter and the residents step over pallets, mats and boards. `main._is_low_flat`, `main._shape_for`, `tests/test_low_props.gd`. Taller things (the dock itself, garden beds, stair flights) stay solid: residents steer straight at you and can't climb, so a ledge would be a safe spot.
- **Outdoor rooms have something beyond the wall.** Resident Evil 2 and 3 keep the sky mostly out of frame and close a street with building fronts, fences and shutters. Every room with the night-sky ceiling now gets wall copings, and house fronts with dark and lit windows, sheds and trees standing past its walls against a night sky, placed from the room's own size so a room looks the same every night. `scripts/outdoors.gd`, `D.backdrop`.
- **The Loading Dock reads as a dock.** A poured-concrete platform with a steel edge and a hazard strip, a roller shutter with KEEP CLEAR on it, rubber buffers, yellow bay lines across the yard, a pallet you can cross and a burst tonic crate. No steps: the platform stays too high to climb.
- **Word signs are stencilled on the wall.** At 320x240 a 3x5-pixel letter needs about 10 cm a pixel to be read from a corner camera, so STAFF ONLY, COLD ROOM, TRIAL 7 and KEEP CLEAR are painted in letters half a metre tall. `P.sign` routes the three sign keys to `P.stencil`; signs that hung behind a door or on a wall no camera faces moved.
- **The Greenhouse has a glass roof.** Rafters and glazing bars overhead, and night glass where every pane has its own sky, cloud and bushes. `D.self_lit` shows a dark texture at its own colours; `D.mat`'s glow adds white, which is what washed the panes to one grey-blue.
- **Lights and plaques sit where they belong.** Pendant lights hang on a rod from a ceiling rose and cast no shadow (the shade's shadow read as a hole in the ceiling). Wall lamps have a backplate, an arm and a cloth shade. The Welcome Hall donor wall is one framed board headed THE CIRCLE with five large brass plaques, and brass plaques everywhere are bevelled plates with corner screws.
- **The sigil is a seedling.** A bold red sprout on a pale roundel in its iron hoop. Cutout decals (the sigil, clock faces, candle flames, drains) now show their whole picture once: they had been drawn in metres, so a 1.3 m sigil showed its picture one and a third times and a 40 cm clock showed a corner of its face.
- Also: the Sewing Room's dress form stands on a turned foot, and the Master Bedroom mirror has a gilt frame.
- Pictures: `tests/render_rooms.gd` draws every fixed camera of the story rooms, `tests/render_template.gd` draws one random room through its two cameras.

## Characters with more detail and better movement (v0.9.40)

Jaime's Deck run of v0.9.36 (18 Dec 2026): "These models are too blocky, low resolution. I like the 8bit style but these need improvement. All character models need more detail, better movement." Then: "These enemies still get up like Michael Jackson in moonwalker", "Bodies hover above ground", and "When you use the shotgun on a downed enemy to finish them off their head should explode. The animation should be gruesome and cool".

- **One skinned body per person.** `character_model.gd` builds each person as a low-poly body and a head on a rig of 13 bones (hips, chest, head, upper and lower arms, thighs, shins, feet), about 1,000 triangles in 2 draw calls (it was 6). Shapes are lofted tubes, not boxes: shoulders, a waist, calves, a rounded head with a nose and ears. A 128x128 texture is painted in code for each person: eyes, brows, mouth, cloth weave, lapels and ties, folds in a skirt, shoes. Still flat lighting, hard pixels and the 320x240 screen.
- **Movement.** Everyone bends at the knees and elbows. Walking rolls the foot, sways the hips and counter-turns the chest; the run is its own cycle; turning on the spot takes small steps. Only the reporter you play breathes and shifts their weight standing still (`idle_life`): a body that never stops moving makes its room's shadowed light redraw every frame (the Chapel went from 104 to 235 draw calls with one worshipper breathing). The costliest room is now 169 draw calls (204 before).
- **Getting up in stages.** A body on the floor lies in a real face-down pose, and gets up one of three ways (`floor_pose`: push up and bring a foot under, hips first with the hands walking back, or onto the knees and then up; `resident.FLOOR_STYLE` says who does which, the Tireless goes hips first). Hands and feet are kept on the floor, not through it (`_clear_floor`). Falling is staged the same way.
- **Bodies rest on the floor.** A lying body's lowest point sits on the floor (it used to be a stiff plank held 0.32 m up). On the Basement Stairs it follows the steps under its whole shape, tipped and rolled to fit (`resident.floor_fit`).
- **The head burst.** Finishing a body on the floor with the shotgun always bursts the head (`main._head_explode`, `head_burst.gd`): skull and red thrown in a ring, blood sprayed across the floor away from the barrels, a pool that spreads, the body kicking once, a harder knock of the camera and a sound of its own. It is one MultiMesh (one draw call), and where it lands comes from the night's seed. The compound remembers the body as headless. The Keeper, the Founder and the Penitent keep their heads.
- **The Tireless** is rebuilt the same way: ribs, the spine and its ports, green veins and its number painted on, long jointed arms. The Listener's blindfold, the Penitent's clock face and the Shepherd's lantern hang from the bones (`character_model.wear`), so they go down and come up with the body.

Renders: `tests/render_character_sample.gd` (turnaround, walk, run, the get-ups) and `tests/render_head_burst.gd`. Tests: `test_characters`, `test_bodies`, `test_hit_weight`, `test_head_burst`.

## Rooms you can fight in and doors that fit outside (v0.9.41)

Jaime's Deck run of v0.9.40 (19 Dec 2026): "the enemy in the room is agro and very close to the door. He doesn't move", "There needs to be more enemies in this room. The player needs to have enough weapons to take them all out", "the doors still look like inside doors", "I need the ability to teleport to rooms", and he met the Observer but couldn't find the spectacles.

- **The Kept on the Basement Stairs** (the drop-in, `easter_eggs.gd`) stands 3.5 m up from the gate instead of beside it. It keeps its back to you while you're on the landing behind it, so you can still jump on it. Come down the steps, come up through the gate in front of it, hit it or raise the alarm, and it turns and comes for you (`_drop_watch`). A check of every other enemy (39, three nights) found they all chase once they've turned.
- **The Choir Nave** holds five or six of the choir (it was two or three). Strike one and they all stop singing and turn at once (`main._choir_turns`), as they do when Father rings his bell. Past the crypt door, before the Nave, there's always a revolver (or its rounds, if you have one), a box of rounds, a box of shells and lamp oil (`main._spawn_crypt_cache`, its own random stream). Awake nights keep the endgame's own pack.
- **Outside doors.** Every plain door in an open-air room is now a planked door with a brace and iron strap hinges and a ring latch, in stone piers under a lintel (yards and lanes) or rough timber posts under a little gable (hedges), with a stone step and a lantern on a bracket (`main._yard_door_look`, dressing `door_yard`).
- **The Observer's spare spectacles** turn up in the Monitor Room the moment you first talk to him, the night he tells you he's lost them (before, they came on the next reporter's night).
- **Debug > Go to a room:** pick a part of the compound, then a room, and you're put just inside one of its doors, locks or not.

Renders: before and after pictures in the project's `pm-renders/v0.9.41`. Tests: `test_choir_nave`, `test_easter_eggs` (the stair Kept, the spectacles), `test_debug` (Go to a room).

## The compound, upside down (v0.9.42, spoilers)

Jaime, 19 Dec 2026: "We should have an ending. The whole game should be upside down. Tougher enemies. But with a "Dracula" sword that one shots all enemies." An homage to Symphony of the Night's inverted castle, told P.M.'s way (`scripts/overturned.gd`; nothing is taken from that game but the shape of it).

- **The way in.** Carry the Observer's spare spectacles to Father Ashgrove: his conversation gets **Look at him through the spectacles**. Through the amber glass a small green light hangs over his head, holding him up: Subject Zero, from the jar in Cold Storage (WILL TRY ANY BODY). **Keep looking** and the camera rolls the whole way round as the compound turns over. After the story has run he's gone, so his photograph on the Sanctum's newspaper does the same. Taking the spectacles off leaves everything as it was.
- **A compound of its own** (`overturned`, `user://meta_overturned.json`), like the Long Night: the story's compound with every door the story opened, awake. The same reporter goes on, by the same number and name. The title screen offers **The Inverted Compound** until it's put right. Saving is as in the story: at a typewriter, and in Modern as you go.
- **The Inverted Compound** (v0.9.54, Jaime's Deck run of 26 Dec: "I think it's very difficult to control the game like this. I think we start the game upside down but then the whole game screen should rotate so the player is left with the normal view while understanding that he's in the inverted "castle". We should add that label somewhere as well."). A night in there opens upside down for three seconds; then the whole view turns upright, with the place's name over it, and stays upright, so the controls and every other camera are as anywhere. What says where you are after that: the name on the map and the pause menu, floors and ceilings that have changed places (you walk on the ceiling, the carpets are overhead), portraits on their heads, a green film, and dust that falls upward. A paused night comes back upright at once.
- **Tougher Kept:** quicker (1.75 against the awake compound's 1.4), 12 health, back up in 14 s, and every blow takes two of your five.
- **Dracula's Sword** is in every reporter's hand: one blow puts any of the Kept down and finishes the body for good. Two it doesn't work on: the Keeper only goes down on one knee, and Father Ashgrove takes four cuts (`BOSS_HP`). It never breaks, and a body on the floor is finished with it too. About half its kills take something off (`_dismember`, `severed.gd`): an arm, a leg, the head, or the head bursts.
- **The notebook comes too.** What the office has and what hasn't been sent goes along when the compound turns over, there's always one thing to send home (COMPOUND IS UPSIDE DOWN STOP), and Frank wires back. What's sent from in there counts for the story, and what never is goes to the story's next reporter.
- **The Observer** is turned over too, and knows it: his hair and his tie hang toward the ceiling. He gives away the **Unspent Bandana**: no gun runs dry, everything hits Father Ashgrove three times as hard, and the Keeper can be finished on his knee. (And a revolver, for whoever has no gun.) Each reporter gets it from him again.
- **The Keeper can be killed** in there with the bandana on, and stays dead on that compound's later nights. In the story he still can't. He leaves **the Keeper's Plate**, black iron and silver, which takes half of every blow. If nobody took it the night he died, the Observer has it for the next one. Both show on the reporter and take no slot (`kind: "worn"`).
- **Five and then him.** The green light is in five of the Kept, each in a room of its own, a green orb over the head. Cut one down and the light leaves; the compound remembers how many are down across every reporter. Once all five are, Father Ashgrove gets up from his desk with the light over him and comes for you. Cut him down for the ending, **The right way up**: the Courier's front page, the credits, and the compound put right (the mode is erased, the story remembers it).
- **Debug > Turn the compound over** goes straight in from wherever you stand. **Debug > The Inverted Compound** (v0.9.54, `debug_tools.gd`) picks how the sword's next kills look, puts the bandana and the plate on and off, hands over the sword, and goes to the Observer or the last fight. Also new on the Debug list: **Can't be hurt** and **Put an enemy in front of me**.

Renders: `tests/render_overturned.gd`, `render_sword_cuts.gd`, `render_inverted_gifts.gd`. Tests: `test_overturned`, `test_overturned_wire`, `test_sword_cuts`, `test_inverted_gifts`, `test_debug_inverted`, and `tests/verify_inverted.gd` plays it to its credits.

## The founder's voice, and something in every room (v0.9.43)

Jaime's Deck run of v0.9.40 (19 Dec 2026): Father Ashgrove's line in the Boiler Room "reads very poorly, not what a person who leads a cult and is 100 years old would sound like", and the Burial Niche Gallery "required a key to get into but there is nothing here for the player to discover, experience, unlock, or push the game or story forward. Please audit the game and see how often this happens."

- **Father Ashgrove sounds his age.** Born before 1900, he speaks like a preacher of the 1920s: slow, formal, no contractions, "child" for the reporter, "his law" for the Keeper's rule, the year said in full. Every line he says over the speakers (`ashgrove.*` in `data/story/lines.json`), his talk in the Sanctum, the spectacles secret, the front page's quote and his own letters (the warden's rule, the first sermon) are rewritten; each says the same facts and does the same job.
- **The audit.** `tools/audit_rooms.gd` builds a run of nights and lists what each room holds and which hour key's side door it sits behind: `godot --headless --path . -s tools/audit_rooms.gd -- 41 audit.csv`. On v0.9.40, over 41 nights, 401 of 1,247 visits to a random room found nothing but its doors (32%), and 161 of 371 behind an hour key's side door (43%). 70 of the 103 random room designs were empty on at least one night; the 16 story rooms never were. After this version: none, on the same nights.
- **Every random room has a find** (`scripts/room_finds.gd`): one thing to look at on the room's own furniture, with a page or two of story. Many do something too: leave rounds, shells, bandages, lamp oil or iodine to pick up; give one of tonight's puzzle answers (the Bone Seal's skull, the coolant valves, the hymn order, the donor order); bring one of the region's residents out of the wall, the tub or the vat, already turned; or give a fright. What's been found is kept in `GameState.flags.finds`, so a paused night comes back the same.
- **A key pays for itself.** Jaime's rule (20 Dec): "every room that requires a key should have something in it that expands the story, contains an important item or piece of evidence or at the very least a new peice of lore". Every room a key can lock has a find or a file of its own, so no keyed room is only supplies, and every find tells part of the story (none is a fright alone). On top of that, a room behind an hour key's side door always holds a cache (rounds, shells, bandages or lamp oil, never a weapon), and the roomiest one behind each hour holds that hour's page of **Father Ashgrove's Book of Hours**: Vespers (the Circle is seated by its gift), Compline (don't wake the sleepers), Matins (the three seals) and Lauds (the bell nobody rings). Four new files, each with its own drawing.
- Tests: `tests/test_room_finds.gd` checks every find's data, that no random room is empty on 16 nights, that every keyed room has its cache and each hour its page, and that reading a find leaves its item, brings out its resident or fills in tonight's answer.

## Outdoor rooms are outdoors (v0.9.44)

Jaime, 20 Dec 2026, on the Pier: "It's within a building, there are walls. This should be an open area. You need to review our rooms and make sure the area makes sense. If it's an outdoor space there can be no walls".

- **Every side says what's there.** An open-air template's `edges` names each side (`-z`, `+z`, `-x`, `+x`): `hedge`, `building` (the side of a house you're standing outside, its upper floors above), `fence` (iron railings on a brick plinth, the ground running on into the dark) or `water` (open water to a far bank). Sides it leaves out are hedges in a garden and walls elsewhere; every outdoor room now names its open sides (`scripts/outdoors.gd`).
- **Railings and water draw no wall.** An invisible wall on those sides keeps the reporter and the residents in. A door on a railing side stands between stone gate piers with an arched iron gate.
- **The Pier** is a boardwalk out over the water, water on three sides and the boathouse behind. The Footbridge has water on both sides; the Service Lane runs between two buildings and opens on railings at both ends; the Graveyard, Kennel, Well Yard, Water Tower Base, Bottling Yard and Loading Dock have railings where they had brick.
- **Cameras in an open-air room see out to the sky**, so nothing cuts across it now that the walls are gone.

Test: `test_open_air`. Pictures: `pm-renders/outdoor-rooms/`.

## Real animation (v0.9.45)

Jaime, 21 Dec 2026: "Please review and address the improvements in animation." "At least 10x".

Until now every movement was a sum in code: legs and arms swung on sine waves, a swing of the pipe was the whole body twisting, a shot slid the body back a hand's width, and being hit or killed moved nothing at all. The reporter never held the weapon they were using.

- **Authored clips on our own bodies.** 41 clips from the Mesh2Motion human set (CC0, most by Quaternius) are fitted to the game's rig by `tools/anim/bake_clips.gd` and kept in `data/anim/clips.bin`. The bodies are still built and painted in code. `docs/animation.md` has the source, the licence and how to add a clip.
- **The reporter.** A real walk, run and walk backwards, in step with the ground. The weapon that's ready is in the right hand (the notebook goes away while it is): the revolver raised two-handed and kicking when it fires, the shotgun at the shoulder, the pipe swung up through its arc, the axe and the clock hand two-handed, the letter opener stabbed, the sabre slashed. Loading has its own motion. A shove is both hands and the weight behind them. A blow snaps the head or caves the chest, and the last one drops the reporter to the floor: onto their back, or forward if it came from behind. A hand goes out for things picked up and to the mouth for something drunk.
- **The Kept.** Calm, each stands and walks in their own way. Turned, each takes one of four gaits (a hunched shamble, arms reaching, a drunk's stagger, a limp) and keeps it every night. The blow is one motion: they rear up as they gather and the claw comes down as the lunge reaches you. Struck, they reel. The ones that charge break into a run. The Penitent brings the clock down two-handed or swings the chain level, and kneels properly; the Keeper walks with his weight and goes down on one knee; the Tireless folds its knees and elbows as it gallops.
- **Standing isn't frozen.** In the room you're in, the people standing about shift their weight and breathe.
- **Blends, not snaps.** Every change (walk to swing, blow to fall, floor to feet) fades out of the pose the body was in.
- **Hands.** The rig has 15 bones now: each hand turns at the wrist, and whatever is in it follows.
- **Cost.** Still two draw calls a person (three for the reporter with the notebook, and one for the weapon). The costliest room is unchanged in `tests/test_speed.gd`.

Tests: `test_animation`, `test_characters`. Film: `tests/render_animation.gd`; before and after in `pm-renders/animation/`.

## Movement, second pass (v0.9.46)

Jaime, 22 Dec 2026: "please rerun what you did again, this time with the new opus 5.6 model." "please build all changes if there is room for improvement."

Everyone was filmed again from scratch, close up and through the game's own cameras. The clips, the walk and the run held up. What sat on top of them didn't: every body fell the same way in under half a second, a hit was a small lean of the whole body like a board, most weapons weren't really raised, the Keeper's arm went up and stayed up, and the Tireless was still moved by sums.

- **Weapons are up when they're up.** Aim raises the pipe and the axe over the shoulder in both hands, the sabre in front, the letter opener at the ready. The left hand stays on whatever takes two. The gun follows who it's on, and comes down onto a body on the floor. Two swings running are two different swings. Between fights the shotgun and the axe are carried across the body and the revolver is held low.
- **Falls.** What struck them and from where decides it: the shotgun takes them off their feet, a blade brings them to their knees and over, a round sits them down backwards or spins them round, a blow from behind puts them on their face. With a wall behind them they go down in front of it. They lie how they landed and get up from there: over onto a hand and up, or an arm first, out of the floor.
- **Hits.** The trunk takes the blow and springs back, the head and the arms follow it, and the feet step to stay under it.
- **Feet stay put.** A planted foot holds its place on the floor through a turn, a shove and a stride, and stands on the steps that are drawn, not on the ramp under them.
- **Eyes.** The reporter looks at whoever is near and at what can be picked up; the Kept watch you across the room long before they speak. The Listener, who can't see, turns an ear one way and then the other.
- **Being hurt shows.** At Caution a hand goes to the ribs. In Danger the reporter stands bent over and limps, no slower than before. In Cold Storage they shiver.
- **The Tireless** goes on all fours with an animal's gait (the fox of the same CC0 set, fitted to its long arms): a gallop, flat to the floor before it leaps, stretched out in the air, a skid and a shake of the head after a miss. Put down, it goes over onto its back; getting up, it rolls straight back onto all fours.
- **The Keeper** brings the ring of keys down with both hands and all his weight, and carries it in front of him again.
- **The Kept.** Each kind has two blows of its own, some from either side, where all of them shared one, and there is a fifth way to shamble, bent double. The moment they turn goes through them in jerks. Sleepers breathe with a hand on the chest, push themselves up and sit bowed on the edge of the bed.
- **Small things.** A hand gets to an item before its screen comes up, and goes down to the floor for one that's there. Oil is poured from a crouch, and the axe comes down for a body on the floor. While a line is on the screen the reporter and the calm go on breathing, and whoever is speaking uses their hands.
- **Cost.** Draw calls are unchanged (the most in any room is 153 of the 210 allowed). A moving body takes about 0.06 ms of the processor a frame where it took 0.02 on the machine that builds the game; a handful of people is still well under a millisecond.

Tests: `test_movement`, `test_animation`, `test_weapon_hits`. Film: `tests/render_motion.gd`; side by side with v0.9.45 in `pm-renders/animation-2/`. How it works: `docs/animation.md`.

### Bodies stay in one piece (v0.9.48)

A black oval showed by the feet of robed bodies in the new falls, and after the shotgun it lay on the floor on its own. It was the dark inside of the robe: it hung from the hips while the hem went with the shins, so it stayed behind whenever the legs lifted. (It had been that way since the robes were made; the new falls lift the legs, so they showed it.)

- **Robes, coats and gowns** have a real lining now, from the hem up, on the same bones as the cloth. The lower buttons of Father Ashgrove's cassock, which came off the same way, are on the cloth.
- **The shotgun's fall** ended as the body hit the floor, with the feet and a hand still in the air. It goes slack now.
- **What's in their hands lies flat.** The Observer lay propped 10 cm off the floor on the edge of their clipboard, and a reporter on their notebook.

Test: `test_movement` bends every body through every fall, lie and way up, and fails if any part of it (a shoe, a lining, a button) comes away from what it touched, or a hand or foot is left in the air.

## A new look, a new road to the lab (v0.9.47)

Jaime, 22 Dec 2026: "run an audit with on all design and improve 10x." "please build all changes if there is room for improvement."

The audit went through every camera, screen and route. The bodies, the items, the files and the puzzles held up. The rooms didn't: 16 painted dots a metre, bare box walls, flat light, and cameras that often gave a third of the frame to the nearest wall.

- **Every surface repainted.** 147 textures at 64 dots a metre (four times as fine each way), each with a relief map so lamps catch the edges of boards, bricks and tiles, and each saying how it takes light: wet stone shines, plaster doesn't. They are painted by the Python in `tools/textures` (`python3 tools/textures/paint.py`, then `imports.py` for new ones) and kept in `data/tex`. Nothing comes from outside. `dressing.tex`, `dressing.mat`.
- **Shade that costs nothing.** As a room's pieces are folded together, corners, the feet of walls and the floor round furniture are darkened in the mesh's own colours. `shade.gd`.
- **Air and film.** A cone of lit air under every ceiling light, moonlight through the windows with the panes lying on the floor, drifting dust, bloom on bulbs and flames, a filmic curve so white walls don't burn out, and a last pass that grades each part of the compound, darkens the edges and dithers to the PlayStation's 15-bit colour. The edges close in red when the reporter is badly hurt. `air.gd`, `scripts/shaders/`.
- **Rooms with a builder.** Cornices, picture rails, pilasters, curtained windows and radiators in the house; ducts, pipes, valves and fuse boards in the lab; piers, ribs, roots and rubble in the crypt; posts and braces in the sheds; damp, mold, torn paper, cobwebs, leaves and ivy where they'd be. It fills only the gaps on a wall, so it never covers a door, a sign or a shelf. All looks, no collision. `fittings.gd`.
- **Cameras that look at the room.** The planner marks an angle down for whatever crowds the lens, walls included, tries a lower height too, and is quicker about it. `main._crowding`, `main._plan_box`.
- **The title and the map.** A painted title: the compound at 11:52 under a full moon, and the reporter at its gate. The map is ink on an old survey sheet, each room in its own shape and its region's colour, drawn as large as what's been surveyed allows.
- **Rule change: the lift needs its fuse.** The lift to the lab is dead until its fuse goes in, and the fuse is in a box on the Basement Stairs, past the Records Room. So the road to the lab runs through the whole house, where before the chapel's half was enough. Pulling it puts the lower stairs out. Once in, it stays in for every reporter after. A compound that has already been below keeps its lift, and there's a breaker at the bottom for anyone who comes in by the grounds. `main._fuse_box`, `next_lead.gd`, test `test_lift_fuse.gd`.
- **Play change: the grounds have a keeper.** Most nights a Listener, eyes bound, keeps one of the garden rooms. `main._spawn_groundskeeper`, test `test_groundskeeper.gd`.

v0.9.49: planning the cameras no longer writes "size is negative" to the log for things thinner than 4 cm. The Deck build with the new look, the movement and the robe fix is this version.

Look at the whole compound with `tests/render_cameras.gd`. Before and after in `pm-renders/design-audit/`.

### Clean at the front, ruined at the back (v0.9.50)

- **Wear follows the way in.** Every room has a wear of its own, from 0 (well kept) to 1 (falling apart), in `DECAY` in `scripts/regions.gd`. The Foyer and the Welcome Hall are kept for visitors: sound walls, no stains, chairs on their feet. It creeps in from the East Hallway on, and the lab and the crypt are the worst. Random rooms take theirs from where they sit tonight. It picks the painted wall, floor and ceiling (`_kept`, `_aging` or the worn one, all from one painter in `tools/textures`), and how many stains, cracks, torn curtains and crooked pictures `fittings.gd` hangs. Once the compound turns over, everything is ruined again. `tests/test_decay.gd` checks it.
- **Signs you can read.** `scripts/lettering.gd` makes every plate, painted word and board from its letters: the size of the sign follows the size of the words, so they never blur. When a room's cameras can't read a sign where it hangs, it moves to a stretch of wall where they can. `tests/test_signs.gd` measures every sign in a night from its room's own cameras.
- **The intro.** The Atlas City Courier is a working newspaper office, with a cork board, its pins, and Walter Penn's own photograph. The Courier's sign and the Atlas Springs road sign are drawn sharp. The car points down the road, and the gate's lantern hangs from the gatepost.

## Always 11:52 (v0.9.51)

Jaime, 22 Dec 2026: "Do clocks move or are they stuck? Is it always the quiet hour?" "Yes, always 11:52." "Make sure to review dialogue, lore, and story to make sure this is applied everywhere."

- **One rule for time.** Inside the compound it's always 11:52, so it's always the Quiet Hour. Time runs only outside: the newsroom, the road, the gate, the Courier's front pages. `docs/story-events.md` ("The time") says how to write for it.
- **The clocks stand still on every screen:** the item screen, the pause menu, the wires home. The post-mortem gives both: "went missing in the Boathouse at 11:52 P.M.: 22 minutes by our clock, none by theirs."
- **The wall clocks say it too.** Their picture had its hands at a quarter to three in every room; it's repainted at 11:52. The lab's background noise had a clock ticking in it; now it's the coolant pipes.
- **Rules for visitors, rewritten** so a first-time player learns the clocks are stopped, why it's the Quiet Hour, what a red lamp means and who the sleepers are.
- **Every line read, and the ones that moved the time changed:** the front desk log (it gives 11:52 once and ends on it), the Observer's log, the gate book, the bell-ringer's card, the Book of Hours, members who said the Quiet Hour was nearly here or that visiting hours ended at eleven, and the bell-ringer's confession.

`test_stopped_clocks` reads every string in the game for a time of day other than 11:52, or an hour that has passed or is coming.

## Every region finished (v0.9.55)

Jaime, 28 Dec 2026: "lets make sure everything is built, all regions." What the story spec still had open (packages 6 to 10) is in:

- **The Lab.** Tom Garrow is in drawer 12 of Cold Storage, and the Seal of the Blood is under his hands. June Hadley is Subject 13 in the Trial Ward: what the reporter calls her counts, and she remembers it (`june.gd`). The first ride down passes the floors one by one, and his voice is cut off on the way. A screen in the Monitor Room shows the warden in the corridor you just left. A door locks from the other side and its lamp goes red for a while. Take the consent forms once the compound is roused and Subject 10 is out of bed. The reporter who didn't come back can be heard typing before they're seen.
- **The Crypt.** A skull falls across the first room of the blind Kept, and they go to the noise. Each seal set in his door drops the hymn a tone, and at the third the singing stops for one second.
- **The Grounds.** Walter Penn's car puts its lamps on under the river. An old man kneels at the smallest stone, and is gone when the lamp dips. The bell rope is swinging, and nobody has let go of it. The strays' way under the Kennel stays open once they've been let out. The ringers' book at the foot of the Bell Tower says there are two bells, and what became of each.
- **The house.** From the third reporter on, the warden may bar the way between the Infirmary and the Chapel or the Dormitory: his card is on one side, the bar on the other.
- **The way out.** Every ending is walked to the front door, past people who each have something to say. His Sanctum has a back door, up the Founder's Stair to the Chapel, and the Chapel has a Belfry above it. Both want the Lauds Key. The picture goes in close on each person as they speak.
- **"The morning rung in".** The third ending: see "Father Ashgrove wants the story printed". It has its own front page, its own last page and its own achievement. With the Lauds Key in hand the notebook's "Next:" says what it opens, and once the reporter has read what his daughter asked for, that somebody should tell him.
- **Lines for the later reporters.** Reporters three to ten are each greeted differently, by the speakers, by Brother Ames, by Frank and at his desk, and everyone has a word about each thing the office has been sent. Nobody repeats a remark in a night.
- **Debug > Try an ending** goes straight to the end of any of the three, from wherever the reporter stands.
- **Reads better.** When two lines are up at once and the reporter stands low in the picture, the older one moves to the top. The map's "Next:" and "Close" are darker.

`docs/story-events.md` ("Below, and outside", "The way out") says how each part works. Tests: `test_tom_and_june`, `test_below_and_grounds`, `test_last_walk`, `test_talk_lines`; `verify_play.gd --ending morning` plays the bell ending with real key presses.

## People who talk (v0.9.52)

Jaime, 22 Dec 2026, on the Deck: "There is no facial animation, the model is stiff when talking." "We should say who is speaking." "There is a dead body and nobody is really reacting to it in a normal way."

- **Faces that move.** Everyone who speaks has a mouth that goes with the words, eyelids and brows, and a jaw that drops. There are no voices, so the mouth reads the line letter by letter. The members still haven't blinked once. `face.gd`.
- **A name over every spoken line**, in brass, and what the game tells you in a cooler color, so the two can't be mixed up. Someone you haven't met goes by what you can see ("Man in a robe") until you've heard or read who they are. `voices.gd`.
- **The camera comes in close for a talk.** A room's camera stood too far off to see a face. While the game waits on a line it cuts in over the listener's shoulder, and goes back when the talk is over. Never while somebody is after you. Father Ashgrove's conversation keeps his face in the picture above the panel. `talk_camera.gd`.
- **What the text says is on the screen.** Brother Ames has his ledger and writes in it, the ones in the grounds hold a rake, the ones at prayer are on their knees with a candle that isn't lit, the choir doesn't turn to look. `tells.gd`.
- **The intro is acted.** Frank leans on his desk, talks with his hands, taps the letter; the reporter listens and takes notes; the member at the gate holds out the book. Behind Frank the night desk is at work: two typing, one on the telephone, one at the wire, one carrying copy. Their typing drops under the talk.
- **The man in the East Hallway (the first night).** Ames is down on one knee over a man in a yellow raincoat. He stops, turns his head, and gets up. The reporter says what anyone would, Ames can be asked about him, says something else once you've read the press badge, and when you come back the man is gone and the runner is wet. `stringer.gd`, story event S01, lines `stringer.*`.

Since 26 Dec the man is the Gazette's stringer, from the other paper in town: the first reporter is the first the Courier sends.

Since 28 Dec it isn't in the East Hallway: it's the last quiet thing on the first night, behind the first locked door you open (`docs/story-events.md`, "The man in the raincoat").

Tests: `test_voices` (names, mouths, the close camera, the props), `test_stringer`. Film: `tests/render_talk.gd`. How it works: `docs/animation.md`, "How people talk".

## Lore, read aloud (v0.9.53)

Jaime, 23 Dec 2026, on the front desk log: "'I said that is what we said' is a very awkward way to say something." "Please conduct a review of all lore artifacts and make sure the wording isn't awkward."

- **Every file, find, puzzle text and item note read as if aloud**, and the tongue twisters, unclear "it"s and "them"s and stiff phrases reworded. Clues, codes, dates and names are as they were.
- **Each writer keeps their own voice.** The Founder, Brother Ames and the warden stay formal. June, Tom, the night nurse and the Courier's people use contractions, as anyone in 1993 would.

## The front page fits, and the keycard is where the notebook says (v0.9.53)

Found by the first run of the verify step (`tools/verify/verify.sh`).

- **The Courier's front page is wider, and all of it is on the paper.** The last lines of the true ending's story ran off the bottom. Long stories close their lines up a little, and when more reporters were lost than the byline has room for, it names the first ones and counts the rest ("and 8 more"). The credits still name everyone.
- **The Trial Keycard is always in an open lab room.** On about one night in eight it lay behind a Compline or Matins door while the notebook said "one of the lab's open rooms". On every other night nothing has moved.

Tests: `test_front_page` (every front page, with up to 40 reporters lost), `test_lab_and_crypt`. Pictures: `tests/render_front_page.gd`.

## Doors keep their button (v0.9.53)

The nearest thing takes the button. In four random rooms (the Confessional, the Gardener's Shed, the Catwalk and the Dressing Room) an item could lie so near a door that pressing the button at the door picked the item up. Those spots moved half a step to a step and a half away. `test_templates` checks every random room's item spots against its doors.

## Debug menu (playtesting only)

Press **F4** or the **backtick key (`)**, or pick **Debug** in the pause menu. On a Mac, F4 may need **fn**. The menu is there when the game runs from the project folder, and in a build only when a file named `debug-tools.txt` sits beside the game (or the build was exported with the `debug_tools` feature tag). Jaime's own Deck zips carry the file. For an outside playtester, delete it from the folder before zipping and the menu and its key are gone.

- **Save a screenshot (v0.9.17):** closes the menu, saves a picture of the game screen as you see it (the night stays paused), and opens the menu again with a short note that it was saved (v0.9.37: the menu keeps its size and place). It goes in the play log folder (**Home > PMLogs** on the Deck), named for the time and the room, like `PM-shot-2026-12-12_214503_Welcome-Hall.png`, scaled up 4x with sharp pixels. The play log gets a SHOT line with the room and your health. The newest 60 are kept. On the web build the picture downloads instead.
- **Unlimited rounds and shells:** hands you the revolver, readied, and neither it nor the shotgun ever runs out or needs loading (v0.9.31; before, only the revolver did). It stays on for later reporters until you switch it off or quit the game.
- **Hand me the shotgun:** puts the shotgun in your hands, loaded, with ten more shells.
- **Go to a room (v0.9.41):** every room tonight's compound has, by part of the compound (the house, the grounds, the lab, the crypt). Pick one and you're put just inside one of its doors, whatever is locked, and the pause menu closes.
- **Send the Keeper now:** opens one of his stretches and sends him after you, from wherever you are.
- **Fire a scripted event:** plays any scripted event by its id where you are standing, whatever its trigger says (for checking a beat and taking clips).
- **Play the demo's ending:** the interim report, the next press pass and the last card, as a demo build shows them at the gate.
- **Tonight's answers:** one page with every puzzle's solution for this night: the hymn board's three numbers, the donor wall's three plaques in order, the coolant temperature with valve turns that reach it, which founder's skull to turn in the Ossuary (name, wall and niche), the Sanctum seals set so far, and the Records cabinet code. A solved puzzle says so. The play log notes that the page was opened.
- **Run the speed test:** looks through every camera in tonight's compound and shows the average frame time, the slowest rooms and their draw calls. The full table goes in the play log.

The stats overlay shows "DEBUG" while a switch is on, and every run report records it.

## Play log (for playtests)

Every time you open the game, P.M. writes a short, readable log of the session to `~/PMLogs` on the Steam Deck and Linux (`Documents/PMLogs` on Windows and Mac): the device and sound setup, every room and the time spent in it, items, files, puzzle tries, fights, deaths, typewriter use, frame rate and every error. Attach the newest file in Claude Duet so Claude can see how the session went. **R3** (F9) marks a moment and saves a screenshot. **Menu > Play log** shows the file's name, and **Settings > Play log** turns it off. How to send one from the Deck or the iPad: `docs/play-log.md`.

## Run reports (for troubleshooting)

Every night is recorded to `~/PMRuns` on your computer, like a QA session attached to a bug ticket:

- `<date>_r<reporter>_seed<seed>.json`: the full record for Claude. Setup, every event, the player's and resident's positions five times a second, health, keys held, and the outcome.
- `<date>_r<reporter>_seed<seed>.txt`: the same night as a readable timeline.
- Press **F9** (R3 on a controller) to flag a moment. It's marked in the log and a screenshot is saved next to the run.

The file updates every few seconds, so a crash still leaves a record. The newest 40 runs are kept.

## Milestones

- [x] **1. Room prototype:** two rooms, fixed camera angles, tank controls, door transitions
- [x] **2. Threat:** a resident who is no longer himself, health, getting caught, death and restart
- [x] **3. Loop:** inventory, a key, the locked door, the Records Room safe room, typewriter saves, onboarding hints
- [x] **Roguelite foundation (v0.4):** seeded nights with separate random streams, spawn markers, evidence and dispatches, the compound's memory, a new reporter per night, event log and first post-mortem
- [x] **Compound and combat (v0.5):** five new rooms, weapons that wear out, the revolver, residents who get back up unless the body is finished
- [x] **The lab and the crypt (v0.6):** eight rooms below the gate with layouts drawn each night, the Observer, Father Ashgrove and three endings
- [x] **The people (v0.6.2):** recognizable character models, and every reporter dressed differently
- [ ] Night Director (Adaptive / Classic setting). Its core, the scripted event runner, is in (v0.9.10)
- [x] **Puzzles (v0.8.3):** five puzzles with clues in documents, three seals for the Sanctum, an item screen with secrets
- [x] **Lore (v0.8.4):** 66 readable files across the compound, kept in a Files folder on the item screen
- [x] **Easter eggs (v0.9.1):** 23 nods to the games behind P.M. (see Easter eggs above)
- [x] **The endgame (v0.9.0):** the Penitent, Mimics, the loose choir and the Shepherd; Long Night, Unbroken, Hardcore and the Randomizer
- [x] **Steam features (v0.9.2):** achievements, Steam overlay pause, a fixed save folder for Steam Cloud, Steam builds with GodotSteam
- [x] **Hand-combining and more polish (v0.9.4):** Combine on the item screen, a line for each endgame mode, reports and files typed on paper, a band behind what's said in play, the night's caption typed in brass, round face buttons in controller prompts
- [x] **Y opens the item screen on the Deck (v0.9.8):** the item screen no longer shuts in the frame it opens, so Y on the pad and Tab on the keyboard open it
- [x] **Real plants and soft things (v0.9.9):** the green blocks in the conservatory, greenhouse, herb garden and hedge walk are real plants, pots, planters, ivy and hedges; straw, roots, sacks and coal have real shapes
- [x] **Rounds are an item (v0.9.11):** revolver rounds take one slot on the item screen with their own model and a count, however they were found
- [x] **Sound on the Steam Deck (v0.9.6):** a silent start tries once more without Steam's runtime libraries, and every start logs which sound output it got
- [x] **Sound, second pass (v0.9.22):** a Steam start that only reached ALSA tries again too; Settings names the sound output; the web build plays through iPad Silent Mode and wakes on the first tap
- [x] **Puzzle close-ups and credits (v0.9.5):** the hymn board, the donor wall and the coolant panel drawn beside their menus and changing as you work them; credits roll over the compound at night; prompts in play drawn as key caps and Deck buttons (face, shoulder, Menu and View)
- [x] **Polish pass (v0.9.3):** a pixel font for the whole game, the item screen rebuilt, menus in framed panels that fit and scroll on the Deck, a title screen, map text that fits (the ranked list of what's left is in the P.M. design folder, `polish-review.md`)
- [x] **Play log:** a readable log of every session in `~/PMLogs` for Claude to read, with rooms, items, puzzles, fights, frame rate, sound and errors
- [x] **Files where they belong (v0.9.7):** no file or evidence page on the floor; each on a table, bed, shelf or wall, or in a drawer, box or trunk that one press opens
- [x] **A picture for every file (v0.9.12):** 75 drawings, shown in the Files list, beside the page being read and beside a file read where it lies
- [x] **The review build (v0.9.16):** twelve fixes from the second review: safe saves, hits with weight, short doors, the Kept going round furniture, five rooms shot and lit by hand, sounds with direction, less work for the Deck and a speed test, lines timed by length, menu and controller fixes
- [x] **The shotgun (v0.9.18):** a double-barrelled shotgun on the gate's gun rack, its own shells, a spread that stops and throws back, a break-open reload, and finishing a body with one shell
- [x] **The intro (v0.9.20):** Nell's letter, Frank Dunleavy's briefing in the newsroom, the Atlas City road and the gate; a short version for later reporters, skippable with Menu, set in Settings > Intro
- [x] **X only heals (v0.9.21):** the quick heal never fires with a weapon raised, and the web build's on-screen X heals like a pad's X, with a new R1 button above the face buttons to raise a weapon
- [x] **The revolver finishes bodies (v0.9.23):** a round into a body on the floor, from close, keeps it down, like oil, the axe or the shotgun
- [x] **Sound check (v0.9.24):** Debug > Sound check shows the sound driver, output, volumes and where the game runs from, plays a test sound and says what became of it, and can move the game to the next sound output (kept in settings); the play log notes the first sound played and any time the output stops taking sound; the version in the corner matches the build again (v0.9.23 showed 0.9.22)
- [x] **Sound, the system mixer (v0.9.25):** the Deck's sound server remembers a volume and mute for each program by name, and a saved mute for "P.M." silenced every start while the game played at full volume. The game now goes by "P.M. Postmortem" there, so it starts fresh at 100%; Debug > Sound check shows P.M.'s volume and mute in the system mixer and can turn it back up; the play log notes them a few seconds after start
- [x] **Item boxes and the pick-up screen (v0.9.26):** a trunk in every safe room, all sharing one store, like the old item boxes; every pick-up shows the item with Pick up and Leave it, and with full hands Swap leaves one of yours on the floor in its place
- [x] **Talk lines (v0.9.27):** 210 lines for members, Brother Ames, nurses and Sister Kell, worshippers, benefactors and the choir: a question and answer on the first talk, a short line after, picked so none repeats, and different by area, alert and reporter
- [x] **Clear camera views (v0.9.28):** no camera looks through a cable tray, a pipe or a tomb right in front of it; the Service Tunnel's camera beside its cable tray, which hid half the screen, is replaced, and a test checks every camera on six nights
- [x] **The gold rings, redrawn (v0.9.29):** each ring is one round gold band with a hole and a shadowed inside, in place of eight glowing boxes that showed as a white lump on the item screen
- [x] **Jaime's story decisions (v0.9.30):** Clara's letter unspoken, everything the last reporter carried comes back from Cold Storage, Lenore heard and glimpsed at the wellhead, and the tonic: a full heal that costs the reporter their name
- [x] **More slots, packs of bandages and fair reloading (v0.9.31):** eight slots, a Canvas Satchel in the lab for two more (kept for good from v0.9.32 once saved at a typewriter), bandages in packs of three, guns that hold their own six or two so loading leaves the rest in the slot, and debug unlimited ammo for the shotgun too
- [x] **Characters with more detail and better movement (v0.9.40):** skinned bodies with painted faces and clothes, knees and elbows, staged get-ups, bodies that rest on the floor and stairs, and a head burst for a shotgun finish on a downed enemy.
- [x] **Rooms you can fight in and doors that fit outside (v0.9.41):** the stair Kept moves off the gate and comes for you, a fuller choir with a cache of weapons before it, outside doors for the yards and gardens, the spectacles on the night you meet the Observer, and Debug > Go to a room.
- [x] **The compound, upside down (v0.9.42):** the spectacles' ending: look at Father Ashgrove through them and the compound turns over, with tougher Kept, Dracula's Sword that cuts any of them down in one blow, five hosts of the green light and then him
- [x] **Every region finished (v0.9.55):** Tom and June, eleven events below and outside, the walk out of every ending, the bell ending and lines for reporters three to ten.
- [x] **Controls before you start (v0.9.56):** a Controls page on the title screen and first in Settings, with the names of the keys, the controller's buttons or the on-screen ones, whichever is in use. A playtester asked for it.
- [x] **Regular WASD (v0.9.56):** W, A, S and D walk the way you press on the screen, and tank controls are a choice in Settings. In a browser a controller's buttons get the names printed on it (Xbox, PlayStation, Switch), and pulling one out pauses the night. A door takes the button only from somebody turned to it, so a press meant for a line on the screen no longer sends you back out. Every line of the intro types itself out, and New Game doesn't play it again right after Watch the intro.
- [x] **The browser build starts without hanging (v0.9.57):** in a browser the compound is built a little at a time, with a bar on the card, and the first rooms are drawn behind it, so the page keeps answering. It was one piece of work of ten seconds or more, with 23,000 waits on the graphics card, and Chrome offered to close the page. Everywhere else a night is built as before, a little quicker, and comes out the same.
- [x] **Pictures you can stop at (v0.9.58):** every painting and portrait on a wall, the papers left lying about and the cloth in the Sewing Room can be looked at, and each has something to say. They give nothing but words, and they wait behind anything else you could use there. A playtester asked for it.
- [x] **Sound on and off (v0.9.58):** the N key anywhere, and a row on the title, in the pause menu and in Settings. The volumes stay where you left them.
- [x] **Sound that holds in a browser (v0.9.58):** the browser build mixes its sound ahead of what the page is doing, so the opening, the loading bar and doors no longer tear it. In every build the typewriters in the newsroom are heard while the whole room is in the picture, and not under Nell's letter, the title or Frank's talk.
- [x] **Classic and Modern (v0.9.59):** two game modes, asked at New Game. Classic saves only at a typewriter. Modern also saves on entering a room, picking something up and clearing a room. Death ends the reporter in both.
- [x] **The man in the raincoat, moved (v0.9.60):** the first reporter meets him behind the first locked door they open, the last quiet thing before the house wakes, and two of the Kept come and carry him down to the lab. The house waits for that before it wakes, on the first night only. The East Hallway is an ordinary hallway again, and its fallen portraits lean and lie where they fell.
- [x] **Pictures that fill the screen (v0.9.61):** stop at a painting, a portrait or a paper and you see it large, painted again with what its words speak of, and the words are in a strip underneath. A playtester and Jaime asked for it. `scripts/look_view.gd`, `tools/textures/closeups.py`.
- [x] **No pause while it loads in a browser (v0.9.61):** the sound plays straight through from the opening to the first room.
- [x] **The Stringer (v0.9.62):** the lab's OUT OF SERVICE door opens on a bath hall, and the man they carried down there gets up. A boss fight with its own room: a flash to turn away from, two blows to read, water and two switches to use against him, and the keycard to the Monitor Room on him. Settings has Reduce flashing.
- [x] **Tougher against guns (v0.9.65):** about twice the rounds to put the Stringer down, he comes for anyone who stands and shoots, and nothing skips the moment he climbs out. The two switches are worth more than ever.
- [x] **He blinks (v0.9.63):** the first look at the Stringer goes close on the camera in his face, whose shutter comes down and up again like an eyelid. He does it all through the fight.
- [x] **The first switch without a stop (v0.9.64):** in a browser, what the current in Bath No. 3 and his shutter look like is made ready while the door locks behind you, not in the middle of the fight.
- [x] **Nobody gets stuck on the furniture (v0.9.68):** everyone who comes after the reporter knows the ways round a room's tables, beds and pews, and nobody strikes through them. Before, one walk in six ended against something, in 136 of 235 room layouts; now none does. `scripts/ways.gd`, `tests/test_ways_round.gd`.
- [x] **Small things that looked wrong (v0.9.68):** the house in the hall painting stands on its hill, the reporter aims the revolver with both hands, reading stands slope toward whoever reads at them, and a tip at the top of the screen no longer covers a line that's being kept there.
- [x] **Special thanks (v0.9.68):** the credits thank charmingtoad and Everdred, after the reporters (`SPECIAL_THANKS` in `endings.gd`).
- [x] **The Inverted Compound (v0.9.54):** a night in there opens upside down and turns upright, the sword takes limbs and heads, the notebook comes along and the dispatch gets out, the Observer's bandana, a Keeper who can be killed and the plate he leaves, and Debug switches to try it all.
- [x] **The founder's voice, and something in every room (v0.9.43):** Father Ashgrove speaks like a preacher of a hundred; every random room has a find (story, an item, a puzzle answer or a scare), and a room behind an hour key always holds a cache and a page of his Book of Hours
- [x] **Outdoor rooms are outdoors (v0.9.44):** the Pier is an open waterfront, and every yard and lane has railings, water, a building's side or a hedge at its edges, never a room's brick wall
- [x] **Real animation (v0.9.45):** people move with authored clips on the game's own bodies: a real walk and run, the weapon in the reporter's hand, swings, shots, reloads, blows taken and a fall; the Kept shamble, claw and reel
- [x] **Movement, second pass (v0.9.46):** weapons truly raised and held in both hands, falls and hits that depend on what struck and from where, feet that stay planted, heads that follow you, a hurt walk, the Tireless on all fours, the Keeper's blow
- [x] **A new look, a new road to the lab (v0.9.47):** every surface repainted with relief, baked shade, lit air, moldings and pipes in every room, better camera angles, a painted title and an inked map; the lift needs a fuse from the far side of the house, and a Listener walks the grounds
- [x] **The revolver every night, and lore read aloud (v0.9.53):** the revolver is always in the house, with extra rounds on unlucky nights; about 80 lines of lore reworded; the Courier's front page fits its paper; the Trial Keycard is always in an open lab room; doors keep their button
- [ ] 4. Slice complete: all rooms, residents to talk to, the ending, sound
- [ ] 5. Polish and ship: web build on jaimesegovia.com

## Tests

Every push runs the tests, renders the screenshots and exports the Windows and Linux builds on GitHub Actions (`.github/workflows/tests.yml`). Agents working on the game: see `AGENTS.md`.

**Play-through tests** (GdUnit4, `tests/gdunit/`) walk the reporter through the compound with real button presses: every room you can reach on the first night, a locked door staying shut, the walk from the front door down to the Sanctum, and every room with every door open. They need a window (`xvfb-run -a` on a Linux machine without one):

```
addons/gdUnit4/runtest.sh --godot_binary "$(command -v godot)" -a res://tests/gdunit -c
```

To run every script test at once and get a summary: `tools/ci/run_tests.sh`. `tests/known_failures.txt` lists checks that already fail on main; CI shows them and goes red on any other failure.

Headless tests live in `tests/` and can be rerun anytime:

```
godot --headless --path . -s tests/test_compound_and_combat.gd
godot --headless --path . -s tests/test_recorder.gd
godot --headless --path . -s tests/test_buildup.gd
godot --headless --path . -s tests/test_debug.gd
godot --headless --path . -s tests/test_room_coverage.gd
godot --headless --path . -s tests/test_door_cameras.gd
godot --headless --path . -s tests/test_lab_and_crypt.gd
godot --headless --path . -s tests/test_characters.gd
godot --headless --path . -s tests/test_puzzles.gd
godot --headless --path . -s tests/test_endgame.gd
godot --headless --path . -s tests/test_enemies.gd
godot --headless --path . -s tests/test_lore.gd
godot --headless --path . -s tests/test_stopped_clocks.gd
godot --headless --path . -s tests/test_first_reporter.gd
godot --headless --path . -s tests/test_file_art.gd
godot --headless --path . -s tests/test_easter_eggs.gd
godot --headless --path . -s tests/test_shotgun.gd
godot --headless --path . -s tests/test_steam.gd
```

To picture files (one in a room, read where it lies, the Files folder and a file reread): `godot --path . --rendering-driver opengl3 -s tests/render_lore.gd -- <folder>`. To picture where files sit in their rooms, close up and with their drawers open: `godot --path . --rendering-driver opengl3 -s tests/render_files.gd -- <folder> [seed] [ids]`.

To render both new enemies (needs a screen, or `xvfb-run -a`): `godot --path . --rendering-driver opengl3 -s tests/render_enemies.gd -- <folder>`.

`test_lab_and_crypt` builds nights until it has seen every layout of every room below the gate, and checks each one's cameras and doors, the keys and evidence, the lift, the gate, and what Father Ashgrove does with each set of evidence. `test_puzzles` builds nights until every layout of the puzzle rooms has come up, checks that each night's clues add up to exactly one answer and that every puzzle can be stood at and used, solves each one with the menu buttons alone, and turns items over on the item screen to find their secrets. `test_lore` checks that every file fits its pages and lies in its room, out of doorways, reachable and off the floor (the evidence pages too), on many nights, then reads one, reads it again in the Files folder, and checks that its copy carries to the next reporter. `test_recorder`'s "flag screenshot saved" check can only pass with a screen; it fails when run headless.

A night paused in v0.5 may come back with different rooms below the gate.
