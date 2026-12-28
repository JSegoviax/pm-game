extends Node
## Something to find in every random room (Jaime, Dec 19: "The burial niche gallery is a great
## example of a cool looking room with literally nothing in it. It required a key to get into but
## there is nothing here for the player to discover, experience, unlock, or push the game or story
## forward. Please audit the game and see how often this happens.")
##
## tools/audit_rooms.gd showed it: over 29 nights, 282 of 879 visits to a random room found
## nothing there but its doors, and a room behind an hour key's door was empty about as often as
## any other. So every random room that has nothing of its own (no file, no Easter egg, no typewriter
## or garden) now has a find: one thing to look at, built on the room's own dressing, that tells a
## piece of the story, and often does something:
##   item   what you find is left there to pick up (a box of rounds in a floating crate)
##   clue   it gives one of tonight's puzzle answers (the skull to turn, the valves, the hymns)
##   scare  a resident of the region climbs out of where you were looking
##   sting  a sound and a fright, and nothing after
## And a room behind an hour key's door always pays for the key: a cache of supplies, and the first
## such room for each hour holds that hour's page of Father Ashgrove's Book of Hours (lore.gd).
## Jaime, Dec 20: "not every empty room. but every room that requires a key should have something in
## it that expands the story, contains an important item or piece of evidence or at the very least
## a new peice of lore". So every find is a piece of the story (no find is a fright alone), and every
## room a key can lock has a find or a story of its own (tests/test_room_finds.gd checks).
##
## Data first. Each find:
##   at     the room's item spots (main.tpl_mark suffixes) the find may sit on, first one built
##          tonight wins. That spot is kept free of items, so the prompt stands alone.
##   prompt what using it is called
##   pages  what the reporter sees, a page at a time. {n} is tonight's reporter number,
##          {n_prev} the last one's; the Fellowship only ever says the number.
##   first  optional [words, other words]: what the first reporter reads instead (nobody was sent
##          before them)
##   then   optional: {"item": id}, {"clue": "niche" | "valves" | "hymns" | "donors"},
##          {"scare": line} or {"sting": line}
## Everything is drawn from the night's seed (stream "finds"); what was read is kept in
## GameState.flags.finds, so a paused night comes back with the same things found.

const Regions := preload("res://scripts/regions.gd")
const HourKeys := preload("res://scripts/hour_keys.gd")

