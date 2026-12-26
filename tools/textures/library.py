"""Every texture's name, painter and how it takes light (see paint.py)."""
import numpy as np
from walls import *

LIB = {}


def add(key, paint, **kw):
    LIB[key] = dict(paint=paint, **kw)


# span: how many of the code's old copies one painted copy covers (walls were 2 m wide, floors
# 2 m square). rough: how matt it is, 0 mirror to 1 chalk. spec: how much it shines.
WALL = dict(span=[2, 1])
FLOOR = dict(span=[2, 2])

add("wall_foyer", lambda: estate("wall_foyer", (0.56, 0.46, 0.30), (0.40, 0.27, 0.15), (0.27, 0.15, 0.085), (0.42, 0.34, 0.24)), rough=0.75, spec=0.3, **WALL)
add("wall_hall", lambda: estate("wall_hall", (0.33, 0.37, 0.27), (0.22, 0.26, 0.18), (0.24, 0.14, 0.08), (0.36, 0.33, 0.24)), rough=0.75, spec=0.3, **WALL)
add("wall_records", lambda: estate("wall_records", (0.24, 0.33, 0.26), (0.38, 0.40, 0.26), (0.28, 0.16, 0.09), (0.34, 0.30, 0.20)), rough=0.75, spec=0.3, **WALL)
add("wall_welcome", lambda: estate("wall_welcome", (0.40, 0.085, 0.085), (0.60, 0.40, 0.16), (0.20, 0.105, 0.06), (0.46, 0.34, 0.17)), rough=0.7, spec=0.35, **WALL)
add("wall_dorm", lambda: plaster("wall_dorm", (0.52, 0.48, 0.38), (0.30, 0.20, 0.13), 1.35), rough=0.95, spec=0.15, **WALL)
add("wall_chapel", lambda: masonry("wall_chapel", col(0.50, 0.46, 0.40), (0.34, 0.31, 0.27), 0.44, 0.55, 1.15, 6, 0.11, 0.7), rough=0.95, spec=0.15, **WALL)
add("wall_stairs", lambda: masonry("wall_stairs", col(0.36, 0.34, 0.30), (0.20, 0.185, 0.16), 0.36, 0.40, 0.90, 9, 0.17, 1.2, moss=0.35), rough=0.8, spec=0.3, **WALL)
add("wall_crypt", lambda: masonry("wall_crypt", col(0.42, 0.38, 0.32), (0.19, 0.165, 0.135), 0.42, 0.45, 1.05, 10, 0.18, 1.35, moss=0.55, soot=0.7), rough=0.62, spec=0.45, **WALL)
add("wall_brick", lambda: brick("wall_brick", (0.44, 0.22, 0.155), (0.33, 0.29, 0.25)), rough=0.85, spec=0.25, **WALL)
add("wall_rock", lambda: rock("wall_rock", (0.33, 0.30, 0.26)), rough=0.6, spec=0.45, **WALL)
add("wall_infirmary", lambda: tiled("wall_infirmary", (0.78, 0.80, 0.72), (0.24, 0.42, 0.34), (0.50, 0.62, 0.54), 1.5), rough=0.5, spec=0.3, bump=0.6, **WALL)
add("wall_lab", lambda: tiled("wall_lab", (0.78, 0.80, 0.76), (0.13, 0.36, 0.22), (0.68, 0.70, 0.64), 1.25), rough=0.5, spec=0.3, bump=0.6, **WALL)
add("wall_cold", lambda: tiled("wall_cold", (0.72, 0.78, 0.80), (0.4, 0.5, 0.56), (0.7, 0.75, 0.78), 4.0, broken=0.10), rough=0.3, spec=0.6, **WALL)
add("wall_bottling", lambda: tiled("wall_bottling", (0.70, 0.64, 0.48), (0.30, 0.19, 0.11), (0.50, 0.45, 0.34), 1.875), rough=0.5, spec=0.35, bump=0.7, **WALL)
add("wall_monitor", lambda: acoustic("wall_monitor"), rough=0.95, spec=0.15, **WALL)
add("wall_lounge", lambda: panelled("wall_lounge", (0.44, 0.29, 0.17), (0.62, 0.54, 0.38)), rough=0.6, spec=0.35, **WALL)
add("wall_sanctum", lambda: panelled("wall_sanctum", (0.27, 0.14, 0.085), (0.38, 0.08, 0.075), 0.25), rough=0.45, spec=0.45, **WALL)
add("wall_boards", lambda: boards_wall("wall_boards", (0.37, 0.33, 0.27)), rough=0.95, spec=0.15, **WALL)
add("wall_hedge", lambda: hedge("wall_hedge"), gain=1.45, rough=0.8, spec=0.25, **WALL)

