# Story spec check (work package 0)

Checked Dec 11, 2026 against main at v0.9.8 (7cf426c), for the build spec "P.M. story and
scripted events: build spec for Duet". Each of the spec's 25 events is listed as **confirmed**
(the code does what the spec's Status says is built), **different** (something close exists but
not as the spec describes it) or **missing** (nothing in the code yet). The three things the spec
asks to check by name come first.

## The three named checks

- **Quiet Hour timed event: missing.** No timed freeze or count exists. "Quiet Hour" appears only
  as a name: the Fellowship's name, the night intro caption ("Compound of the Quiet Hour, 11:52
  P.M."), one worshipper line and the hymn board. R03 is new work.
- **Telex replies to dispatches: missing.** A dispatch (`_save_prompt` in main.gd) sends the leads
  with `GameState.send_leads()` and shows "Dispatch sent" with the sent lines. Nothing answers.
  The Staff Lounge telex prints the 1152 easter egg before the save prompt; that is an egg, not a
  reply. R05 needs the reply built.
- **Hall of Names roll: confirmed, by number.** lore.gd `_roll()` lists the first eight, Walter
  Penn 1964, Thomas Garrow 1993, June Hadley 1993, then "Reporter #N, 1993." for each lost
  reporter, then "Room is left below for more." The Hall of Names is one of the random crypt
  rooms (rooms_crypt.gd), so not every night has it. Package 3 changes the numbers to names.

## The Residence

| Event | Spec status | Code | Notes |
| --- | --- | --- | --- |
| R01 The threshold | New | missing | The HUD has no wristwatch; the night intro caption gives the time. The front door has no lamp. |
| R02 Nobody's in a hurry | New | missing | Calm members talk (CAST/TALK in main.gd) but none carries a tray. |
| R03 The count | New | missing | See the Quiet Hour check above. |
| R04 The bell below | Built, extend | confirmed | Opening the Records Room plays `_rouse(1, ...)`: "Somewhere below, a bell rings once. All over the building, doors close." and the "toll" stinger. Residents do not look at the floor yet. |
| R05 Word gets out | Check, extend | missing | See the telex check above. |
| R06 He stops smiling | New | different | The East Hallway member turns once Uneasy with the line "He stops smiling." There is no tray member, no wait outside the Records Room and no camera cut. There is no turn animation: `_turn()` in resident.gd only switches state. |
| R07 Sister Kell checks | New | missing | A wrong hymn board answer has no visitor. |
| R08 One stirs | Built, extend | confirmed | Sleepers stir and settle near a bunk (resident.gd, `stir_line`). No coat by an empty bunk. |
| R09 The founder speaks | Built, extend | confirmed | Opening the Infirmary (or the Basement Stairs, or going below) rouses the compound with one fixed line: "We have a guest. Please make our guest welcome." It does not vary by reporter or evidence. |
| R10 The gate | New | missing | The chained gate exists (Basement Stairs, off the Records Room; "Examine gate" message). The Tireless lives in Cold Storage beyond it, but nothing shows it at the bars. |

## The Lab

| Event | Spec status | Code | Notes |
| --- | --- | --- | --- |
| L01 Going down | Built, extend | confirmed | The "descent" stinger plays on the first trip below; the lift ride is a text line. No passing floor lights, speakers don't cut out. |
| L02 You're on the screen | Built, extend | confirmed | The Monitor Room has two feeds: one shows the reporter, the other cycles through other rooms every 4 s. The Keeper is never shown on it on purpose. |
| L03 Red lamp | New | missing | The Keeper follows through doors but never locks one; doors have no lamps. |
| L04 Drawer 12 | Extend | different | Drawer 12 opens on the coolant puzzle and holds "a disc of red metal" (the blood seal). Tom Garrow is not in it, and there is no "Tom Garrow?" option. |
| L05 Subject 13 | New | missing | June appears in diary pages and the roll; no one is in the Trial Ward's end bed. |
| L06 What you left behind | Built, extend | confirmed | From reporter two, the "former" reporter stands in Cold Storage (70% of nights) built from the last reporter's look, with lines "Did they print it?" and "So was I". No coat on purpose, no evidence held. |
| L07 Ten is up | New | different | A Trial Ward subject turns with "The strap gives." once Uneasy, but not tied to taking the consent forms, and not heard first. |

## The Crypt

| Event | Spec status | Code | Notes |
| --- | --- | --- | --- |
| C01 The skull | Check, extend | different | A wrong skull in the ossuary niches makes a noise ("Something in the dark turns toward the sound"). No skull falls on its own on first entry. |
| C02 Keep singing | Extend | confirmed | The choir sings and does not look up. The hymn does not drop a tone per seal. |
| C03 The door takes three | New | missing | Setting seals has no pause in the singing. |
| C04 The Sanctum | Built, extend | confirmed | `_founder_talk`, `_founder_challenge`, `_founder_verdict`, both built endings. No staged walk-out. |

## Across reporters

| Event | Spec status | Code | Notes |
| --- | --- | --- | --- |
| X01 The briefing | New | different | The night intro shows a caption and "Before you left", the list of earlier dispatches. No press pass, assignment sheet or evidence board. |
| X02 The post-mortem | Built, extend | confirmed | `_post_mortem_text`: "Reporter #N went missing...", what went well and badly, action items, left open, rooms, seed. Numbers, not names, and no carried list. |
| X03 The barred door | New | missing | |
| X04 The roll | Check | confirmed | See the roll check above. |

## Continuity found on the way (package 1)

- The founder's wife is Clara in every lore file, but the clock plate egg (easter_eggs.gd) reads
  "GIVEN BY SILAS AND ADA ASHGROVE, ON THEIR WEDDING DAY." and the two rings are engraved
  "S. TO A. 1929." and "A. TO S. 1929." (game_state.gd). Lenore was born in 1921, so 1929 is also
  too late for the wedding.
- "Perennial Fellowship" appears three times (the keeper's log egg, the cornerstone message and
  the founding lead) where everything else says the Fellowship of the Quiet Hour.
- Lenore's "character sheet" (that he carried her to the spring, the first Kept) is only in the
  game document, not in the code.

## Summary

Of the 13 events the spec marks Built, Extend or Check, 10 are confirmed as built (R04, R08, R09,
L01, L02, L06, C02, C04, X02, X04, each still needing its extension), 2 are built differently
(L04, C01) and 1 is missing (R05). Of the 12 New events, 9 are missing and 3 have a close
version to build on (R06, L07, X01).