const FINDS := {
	# ------------------------------------------------------------ the Crypt
	"catacomb_passage": {"at": ["niche", "floor"], "prompt": "Look in the niche",
		"pages": ["One skull in the row has been turned to face the wall. Wedged behind it is a child's tin whistle, green with age. Scratched into the tin: L.A.",
			"You put it to your lips before you think. One thin note. Every candle in the passage leans toward you."],
		"then": {"scare": "Down the passage, something answers it."}},
	"flooded_tunnel": {"at": ["crate", "block", "rubble"], "prompt": "Look in the crate",
		"pages": ["A tonic crate, floated down from somewhere and jammed against the stones. The stencil is half washed off: LOT 1964-11.",
			"Twelve empty bottles in wet straw, and one bundle that isn't a bottle: a box of revolver rounds wrapped in oilcloth, the way a warden wraps what he takes off a guest."],
		"then": {"item": "rounds"}},
	"ossuary_stair": {"at": ["step", "banister"], "prompt": "Read the step",
		"pages": ["Words cut into the riser of the bottom step, the letters filled with candle wax so they won't wear away:\n\nTHE BONE SEAL ANSWERS TO {niche}. TURN NO OTHER.\n\nA.T."],
		"then": {"clue": "niche"}},
	"narrow_crawl": {"at": ["prop_foot", "heap", "floor"], "prompt": "Look at the pit prop",
		"pages": ["A date is cut into the prop at head height: NOV 1930. Under it a name, ABSALOM, and then tally marks, hundreds of them, running past the name and down the wood to the mud. He dug this. He has not stopped.",
			"A miner's lamp hangs from a nail on the prop. Its can of oil is still half full."],
		"then": {"item": "lamp_oil"}},
	"root_tunnel": {"at": ["roots", "floor"], "prompt": "Look at the roots",
		"pages": ["The roots sweat a green that smells of the tonic. Where they come through the roof, someone has tied a strip of a child's white nightdress, gone grey. A card hangs from the knot, in the Founder's hand:\n\nSHE LIKED THE ORCHARD. LET IT COME TO HER."]},
	"burial_niche_gallery": {"at": ["bier", "floor"], "prompt": "Read the bier",
		"pages": ["The bier is empty. Its lid is cut with the names of everyone laid here on the way to their niche, a hundred or more. The last line is new. The chisel dust is still in the letters:\n\nNUMBER {n}. THE COURIER. KEPT TONIGHT.",
			"Behind you, mortar cracks and falls. One of the niches is opening from the inside."],
		"then": {"scare": "Something climbs down out of the wall."}},
	"reliquary": {"at": ["shelf", "floor"], "prompt": "Look at the shelf",
		"pages": ["Behind the glass, on faded velvet: a christening cup, a child's hymnal with the corners worn round, and a tonic bottle with no label at all. The card under the bottle reads:\n\nTHE FIRST BOTTLE. DRAWN NOVEMBER 11, 1930, AT 11:52, BY S.A., FOR L.A.\n\nIt is full. Nobody ever gave it to her."]},
	"embalming_room": {"at": ["slab", "shelf", "floor"], "prompt": "Look at the slab",
		"pages": ["A stone slab with a gutter to a drain. At its head, the eight founders' names are cut into the stone, worn smooth by hands, with room left for more.",
			"Below them a ninth name is written, not cut, in grease pencil, as if nobody is sure yet: T. GARROW."]},
	"cistern": {"at": ["ledge", "water"], "prompt": "Look into the water",
		"pages": ["The water is very clear and very cold. On the bottom, between the columns, tonic bottles stand upright in rows, corked, every one labelled. You fish one out. The label is dated 1931 and says only: FOR WHEN SHE COMES BACK.",
			"On the ledge behind it, wrapped in a glove so the damp won't get in, someone has hidden a few shotgun shells."],
		"then": {"item": "shells"}},
	"bone_pit": {"at": ["heap", "rim", "corner"], "prompt": "Look into the pit",
		"first": ["a newer jacket with a press card still clipped to the pocket. ATLAS CITY COURIER.", "a newer jacket with a staff card still clipped to the pocket. PERENNIAL BIOSCIENCES."],
		"pages": ["The ones who weren't founders: no plates, no names, only bones. Near the top of the heap lies a newer jacket with a press card still clipped to the pocket. ATLAS CITY COURIER. The photograph has been scratched out with a nail.",
			"At the bottom of the pit, something begins to climb."],
		"then": {"scare": "It comes up over the rim."}},
	"mausoleum": {"at": ["floor"], "prompt": "Look at the third tomb",
		"pages": ["Two of the first eight lie in state, one on either side of the aisle, set to keep watch on each other. Between them stands a third tomb, much smaller, with no lid and no plate.",
			"The dust inside it has never been disturbed. It was cut for a child, and the child was never brought down."]},
	"candle_store": {"at": ["shelf", "crate", "shelf_low", "floor"], "prompt": "Read the order slip",
		"pages": ["Tacked to the shelf, the order for the crypt's next delivery, signed S.A.: four hundred tapers, twelve cans of lamp oil, and a gallon of the spring water \"for the cups at the well.\"\n\nThe oil came. One can is still here."],
		"then": {"item": "lamp_oil"}},
	"confessional": {"at": ["stall", "floor"], "prompt": "Kneel at the grille",
		"pages": ["You kneel. The grille smells of old breath. Through it, very close, someone whispers:\n\n\"Number {n}. I have not confessed since nineteen thirty-one, and neither has he. Ask him where her shoes are.\"",
			"You pull the curtain aside. The other stall is empty. The kneeler is still warm."],
		"then": {"sting": "Somewhere close, a curtain rail scrapes."}},
	"novices_cells": {"at": ["cot", "cell", "bed"], "prompt": "Read the card on the cot",
		"pages": ["Each cot has a card. On each one a name has been crossed out and a number written over it in the same neat hand: SIXTEEN, TWENTY-TWO, THIRTY-ONE. The last card is blank, and the pillow is still dented.",
			"Under the pillow, a roll of bandages and a pencil stub. A novice was keeping them for someone."],
		"then": {"item": "bandages"}},
	"old_chapel": {"at": ["floor"], "prompt": "Read the slate by the door",
		"pages": ["A slate by the door of the first chapel, where the novices are taught the hymns before they're allowed upstairs. Tonight's order for the chapel above is chalked on it, so they can practise:\n\n{hymns}"],
		"then": {"clue": "hymns"}},
	"seal_chamber": {"at": ["floor"], "prompt": "Look at the floor sigil",
		"pages": ["The sigil is cut into the floor, ringed with candles. Round its edge, three words: WORD. BLOOD. BONE. Under them, worn almost away: WHAT HE KEEPS, HE KEEPS FOR HIS OWN SAKE.",
			"Pressed into the wax at the foot of one candle, like an offering, is a revolver round. Then another."],
		"then": {"item": "rounds"}},
	# ------------------------------------------------------------ the Lab
	"bottling_floor": {"at": ["belt", "crate", "corner"], "prompt": "Look at the bottle",
		"pages": ["A bottle stopped under the capper, half sealed. Its label is from a misprinted run:\n\nPERENNIAL QUIET HOUR TONIC. TRIAL NINE STOCK. NOT FOR RETAIL.\n\nSomeone has crossed out NOT and written ALSO."]},
	"mixing_vats": {"at": ["step", "pallet", "floor"], "prompt": "Look into the vat",
		"pages": ["You climb the step and look over the rim. The tonic is green and perfectly still, and there is a face just under the surface, eyes open, looking up at you.",
			"It blinks."],
		"then": {"scare": "Something heavy climbs out over the rim of the other vat."}},
	"label_room": {"at": ["bench", "shelf", "corner"], "prompt": "Look behind the label rolls",
		"pages": ["Labels for every market: the mail order, the gate shop, the Diamond Circle's private stock, and plain white ones for the trial. Behind the rolls, the night foreman's tin box, and a note in it: FOR THE STAIRS. HE DOESN'T STOP.",
			"Under the note, a box of revolver rounds."],
		"then": {"item": "rounds"}},
	"crate_store": {"at": ["crate", "aisle", "corner", "fallen"], "prompt": "Read the manifest",
		"pages": ["Tonight's manifest, pinned to a crate. Two hundred and forty bottles to the gate shop. One to the Sanctum, as every night since 1931. And the Diamond Circle's private stock, crated by the size of their gift, largest first:\n\n{donors}"],
		"then": {"clue": "donors"}},
	"cold_press": {"at": ["drum", "floor"], "prompt": "Read the drum",
		"pages": ["The bitter herb comes in by the sack and leaves as pulp. Every drum is stamped the same:\n\nGROWN ON THE OLD SANATORIUM BEDS, EST. 1902.\n\nThe tonic is older than the Fellowship. Ashgrove only gave it a church."]},
	"tonic_lab": {"at": ["bench"], "prompt": "Read the bench notes",
		"pages": ["A technician's notes on tonight's cold drawers, in a hurry:\n\n\"Drawer 12. Coolant settings that hold him: {valves}. Any warmer and he wakes. Any colder and he doesn't.\""],
		"then": {"clue": "valves"}},
	"quality_office": {"at": ["cabinet", "floor"], "prompt": "Read the batch book",
		"pages": ["Batches rejected this year: fourteen. The reason given every time: SUBJECT WAKES. Each line is initialled L.P.",
			"The last line, tonight's, is in another hand: BATCH PASSED. FATHER SAYS."]},
	"shipping_office": {"at": ["desk", "floor"], "prompt": "Open the desk drawer",
		"pages": ["Postal receipts for tonic sent to forty states. A ribbon of telex to the benefactors. At the back of the drawer, the van's first-aid tin, never opened."],
		"then": {"item": "bandages"}},
	"freight_lift_lobby": {"at": ["lift", "bench", "crate"], "prompt": "Read the lift log",
		"pages": ["The lift log hangs by the call button, every trip this year signed by the night staff. Trip after trip, the same three words: SUBJECT. ONE. DOWN.",
			"You turn back through the pages, then the years. Not one line in it says UP."]},
	"service_tunnel": {"at": ["cart", "puddle", "floor"], "prompt": "Look in the cart",
		"pages": ["A laundry cart of grey sheets, a number stencilled in the corner of every one. Under them, a guard's lunch tin with shotgun shells in it instead of lunch."],
		"then": {"item": "shells"}},
	"pipe_gallery": {"at": ["valve", "leak", "floor"], "prompt": "Read the pipe tags",
		"pages": ["Every pipe is tagged with where it goes. GREEN: VATS TO BOTTLING. GREY: COOLANT TO DRAWERS. BLUE: SPRING TO SANCTUM.",
			"You put a hand on each. Only the blue pipe is warm."]},
	"decontamination_corridor": {"at": ["locker", "sheet", "floor"], "prompt": "Open the locker",
		"pages": ["A gown, a mask, and a staff card for PRYCE, L. with the photograph cut out. Taped inside the door: WHEN THE LIGHTS GO, OIL THE LAMPS FIRST. A can of lamp oil stands on the shelf."],
		"then": {"item": "lamp_oil"}},
	"catwalk": {"at": ["walk", "bucket", "end"], "prompt": "Look over the rail",
		"pages": ["Below, in the vat hall, the night staff are standing in a ring with their faces turned up. All of them. At you.",
			"One of them goes to the ladder."],
		"then": {"scare": "Feet ring on the rungs behind you."}},
	"works_stairwell": {"at": ["crate", "step", "foot"], "prompt": "Look in the crate",
		"pages": ["The old brown bottles, the 1947 kind, packed in straw for the post. Each has a typed slip tied to its neck:\n\n\"A spoonful at night, before sleep, and no more.\"\n\nThe crate was addressed, and stamped, and never sent."]},
	"observation_cells": {"at": ["desk", "floor"], "prompt": "Read the observation log",
		"pages": ["CELL 3, TONIGHT. Subject no longer asks for her name. Answers to THIRTEEN. Sings when the speakers sing.",
			"11:52. The Founder visited and stood at the glass for one minute. He visits every night. He has never once gone in."]},
	"sleep_lab": {"at": ["bed", "floor"], "prompt": "Look at the sleeper",
		"pages": ["Wires at her temples, a drip in her arm, a chart at the foot of the bed: DAY 2,112. HOURS SLEPT: 0.",
			"Her eyes move under the lids, back and forth, like someone reading. Then they stop, and open, and look at you. Then they close again."],
		"then": {"sting": "The monitor beside her jumps, and settles."}},
	"scrub_room": {"at": ["sink", "floor"], "prompt": "Look in the sink",
		"pages": ["A tap has been left running. At the bottom of the trough, under the cold water, a pair of surgical gloves and a roll of gauze still in its paper."],
		"then": {"item": "bandages"}},
	"operating_theater": {"at": ["table"], "prompt": "Look at the table",
		"pages": ["Straps, a gutter, the great round lamp. On the viewing tiers every seat has a name card from the Diamond Circle. One card, at the front, has been turned over: TONIGHT. THE PRESS.",
			"Up in the dark of the tiers, someone stands to get a better view."],
		"then": {"scare": "They come down the tiers toward you."}},
	"recovery_ward": {"at": ["bed", "gurney", "floor"], "prompt": "Read the chart",
		"pages": ["A chart clipped to the end of an empty bed:\n\nGARROW, T. DAY 61. MOVED TO COLD STORAGE, OCT 30.\n\nUnder it, small, in June's handwriting: He asked me to tell Nell. I will."]},
	"generator_room": {"at": ["bench", "floor"], "prompt": "Look on the bench",
		"pages": ["Spare fuses, a torch with no batteries, and a can of lamp oil for when the power goes. A card on the wall above: WHEN THE LIGHTS FAIL THE KEPT WAKE. LIGHT THE LAMPS FIRST."],
		"then": {"item": "lamp_oil"}},
	"pump_room": {"at": ["pump", "floor"], "prompt": "Read the sight glass",
		"pages": ["The glass shows what runs in the pipe: green, then clear, then green again. A note taped beside it:\n\n\"Spring lower again. Mixing in more herb to make up the volume. Do not tell Father. L.P.\""]},
	"incinerator": {"at": ["ash", "cart", "corner"], "prompt": "Rake the ash",
		"pages": ["Half-burnt paper. Most of it is gone. One scrap is an Atlas City Courier press card from 1964: the name has burned off, but the photograph still shows a man in a hat.",
			"Under the ash, missed by the fire, a few revolver rounds."],
		"then": {"item": "rounds"}},
	"specimen_store": {"at": ["jar", "floor"], "prompt": "Read the oldest jar",
		"pages": ["Every jar is dated and marked with one of the hours. The oldest, at the back of the top shelf:\n\nNOV 11, 1930. MATINS. FIRST WATER FROM THE SPRING, DRAWN BY S.A.\n\nIt is empty. By the dust on the lid, it always has been."]},
	"isolation_cell": {"at": ["mattress", "bed", "corner", "floor"], "prompt": "Listen to the speaker",
		"pages": ["The speaker in the ceiling recites the hours, over and over, in the Founder's voice: \"Vespers. Compline. Matins.\" Then again. It never says Lauds.",
			"The walls are tally marks, thousands of them. Someone counted the hours until they forgot what comes after Matins."],
		"then": {"sting": "The speaker clicks, and says your number."}},
	"files_annex": {"at": ["box", "papers", "shelf", "end"], "prompt": "Read the box lids",
		"pages": ["A box for every volunteer, each lid marked in the same hand. KEPT. KEPT. KEPT.",
			"One lid says RELEASED, 1971. The box is empty, and someone has written on it in pencil: So it can be done."]},
	# ------------------------------------------------------------ the Residence
	"servants_passage": {"at": ["cart", "shelf", "floor"], "prompt": "Read the slip on the cart",
		"pages": ["A tea cart for the chapel, the cups set out, and tonight's order of service tucked under the urn for whoever wheels it in:\n\n{hymns}"],
		"then": {"clue": "hymns"}},
	"linen_corridor": {"at": ["shelf", "floor"], "prompt": "Look on the shelf",
		"pages": ["Sheets folded square, each stencilled with a dormitory number. Between two of them, someone has hidden a roll of bandages and a scrap of paper: FOR JUNE. DON'T LET KELL SEE."],
		"then": {"item": "bandages"}},
	"dining_room": {"at": ["table", "corner"], "prompt": "Look at the table",
		"pages": ["Places laid for forty-two. At the head, the Founder's chair, and in front of it a full glass of tonic with a skin of dust on top. It has not been touched.",
			"At the foot of the table there is one more place than there are chairs. The card says GUEST."]},
	"pantry": {"at": ["crate", "shelf"], "prompt": "Look in the crate",
		"pages": ["Tins of soup, all alike, all dated 1958. Behind them, a tobacco tin of revolver rounds and a warden's chit: TAKEN OFF THE REPORTER, APRIL 1964. KEEP FOR THE NEXT ONE."],
		"then": {"item": "rounds"}},
	"linen_closet": {"at": ["corner", "shelf"], "prompt": "Look behind the sheets",
		"pages": ["Behind the hanging sheets, pushed into the corner, a shoebox with a dormitory number on the lid. Inside: a girl's school photograph, a hair ribbon, and a card from a hospital in Carrow: BORN, JUNE HADLEY, 1961.",
			"A note under the ribbon, in June's handwriting: IF I FORGET WHO I AM: MY NAME IS JUNE HADLEY. DON'T LET THEM CALL ME A NUMBER."]},
	"upstairs_landing": {"at": ["table", "floor"], "prompt": "Read the papers",
		"pages": ["Visitors' passes for tonight's open evening, stamped and numbered, fallen off the table. Yours is on top of the pile, already filled in.\n\nNUMBER {n}. TIME OF ARRIVAL: 11:52.\n\nThe line for TIME OF LEAVING has been ruled through."]},
	"back_stairs": {"at": ["step", "floor"], "prompt": "Look at the crates",
		"pages": ["Crates set down on the steps by someone who meant to come back for them: candles, wicks, and lamp oil for the upstairs lamps. One can is still sealed."],
		"then": {"item": "lamp_oil"}},
	"attic_stairs": {"at": ["step", "floor"], "prompt": "Listen at the hatch",
		"pages": ["Above the hatch, the floorboards creak, slow, like someone pacing a small room. The creaking crosses the attic and stops right over your head.",
			"The hatch's latch lifts."],
		"then": {"scare": "Someone drops down through the hatch."}},
	"guest_bedroom": {"at": ["desk", "nightstand"], "prompt": "Read the letter",
		"pages": ["Fellowship notepaper, a letter a benefactor never finished:\n\n\"Dear Margaret, the tonic is everything they said. I have not slept in four days and I feel twenty years younger. I am staying another week. I am staying another\"\n\nThe pen stops there."]},
	"billiard_room": {"at": ["table", "cabinet", "floor"], "prompt": "Read the scoreboard",
		"pages": ["The Diamond Circle's after-dinner game. They break in order of gift, largest first. Tonight's order is chalked at the top of the scoreboard:\n\n{donors}"],
		"then": {"clue": "donors"}},
	"smoking_room": {"at": ["humidor", "side_table"], "prompt": "Open the humidor",
		"pages": ["Stale cigars and a benefactor's silver lighter. Under the cigars, where they hide it, a small box of revolver rounds. The Circle keeps its own protection."],
		"then": {"item": "rounds"}},
	"laundry": {"at": ["tub", "mangle", "floor"], "prompt": "Look in the tub",
		"pages": ["Grey water to the rim, and a robe floating in it, face down, arms out. It's only a robe.",
			"You reach for it. Something under the water takes hold of your wrist."],
		"then": {"scare": "It comes up out of the tub after you."}},
	"bathroom": {"at": ["sink", "floor"], "prompt": "Look in the mirror",
		"pages": ["Written on the mirror in soap: 11:52. Below it, lower down, where a child could reach: I'M COLD.",
			"The soap is still wet."],
		"then": {"sting": "Behind you, the bath tap turns on by itself."}},
	"dressing_room": {"at": ["dressing_table", "corner", "floor"], "prompt": "Look at the dressing table",
		"pages": ["Brushes laid out in a row, a jar of cold cream gone hard, C.A. on the back of the hand mirror. Clara's.",
			"In the drawer, a sewing kit and a roll of bandages, put by as if she meant to come back for them. She didn't."],
		"then": {"item": "bandages"}},
	"sewing_room": {"at": ["table", "shelf", "floor"], "prompt": "Look at the dress form",
		"pages": ["A child's dress on the form, half made, the pins still in. The pattern card on the table: LENORE. AGE TEN. FOR CHRISTMAS, 1930.",
			"The pins have been kept in it for sixty-three years. Someone dusts it."]},
	"attic_storage": {"at": ["crate", "rack", "floor"], "prompt": "Open the crate",
		"pages": ["Old hymnals packed in straw. Under them, a box of shotgun shells marked KENNEL, from when the night watch kept dogs."],
		"then": {"item": "shells"}},
	"boiler_room": {"at": ["bench", "coal"], "prompt": "Read the stoker's card",
		"pages": ["Nailed over the bench:\n\nSTOKER. Keep it lit. It is always the Quiet Hour, and it is always cold. When the Founder speaks, the pipes carry his voice to every room in the house. Do not let it go cold. Cold pipes make his voice thin, and he will not have that."]},
	"wine_cellar": {"at": ["barrel", "floor", "doorway"], "prompt": "Knock on the barrel",
		"pages": ["Every barrel down here is tonic, not wine. One sounds hollow when you knock.",
			"You knock again. Something inside knocks back. Twice."],
		"then": {"scare": "The barrel's lid comes off."}},
	# ------------------------------------------------------------ the Grounds
	"gravel_drive": {"at": ["cart", "urn", "verge"], "prompt": "Look in the handcart",
		"pages": ["A handcart of tonic for the gate shop, its bottles in the gravel. A price card: ONE DOLLAR, OR WHAT YOU CAN GIVE. Under the seat, a road lamp and a can of oil for it."],
		"then": {"item": "lamp_oil"}},
	"hedge_walk": {"at": ["bench", "hedge", "roots"], "prompt": "Read the bench plate",
		"pages": ["A brass plate on the back of the bench:\n\nIN MEMORY OF L.A., WHO RAN HERE.\n\nSomeone has scratched out IN MEMORY OF, a long time ago, and polished the rest."]},
	"covered_walkway": {"at": ["lantern", "bench", "boards"], "prompt": "Read the lantern's plate",
		"pages": ["A small brass plate is riveted to the lantern's frame:\n\nLIT FOR WALTER PENN, ATLAS CITY COURIER. APRIL 1964. IT IS NOT TO GO OUT.",
			"The wick is new and the oil is topped up. Someone has kept a light for him, every night for twenty-nine years."]},
	"footbridge": {"at": ["boards", "bank"], "prompt": "Look over the rail",
		"pages": ["The water under the bridge is not as still as it looks. A hand comes up out of it, white and very slow, and takes hold of the boards."],
		"then": {"scare": "Someone hauls themself up onto the bridge."}},
	"service_lane": {"at": ["drum", "crates", "gutter", "puddle"], "prompt": "Look behind the drums",
		"pages": ["Empties waiting for the van, and a groundsman's coat hung on a nail. Both pockets are heavy. Shotgun shells, for the foxes, or so he'd tell you."],
		"then": {"item": "shells"}},
	"herb_garden": {"at": ["garden_path", "garden_bed", "garden_spoil"], "prompt": "Read the sundial",
		"pages": ["The sundial's motto is cut round its rim: I COUNT ONLY THE SUNNY HOURS. Someone has chiselled out SUNNY and cut QUIET in its place.",
			"The gnomon has been bent down by hand, so that its shadow can only ever fall on 11:52."]},
	"kennel": {"at": ["bowl", "bin", "straw"], "prompt": "Look at the bowls",
		"pages": ["The water in the bowls is fresh. Somebody still fills them every night, for dogs that were put down in 1958.",
			"On the last pen a collar hangs from the bars, with a brass tag: GOOD DOG. HE KEPT THE GATE."]},
	"orchard": {"at": ["garden_basket", "garden_tree", "garden_log"], "prompt": "Look at the basket",
		"pages": ["A child's picking basket under the trees, a name stitched into the band: LENORE. It is full of small shrivelled apples, picked this autumn and set down here for her, the way they are every autumn."]},
	"gardeners_shed": {"at": ["shelf", "bench", "sacks", "floor"], "prompt": "Look at the tool board",
		"pages": ["The outline of every tool is painted on the wall, each tool in its place but one. A spade is missing. Under its outline, in the Founder's hand: GRAVEYARD. NOT TO BE USED.",
			"On the shelf below, a bottle of iodine for blisters."],
		"then": {"item": "iodine"}},
	"pier": {"at": ["bollard", "coat", "end"], "prompt": "Look at the rope",
		"pages": ["Tied to the last bollard, an old rope goes straight down into the lake and stays tight. Whatever is on the end of it is heavy, and long, and has not moved since April 1964.",
			"Painted on the bollard, very small: A.T. SO IT WON'T DRIFT."]},
	"stables": {"at": ["stall", "trough", "bale"], "prompt": "Look in the last stall",
		"pages": ["The nameplate says PEPPER. There has been no horse here since 1958, but the hay is fresh and the trough is full.",
			"In the feed bin, kept dry, the night watch's box of revolver rounds."],
		"then": {"item": "rounds"}},
	"tack_room": {"at": ["chest", "rack", "hooks", "floor"], "prompt": "Open the chest",
		"pages": ["Brushes and polish, and at the bottom a child's riding crop with a silver cap: L.A. Folded round it, a rosette and a card:\n\nLENORE ASHGROVE. FIRST IN HER CLASS. JUNE, 1930."]},
	"water_tower_base": {"at": ["pump", "drum", "leg"], "prompt": "Read the pump plate",
		"pages": ["PUMP NO. 2. DRAWS FROM THE SANATORIUM SPRING.\n\nThe gauge is down in the red. Someone has chalked the level beside it and dated it, year after year, each mark lower than the last. The newest says: WHEN IT'S DRY, WHAT THEN?"]},
	"bottling_yard": {"at": ["crate", "yard", "puddle"], "prompt": "Look at the long crate",
		"pages": ["Crates stacked for the vans. One is longer than the rest, and heavier, and there are holes drilled in its lid.",
			"As you lean over it, it shifts."],
		"then": {"scare": "The lid splits, and someone sits up."}},
	"loading_dock": {"at": ["platform", "crates", "pallet", "bay"], "prompt": "Read the manifest",
		"pages": ["Tonight's van: tonic to the gate shop, tonic to the post office. At the bottom, one crate for Perennial Biosciences: SUBJECT FILES, TRIAL NINE. FOR THE BOARD.",
			"The board has asked for every file. It has never once asked for a subject back."]},
	"bell_tower_foot": {"at": ["tower_book"], "prompt": "Read the tower book",
		"pages": ["The ringers' book. Two bells hang in this tower, and each has a page.\n\nTHE GREAT BELL. For the services. Rung every night. CRACKED, 1971. MIND YOUR HEADS UNDER HER.",
			"THE SMALL BELL. For Lauds.\n\nThere is one entry, in November 1930, and then the Founder's hand: PINNED. The rest of the page is blank, all the way down."]},
}