add("floor_foyer", lambda: planks("floor_foyer", (0.40, 0.245, 0.135), 0.16), rough=0.42, spec=0.5, **FLOOR)
add("floor_hall", lambda: planks("floor_hall", (0.35, 0.215, 0.12), 0.14), rough=0.45, spec=0.5, **FLOOR)
add("floor_records", lambda: planks("floor_records", (0.42, 0.265, 0.15), 0.16), rough=0.5, spec=0.45, **FLOOR)
add("floor_dorm", lambda: planks("floor_dorm", (0.38, 0.28, 0.185), 0.20, worn=1.0), rough=0.7, spec=0.3, **FLOOR)
add("floor_sanctum", lambda: planks("floor_sanctum", (0.28, 0.155, 0.09), 0.125, nails=False, worn=0.1), rough=0.3, spec=0.6, **FLOOR)
add("floor_boards_old", lambda: planks("floor_boards_old", (0.34, 0.305, 0.25), 0.22, worn=1.2, gap=7), rough=0.9, spec=0.2, **FLOOR)
add("floor_welcome", lambda: carpet("floor_welcome", (0.36, 0.05, 0.055), (0.56, 0.39, 0.14)), rough=1.0, spec=0.05, **FLOOR)
add("floor_chapel", lambda: flagstones("floor_chapel", (0.46, 0.43, 0.37)), rough=0.5, spec=0.45, **FLOOR)
add("floor_crypt", lambda: flagstones("floor_crypt", (0.35, 0.32, 0.275), moss=0.6), rough=0.34, spec=0.6, **FLOOR)
add("floor_infirmary", lambda: checker("floor_infirmary", (0.68, 0.69, 0.60), (0.16, 0.24, 0.20)), rough=0.3, spec=0.55, **FLOOR)
add("floor_lab", lambda: tiles_floor("floor_lab", (0.66, 0.66, 0.58), 0.5, 0.45, 0.10, 0.75, chips=True, rnd=2, odd=(0.42, 0.50, 0.44)), rough=0.35, spec=0.5, **FLOOR)
add("floor_cold", lambda: tiles_floor("floor_cold", (0.62, 0.67, 0.68), 0.125, 0.45), rough=0.5, spec=0.4, **FLOOR)
add("floor_monitor", lambda: rubber("floor_monitor"), rough=0.45, spec=0.45, **FLOOR)
add("floor_lounge", lambda: shag("floor_lounge", (0.46, 0.33, 0.19)), rough=1.0, spec=0.05, **FLOOR)
add("floor_stone", lambda: concrete("floor_stone", (0.44, 0.42, 0.375)), rough=0.6, spec=0.4, **FLOOR)
add("floor_mud", lambda: concrete("floor_mud", (0.29, 0.21, 0.135), 0, stony=0.7), rough=0.5, spec=0.5, **FLOOR)
add("floor_grass", lambda: grass("floor_grass", (0.17, 0.235, 0.10)), rough=0.9, spec=0.2, **FLOOR)
add("floor_gravel", lambda: gravel("floor_gravel", (0.50, 0.465, 0.41)), rough=0.7, spec=0.3, **FLOOR)
add("floor_water", lambda: water("floor_water"), gain=1.9, rough=0.12, spec=0.9, **FLOOR)
add("dock_top", lambda: concrete("dock_top", (0.50, 0.48, 0.44), 5, joints=2.0), rough=0.7, spec=0.3, **FLOOR)

