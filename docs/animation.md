# How people move

From v0.9.45 the people in P.M. move with authored animation clips, played on the game's own
code-built bodies. The bodies, their textures and the rig are still made in code
(`scripts/character_model.gd`); only the motion comes from outside.

## Where the clips come from

- **Source:** the human animation set of Mesh2Motion, an open source animation tool:
  `https://github.com/Mesh2Motion/mesh2motion-app`, folder `static/assets/human/animations`
  (taken at commit `342da14`, 29 Nov 2026). 250 clips on a 66 bone skeleton. The Tireless's
  clips are the same repository's fox, `static/assets/fox/animations`, put in a `fox` folder
  beside the others.
- **Licence:** CC0 (public domain). The repository's README says "The art assets (3d models,
  rigs, animations) are all licensed under CC0", and it carries `LICENSE-CC0.MD`. Most of the
  human clips were made by Quaternius (the Universal Animation Library, also CC0). No credit is
  required (the game's credits don't name them yet; that's Jaime's call).
- The clip files are **not in this repository**. Only what the baker makes from them is:
  `data/anim/clips.bin` (1.1 MB for 81 clips, 19 of them posed by hand: see below).

## How a clip gets into the game

1. Get the `.glb` files. They are stored with `EXT_meshopt_compression`, which Godot 4.7.2
   can't read, so take that off first (a few lines of Node with `@gltf-transform/core`,
   `@gltf-transform/extensions` and `meshoptimizer`: read each file, dispose the
   `EXT_meshopt_compression` extension, write it back).
2. Name the clip in `tools/anim/clips.json`: our name, the file it comes from, `"loop": true`
   for an idle or a walk. `"hit"` (seconds) says when a blow lands, if the baker's own guess
   (the moment the right hand moves fastest) is wrong.
   More keys, when a clip needs them: `"from"` and `"to"` (seconds) take part of it; `"tuck"` how
   far hanging arms are brought in to the sides (0.45 unless said) and `"narrow"` how far the
   legs are, since the source stands and swings wider than our narrow bodies; `"lie": true` for a
   fall or a rise, which rests the whole body on the floor by its thickness, not by its ankles;
   `"beast": true` for a clip of the fox; `"stride"` (metres) where a gallop is off the floor too
   much to be measured.
3. Bake: `godot --headless --path . -s tools/anim/bake_clips.gd -- <folder of .glb files>`.
   It prints each clip's length, and for a walk how far one time round carries the body.
4. Look at it on our people: `godot --path . --rendering-driver opengl3 -s
   tools/anim/preview_clips.gd -- <folder> who=reporter <clip> [<clip> ...]` writes a strip of
   eight frames a clip (`yaw=0` for a front view, `yaw=1.5708` for a side view).

The baker fits a clip made for someone else's skeleton onto ours. For each of our 15 moving bones (the 16th is the jaw, which only talk moves) it
takes how far the matching bone has turned from its own rest pose, in the world, and turns our
bone the same way from its rest. Their rest pose holds the arms straight out and ours lets them
hang, so the arms get one more fixed turn that lines the two up. The hips' height is then set
so the lower ankle is as far off the floor as theirs: feet stay on the ground on a body with
different legs. A fall rests on whatever part of it is lowest.

A fox isn't a person, so `"beast"` works from where its paws and head are, not from how its bones
turn: the line of its back becomes the hips and the chest, and each arm and leg is bent (two bones,
one hinge) so that the hand or foot lands where the paw does, scaled to the Tireless's long arms.

## Clips posed by hand

Nobody has recorded a man typing at a desk with our proportions, so `tools/anim/hand_clips.gd` poses
those itself and writes them into the same file: people at desks (`desk_type`, `desk_phone`,
`desk_lean`, `desk_tap`), taking notes, crouched over somebody (`crouch_over`, `crouch_still`,
`crouch_rise`), the Stringer (`tall_rise`, `tall_idle`, `tall_look`, `tall_sweep`, `tall_club`, `tall_short`, `tall_sink`: made for his long bones, and only his), two of them carrying a man (`haul_lift`, `haul_hold`; he hangs by `character_model.gd` `hang`), and the small things the talk lines speak of (`book_hold`, `book_write`, `page_turn`,
`point_up`, `pin_touch`, `pole_hold`, `pole_work`, `offer`). Each clip is a function of time that says
where the hips are, how the trunk is turned and where each hand and foot goes; the limbs are bent to
get there. **Run it again after `bake_clips.gd`**, which writes the file from scratch:
`godot --headless --path . -s tools/anim/hand_clips.gd`.

## How people talk

- **The face** (`scripts/face.gd`, one per body, `model.face`). It works the way the PS1's did: the
  mouth, the eyelids and the brows are a few pixels of the face's texture repainted, and under them a
  16th bone, the jaw, really drops. There are no voices, so `model.speak(line)` reads the line: the
  lips go letter by letter at 15 letters a second, resting at commas and full stops. **Only what stands
  between quote marks is said**; the rest of a line is a pause. The members never blink
  (`face.blinks`), nor does anyone once they've turned. The choir sings (`face.singing`).