## What a cache behind an hour key's door holds, by region: no weapons, but something to fight with.
const CACHE := {
	"crypt": ["rounds", "shells", "bandages"],
	"lab": ["rounds", "shells", "bandages", "lamp_oil"],
	"residence": ["rounds", "shells", "bandages", "lamp_oil"],
	"grounds": ["rounds", "shells", "bandages", "lamp_oil"],
}

## The Book of Hours: one page for each hour key, in the first room behind that key's door tonight.
const PAGES := {"Vespers": "hours_vespers", "Compline": "hours_compline", "Matins": "hours_matins", "Lauds": "hours_lauds"}

var main: Node3D
var placed := {}      # template id -> {room, pos, item, entry}
var keyed := {}       # room name -> the hour whose door it's behind


## Which random rooms sit behind one of the regions' hour-key side doors tonight (regions.gd's
## REGIONS.locks), and the hour of each. A grounds room is only behind Vespers' front door if
## that's the way into the whole region, which every grounds room is: those don't count.
func find_keyed() -> Dictionary:
	var out := {}
	for region in main.room_graph:
		var flags := {}
		for lock in Regions.REGIONS[region].get("locks", []):
			flags[Regions.door_flag(lock)] = HourKeys.KEYS[Regions.door_key(lock)].hour
		for r in main.room_graph[region].rooms:
			for f in r.needs:
				if flags.has(f):
					out[r.name] = flags[f]
	return out