add("ceil_plaster", lambda: ceiling_plaster("ceil_plaster", (0.60, 0.54, 0.43), 1), rough=1.0, spec=0.05, **FLOOR)
add("ceil_plaster_dark", lambda: ceiling_plaster("ceil_plaster_dark", (0.40, 0.35, 0.29), 1), rough=1.0, spec=0.05, **FLOOR)
add("ceil_lab", lambda: ceiling_drop("ceil_lab"), rough=1.0, spec=0.05, **FLOOR)
add("ceil_stone", lambda: masonry("ceil_stone", col(0.29, 0.265, 0.235), (0.13, 0.115, 0.10), 0.34, 0.40, 0.85, 8, 0.16, 1.2, soot=0.9), rough=0.8, spec=0.25, **FLOOR)
add("ceil_beams", lambda: planks("ceil_beams", (0.23, 0.15, 0.095), 0.25, gap=6, nails=False, worn=0.2), rough=0.9, spec=0.15, **FLOOR)

# The same surfaces with less of the years on them, for the rooms nearer the front doors
# (dressing.gd aged()): "_kept" is dusted every morning, "_aging" has begun to go.
AGES = (("kept", 0.0), ("aging", 0.42))
for _age, _a in AGES:
    add("wall_foyer_" + _age, lambda k="wall_foyer_" + _age, a=_a: estate(k, (0.56, 0.46, 0.30), (0.40, 0.27, 0.15), (0.27, 0.15, 0.085), (0.42, 0.34, 0.24), age=a), rough=0.75, spec=0.3, **WALL)
    add("wall_hall_" + _age, lambda k="wall_hall_" + _age, a=_a: estate(k, (0.33, 0.37, 0.27), (0.22, 0.26, 0.18), (0.24, 0.14, 0.08), (0.36, 0.33, 0.24), age=a), rough=0.75, spec=0.3, **WALL)
    add("wall_records_" + _age, lambda k="wall_records_" + _age, a=_a: estate(k, (0.24, 0.33, 0.26), (0.38, 0.40, 0.26), (0.28, 0.16, 0.09), (0.34, 0.30, 0.20), age=a), rough=0.75, spec=0.3, **WALL)
    add("wall_welcome_" + _age, lambda k="wall_welcome_" + _age, a=_a: estate(k, (0.40, 0.085, 0.085), (0.60, 0.40, 0.16), (0.20, 0.105, 0.06), (0.46, 0.34, 0.17), age=a), rough=0.7, spec=0.35, **WALL)
    add("wall_dorm_" + _age, lambda k="wall_dorm_" + _age, a=_a: plaster(k, (0.52, 0.48, 0.38), (0.30, 0.20, 0.13), 1.35, age=a), rough=0.95, spec=0.15, **WALL)
    add("wall_lounge_" + _age, lambda k="wall_lounge_" + _age, a=_a: panelled(k, (0.44, 0.29, 0.17), (0.62, 0.54, 0.38), age=a), rough=0.6, spec=0.35, **WALL)
    add("ceil_plaster_" + _age, lambda k="ceil_plaster_" + _age, a=_a: ceiling_plaster(k, (0.60, 0.54, 0.43), 1, age=a), rough=1.0, spec=0.05, **FLOOR)
    add("ceil_plaster_dark_" + _age, lambda k="ceil_plaster_dark_" + _age, a=_a: ceiling_plaster(k, (0.40, 0.35, 0.29), 1, age=a), rough=1.0, spec=0.05, **FLOOR)