- **Who is speaking** (`scripts/voices.gd`). Whatever shows a line passes whose it is:
  `hud.show_message(line, seconds, who)`, `main._say(line, bark, who)`; `who` is a resident,
  `"reporter"`, or a speaker of `data/story/lines.json`. The name goes over the line, the mouth of
  that person moves, and their hands with it. Someone the player can't name yet goes by what they look
  like, until their name has been heard or read. `tests/test_voices.gd` fails if a spoken line has
  nobody to it.
- **The camera** (`scripts/talk_camera.gd`). A room's camera is too far off to see a face, so while the
  game is held for a line it cuts in over the listener's shoulder, and back when the talk is over. It
  only stands where it has a clear view; otherwise the room's camera stays. A line said over the action
  (somebody is after you) never moves the camera.
- **What the lines say they do** (`scripts/tells.gd`). "He writes something in the ledger without
  looking at the page" has to be there to be seen: `ACTS` gives each such line a clip, a look or both,
  and `give` puts the ledger, the rake or the candle in their hands. A thing is one mesh with no shadow
  of its own: anything that moves with a hand and casts one has every light in the room draw its shadows
  again, every frame (that was 100 draw calls more in some rooms). A new talk line that says somebody
  does something wants a row there; the same test lists the ones without.

## How the game plays them

`scripts/anim_clips.gd` loads the file once and samples it (any clip can be played left for
right). `character_model.gd` `animate()` puts a pose together in layers, each over the last:

1. **The gait** (`gait`): an idle, a walk, a run and a walk backwards. The Kept swap theirs for a
   shamble when they turn (`resident.gd`, `CALM` and `SHAMBLES`); the reporter's changes with their
   health (`player.gd` `_walk_hurt`: `limp`, `slump`). Whoever carries the body advances its stride
   with the ground covered: `phase += speed * delta * model.stride_rate(run)`. Or a **`stance`**, a
   pose held in its place (a weapon raised, reeling from a blow).
2. **`carry`**: what the arms do while the legs get about (a shotgun across the body, a hand to the ribs).
3. **`play(clip, opts)`**: one action over it: a swing, a shot, a blow taken. `"land": [clip seconds,
   real seconds]` hurries or slows the clip so its moment comes exactly when the game says it does;
   `"parts"` is which of the body it takes (`"all"`, `"upper"`, `"arms"`, `"left"`, `"right"`: the
   rest carries on); `"mirror"`; `"free"` lets an arm that holds something up strike with it;
   `"hold"` stays on the last frame.
4. **The fade.** Any change fades out of the pose the body was in, and only for the part that changed.
5. **What no clip can know** (`_live`), because it depends on where this body is just now:
   - `flinch(from, power, twist)`: a blow bends the trunk away from it on a spring, the head and arms after it.
   - `look_at_point` turns the head to something (as far as `look_reach`), `aim_at_point` the
     trunk, for a raised gun. `Vector3.INF` for nothing.
   - `second_grip`: where the left hand goes on the thing in the right one, in the thing's own space.
   - The feet (`_feet`): a foot that is down stays where it was put, and takes a step when the body
     has turned or been pushed too far from it. On anything in the `lie_surface` group (the drawn
     steps of the Basement Stairs) each foot stands on what is under it.
   This layer only runs for bodies someone is there to see (`idle_life`, `idle_fps`).

What a weapon does with all that is one line of `ARMS` in `player.gd`. What each kind of the Kept
swings is `BLOWS` in `resident.gd`.

**Falls** are clips too (`resident.gd` `FALLS`, and `FALL_BY` for which weapon does what). `start_fall`
/ `fall_at` take the body down and leave it lying as the clip ends; `_settle` then moves the resident
under where the body came to rest, so it gets up from there. Face down, it gets up by the hand-keyed
`floor_pose()`, which knows about stairs and rugs; on its back, by a clip (`RISES`).
A clip that stops as the body lands names how it goes slack in `RESTS` (character_model.gd), and what
is built into a hand is rolled flat under it (`_lay_held_flat`), or the body would lie propped on its edge.

**Anything added to a body goes on the bones of what it touches.** The skirt of a robe follows the
thighs and the shins, so a thing on it has to as well: paint it on with `_skirt_panel`, or give a ring
the same `legs` and `shins` as the cloth. A block below the waist goes with the hips and comes off when
the legs lift. `tests/test_movement.gd` checks every kind for it.

While a line or a pick-up holds the game (`get_tree().paused`), `paused_life.gd` keeps the reporter and
the calm animated (`main.gd` `_live_on`). The pause menu and full screens stop everyone.

## What it costs

A moving body costs about what it did (two draw calls, bones sent when they change). Someone
standing still with `idle_life` off sends nothing. In the room the reporter is in, residents
standing about shift and breathe thirty times a second (`idle_fps`): the room's shadowed light
is already being redrawn for the reporter there, so it costs next to nothing. Anywhere else
they hold still. `animate()` takes about 0.06 ms a body on the build machine (0.02 in v0.9.45): the
second pass over the skeleton for the feet, the eyes and the hands. `tests/test_speed.gd` keeps the draw-call budget.

## Pictures and film

`tests/render_motion.gd` films everyone doing everything they do, on a tiled stage close up and in the
game's own rooms through its own cameras, one folder of frames a set. It runs on older versions too
(copy it into a worktree of one), so two can be put side by side. Films for v0.9.45 are in
`pm-renders/animation/`, and v0.9.46 beside v0.9.45 in `pm-renders/animation-2/`.