## Builds tonight's finds, after the random rooms and before anything is placed on their spots.
func build() -> void:
	keyed = find_keyed()
	var read: Array = GameState.flags.get("finds", [])
	for name_ in main.random_rooms:
		var info: Dictionary = main.random_rooms[name_]
		var id: String = info.id
		if not FINDS.has(id):
			continue
		var f: Dictionary = FINDS[id]
		var m = _spot(id, f.at)
		if m == null:
			continue
		main.markers.erase(m)   # nothing else lands where the find is
		var pos: Vector3 = m.pos
		var then: Dictionary = f.get("then", {})
		var entry: Dictionary = main._add_interactable(
			func() -> Vector3: return pos,
			1.5,
			func() -> String: return "" if _item_waiting(id) else str(f.prompt),
			func() -> void: _use(id))
		entry.map = "find"
		placed[id] = {"room": name_, "pos": pos, "region": info.region, "entry": entry}
		# Read on an earlier visit tonight, with what it gave still lying there
		if read.has(id) and then.has("item"):
			_leave(id, str(then.item))
	_pages()


## The first spot of `suffixes` that a template laid tonight (its id is "<template>_<suffix>").
func _spot(id: String, suffixes: Array):
	for s in suffixes:
		for m in main.markers:
			if m.id == "%s_%s" % [id, s]:
				return m
	return null