add("floor_foyer_kept", lambda: planks("floor_foyer_kept", (0.40, 0.245, 0.135), 0.16, age=0.0), rough=0.42, spec=0.5, **FLOOR)
add("floor_hall_kept", lambda: planks("floor_hall_kept", (0.35, 0.215, 0.12), 0.14, age=0.0), rough=0.45, spec=0.5, **FLOOR)
add("floor_records_kept", lambda: planks("floor_records_kept", (0.42, 0.265, 0.15), 0.16, age=0.0), rough=0.5, spec=0.45, **FLOOR)
add("floor_welcome_kept", lambda: carpet("floor_welcome_kept", (0.36, 0.05, 0.055), (0.56, 0.39, 0.14), age=0.0), rough=1.0, spec=0.05, **FLOOR)
add("floor_lounge_kept", lambda: shag("floor_lounge_kept", (0.46, 0.33, 0.19), age=0.0), rough=1.0, spec=0.05, **FLOOR)
# The Courier's newsroom (intro.gd): a town paper's office, painted, swept and paid for
add("wall_office", lambda: plaster("wall_office", (0.66, 0.62, 0.50), (0.34, 0.21, 0.12), 1.15, age=0.0, dado=(0.50, 0.62, 0.52)), rough=0.8, spec=0.2, **WALL)
add("ceil_office", lambda: ceiling_drop("ceil_office", age=0.0), rough=1.0, spec=0.05, **FLOOR)
add("floor_office", lambda: tiles_floor("floor_office", (0.50, 0.46, 0.37), 0.5, 0.62, 0.06, 0.12, chips=True, rnd=2, odd=(0.44, 0.45, 0.36), stain=0.0), rough=0.4, spec=0.45, **FLOOR)

# ================================================================== furniture and fittings
from things import *

add("wood", lambda: wood("wood", (0.40, 0.235, 0.125)), rough=0.5, spec=0.4)
add("wood_dark", lambda: wood("wood_dark", (0.255, 0.135, 0.075)), rough=0.42, spec=0.45)
add("wood_light", lambda: wood("wood_light", (0.55, 0.395, 0.235)), rough=0.65, spec=0.3)
add("wood_old", lambda: wood("wood_old", (0.32, 0.245, 0.175), 22, 1.6, 0.3), rough=0.95, spec=0.15)
add("leather", lambda: leather("leather", (0.36, 0.085, 0.06), 0.25), rough=0.42, spec=0.5)
add("leather_green", lambda: leather("leather_green", (0.155, 0.235, 0.17), 0.25), rough=0.42, spec=0.5)
add("velvet", lambda: velvet("velvet", (0.42, 0.045, 0.06)), rough=0.9, spec=0.2)
add("linen", lambda: cloth("linen", (0.80, 0.77, 0.68)), rough=1.0, spec=0.05)
add("sheet_lab", lambda: cloth("sheet_lab", (0.76, 0.80, 0.79), dirt=0.45), rough=1.0, spec=0.05)
add("blanket", lambda: cloth("blanket", (0.31, 0.295, 0.225), ((0.18, 0.24, (0.15, 0.115, 0.085)), (0.30, 0.36, (0.15, 0.115, 0.085))), folds=0.8), rough=1.0, spec=0.05)
add("blanket_red", lambda: cloth("blanket_red", (0.40, 0.10, 0.075), ((0.18, 0.24, (0.68, 0.58, 0.40)), (0.30, 0.36, (0.68, 0.58, 0.40))), folds=0.8), rough=1.0, spec=0.05)
add("ticking", lambda: cloth("ticking", (0.70, 0.66, 0.54), check=(0.125, 0.045, (0.24, 0.29, 0.40)), dirt=0.7), rough=1.0, spec=0.05)
add("steel", lambda: metal("steel", (0.60, 0.62, 0.62)), rough=0.32, spec=0.7, metal=0.35)
add("steel_dark", lambda: metal("steel_dark", (0.34, 0.355, 0.36), rust=0.25), rough=0.45, spec=0.55, metal=0.25)
add("iron", lambda: metal("iron", (0.165, 0.16, 0.16), rust=0.55, brushed=False), rough=0.55, spec=0.5, metal=0.2)
add("gold", lambda: metal("gold", (0.70, 0.51, 0.18), brushed=False, dents=1.0), rough=0.35, spec=0.7, metal=0.4)
add("brass", lambda: metal("brass", (0.60, 0.44, 0.175), scratch=0.5), rough=0.35, spec=0.7, metal=0.4)
add("painted_green", lambda: enamel("painted_green", (0.265, 0.345, 0.275)), rough=0.5, spec=0.4)
add("painted_cream", lambda: enamel("painted_cream", (0.70, 0.645, 0.49)), rough=0.5, spec=0.4)
add("plastic_beige", lambda: enamel("plastic_beige", (0.62, 0.565, 0.435), -0.1), rough=0.6, spec=0.35)
add("plastic_black", lambda: enamel("plastic_black", (0.105, 0.105, 0.11), -0.1), rough=0.4, spec=0.5)
add("stone", lambda: stone("stone", (0.50, 0.47, 0.41)), span=[2, 2], rough=0.85, spec=0.25)
add("stone_dark", lambda: stone("stone_dark", (0.34, 0.315, 0.275), moss=0.4), span=[2, 2], rough=0.75, spec=0.3)
add("marble", lambda: marble("marble"), span=[2, 2], rough=0.28, spec=0.6)
add("bone", lambda: bone("bone"), rough=0.7, spec=0.3)
add("cardboard", lambda: card("cardboard"), rough=1.0, spec=0.05)
add("wax_white", lambda: wax("wax_white", (0.84, 0.77, 0.58)), rough=0.5, spec=0.35)
add("wax_red", lambda: wax("wax_red", (0.56, 0.065, 0.045)), rough=0.5, spec=0.35)
add("tonic", lambda: bottle("tonic"), rough=0.15, spec=0.8)
add("shutter", lambda: shutter("shutter"), rough=0.5, spec=0.45)
add("hazard", lambda: hazard("hazard"), rough=0.7, spec=0.3)
add("dock_face", lambda: dock_face("dock_face"), rough=0.8, spec=0.25, span=[1, 1])

