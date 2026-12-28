# P.M. on Steam

What's built into the game for Steam, and what to enter in Steamworks once P.M. has an App ID.

## What's in the game (v0.9.2)

- **GodotSteam.** P.M. talks to Steam through [GodotSteam](https://godotsteam.com) (MIT license), version 4.23.2 for Godot 4.7.2, Steamworks SDK 1.65. GodotSteam comes as Godot's own export templates with Steam built in. Ordinary Godot (the editor, the plain Steam Deck build, the tests) has no Steam in it, and the game runs exactly as before.
- **The App ID** is one line: `APP_ID` in `scripts/steam_service.gd`. It's `0` until Steamworks gives P.M. a number, and while it's `0` Steam is never started.
- **Achievements**, listed below. Each one is unlocked when it happens. Achievements that come from the compound's memory (endings, puzzles, the gate) are also granted when the game starts, so anything earned before Steam was connected shows up the first time it is.
- **Pausing for the Steam overlay.** Opening the overlay (Shift+Tab, or the Steam button on the Deck) in the middle of a night brings up the pause menu, and it's still there when the overlay closes. If a dialog or cutscene has the screen, the night is held still while the overlay is up.
- **A fixed save folder**, `PM-Postmortem`, which Steam Cloud needs. The first time the game starts with it, saves from the old folder are copied over (see below).

Nothing here adds saving. The game saves at a typewriter, and in Modern by itself as well (README, "Classic and Modern").

## Building for Steam

From the project folder:

```
tools/steam/build_steam.sh
```

It downloads GodotSteam's official templates for Godot 4.7.2 from GodotSteam's GitHub releases, checks the download against the SHA-256 GodotSteam published, and puts the builds together:

- `build/steam/linux/`: `PM.x86_64`, `PM.pck`, `libsteam_api.so` (Linux and Steam Deck)
- `build/steam/windows/`: `PM.exe`, `PM.pck`, `steam_api64.dll`

Each folder is one Steam depot. Set the launch options in Steamworks to `PM.x86_64` (Linux) and `PM.exe` (Windows).

For development before P.M. has an App ID, a debug build started with `-- --steam-dev` connects as Valve's public test app (Spacewar, 480). Steam shows you as playing Spacewar while it runs. Release builds never do this.

## Achievements to enter in Steamworks

Steamworks > your app > Stats & Achievements > Achievements. Enter each **API name** exactly as written, since that's what the game sends. Each one needs a 256x256 JPG icon for unlocked and one for locked. Then press **Publish** on the Steamworks publish page.

| # | API name | Name | Description |
|---|---|---|---|
| 1 | `ACH_FIRST_DISPATCH` | Word Gets Out | Send evidence home from a typewriter. |
| 2 | `ACH_CHAIN_LIFTED` | The Way Back Up | Lift the chain off the basement gate. |
| 3 | `ACH_HYMN_BOARD` | Order of Service | Set the Chapel's hymn board. |
| 4 | `ACH_OBSERVER` | Under Observation | Meet the Observer in the Monitor Room. |
| 5 | `ACH_SANCTUM` | Word, Blood and Bone | Set the three seals and open Ashgrove's Sanctum. |
| 6 | `ACH_ALL_PUZZLES` | Every Lock Answered | Solve all five of the compound's puzzles. |
| 7 | `ACH_BURNED` | So It Doesn't Get Back Up | Burn the body of one of the Kept. |
| 8 | `ACH_ROOM_CLEARED` | Quiet Now | Put every one of the Kept in a room to rest. |
| 9 | `ACH_KEEPER_DOWN` | Not Tonight, Absalom | Bring the Keeper to his knees. |
| 10 | `ACH_ENDING_HIS_STORY` | The Story He Wanted | Write Father Ashgrove's headline. |
| 11 | `ACH_ENDING_EXPOSE` | The Story That Ran | Find the true ending: the story he can't use. |
| 12 | `ACH_ENDING_MORNING` | Lauds | Ring the morning in. |
| 13 | `ACH_TEN_REPORTERS` | Another Reporter | Send the tenth reporter into the compound. |
| 14 | `ACH_ARCHIVE` | The Office Archive | Send home copies of 30 documents. |
| 15 | `ACH_FIRST_EGG` | Something Familiar | Find one of the compound's secrets. |
| 16 | `ACH_ALL_EGGS` | 111.52% | Find every secret the explored figure counts. |
| 17 | `ACH_LONG_NIGHT` | Saw the Dawn | Hold out until dawn in the Long Night. |
| 18 | `ACH_UNBROKEN` | Unbroken | Finish the story with a single reporter. |
| 19 | `ACH_HARDCORE` | One Ribbon at a Time | Find the true ending in Hardcore. |
| 20 | `ACH_RANDOMIZER` | Anywhere at All | Find the true ending in the Randomizer. |

Suggested **hidden** (shown as "Hidden achievement" until unlocked, so they don't spoil the story): 4, 5, 9, 10, 11, 15, 16, 17, 18, 19.

The list lives in `scripts/achievements.gd` (`LIST`). To add one, add a line there and the same API name in Steamworks. An hour-keys achievement can join once the hour-key doors are finished.

## Steam Cloud (Auto-Cloud, no code)

Steamworks > your app > Application > Steam Cloud.

1. Set **Byte quota per user** to `10485760` (10 MB) and **Number of files allowed per user** to `20`. P.M.'s saves are a few small text files.
2. Under **Root paths**, add one row per platform. Each row is the save folder:

| OS | Root | Subdirectory | Pattern | Recursive |
|---|---|---|---|---|
| Windows | `WinAppDataRoaming` | `PM-Postmortem` | `*.json` | No |
| Linux (and Steam Deck) | `LinuxXdgDataHome` | `PM-Postmortem` | `*.json` | No |
| macOS (once there's a Mac build) | `MacAppSupport` | `PM-Postmortem` | `*.json` | No |

3. Under **Root overrides**, if you want a save made on Windows to show up on the Deck, add an override so the Windows root maps to the Linux one (and to macOS later). Without it, each platform keeps its own cloud saves.

What gets synced in that folder:

- `meta.json`: the compound's memory (reporters, evidence sent home, open doors, endings).
- `meta_long_night.json`, `meta_unbroken.json`, `meta_hardcore.json`, `meta_randomizer.json`: each endgame mode's own compound, once played.
- `save.json`: a night paused at a typewriter, one Modern has saved, or a suspended endgame night.
- `settings.json`: volume, brightness and the rest. It is synced too, so a Deck and a desktop share one set of settings. If you'd rather keep settings apart, change the pattern to `meta*.json` and add a second row for `save.json`.

Run reports (the `runs` folder) are never synced: the pattern doesn't reach into subfolders.

## The save folder

- Windows: `%APPDATA%\PM-Postmortem`
- Linux and Steam Deck: `~/.local/share/PM-Postmortem`
- macOS: `~/Library/Application Support/PM-Postmortem`

Before v0.9.2, saves were in Godot's generic folder (`Godot/app_userdata/P.M`, `godot/app_userdata/P.M` on Linux). The first time v0.9.2 or later starts with an empty `PM-Postmortem` folder, it copies `meta*.json`, `save.json` and `settings.json` from there, so reporters, a paused night and settings carry over. The old folder is left untouched as a backup. The setting is `application/config/custom_user_dir_name` in `project.godot`; changing it again would move everyone's saves.