## Each hour's page goes in the first room behind its door tonight, if the office hasn't one yet.
func _pages() -> void:
	if main.lore == null:
		return
	var done := {}
	var names: Array = keyed.keys()
	# The roomiest first, so a page doesn't end up in a closet with no floor to lie on
	var area := func(n: String) -> float:
		var b: AABB = main._bounds.get(n, AABB())
		return b.size.x * b.size.z
	names.sort_custom(func(a, b) -> bool: return [-area.call(a), a] < [-area.call(b), b])
	for name_ in names:
		var hour: String = keyed[name_]
		if done.has(hour):
			continue
		done[hour] = true
		var file_id: String = PAGES[hour]
		var def: Dictionary = main.lore.FILES[file_id].duplicate()
		def.room = name_
		main.lore.add_file(file_id, def)


## The caches behind the hour keys' doors: one thing each, on a spot nothing took tonight, from a
## stream of its own, after every other pickup (so nothing else moves).
func spawn() -> void:
	var r := GameState.rng("finds")
	var names: Array = keyed.keys()
	names.sort()
	for name_ in names:
		var info: Dictionary = main.random_rooms.get(name_, {})
		if info.is_empty():
			continue
		var pool: Array = CACHE.get(info.region, CACHE.residence)
		var item: String = pool[r.randi_range(0, pool.size() - 1)]
		var spots: Array = main._free_markers.filter(func(m) -> bool:
			return (m.id as String).begins_with(str(info.id) + "_") and not (m.id as String).ends_with("_key"))
		var pos := Vector3.INF
		if not spots.is_empty():
			var m = spots[r.randi_range(0, spots.size() - 1)]
			main._free_markers.erase(m)
			pos = m.pos
		else:
			pos = _clear_floor(name_, r)   # a small store room whose spots are all taken
		if pos == Vector3.INF:
			continue
		main._pickup("%s#cache_%s" % [item, info.id], pos)