BOOKS = [(0.30, 0.07, 0.05), (0.11, 0.19, 0.11), (0.09, 0.11, 0.21), (0.27, 0.175, 0.085), (0.085, 0.075, 0.07), (0.40, 0.31, 0.17), (0.20, 0.10, 0.05)]
LEDGERS = [(0.20, 0.12, 0.07), (0.27, 0.085, 0.065), (0.16, 0.155, 0.135), (0.52, 0.45, 0.31), (0.12, 0.15, 0.13)]
add("books", lambda: spines("books", BOOKS), rough=0.6, spec=0.3)
add("ledgers", lambda: spines("ledgers", LEDGERS, True), rough=0.6, spec=0.3)
add("tapes", lambda: tapes("tapes"), rough=0.4, spec=0.5)
add("newspapers", lambda: paper_stacks("newspapers"), rough=1.0, spec=0.05)
add("drawers", lambda: drawers("drawers"), rough=0.45, spec=0.45)
add("locker", lambda: locker("locker", (0.27, 0.34, 0.28), "14"), rough=0.45, spec=0.45)
add("locker_lab", lambda: locker("locker_lab", (0.53, 0.57, 0.54), "7"), rough=0.45, spec=0.45)
add("morgue", lambda: morgue("morgue"), rough=0.3, spec=0.7, metal=0.3)
add("crate", lambda: crate("crate"), rough=0.95, spec=0.1)
add("crate_tonic", lambda: crate("crate_tonic", True), rough=0.95, spec=0.1)

add("door_wood", lambda: door_wood("door_wood", (0.42, 0.225, 0.11)), rough=0.42, spec=0.5)
add("door_steel", lambda: door_steel("door_steel"), rough=0.4, spec=0.5)
add("door_sealed", lambda: door_steel("door_sealed", True), rough=0.5, spec=0.4)
add("door_lift", lambda: door_lift("door_lift"), rough=0.45, spec=0.5)
add("door_crypt", lambda: door_planked("door_crypt", (0.27, 0.165, 0.09), ((0.15, 0.030), (0.80, 0.030))), rough=0.7, spec=0.3)
add("door_yard", lambda: door_planked("door_yard", (0.37, 0.31, 0.235), ((0.185, 0.020), (0.825, 0.020)), True), rough=0.95, spec=0.15)

