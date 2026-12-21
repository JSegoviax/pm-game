# How people move

From v0.9.45 the people in P.M. move with authored animation clips, played on the game's own
code-built bodies. The bodies, their textures and the rig are still made in code
(`scripts/character_model.gd`); only the motion comes from outside.

## Where the clips come from

- **Source:** the human animation set of Mesh2Motion, an open source animation tool:
  `https://github.com/Mesh2Motion/mesh2motion-app`, folder `static/assets/human/animations`
  (taken at commit `342da14`, 29 Nov 2026). 250 clips on a 66 bone skeleton.
- **Licence:** CC0 (public domain). The repository's README says "The art assets (3d models,
  rigs, animations) are all licensed under CC0", and it carries `LICENSE-CC0.MD`. Most of the
  human clips were made by Quaternius (the Universal Animation Library, also CC0). No credit is
  required (the game's credits don't name them yet; that's Jaime's call).
- The clip files are **not in this repository**. Only what the baker makes from them is:
  `data/anim/clips.bin` (about 430 KB for 41 clips).

## How a clip gets into the game

1. Get the `.glb` files. They are stored with `EXT_meshopt_compression`, which Godot 4.7.2
   can't read, so take that off first (a few lines of Node with `@gltf-transform/core`,
   `@gltf-transform/extensions` and `meshoptimizer`: read each file, dispose the
   `EXT_meshopt_compression` extension, write it back).
2. Name the clip in `tools/anim/clips.json`: our name, the file it comes from, `"loop": true`
   for an idle or a walk. `"hit"` (seconds) says when a blow lands, if the baker's own guess
   (the moment the right hand moves fastest) is wrong.
3. Bake: `godot --headless --path . -s tools/anim/bake_clips.gd -- <folder of .glb files>`.
   It prints each clip's length, and for a walk how far one time round carries the body.
4. Look at it on our people: `godot --path . --rendering-driver opengl3 -s
   tools/anim/preview_clips.gd -- <folder> who=reporter <clip> [<clip> ...]` writes a strip of
   eight frames a clip (`yaw=0` for a front view, `yaw=1.5708` for a side view).

The baker fits a clip made for someone else's skeleton onto ours. For each of our 15 bones it
takes how far the matching bone has turned from its own rest pose, in the world, and turns our
bone the same way from its rest. Their rest pose holds the arms straight out and ours lets them
hang, so the arms get one more fixed turn that lines the two up. The hips' height is then set
so the lower ankle is as far off the floor as theirs: feet stay on the ground on a body with
different legs.

## How the game plays them

`scripts/anim_clips.gd` loads the file once and samples it. `character_model.gd` does the rest,
in `animate()`:

- **`gait`**: the clips a body idles, walks, runs and backs away with. Everyone has one; the
  Kept swap theirs for a shamble when they turn (`resident.gd`, `CALM` and `SHAMBLES`).
  Whoever carries the body advances its stride with the ground covered:
  `phase += speed * delta * model.stride_rate(run)`, so feet don't slide.
- **`stance`**: a clip held in place of the idle and the walk (a weapon raised).
- **`play(clip, opts)`**: one clip over everything else: a swing, a shot, a blow taken, a fall.
  `"land": [clip seconds, real seconds]` hurries or slows the clip so its moment (the blade
  arriving) comes exactly when the game says it does; `"parts": "upper"` leaves the legs
  walking; `"hold": true` stays on the last frame.
- Any change from one clip to another fades over a moment out of the pose the body was in.
- `hold_item()` puts something in the right hand; it follows the hand bone through every clip.
- Getting up off the floor is still the hand-keyed `floor_pose()` (it knows about stairs and
  rugs); a fall blends into it out of whatever the body was doing.

## What it costs

A moving body costs about what it did (two draw calls, bones sent when they change). Someone
standing still with `idle_life` off sends nothing. In the room the reporter is in, residents
standing about shift and breathe eight times a second (`idle_fps`): the room's shadowed light
is already being redrawn for the reporter there, so it costs next to nothing. Anywhere else
they hold still. `tests/test_speed.gd` keeps the draw-call budget.

## Pictures and film

`tests/render_animation.gd` films the reporter and one of the Kept doing everything they do,
through the game's own scripts. Before and after films for v0.9.45 are in
`pm-renders/animation/`.