## After the files are laid: a Book of Hours page its room had no place for goes on the floor.
func after_files() -> void:
	if main.lore == null:
		return
	var r := GameState.rng("finds_pages")
	for hour in PAGES:
		var id: String = PAGES[hour]
		var room: String = main.lore.info(id).get("room", "")
		if not keyed.has(room) or main.lore.placed.has(id) or not main._bounds.has(room):
			continue
		if GameState.flags.get("files", []).has(id) or GameState.meta.get("files", []).has(id):
			continue
		var pos := _clear_floor(room, r)
		if pos != Vector3.INF:
			main.lore.place(id, pos, r.randf() * TAU)


## A bit of floor in `room` clear of its doors and of everything you can use; in a closet with no
## such floor, the clearances shrink until something fits.
func _clear_floor(room: String, r: RandomNumberGenerator) -> Vector3:
	var busy: Array = main.doors.map(func(d) -> Vector3: return d.pos)
	var near: Array = []
	for e in main.interactables:
		near.append(e.pos.call())
	var floor_: Array = main._floor_points(room)
	for gap in [[1.6, 0.9], [1.1, 0.6], [0.8, 0.45]]:
		var pool: Array = floor_.filter(func(p: Vector3) -> bool:
			return busy.all(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() > gap[0]) \
				and near.all(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() > gap[1]))
		if not pool.is_empty():
			return pool[r.randi_range(0, pool.size() - 1)]
	return Vector3.INF