add("portrait", lambda: portrait("portrait", (0.12, 0.085, 0.05), (0.72, 0.56, 0.42), (0.62, 0.60, 0.55), (0.035, 0.033, 0.035), age=0.9, long=True, beard=(0.66, 0.63, 0.57), sunk=0.55, collar=(0.75, 0.72, 0.62)), rough=0.45, spec=0.4)
add("painting_a", lambda: portrait("painting_a", (0.16, 0.12, 0.06), (0.66, 0.51, 0.37), (0.13, 0.085, 0.05), (0.13, 0.055, 0.045), smile=0.5, sunk=0.8), rough=0.45, spec=0.4)
add("painting_b", lambda: portrait("painting_b", (0.085, 0.115, 0.12), (0.62, 0.54, 0.45), (0.33, 0.28, 0.20), (0.055, 0.07, 0.085), age=0.5, smile=0.7, sunk=0.95, side=1), rough=0.45, spec=0.4)
add("painting_c", lambda: landscape("painting_c"), rough=0.45, spec=0.4)
add("crt", lambda: crt("crt", False), rough=0.2, spec=0.6)
add("crt_rec", lambda: crt("crt_rec", True), rough=0.2, spec=0.6)
add("console", lambda: console("console"), rough=0.5, spec=0.4)
add("keys", lambda: keys("keys", (0.11, 0.11, 0.115)), rough=0.4, spec=0.5)
add("telex_keys", lambda: keys("telex_keys", (0.17, 0.225, 0.18)), rough=0.4, spec=0.5)
add("grille", lambda: grille("grille"), rough=0.9, spec=0.15)
add("sigil", lambda: sigil("sigil", False), rough=0.6, spec=0.35)
add("sigil_plate", lambda: sigil("sigil_plate", True), rough=0.7, spec=0.3)
add("altar_cloth", lambda: altar_cloth("altar_cloth"), rough=1.0, spec=0.05)
add("newspaper", lambda: newspaper("newspaper"), text=1, rough=1.0, spec=0.05)
add("note", lambda: paper_tex("note", (0.80, 0.75, 0.60), 64, 48, 11, (0.17, 0.17, 0.30)), rough=1.0, spec=0.05)
add("key_tag", lambda: paper_tex("key_tag", (0.78, 0.71, 0.53), 32, 48, 4), rough=1.0, spec=0.05)
add("paper", lambda: paper_tex("paper", (0.80, 0.76, 0.64), 96, 72, 16), rough=1.0, spec=0.05)
add("skulls", lambda: skulls("skulls"), rough=0.7, spec=0.3)
add("cornerstone", lambda: cornerstone("cornerstone"), text=1, rough=0.8, spec=0.25)
add("drain", lambda: drain("drain"), rough=0.4, spec=0.5)
add("poster", lambda: poster("poster"), text=1, rough=1.0, spec=0.05)
add("chart", lambda: chart("chart"), rough=0.9, spec=0.1)
add("label_tonic", lambda: paper_tex("label_tonic", (0.76, 0.71, 0.53), 24, 24, 3, (0.12, 0.28, 0.15)), rough=0.9, spec=0.1)
add("flame", lambda: flame("flame"), normal=False)
add("shade", lambda: lampshade("shade"), rough=1.0, spec=0.05)
add("fluoro", lambda: fluoro("fluoro"), rough=0.4, spec=0.4)
add("rug", lambda: persian("rug", 192, 280), rough=1.0, spec=0.05)
add("runner", lambda: persian("runner", 128, 128, True), rough=1.0, spec=0.05)
add("clock", lambda: clock("clock"), rough=0.4, spec=0.4)

