---
name: verify
description: Check a P.M. build before it goes to Jaime. Plays it from the title to the end of the credits, films it, and compares its speed with the last Deck build. Use it before handing over any Deck build, and whenever someone asks to verify P.M.
---

# Verify a P.M. build

Run this before any Deck build goes to Jaime. It tests the packed game (`PM.pck`), the same file the Deck runs, not the project folder.

1. Get Godot 4.7.2 if it isn't there (AGENTS.md, "Engine"). You also need `xvfb-run`, `ffmpeg` and `python3`.
2. Check that GitHub Actions is green for the commit. This step doesn't repeat those tests.
3. Run it, in the background, on the zip you're about to hand over. It takes about 20 minutes on 4 cores:

   ```
   tools/verify/verify.sh /mnt/project-files/pm-steam-deck/PM-v<version>-SteamDeck.zip
   ```

   With no zip it packs this checkout and tests that. It compares with the newest other Deck zip in `pm-steam-deck`; a second argument picks another. Don't run anything else heavy while the speed test is on.
4. Read the summary it prints. The logs only matter if something failed. Everything lands in `/mnt/project-files/pm-verify/<build>/`.
5. Look through the film, every time, also after a `VERIFY PASS`: the script can't tell that a picture looks wrong. Stills from it are enough: `ffmpeg -i <film> -vf "fps=1,scale=426:-1,tile=6x20" -frames:v 1 sheet.png`. The first run found the true ending's front page running off its paper this way.

## What it does

- **Start to finish, six nights.** `tests/verify_play.gd` starts a new game with real key presses, does what the reporter's notebook says next (`next_lead.gd`), solves the puzzles in their own menus, sends the evidence home, faces Father Ashgrove, and watches the opening and reads through the front page and the credits back to the title. On one night the first reporter is struck down halfway, so the post-mortem and the next reporter are played too. On another three are lost at once, so the fourth reporter's night is played (the barred door in the Lab, the one in Cold Storage). One night ends with the bell instead of the story (`--ending morning`). The nights are fixed, so two builds play the same ones; `SEED=<number>` picks others.
- **The Inverted Compound, twice.** `tests/verify_inverted.gd` starts from a reporter who has got to the Sanctum, looks at Father Ashgrove through the spectacles, and plays the compound turned over to the end of its credits: the dispatch, the Observer's bandana, the five, the Keeper, his plate and the last fight. It fights, badly: after four lost reporters it turns Debug's Can't be hurt on and says so in a "look:" line, which isn't a fail.
- **Three films.** One night to the story's ending, one to the bell's, and one of the Inverted Compound, recorded at the Deck's size (426x266, drawn 3x) and cut to the moments that matter. Look through all three.
- **Speed.** `tests/bench_walk.gd` in both builds at once, room by room.

## What a fail is

Any one of these. The build doesn't go out until it's fixed, or Jaime has been told exactly what failed and wants it anyway.

- A night doesn't get from the title to the end of the credits and back to the title.
- A script error, a crash, or controls that never come back, on any night.
- No film.
- A room draws more than the limit in `tests/test_speed.gd` (`DRAW_BUDGET`, 210) or has more than two lights with shadows.
- The typical room is over 10% slower than in the last Deck build, or one room is over 30% slower.
- Something in the film is plainly broken: a black or empty room, a person in a wall, words that run off the screen.

If only a frame time failed, run the speed part once more (`PARTS=speed`) before you believe it. If it fails twice, it's real. Never change a limit, a seed or the play-through to get a pass. When the play-through itself is what's wrong (a new puzzle or lock it doesn't know), teach `tests/verify_play.gd` the new thing and say so.

"look:" lines and the game's own warnings aren't fails. Pass on the ones Jaime would want to know.

## What it can't show

Say this with every result, in a line:

- **The Deck's real frame rate.** The speed test uses a software renderer. It shows that a build got slower or draws more, never how many frames a second the Deck gets.
- **Feel.** Whether it's scary, fair, clear or fun, how the controls feel in the hand, and how it sounds (it runs with no sound).
- **Whether a person would work it out.** The play-through knows the answers and where things lie.
- **Fighting.** In the story it runs, shoves and heals but never swings or shoots, and it beats the Stringer with his room's two switches; in the Inverted Compound it only shows that the fights can be won. The script tests cover the weapons.
- **His story's ending and the other modes, saving and coming back, and Steam.** `tests/test_last_walk.gd`, `tests/test_endings.gd`, `tests/test_endgame.gd` and `tests/test_safe_saves.gd` cover what they can.

Jaime's own play-test on the Deck decides those.

## Hand-over

Attach the film. Open with whether it passed, then what it found, then the line on what it can't show. Report a fault in the game; don't fix it as part of verifying.