func _use(id: String) -> void:
	var f: Dictionary = FINDS[id]
	var at: Dictionary = placed[id]
	var then: Dictionary = f.get("then", {})
	var read: Array = GameState.flags.get("finds", [])
	var first := not read.has(id)
	main.player.face_point(at.pos)
	main._busy = true
	main.get_tree().paused = true
	var pages: Array = f.pages
	for i in pages.size():
		var last := i == pages.size() - 1
		await main.hud.choose(str(f.prompt), ["Done" if last else "Go on"], last, text(id, str(pages[i])))
	main.get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3
	if not first:
		return
	read.append(id)
	GameState.flags["finds"] = read
	GameState.log_event("find", {"id": id, "room": at.room})
	if then.has("item"):
		Sfx.play("item", -6.0)
		_leave(id, str(then.item))
	elif then.has("scare"):
		_scare(id, str(then.scare))
	elif then.has("sting"):
		Sfx.play("sting", -2.0)
		main.hud.show_message(str(then.sting), 3.5)


## The find has been read and what it gave still lies on its spot: the pickup's prompt comes first.
func _item_waiting(id: String) -> bool:
	var then: Dictionary = FINDS[id].get("then", {})
	if not then.has("item") or not GameState.flags.get("finds", []).has(id):
		return false
	return not GameState.flags.get("picked_%s#find_%s" % [then.item, id], false)