# Painted signs. Most words on walls are the game's own pixel letters (scripts/lettering.gd);
# these are the ones a sign-painter did. `text` marks a texture with words to read from across a
# room: it is shrunk smoothly instead of texel by texel, which would drop the strokes.
_GOLD, _INK = (0.93, 0.74, 0.34), (0.07, 0.14, 0.09)
add("sign_courier", lambda: nameboard("sign_courier", 96, 736, (0.055, 0.075, 0.065),
    [("THE ATLAS CITY COURIER", (0.035, 0.22, 0.965, 0.78), _GOLD, SERIF, 0.02)], (0.62, 0.46, 0.19), gilt=True), text=1, rough=0.6, spec=0.3)
add("sign_springs", lambda: nameboard("sign_springs", 208, 352, (0.90, 0.88, 0.80), [
    ("ATLAS SPRINGS", (0.06, 0.09, 0.94, 0.29), _INK, SANS, 0.0),
    ("THE FELLOWSHIP", (0.06, 0.37, 0.94, 0.52), (0.46, 0.07, 0.05), SANS, 0.0),
    ("OF THE QUIET HOUR", (0.06, 0.56, 0.94, 0.71), (0.46, 0.07, 0.05), SANS, 0.0),
    ("ALL ARE WELCOME", (0.14, 0.79, 0.86, 0.91), _INK, SANS, 0.0)], (0.10, 0.19, 0.12), grain=0.05), text=1, rough=0.8, spec=0.2)
add("cork", lambda: cork("cork"), rough=1.0, spec=0.05)
add("photo_penn", lambda: press_photo("photo_penn"), text=1, rough=0.5, spec=0.3)
add("clip_river", lambda: clipping("clip_river", ("CAR FOUND", "IN RIVER"), 112, 96, True), text=1, rough=1.0, spec=0.05)
add("clip_missing", lambda: clipping("clip_missing", ("REPORTER", "MISSING"), 96, 80), text=1, rough=1.0, spec=0.05)
add("clip_hour", lambda: clipping("clip_hour", ("QUIET HOUR",), 64, 88), text=1, rough=1.0, spec=0.05)

# Dirt and damage laid on once: one sheet, 4 across and 3 down, so a room's all draw together.
# scripts/fittings.gd MARKS says which is where.
MARKS = ("damp", "mold", "blood", "drag", "hands", "dust", "tear", "web", "scorch", "leaves", "ivy", "damp2")

def _marks():
    cells = [over("over_" + k, k)[0] for k in MARKS]
    return np.vstack([np.hstack(cells[i:i + 4]) for i in range(0, 12, 4)]), None

add("marks", _marks, ss=2, hard=False, normal=False, rough=0.7, spec=0.3)
add("puddle", lambda: over("over_puddle", "puddle"), ss=2, hard=False, normal=False, rough=0.05, spec=1.0)

# ================================================================== outside, at night
from night import *

BACK = dict(normal=False)
add("sky_night", lambda: sky("sky_night", moon=False), ss=2, **BACK)
add("sky_moon", lambda: sky("sky_moon"), ss=2, **BACK)
add("sky_top", lambda: sky_top("sky_top"), ss=2, **BACK)
add("ceil_night", lambda: sky_top("ceil_night"), ss=2, **BACK)
add("tree_night", lambda: tree("tree_night"), ss=2, **BACK)
add("cypress_night", lambda: tree("cypress_night", True), ss=2, **BACK)
add("facade_night", lambda: facade("facade_night"), **BACK)
add("roof_night", lambda: roof("roof_night"), **BACK)
add("window_dark", lambda: window("window_dark", False), **BACK)
add("window_lit", lambda: window("window_lit", True), **BACK)
add("water_night", lambda: water_night("water_night"), ss=2, **BACK)
add("ground_night", lambda: ground_night("ground_night"), span=[2, 2], **BACK)
add("glass_night", lambda: panes("glass_night", 4, 2), rough=0.12, spec=0.7, **BACK)
add("ceil_glass", lambda: panes("ceil_glass", 4, 4, 256, 256, low_bushes=False, roofing=True), span=[2, 2], rough=0.12, spec=0.7, **BACK)

# ================================================================== the title screen
from title import title, plan
add("title", title, ss=2, normal=False)
add("plan", plan, ss=2, normal=False)