## What the find gave, lying where it was found, until it's picked up.
func _leave(id: String, item: String) -> void:
	var pickup := "%s#find_%s" % [item, id]
	if GameState.flags.get("picked_" + pickup, false):
		return
	main._pickup(pickup, placed[id].pos)


## One of the region's own residents comes out of where you were looking, already turned.
func _scare(id: String, line: String) -> void:
	var at: Dictionary = placed[id]
	var spec: Dictionary = Regions.ENEMIES.get(at.region, Regions.ENEMIES.residence)
	var spots: Array = main._spots.get(at.room, [])
	var from: Vector3 = main.player.global_position
	# Where it stands: the room's standing spot furthest from the reporter, so it isn't on top of them
	var pos: Vector3 = (at.pos as Vector3) + Vector3(0, 0, 1.6)
	var best := -1.0
	for s in spots:
		var d := (s[0] as Vector3).distance_to(from)
		if d > best:
			best = d
			pos = s[0]
	pos.y = maxf(pos.y, main.player.global_position.y)
	var she := GameState.rng("finds_scare").randf() < 0.5
	Sfx.play("rise", -2.0)
	main.hud.show_message(line, 3.5)
	main._spawn_resident({"id": "find_" + id, "kind": spec.kind, "room": at.room, "threshold": 0,
		"turn": spec.get("turn_she" if she else "turn", ""), "she": she}, pos + Vector3(0, 0.05, 0), 0.0)
	var r = main.residents[-1]
	if r.has_method("face_point"):
		r.face_point(from)
	if r.has_method("start_hostile"):
		r.start_hostile()


## A find's words with tonight's details filled in. The clues come from tonight's puzzles.
func text(id: String, t: String) -> String:
	var n := int(GameState.meta.reporter)
	if n <= 1 and FINDS.get(id, {}).has("first"):
		t = t.replace(str(FINDS[id].first[0]), str(FINDS[id].first[1]))
	t = t.replace("{n_prev}", str(maxi(n - 1, 1))).replace("{n}", str(n))
	var p: Node = main.puzzles
	if p == null:
		return t
	if t.contains("{niche}"):
		var o: Dictionary = p.ossuary
		var who: Dictionary = o.niches[int(o.answer)]
		t = t.replace("{niche}", "%s, %s, KEPT %d" % [str(who.name).to_upper(), str(who.role), int(who.year)])
	if t.contains("{valves}"):
		var turns: Array = p.coolant_turns()
		t = t.replace("{valves}", "valve A, %d %s. Valve B, %d. Valve C, %d" % [int(turns[0]), "turn" if int(turns[0]) == 1 else "turns", int(turns[1]), int(turns[2])])
	if t.contains("{hymns}"):
		var h: Array = p.hymns.order
		t = t.replace("{hymns}", "Before the Founder speaks: \"%s\", then \"%s\". Last, all standing, \"%s\"." % h)
	if t.contains("{donors}"):
		var d: Array = p.donor.rank
		t = t.replace("{donors}", "1. %s\n2. %s\n3. %s" % [d[0], d[1], d[2]])
	return t
