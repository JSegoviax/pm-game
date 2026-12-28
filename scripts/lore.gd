extends Node
## Files: letters, diaries, logs and notices left around the compound. They tell its story,
## and many of them point at something useful: a key, a puzzle's answer, a way past a resident.
##
## Reading one takes it: it goes in the Files folder on the item screen, where it can be read
## again. Files take no item slot. The two papers a reporter arrives with are always there.
##
## Saving is only on the typewriter, and files follow that rule: what you read tonight is
## yours until the night ends. Copies go down the line with the next thing you type at a
## typewriter or the telex, and every reporter after that starts with them in the folder.
##
## Each file says where it lies (a room's name). A file whose room isn't built tonight waits
## until it is, so files for new rooms can be written before the rooms are. Spots are drawn
## from tonight's seed (stream "lore"), so a paused night comes back the same.
##
## To add a file: add an entry to FILES. Keys:
##   title  what it's called in the folder
##   by     who wrote it, as the folder shows it
##   date   when, as the folder shows it ("Tonight" for something written tonight)
##   room   where it's found ("start" for the papers a reporter arrives with)
##   text   the words. Blank lines separate paragraphs; a page breaks between paragraphs.
##          "{reporter}" becomes tonight's reporter number, "{name}" their name. Only the
##          Courier's own papers may use {name}: the Fellowship says the number (test_names.gd).
##   first  optional [words, other words]: what the first reporter reads instead. Nobody was sent
##          before them, so a file that speaks of earlier reporters needs this (or "when": "later")
##   at     optional [x, y, z] relative to the room's centre, for a file with a set place
##   when   optional: "later" (only from the second reporter on), "fresh" (written anew
##          every night: always placed, never carried over), "fresh_later" (both)
## Blanks filled in by text(): {reporter}, {name}, {lost_line}, {observer}, {notebook}, {last_by},
## {gate} and {roll}, each written from what has really happened so far.
## Other scripts can also add files at run time with add_file(), or place one with place().

const D := preload("res://scripts/dressing.gd")
const P := preload("res://scripts/props.gd")
const FileArt := preload("res://scripts/file_art.gd")
const Voices := preload("res://scripts/voices.gd")

const PAGE := 430           # most characters on one page (fits the reader at 320x240)
const WORLD_WIDTH := 60     # characters on one line of the reader shown where a file lies
const WORLD_LINES := 7      # and lines above its Next page / Close options
const DOOR_CLEAR := 1.8     # keep files out of doorways
const THING_CLEAR := 1.1    # and off other things you can use
const FILE_CLEAR := 1.2     # and apart from each other
const TIGHT := 0.6          # how much closer things may be in a crowded room, when nothing else fits
var _tight := 1.0

const FILES := {
	# ------------------------------------------------------------ what a reporter arrives with
	"nell_letter": {
		"title": "Letter to the city desk", "by": "Nell Garrow", "date": "October 19, 1993", "room": "start",
		"text": "To whoever reads the mail at the Courier,\n\nMy brother Tom went up to the Fellowship of the Quiet Hour in August. He answered a notice for paid volunteers: forty dollars a week to sleep at their compound and take a tonic. He wrote every Sunday. The last letter came on September 5. Since then, nothing.\n\nI drove up. A man at the gate told me Tom was \"on retreat\" and could not have visitors. He would not say when the retreat ended. He smiled the whole time.\n\nThe police say a grown man is allowed to join a church. I know that. But Tom has never gone a week without writing to me, not since our mother died.\n\nI have heard the Courier sent someone up there years ago and never ran the story. I am asking you to send someone again. Please. Someone who will look in the cellars.\n\nNell Garrow, Atlas City",
	},
	"assignment": {
		"title": "Assignment sheet", "by": "Frank Dunleavy, city editor", "date": "Tonight", "room": "start",
		"text": "REPORTER #{reporter}: {name}\n\nThe Fellowship of the Quiet Hour, up the Atlas City road. They're letting the press in tonight for their \"open evening\". Find out what happened to Thomas Garrow. Find out what Perennial Biosciences is doing up there. Find out who pays for it.\n\nThere's a teleprinter line into the compound. The church leased it from the phone company in the fifties, and it still runs straight to our wire room. Any typewriter wired to it sends what you type. Use it, and don't wait. If you go missing, anything you haven't sent goes with you.\n\n{lost_line}Don't eat anything. Don't drink anything. Come back.\n\nF.D.",
	},
	# X01: what the office still lacks for the true ending. Its words come from the line table
	# (board.*), filled in for tonight, so a reporter always arrives knowing what's missing.
	"evidence_board": {
		"title": "Evidence board", "by": "Frank Dunleavy, city editor", "date": "Tonight", "room": "start",
		"text": "{board}",
	},

	# ------------------------------------------------------------ Foyer
	"visitor_rules": {
		"title": "Rules for visitors", "by": "The Fellowship of the Quiet Hour", "date": "Printed 1972", "room": "Foyer",
		"text": "WELCOME, GUEST. While you are with us:\n\n1. Walk. Nobody here is in a hurry.\n2. Do not wind our clocks. The Founder stopped every one of them at 11:52.\n3. So it is always 11:52 here, eight minutes to midnight. We call it the Quiet Hour. Keep your voice low and your step soft.\n\n4. A red lamp over a door means it is locked. A brother will open it if you are meant to go through.\n5. Some of our members are asleep in the Dormitory. Do not wake them. They will not know you.\n6. Write down anything you like. We have nothing to hide.\n\nWe hope you will stay.",
	},
	"desk_log": {
		"title": "Front desk log", "by": "Brother Leonard Ames", "date": "Tonight", "room": "Foyer",
		"text": "11:52. Choir dismissed to the nave. Lamps lit in the hall.\n\nWord from the Sanctum. The Founder says let the press in. \"Let them walk where they like. Let them see how we live.\" I reminded him we let the last one in too. He did not answer.\n\nTook the records key off the front desk and left it somewhere in the house. If they want the files, they can go and find it.\n\nRang down to the warden. He is awake. He is always awake when the Founder speaks.\n\nCar on the road. I looked up to write the time. It is still 11:52.",
		"first": ["I reminded him we let the last one in too.", "I reminded him we let the man from the Gazette in too."],
	},

	# ------------------------------------------------------------ East Hallway
	"june_1": {
		"title": "June's diary, first page", "by": "Sister June Hadley", "date": "September 12, 1993", "room": "East Hallway",
		"text": "Eleven years in the Fellowship and I've never kept a diary. Brother Ames says a diary is a door left open. Maybe that's why I want one.\n\nThe new volunteers are sleeping too long. Thomas Garrow, the tall one from Atlas City, used to be up before the bell. Now Sister Kell has to shake him awake for his cup.\n\nTom gave me a letter for his sister and asked me to post it in town. I did. If Brother Ames asks, I didn't.\n\nI've written the cabinet number in the back of my pocket diary, because I can never remember it and Ames won't say it twice.",
	},
	"door_lamps": {
		"title": "Warden's chit about the lamps", "by": "A. Tate, warden", "date": "1958", "room": "East Hallway",
		"text": "BROTHERS. A red lamp over a door means I have locked it. A green lamp means you may pass.\n\nI keep every key. If you need a door opened, ask me, and I will decide.\n\nIf you find a key that is not on my ring, it is still mine. Leave it where it is.\n\nDo not run in the halls. I can hear you.\n\nA.T.",
	},

	# ------------------------------------------------------------ Records Room
	"line_card": {
		"title": "Teleprinter line card", "by": "Atlas City Telephone Co.", "date": "1952", "room": "Records Room",
		"text": "LEASED LINE 14. Subscriber: Fellowship of the Quiet Hour. Terminates: Atlas City Courier wire room, Front Street.\n\nThis line is open at all hours. Any machine wired to it transmits whatever is typed on it. There is no need to dial.\n\nNote in pencil, later: The Founder wanted a line for his sermons, so the Courier could print them every Sunday. They printed four. After that the Courier stopped printing and he stopped sending. The line was never cut.",
	},
	"warden_rule": {
		"title": "The warden's rule", "by": "Silas Ashgrove", "date": "1936", "room": "Records Room",
		"text": "To Absalom, who keeps my house:\n\nYou may go where you please in it, save in three places. You shall not go where I keep my Word: the rooms with the writing machines, from which my sermons go out into the world. You shall not come into the Sanctum unless I call for you. You shall not go down into the water.\n\nWhoever reaches a room where the Word is written is my guest for as long as they stay in it. Wait outside. You were always good at waiting.\n\nS.A.",
	},

	# ------------------------------------------------------------ Records Room (more)
	"mail_order": {
		"title": "Mail-order reply, 1947", "by": "Silas Ashgrove", "date": "March 1947", "room": "Records Room",
		"text": "Dear Mrs. Halloran,\n\nThank you for your gift of eleven dollars and for your kind letter. I am sorry your husband's chest is no better.\n\nEnclosed is one bottle of the Quiet Hour Tonic. A spoonful at night, before sleep, and no more. It is drawn from the spring under our chapel, the same water that has kept me as you see me in the photograph. Do not let the doctors near it. They will tell you it is only water.\n\nWhen the bottle is empty, write again. We will always have more for those who give.\n\nYours, in the Hour,\nS. Ashgrove",
	},

	# ------------------------------------------------------------ Welcome Hall
	"diamond_letter": {
		"title": "Letter to the Diamond Circle", "by": "Judge Albert Penrose", "date": "May 1962", "room": "Welcome Hall",
		"text": "Friends of the Circle,\n\nThe Founder asks me to tell you of a new arrangement. A company of scientists, Perennial Biosciences, will take a lease on the old sanatorium basement. They will study the spring and the bloom that grows in it, under the Founder's eye.\n\nNothing changes for the general membership. They will have their tonic as always.\n\nFor the Circle there will be a separate tonic, drawn by hand and refined by the company's own people. You have all seen what thirty years of the Founder's cup has done for him. You have also seen what it does to some of the others. The company's work is to give us the one without the other.\n\nYour gifts this year will pay for it. The Founder thanks you, and will see each of you at his table.\n\nA. Penrose",
	},
	"portrait_plaque": {
		"title": "Portrait plaque", "by": "The Fellowship", "date": "1961", "room": "Welcome Hall",
		"text": "FATHER SILAS ASHGROVE\nPainted at the founding, 1931. Painted again on the thirtieth anniversary, 1961.\n\nThe artist was asked to change nothing between the two, and found nothing to change.\n\nUnder it, scratched into the brass with something sharp: HE WAS FORTY-ONE IN THE FIRST ONE. COUNT.",
	},
	"usher_note": {
		"title": "Usher's note", "by": "Brother Hollis, head usher", "date": "Last Sunday", "room": "Welcome Hall",
		"text": "For whoever is on the door next Sunday:\n\nThe Founder's table is seated by gift. The biggest giver sits at his right hand, the next at his left, and so on down. The guest book on the lectern has this year's figures. Check it every week, because the order changes and they notice.\n\nWhen the Circle is called up, press the plaques on the donor wall in the same order, biggest gift first. Get it wrong and the drawer stays shut, and you will answer to the Judge.\n\nH.",
	},

	# ------------------------------------------------------------ Chapel
	"first_sermon": {
		"title": "The first Quiet Hour", "by": "Silas Ashgrove", "date": "November 1931", "room": "Chapel",
		"text": "My daughter died at eight minutes to midnight, one year ago tonight. I stopped every clock in this house at that minute, and I have not suffered one of them to start again.\n\nI tell you this so that you may understand what it is we keep here. Not a church. A minute. The minute before the worst thing. So long as we hold it, the worst thing has not finished happening, and there is time yet.\n\nThe water under this chapel kept me through a year in which I wished to die. It will keep you. Drink, and sleep, and wake, and stay.\n\nWe are eight tonight. We shall be more.",
	},
	"choir_note": {
		"title": "Note to the hymn board steward", "by": "Brother Edmund Sayle, cantor", "date": "This week", "room": "Chapel",
		"text": "To whoever has the board tonight,\n\nThe Founder is renumbering the hymnal again, every night, so do not trust the numbers you remember. Take them from the copy beside the board, and from no other.\n\nThe Order of Service in the Welcome Hall says which three we sing for the Quiet Hour, and in what order. Set the board to match, first hymn at the top.\n\nWhen the board is right, the reliquary on the altar opens by itself. Sister Kell keeps her infirmary key in it, so if you get it wrong she cannot get in to the sick, and she will want to know why.",
	},
	"lenore_card": {
		"title": "A child's prayer card", "by": "Lenore Ashgrove", "date": "1929", "room": "Chapel",
		"text": "In a child's big letters, on a card with a lamb printed in the corner:\n\nDEAR GOD please make Papa laugh more. Please let me have a dog. Please make the clocks stop ticking at night because they keep me awake. Amen.\n\nLENORE, age 8\n\nOn the back, in an adult's hand, much later: You did. You did.",
	},

	# ------------------------------------------------------------ Infirmary
	"dosing_log": {
		"title": "Dosing log", "by": "Sister Bernadette Kell", "date": "November 1993", "room": "Infirmary",
		"text": "Volunteers, Trial Nine, evening cup.\n\nGarrow. Moved below on Sep 14. Struck off.\nHadley. Not a volunteer: added by order of Dr. Pryce on Sep 30. Moved below on Oct 18.\nRuiz. Pulls at the drip. Restrained.\n\nGeneral membership: Batch 41 as usual, a spoonful each.\n\nCircle: not mine to give. Their bottles come up from the lab sealed, and the Judge counts them.\n\nNote to self. I have been giving the cup for twenty-two years. I have never drunk it. I do not intend to start.",
	},
	"bottling_card": {
		"title": "Bottling instructions", "by": "Perennial Biosciences", "date": "1962", "room": "Infirmary",
		"text": "TWO GRADES. DO NOT MIX.\n\nGENERAL: spring water through the bloom beds, bottled in brown glass, numbered by batch. Every crate carries a batch label. Keep the labels: the Judge audits them.\n\nCIRCLE: drawn separately, by hand, from the clean beds only. Clear glass, wax seal, no batch number. Never leaves the lab except in the Judge's own case.\n\nIf a member asks why their bottle looks different, tell them the Founder blesses each one himself.",
	},
	"lift_notice": {
		"title": "Service lift notice", "by": "Perennial Biosciences", "date": "1988", "room": "Infirmary",
		"text": "SERVICE LIFT TO THE LABORATORY. Capacity 400 lb. One trolley or two persons at a time.\n\nStaff only. Keycard required at the lower door.\n\nIn pencil underneath: The warden won't ride it. He's too heavy, or he thinks he is. He takes the stairs and the long way round. If you need ten minutes to yourself, take the lift.",
	},

	# ------------------------------------------------------------ Dormitory
	"june_2": {
		"title": "June's diary, Sept. 30", "by": "Sister June Hadley", "date": "September 30, 1993", "room": "Dormitory",
		"text": "They've put me in Trial Nine. Dr. Pryce came up himself to tell me. He said the Founder chose me, as if it were a gift.\n\nTom isn't in the ward. Someone else is in his bed. When I asked, Sister Kell said he'd been moved below, and then she wouldn't look at me.\n\nI've hollowed out my old pocket hymnal and hidden something inside. It's under my bunk, where nobody will bother with it. If I stop being myself, someone should have it. Whoever you are, look inside the cover. The pages won't open. That's the point.",
	},
	"june_3": {
		"title": "June's diary, Oct. 9", "by": "Sister June Hadley", "date": "October 9, 1993", "room": "Dormitory",
		"text": "I still have my father's revolver, in my trunk. I brought it when I joined, and they told me to give it up. I've scratched what it's for under the grip, so I don't forget. It's for the Founder's door, not for him. It can't kill him. I don't think anything can.\n\nThe Kept get back up after you put them down. You have to finish them while they're on the floor. Oil and a match will do it. Brother Ames keeps lamp oil in every room for the power cuts. Use it.\n\nI'm so tired. The cup makes you so tired.",
	},
	"bunk_roster": {
		"title": "Bunk roster", "by": "Sister Bernadette Kell", "date": "October 1993", "room": "Dormitory",
		"text": "DORMITORY, EAST ROW.\n\n1. Bro. Hale\n2. Bro. Muir\n3. Sis. Okonkwo\n4. Sis. June Hadley. Struck through, and beside it: dosing from Sep 30, moved below Oct 18\n5. (empty)\n6. Bro. Fenn\n\nSleepers are not to be woken for any reason. If one sits up, call the warden, and keep out of reach until he comes.",
	},

	# ------------------------------------------------------------ Basement Stairs
	"gate_notice": {
		"title": "Notice on the gate", "by": "A. Tate, warden", "date": "1958", "room": "Basement Stairs",
		"text": "THIS GATE IS KEPT SHUT.\n\nThe chain is lifted from below, by whoever comes up. Once it has been lifted it stays lifted for everyone, until I come down and drop it again.\n\nIf you are on this side of it and you did not come up from below, go back to your bed.",
	},
	"june_4": {
		"title": "June's diary, last page", "by": "Sister June Hadley", "date": "October 17, 1993", "room": "Basement Stairs",
		"text": "They're taking me down tomorrow. I'm writing this on the stairs because I want it to be the last thing I leave up here.\n\nMy name is June Hadley. I was born in Carrow in 1961. I joined because my mother died and I wanted somewhere quiet. I posted Tom Garrow's letter to his sister. I am not sorry.\n\nMy name is June Hadley. My name is June Hadley. My name is June Hadley. My name is June Hadley.\n\nMy name is",
	},

	"warden_habits": {
		"title": "What the warden does", "by": "Brother Leonard Ames", "date": "1993", "room": "Basement Stairs",
		"text": "For the new brothers, who keep asking about the keys they hear at night.\n\nThe warden keeps one floor at a time. He walks the house until someone goes down. Then he walks the lab, then the crypt, and he does not go back up until the Founder sends him.\n\nHe follows. Leave a room and he comes through the same door a little after. Walk and he keeps pace; run and you gain on him. He will not ride the lift, and he will not set foot where the Word is written.\n\nYou cannot stop him. You can put him on one knee for a minute, and whatever he took off the last guest will fall out of his habit. Then he gets up.",
	},

	# ------------------------------------------------------------ Lab Corridor
	"lab_placard": {
		"title": "Perennial safety placard", "by": "Perennial Biosciences", "date": "1988", "room": "Lab Corridor",
		"text": "THIS LABORATORY IS UNDER OBSERVATION.\n\nEvery ward and corridor is watched from the Monitor Room, at all hours. If you see something you do not understand, do nothing. It has already been seen.\n\nSubjects who leave their beds are not to be approached. Report them, and wait.\n\nThe bloom is not to be touched without gloves. If you touch it without gloves, report to Dr. Pryce, and do not go home.",
	},
	"trial_seven": {
		"title": "Memo: Trial Seven closed", "by": "Dr. Lowell Pryce", "date": "March 1990", "room": "Lab Corridor",
		"text": "TO: ALL STAFF. RE: TRIAL SEVEN (ENDURANCE).\n\nTrial Seven is closed. The formula gave the subjects strength without fatigue, as promised. It gave them nothing else. They do not sleep and they do not stop.\n\nThe surviving subjects are confined to cold storage, the corridors below the lift and, when the gate is open, the halls above. Do not run near them: they hear running.\n\nIf one drops flat and shrieks, it is about to leap straight at the spot where you are standing. Step aside. It cannot turn in the air, and it needs a moment to get up again.\n\nL.P.",
	},

	"bath_orders": {
		"title": "Standing orders, Bath No. 3", "by": "Matron, Atlas Springs Sanatorium", "date": "1911", "room": "Lab Corridor",
		"text": "1. The current is never to be put on while a patient is in the water. This has been said before.\n\n2. Both switches are to stand open between treatments. Each wants a while to build again after it's thrown. The lamp over it shows green when it has.\n\n3. Attendants keep to the dry tile. Water on the floor carries as well as water in the bath. Mop it up.\n\n4. A patient who will not lie down in the bath is to be left to stand up in it, and sent for.\n\n(Below, typed on a later machine: BATH CLOSED 1949. OUT OF SERVICE. DO NOT DRAW.)",
	},

	# ------------------------------------------------------------ Trial Ward
	"ward_chart": {
		"title": "Ward chart, Trial Nine", "by": "Night nurse", "date": "November 1993", "room": "Trial Ward",
		"text": "TRIAL NINE (OBEDIENCE). Week 9.\n\nSubject 9: M. Ashby. Stable. Answers to Father.\nSubject 10: D. Ruiz. Agitated. Pulls at the drip.\nSubject 11: K. Lyle. Stable. Answers to Father.\nSubject 12: T. Garrow. No longer answers to own name. Moved to cold storage, drawer 12, per Dr. Pryce. Sessions recorded on tape.\nSubject 13: J. Hadley. Came down Oct 18. Week 4. Still says her own name, over and over.\n\nAt the bottom: All subjects to be presented to the Founder at the end of the trial.",
	},
	"handover": {
		"title": "Night nurse's handover", "by": "Night nurse", "date": "Tonight", "room": "Trial Ward",
		"text": "For the night shift, if there is one:\n\nTen is pulling at her drip again. Once it's out she gets up, and once she's up she doesn't know anyone. Walk wide of her bed, don't let her get behind you, and don't try to put the line back in on your own.\n\nThe straps on the end beds are old. If you hear one give, leave the ward and shut the door.\n\nThe consent forms are in the ward. Don't let the press see them.",
	},
	"tom_letter": {
		"title": "Tom's letter, never posted", "by": "Thomas Garrow", "date": "August 29, 1993", "room": "Trial Ward",
		"text": "Nellie,\n\nForty dollars a week, like I said, and they feed you. The work is just sleeping, if you can believe it. You drink a cup of something that tastes like a well bucket and then you sleep, and a doctor writes down how long.\n\nThere's a girl here, June, who's been kind to me. She thinks I should leave. She says I sleep too much now. Maybe I do.\n\nI keep forgetting things. I forgot your birthday last week. I'm sorry. I'll make it up to you when I'm home, and that'll be soon, I promise. Don't come up here.\n\nYour brother, Tom",
	},

	# ------------------------------------------------------------ Monitor Room
	"pryce_1987": {
		"title": "Lab book, 1987", "by": "Dr. Lowell Pryce", "date": "1987", "room": "Monitor Room",
		"text": "First week. The founder of this church is ninety-seven years old by the parish records and looks fifty. I have taken his blood. It is no trick.\n\nThe active agent is a mould that lives in the spring and on bone: the members call it the bloom. Taken by mouth in small doses it slows everything. Ageing. Healing. Will.\n\nThat last one is the problem, and the reason the company is paying me. In most people the will goes before the years come back. They become very calm and very obedient, and then they are Kept, which is the church's word, and a good one.\n\nPerennial wants the years without the obedience. I think they are the same thing.",
	},
	"pryce_1991": {
		"title": "Lab book, 1991", "by": "Dr. Lowell Pryce", "date": "1991", "room": "Monitor Room",
		"text": "I have started taking the Circle grade myself. A small dose, twice a week, to see what they see.\n\nThe cold does not bother me now. I sleep four hours. My hands have stopped shaking. I am more patient with the subjects.\n\nI have begun to want to watch. Not to record. To watch. I sit in front of the monitors for whole nights now and I do not get tired of it.\n\nThe Founder came down last week and sat beside me for an hour without saying anything. When he left he patted my shoulder, the way you would a good dog.",
	},
	"observer_log": {
		"title": "Observer's log, tonight", "by": "The Observer", "date": "Tonight", "room": "Monitor Room", "when": "fresh",
		"text": "{observer}",
	},

	# ------------------------------------------------------------ Staff Lounge
	"telex_note": {
		"title": "Telex note", "by": "Lab office", "date": "1989", "room": "Staff Lounge",
		"text": "The telex in this room runs to the same leased line as the typewriter upstairs. Anything you type here goes to the Courier's wire room in town.\n\nThe company would rather it didn't, but the Founder won't let us cut it. He says the line is his voice.\n\nSo don't type anything on it you wouldn't want in print. And if you're down here and need a minute away from the warden, this is the room. He won't set foot where the Word is written.",
	},
	"coolant_memo": {
		"title": "Engineer's memo on the coolant", "by": "R. Haskins, plant engineer", "date": "1991", "room": "Staff Lounge",
		"text": "Re: the cold storage panel. Since nobody reads the manual.\n\nThree valves, A, B and C. Each one changes the drawer temperature by a set amount per turn. A and B take heat out. C is the warm return: it puts heat back. Count your turns, every one, because the dial lags.\n\nEvery drawer has a tag with the temperature it should be held at. Match the tag and the drawer unlocks. Overshoot and you have to work back.\n\nDrawer 12 has a tag like the rest. Dr. Pryce says nobody is to open drawer 12. I didn't ask why.\n\nR.H.",
	},
	"shift_notice": {
		"title": "Night shift cancelled", "by": "Dr. Lowell Pryce", "date": "October 1993", "room": "Staff Lounge",
		"text": "To all lab staff:\n\nUntil the end of Trial Nine there is no night shift. Go home on the last van. The Observer will watch the wards.\n\nIf there is anything here you need, take it with you tonight. You will not be let back in once the van has gone.\n\nThe Founder has asked that the press be let in for the open evening. Nobody from the company is to be here when they come.\n\nL.P.",
	},

	# ------------------------------------------------------------ Cold Storage
	"drawer_index": {
		"title": "Drawer index", "by": "Perennial Biosciences", "date": "1993", "room": "Cold Storage",
		"text": "COLD STORAGE. DRAWERS 1 TO 16.\n\n1 to 6: bloom cultures, Trial Seven tissue.\n7 to 9: empty.\n10, 11: Circle grade, reserve.\n12: T. GARROW. Trial Nine, subject 12. Hold at tagged temperature. Do not open without Dr. Pryce.\n13 to 16: empty.\n\nThe racks at the back are for Trial Seven. The subjects do not sleep there. They only stay close by.",
	},
	"penn_page": {
		"title": "Notebook page, 1964", "by": "Walter Penn, Atlas City Courier", "date": "April 1964", "room": "Cold Storage",
		"text": "A page torn from a reporter's notebook, the pencil gone soft with damp.\n\nApril 9. Got in through the cellar. There's a lab here, brand new, with a company name on the crates: Perennial. The Judge's car is in the yard.\n\nThe Founder looks exactly like the photographs from 1931. I asked him how. He said: I stopped the clock.\n\nIf I don't get out, the story is: the tonic is real, it works, and it takes the people who drink it. Somebody tell Marian I'm sorry about the car.\n\nW.P.",
	},
	"last_notebook": {
		"title": "The last reporter's notebook", "by": "{last_by}", "date": "Last night", "room": "Cold Storage", "when": "fresh_later",
		"text": "{notebook}",
	},

	# ------------------------------------------------------------ Ossuary
	"compact": {
		"title": "The founders' compact", "by": "The first eight", "date": "November 1931", "room": "Ossuary",
		"text": "We, the first of the Fellowship, give ourselves to Father Silas Ashgrove and to the water he keeps. We will drink when he drinks. We will sleep when he sleeps. When our time comes we will lie under his chapel, so that the bloom may keep us too, and so that he is never alone down there.\n\nSigned, in eight hands: Jonas Pike. Agnes Rowe. Elias Marsh. Ruth Callow. Amos Thorne. Mercy Vane. Caleb Dunn. Hester Grey.\n\nEach one's name and work are cut in the stone of their niche. Read the stone, not this paper.",
	},
	"sexton_warning": {
		"title": "Scratched by the stair", "by": "Someone who got out", "date": "Undated", "room": "Ossuary",
		"text": "Words scratched into the plaster at shoulder height, with a nail or a key:\n\nTHE ONES WITH THE CLOTH ON THEIR EYES CANNOT SEE YOU. THEY HEAR YOU.\n\nWALK. DO NOT RUN. DO NOT SHOOT UNLESS YOU HAVE TO.\n\nIF A SKULL FALLS THEY ALL COME TO WHERE IT FELL. NOT TO YOU. TO THE SOUND. GO QUIET AND THEY FORGET.\n\nTURN ONLY THE ONE THE TOMB NAMES.",
	},

	# ------------------------------------------------------------ Choir Nave
	"choir_rule": {
		"title": "Rule for the choir", "by": "Brother Edmund Sayle, cantor", "date": "1958", "room": "Choir Nave",
		"text": "The choir sings below the chapel from the end of Compline until the bell. While it sings, the Founder sleeps.\n\nIf a guest comes down among you while you are singing, keep singing. Do not look at the guest. Do not stop.\n\nIf you stop, he wakes. Then you must bring the guest to him.",
	},
	"hymn_sheet": {
		"title": "Hymn sheet: Sleep, and Wake Kept", "by": "Brother Edmund Sayle", "date": "1933", "room": "Choir Nave",
		"text": "Sleep, and wake kept, the water is near,\nThe clock is stopped and the Father is here.\nWe drank at the spring and we will not fade,\nWe lie in the cellar where we were made.\n\nSleep, and wake kept, the bloom is grey,\nIt holds the minute and keeps it at bay.\nHe counts us at night and he finds us all,\nAnd none of his children will hear the bell fall.",
	},
	"seal_notes": {
		"title": "Notes on the Founder's door", "by": "Brother Leonard Ames", "date": "1993", "room": "Choir Nave",
		"text": "For my own memory, since the Founder will not write it down.\n\nThe Sanctum door takes three seals and opens for no key. They are kept apart, so that no brother can open it alone.\n\nThe Seal of the Word is with the Circle, in the drawer under the donor wall. Press the givers in the right order and it opens.\n\nThe Seal of the Blood is held cold, in the drawer the engineer was told not to open.\n\nThe Seal of the Bone is in the founders' tomb. Turn the skull its riddle names, and the lid opens.",
	},

	# ------------------------------------------------------------ Ashgrove's Sanctum
	"ashgrove_1930": {
		"title": "Journal, November 1930", "by": "Silas Ashgrove", "date": "November 1930", "room": "Ashgrove's Sanctum",
		"text": "Lenore died tonight at eight minutes to midnight. Diphtheria. Dr. Moss came too late to do anything. She was nine.\n\nClara took the drops the doctor left, and sleeps. I do not.\n\nI have stopped the clocks. Every one. I went through the old sanatorium with a stepladder and stopped them all at 11:52, and when I had done the last one I went down to the spring and drank from it with my hands, the way the patients used to.\n\nI will not let this minute finish. I will not.",
	},
	# The Book of Hours: four pages in the Founder's hand, one for each hour key. Each lies in the
	# first room behind its hour's door tonight (room_finds.gd moves it there); "Book of Hours" is
	# no room, so a page waits until a night has a room behind that door.
	"hours_vespers": {
		"title": "Book of Hours: Vespers", "by": "Silas Ashgrove", "date": "1931", "room": "Book of Hours",
		"text": "VESPERS. The evening office, when the lamps are lit.\n\nAt Vespers we open the door. Let the guest come in and walk where they will, and see how we live. A house that hides nothing need fear no visitor. A house that hides one thing well need fear none either.\n\nThe Diamond Circle dines with me at Vespers, and the Circle is seated by its gift, the largest at my right hand. Remember who gave most. I always do.\n\nS.A.",
	},
	"hours_compline": {
		"title": "Book of Hours: Compline", "by": "Silas Ashgrove", "date": "1931", "room": "Book of Hours",
		"text": "COMPLINE. The last office before sleep.\n\nAt Compline the Kept confess, and take their spoonful, and lie down. Let them. I have not lain down since the eleventh of November, 1930. Sleep is a door, and I have kept mine shut.\n\nOur sleepers are not to be woken. Walk softly among them. A sleeper woken in this house does not know who you are, and will not stop to ask.\n\nS.A.",
	},
	"hours_matins": {
		"title": "Book of Hours: Matins", "by": "Silas Ashgrove", "date": "1931", "room": "Book of Hours",
		"text": "MATINS. The office of the night, and of the minute she left us.\n\nIt is eight minutes to midnight in this house, and it shall be no later. When the bell rings Matins we stand, every one of us, wherever we are, and keep still, that the minute may not end.\n\nAt Matins I go down to the water, as I went down that first night, and I set out her cup. Absalom keeps the doors while I am below. My Sanctum is shut by three seals, the Word, the Blood and the Bone, and he alone knows where each one lies.\n\nS.A.",
	},
	"hours_lauds": {
		"title": "Book of Hours: Lauds", "by": "Silas Ashgrove", "date": "1931", "room": "Book of Hours",
		"text": "LAUDS. The office of the morning.\n\nWe do not sing Lauds in this house. The bell was last rung for it on the morning of the tenth of November, 1930, and I have forbidden it since. The bell is for the morning, and the morning is the one thing in this house I cannot keep.\n\nShould it ever be rung, the clocks will start again. I should not care to be here to hear what they strike.\n\nS.A.",
	},
	"clara_letters": {
		"title": "Clara's letters, unopened", "by": "Clara Ashgrove", "date": "1932 to 1961", "room": "Ashgrove's Sanctum",
		"text": "Three envelopes in a woman's hand, still sealed, addressed to Silas. Someone has slit the last one open and read it.\n\n1961: Silas. I am sixty-eight and ill, and I will not see another winter. I have written every ten years and you have not answered once. I left because you would not let her be dead. I know now you were never going to.\n\nShe is in the yard where we put her, under the little stone. She is not in the water. She was never in the water. Let her go, and let the others go.\n\nClara",
	},
	"clippings": {
		"title": "Clippings from the Courier", "by": "Atlas City Courier", "date": "1924 to 1964", "room": "Ashgrove's Sanctum",
		"text": "A scrapbook of newspaper cuttings, kept with care.\n\n1924: ATLAS SPRINGS SANATORIUM CLOSES. The cold-water cure is out of fashion.\n1931: NEW CHURCH AT OLD SANATORIUM. Father Ashgrove promises \"the long morning\".\n1946: QUIET HOUR TONIC SOLD BY MAIL. The state looks into its claims and finds water.\n1952: FOUNDER'S SERMONS, EVERY SUNDAY. Four of them.\n1964: COURIER MAN MISSING. Walter Penn's car is found in the Atlas River.\n\nPasted on the last page, no date: a photograph of the Courier's front door.",
	},

	# ------------------------------------------------------------ The residence (random rooms, when they're built)
	"study_ledger": {
		"title": "Household accounts", "by": "Brother Leonard Ames", "date": "1993", "room": "The Study",
		"text": "Monthly. Coal, flour, linen, lamp oil (a great deal of lamp oil). Postage for the tonic: more than all the rest together.\n\nReceived from the Circle this month: more than this house has spent in ten years.\n\nPaid to Perennial Biosciences: all of it, less the coal.\n\nThe Founder asked me once why I keep the books so carefully when nobody reads them. I said somebody might, one day. He laughed.",
	},
	"library_slip": {
		"title": "Library slip", "by": "The Fellowship library", "date": "1931 to 1993", "room": "Library",
		"text": "A borrowing card from the back of a book on mineral springs, \"The Waters of Atlas Springs\".\n\nBorrowed: S. Ashgrove, Dec 1930. Returned: never.\nBorrowed: Dr. L. Pryce, 1987. Returned: 1987, with every page about the spring cut out.\n\nOn the card, in pencil: The book says the spring was sealed once already, in 1919, after a patient walked into it and did not come up. Somebody unsealed it.",
	},
	"kitchen_rota": {
		"title": "Kitchen rota", "by": "Sister Okonkwo", "date": "This week", "room": "Kitchen",
		"text": "Breakfast: none. It is never morning here.\nLunch: none. It is never noon.\nSoup: always on, for those who come.\nSupper: the Founder's table only, by the Circle's places.\n\nWater for the kitchen is drawn from the city main, not the spring. Do not let anyone change that. Do not let anyone \"bless\" the soup.\n\nIf the Founder's guests ask for water, give them the jug from the cold room. It is the only water in this house I would drink.",
	},
	"bedroom_note": {
		"title": "Note on the bedside table", "by": "Silas Ashgrove", "date": "Undated", "room": "Master Bedroom",
		"text": "The bed has not been slept in. On the table, a child's hairbrush with a few fair hairs still in it, and a note:\n\nI do not sleep in this room. I keep it for Clara, in case she comes back.\n\nShe will not. She wrote from her sister's for thirty years, and I opened none of her letters, for I knew what they said. They said: let her go.",
	},
	"parlor_card": {
		"title": "Seating card", "by": "Brother Hollis, head usher", "date": "Last Sunday", "room": "Benefactors' Parlor",
		"text": "A gold-edged card from the Circle's Sunday dinner, the names inked in order of gift. One place has been left blank.\n\nOn the back: The Founder asks that a place be laid every Sunday for the guest from the Courier, whoever they send. He says they will all sit with us in the end.",
	},
	"gallery_label": {
		"title": "Gallery label", "by": "The Fellowship", "date": "1961", "room": "Portrait Gallery",
		"text": "THE FIRST EIGHT, painted at the founding, 1931, and again in 1958, the year they were laid below.\n\nVisitors remark that the faces do not change between the two sets of portraits. The eyes do. In the later set every one of them is looking at the same place: just past the painter's shoulder, at the door to the cellar.",
	},
	"phone_log": {
		"title": "Telephone log", "by": "Brother Leonard Ames", "date": "1993", "room": "Telephone Room",
		"text": "Calls received:\n\nSep 20. A woman from Atlas City, asking for Thomas Garrow. Told her he is on retreat.\nSep 27. Same woman. Same answer.\nOct 4. Same woman. She said she would go to the newspaper. I said the newspaper has been here before.\nOct 11. The Atlas City Courier, asking about the open evening. I said yes. The Founder had told me to, before they ever called.",
	},
	"music_room": {
		"title": "Music on the piano", "by": "Brother Edmund Sayle", "date": "1930", "room": "Music Room",
		"text": "A child's practice book, open on the stand. Scales, a lullaby, a hymn picked out in a beginner's fingering.\n\nAt the bottom of the last page, in the cantor's hand: Lenore's last lesson, November 1930. She wanted to learn the bells for Lauds so she could ring the morning in herself. We never got to it.",
	},
	"attic_trunk": {
		"title": "Label inside a trunk", "by": "A. Tate, warden", "date": "1964 to 1993", "room": "Attic",
		"text": "TAKEN FROM GUESTS. Kept here, by the Founder's wish.\n\nOne press camera. One car key, Ford. Walter Penn's hat.\n\nUnder it, newer things, each with a tag in the same square hand: a notebook, a pencil case, a city bus pass. There are no names on the tags, only reporters' numbers.",
		"first": ["a notebook, a pencil case, a city bus pass. There are no names on the tags, only reporters' numbers.",
			"a wristwatch, a prayer book, a city bus pass. There are no names on the tags, only dormitory numbers."],
	},
	"servant_letter": {
		"title": "Letter, never sent", "by": "Mary Doyle, housemaid", "date": "1934", "room": "Servants' Quarters",
		"text": "Dear Mam,\n\nThey've hired a new man to keep the doors, a big quiet man called Tate, from the county asylum. The Founder says he is to have every key in the house, even mine.\n\nHe doesn't sleep. I've seen him long after the lamps are out, just standing in the hall, as if he's waiting for someone to try a door.\n\nI'm giving my notice at the end of the month. I'd come home now if I could.\n\nMary",
	},

	# ------------------------------------------------------------ The grounds, lab and crypt (random rooms, when they're built)
	"grower_notes": {
		"title": "Grower's notes", "by": "Brother Tobias Wren", "date": "1958", "room": "Greenhouse",
		"text": "The bloom will not grow in soil. I have tried. It wants three things: the spring's water, the dark, and bone.\n\nGround bone from the ossuary works best. I did not ask the Founder for it. He offered.\n\nThe beds here are for show, for the Sunday visitors. The real beds are under the chapel, and I am not allowed down there any more.",
	},
	"boat_log": {
		"title": "Boat log", "by": "A. Tate, warden", "date": "April 1964", "room": "Boathouse",
		"text": "April 10. Took the small boat out in the dark, when the house was asleep. Towed the reporter's car down from the yard with the truck and let it go off the landing, where the water is deep.\n\nThe reporter himself I took downstairs, as the Founder said.\n\nApril 11. Police came about the car. Told them we hear things on the river all the time.",
	},
	"gate_book": {
		"title": "Gate book", "by": "Brother Leonard Ames", "date": "1993", "room": "Gatehouse",
		"text": "{gate}",
	},
	"lenore_stone": {
		"title": "Lenore's headstone", "by": "Carved in the stone", "date": "1930", "room": "Graveyard",
		"text": "A small stone, the smallest in the yard, kept clean when the others are not:\n\nLENORE ASHGROVE\n1921 to 1930\nSHE SLEEPS\n\nUnder it, scratched in much later and much deeper: NOT HERE.",
	},
	"bell_card": {
		"title": "Bell-ringer's card", "by": "The Fellowship", "date": "1931", "room": "Bell Tower Foot",
		"text": "THE HOURS are the services of the Fellowship of the Quiet Hour. No clock calls them. The bell does.\n\nVespers, when the lamps are lit.\nCompline, when the members lie down.\nMatins, when the Founder goes down to the water.\nLauds, in the morning.\n\nThe Quiet Hour is not rung. It is always the Quiet Hour.\n\nIn pencil: Lauds has not been rung since November 1930. The Founder keeps its key himself.",
	},
	"brochure_1902": {
		"title": "Sanatorium brochure, 1902", "by": "Atlas Springs Sanatorium", "date": "1902", "room": "Well Yard",
		"text": "ATLAS SPRINGS SANATORIUM, above the Atlas River. The cold-water cure for nerves, chests and exhaustion.\n\nOur spring rises from the rock beneath the house at the same temperature in every season. Patients bathe in it, drink it and sleep beside it. Many stay for years.\n\nIn pencil, in a later hand, dated 1918: Some of them stay too long. Mrs. Abernathy has been here since 1891 and has not aged a day, and she no longer remembers her children's names. Dr. Ross says it is the water. I say close the spring.",
	},
	"nursery_note": {
		"title": "Note pinned to the cot", "by": "Clara Ashgrove", "date": "1931", "room": "Nursery",
		"text": "Silas,\n\nYou have kept her room exactly as it was for a year now. Her shoes are by the door. Her cup is on the table. You have stopped every clock in the house.\n\nI cannot live in a minute. I am going to my sister's. When you are ready to let her be dead, write to me, and I will come home.\n\nC.",
	},
	"board_minutes": {
		"title": "Board minutes, 1993", "by": "Perennial Biosciences board", "date": "October 1993", "room": "Records Vault",
		"text": "Present: Judge Penrose (chair), Dr. Pryce, two others.\n\nThe Judge reported that the Founder wishes to let the press into the compound for the open evening.\n\nDr. Pryce objected. The Judge said: the Founder has his reasons. Every reporter the Courier sends is another one for him, and a Courier story is worth more to us than any advertising, as long as it is the right story.\n\nAgreed that the lab staff will not be present.",
	},
	"kept_roll": {
		"title": "The roll of the Kept", "by": "The Fellowship", "date": "1931 to tonight", "room": "Hall of Names",
		"text": "{roll}",
	},
	"warden_cell": {
		"title": "Card on the warden's cot", "by": "A. Tate, warden", "date": "1934", "room": "Warden's Cell", "at": [-1.5, 0.47, -0.7],
		"text": "When I come down, the brother on the stair rolls the stone across. When the Founder wants me, he has it rolled back.\n\nAt the asylum they said I would never be let out. The Founder let me out. He gave me every key in the house and one rule: nothing that has been below comes back up.\n\nI keep the rule. I do not sleep. I sit here with the keys on their hooks and listen to the water.\n\nIf the stone is open and the hooks are empty, I am out on the floors. Do not wait for me here. I always come back.",
	},
	"last_sample": {
		"title": "Pryce's last sample", "by": "Dr. Lowell Pryce", "date": "October 1993", "room": "Well Shaft",
		"text": "Flow from the spring is down by a third since 1987. The bloom beds are thinning.\n\nThe Founder takes more from the cup every year, and gives less to the rest of them.\n\nWhen it runs dry, he will need something else to drink. I think he already knows what.",
	},
	"stair_marks": {
		"title": "Pencil marks on the stair", "by": "Silas Ashgrove", "date": "1926 to 1944", "room": "The Founder's Stair",
		"text": "A child's height, in pencil, with the dates beside it in a man's hand.\n\nLENORE, 1926. LENORE, 1927. 1928. 1929. LENORE, Easter 1930.\n\nAbove that the marks go on without her. The same hand, the same pencil, a line for every spring, each a little higher than the last. 1931. 1935. 1938.\n\nThey stop in 1944, at about the height of a grown woman. Under the last one: She would have done growing. I have no more use for the pencil.",
	},
	"bell_tag": {
		"title": "Tag on the bell rope", "by": "Silas Ashgrove", "date": "November 1930", "room": "The Belfry",
		"text": "Tied off by my own hand, the eleventh of November, 1930. It is not to be untied.\n\nShe asked me last night if she might ring Lauds. The ringer had promised to show her how. I said, in the morning.\n\nS.A.",
	},

}

var main: Node3D
var placed := {}             # file id -> {node, entry}: the files lying in the world tonight
var _extra := {}             # files added at run time


# ---------------------------------------------------------------- the folder

## Every file, including those added at run time.
func all_files() -> Dictionary:
	if _extra.is_empty():
		return FILES
	var out := FILES.duplicate()
	out.merge(_extra, true)
	return out


## Adds a file at run time (another system's documents, for example). Same keys as FILES.
func add_file(id: String, def: Dictionary) -> void:
	_extra[id] = def


func info(id: String) -> Dictionary:
	return all_files().get(id, {})


## The files in the folder, in the order they were found: what a reporter arrives with,
## then copies the office already has, then tonight's.
func folder() -> Array:
	var out := []
	var files := all_files()
	for id in files:
		if files[id].room == "start":
			out.append(id)
	for id in GameState.meta.get("files", []) + GameState.flags.get("files", []):
		if files.has(id) and not out.has(id):
			out.append(id)
	return out


func has_file(id: String) -> bool:
	return folder().has(id)


## Files found tonight that the office doesn't have a copy of yet.
func unsent() -> Array:
	var have: Array = GameState.meta.get("files", [])
	return GameState.flags.get("files", []).filter(func(id) -> bool:
		return not have.has(id) and not str(info(id).get("when", "")).begins_with("fresh"))


## Sends copies of tonight's files down the line. Called whenever a typewriter is used.
func send_copies() -> int:
	var ids := unsent()
	if ids.is_empty():
		return 0
	if not GameState.meta.has("files"):
		GameState.meta["files"] = []
	GameState.meta.files.append_array(ids)
	GameState.save_meta()
	GameState.log_event("files_sent", {"ids": ids})
	return ids.size()


## A file's words, with tonight's details filled in.
func text(id: String) -> String:
	var t := str(info(id).get("text", ""))
	if int(GameState.meta.reporter) <= 1 and info(id).has("first"):
		t = t.replace(str(info(id).first[0]), str(info(id).first[1]))
	t = t.replace("{reporter}", str(int(GameState.meta.reporter)))
	t = t.replace("{name}", GameState.reporter_name().to_upper())
	t = t.replace("{lost_line}", _lost_line())
	for k in ["observer", "notebook", "last_by", "gate", "roll", "board"]:
		if t.contains("{%s}" % k):
			t = t.replace("{%s}" % k, call("_" + k))
	return t


func _last() -> Dictionary:
	var h: Array = GameState.meta.history
	return h[-1] if not h.is_empty() else {}


func _last_by() -> String:
	var l := _last()
	return GameState.reporter_name(int(l.reporter)) if l.has("reporter") else "A reporter"


## The notebook the last reporter left behind, from what really happened to them.
func _notebook() -> String:
	var l := _last()
	if l.is_empty():
		return "The pages are blank."
	var out := ["%s. Notes, in a hurry." % GameState.reporter_name(int(l.reporter)).to_upper()]
	var rooms: Array = l.get("rooms", [])
	if not rooms.is_empty():
		out.append("Got as far as: " + ", ".join(rooms.slice(maxi(0, rooms.size() - 4))) + ".")
	var sent: Array = l.get("sent", [])
	out.append(("Sent home: " + ", ".join(sent) + ".") if not sent.is_empty() else "Haven't sent anything yet. Have to find a typewriter.")
	var lost: Array = l.get("lost", [])
	if not lost.is_empty():
		out.append("Still carrying, not sent: " + ", ".join(lost) + ". If you're reading this, they're still on me. Wherever I am.")
	var cause := str(l.get("cause", ""))
	if cause.begins_with("caught in "):
		out.append("Something is following me through the doors. Keys. I can hear keys. " + cause.substr(10) + " next. Don't stay in one place.")
	elif cause.contains("kept"):
		out.append("He talked to me for a long time. He was kind. I think I said yes.")
	else:
		out.append("I'm getting out. If you find this, I didn't need it.")
	return "\n\n".join(out)


## What the Observer has written tonight. He has watched every reporter.
func _observer() -> String:
	var n := int(GameState.meta.reporter)
	var out := ["11:52. Car on the Atlas City road. Number %d, by the Courier's count. Mine too." % n]
	var h: Array = GameState.meta.history
	for e in h.slice(maxi(0, h.size() - 3)):
		var rooms: Array = e.get("rooms", [])
		var far := _the_room(str(rooms[-1])) if not rooms.is_empty() else "the Foyer"
		out.append("Number %d got as far as %s. %s" % [int(e.reporter), far, "They are still here." if str(e.get("cause", "")).begins_with("caught") or str(e.get("cause", "")).contains("kept") else "They got out. The Founder was pleased anyway."])
	out.append("11:52. In the foyer. Ames lets them in, as told.")
	out.append("The iron key is on my desk, where the Founder says to leave it. He wants them to come down.")
	return "\n\n".join(out)


## The gate book: everyone who came up the road from the Courier.
func _board() -> String:
	var story = main.get("story") if main else null
	return story.board_text() if story else ""


func _gate() -> String:
	var out := ["VISITORS AT THE GATE.", "April 9, 1964. W. Penn, Atlas City Courier. In: 11:52 P.M. Out: (blank)"]
	for e in GameState.meta.history:
		var gone := str(e.get("cause", "")).begins_with("caught") or str(e.get("cause", "")).contains("kept")
		out.append("%s, Atlas City Courier. In: 11:52 P.M. Out: %s" % [GameState.reporter_name(int(e.reporter)), "(blank)" if gone else "11:52 P.M."])
	out.append("%s, Atlas City Courier. In: 11:52 P.M. Out:" % GameState.reporter_name())   # each signs the book in their own hand
	return "\n".join(out)


## The roll of the Kept, which grows.
func _roll() -> String:
	var out := ["THOSE WHO ARE KEPT.", "The first eight, 1931 to 1958.", "Walter Penn, 1964.", "Thomas Garrow, 1993.", "June Hadley, 1993."]
	for e in GameState.meta.history:
		var cause := str(e.get("cause", ""))
		if cause.begins_with("caught") or cause.contains("kept"):
			out.append("%s, 1993." % GameState.reporter_name(int(e.reporter)))   # the roll keeps their names (X04)
	out.append("Room is left below for more.")
	return "\n".join(out)


func _lost_line() -> String:
	var n := int(GameState.meta.reporter)
	if n <= 1:
		return ""
	if n == 2:
		return "You're the second we've sent. The first didn't come back. Read what they sent before you go in. "
	return "You're the %s we've sent. The others didn't come back. Read what they sent before you go in. " % _ordinal(n)


## A room's name as it reads in a sentence: "the Infirmary", "the Study", "Ashgrove's Sanctum".
static func _the_room(room: String) -> String:
	if room.begins_with("Ashgrove's"):
		return room
	return "the " + room.trim_prefix("The ")


static func _ordinal(n: int) -> String:
	var words := ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]
	if n < words.size():
		return words[n]
	var suffix := "th"
	if n % 100 < 11 or n % 100 > 13:
		suffix = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]
	return str(n) + suffix


## A file's words cut into pages that fit the reader. Pages break between paragraphs where
## they can, and between sentences when a paragraph is too long for one page.
static func paginate(t: String, limit := PAGE) -> Array:
	return paginate_fit(t, func(page: String) -> bool: return page.length() <= limit)


## Pages for the reader shown where a file lies, which has less room under the byline: each
## page keeps to WORLD_LINES lines of WORLD_WIDTH characters, blank lines between paragraphs
## included.
static func paginate_lines(t: String, width := WORLD_WIDTH, max_lines := WORLD_LINES) -> Array:
	return paginate_fit(t, func(page: String) -> bool: return _lines(page, width) <= max_lines)


## The same cut for a page of any size: `fits` says whether a page's words fit on it. The
## Files screen and the reader beside a picture measure the words in the pixel font with this.
static func paginate_fit(t: String, fits: Callable) -> Array:
	var pieces := []
	for para in t.split("\n\n", false):
		if fits.call(para):
			pieces.append(para)
			continue
		var cur := ""
		for s in _sentences(para):
			if cur != "" and not fits.call(cur + " " + s):
				pieces.append(cur)
				cur = ""
			cur = s if cur == "" else cur + " " + s
		if cur != "":
			pieces.append(cur)
	var pages := []
	var page := ""
	for p in pieces:
		if page != "" and not fits.call(page + "\n\n" + p):
			pages.append(page)
			page = ""
		page = p if page == "" else page + "\n\n" + p
	if page != "":
		pages.append(page)
	return pages


## Lines a page takes, counting the blank line between paragraphs.
static func _lines(t: String, width: int) -> int:
	var paras := t.split("\n\n")
	var n := paras.size() - 1
	for para in paras:
		n += maxi(1, ceili(float(para.length()) / float(width)))
	return n


static func _sentences(para: String) -> Array:
	var out := []
	var cur := ""
	for i in para.length():
		cur += para[i]
		if para[i] in [".", "!", "?"] and (i + 1 >= para.length() or para[i + 1] == " "):
			out.append(cur.strip_edges())
			cur = ""
	if cur.strip_edges() != "":
		out.append(cur.strip_edges())
	return out


func pages(id: String) -> Array:
	return paginate(text(id))


## The same file cut for the reader shown where it lies. On a screen wide enough for the
## file's picture to sit beside the words (the Steam Deck, any wide screen), the panel is
## narrower and taller, so the words are measured in the pixel font to fit it.
func world_pages(id: String) -> Array:
	if not picture_fits():
		return paginate_lines(text(id))
	var title := str(info(id).title)
	var room := _panel_lines(title, 2) - _panel_text_lines(byline(id) + "   (9/9)") - 1
	var max_lines := clampi(room, 4, PICTURE_LINES)
	return paginate_fit(text(id), func(page: String) -> bool: return _panel_text_lines(page) <= max_lines)


const PICTURE := 112.0       # a file's picture is this many pixels square (file_art.gd)
const PICTURE_SCREEN := 400.0   # the narrowest screen with room for the picture beside the words
const PICTURE_LINES := 9     # most lines of a file on one page beside its picture


## True where the screen has room for a file's picture beside the words: 426 wide on the
## Steam Deck and on any 16:9 screen, not at 320x240.
func picture_fits() -> bool:
	return GameState.ui_size().x >= PICTURE_SCREEN


## How wide the words run in the panel beside a picture (see hud._layout_menu).
func _panel_text_width() -> float:
	return minf(GameState.ui_size().x - 20.0 - (PICTURE + 16.0), 404.0) - 28.0


## How many lines `t` takes in that panel.
func _panel_text_lines(t: String) -> int:
	var font: Font = ThemeDB.fallback_font
	return int(round(font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, _panel_text_width(), 8).y / 11.0))


## How many lines of words the panel has room for under `title`, above `options` rows.
func _panel_lines(title: String, options: int) -> int:
	var font: Font = ThemeDB.fallback_font
	var title_h := font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, _panel_text_width() + 4.0, 16).y
	var fixed := 8.0 + title_h + 2.0 + 7.0 + 6.0 + 14.0 + 6.0
	return int((GameState.ui_size().y - 12.0 - fixed - (mini(options, 3) * 12.0 + 8.0)) / 11.0)


## The picture of `id` to show beside its words where it lies, or null where the screen is
## too narrow for it or `words` (given for something read whole, not page by page) would not
## fit beside it. Whoever asks for it frees it when the reading is done.
func picture_for(id: String, title := "", words := "", options := 1) -> Control:
	if not picture_fits() or not (FileArt.has_own(id) or all_files().has(id)):
		return null
	if words != "" and _panel_text_lines(words) > _panel_lines(title, options):
		return null
	var pic: Control = FileArt.picture(id, info(id) if all_files().has(id) else {}, Vector2(PICTURE, PICTURE), true)
	pic.set_meta("fill", true)
	return pic


## The line under a file's title: who wrote it and when.
func byline(id: String) -> String:
	var f := info(id)
	return "%s, %s" % [f.get("by", "Unknown"), f.get("date", "undated")]


# ---------------------------------------------------------------- in the world
#
# Files sit where someone would have left them: on a table, a desk or a shelf; pinned to a
# wall; in a drawer you open first, as in the old Resident Evil games. Notices and cards go up
# on walls, books stay on surfaces or in drawers, and two or three files in one room go on
# different things. Where a room has nothing to hold a file, one is built for it (a nightstand,
# a side table, a crate) against a wall, out of the way.

const BIG := 2.6             # a mesh longer than this is the building (wall, floor), not dressing
const SURFACE_LOW := 0.42    # a top this high above the floor can hold a file (a bench, a bed)
const SURFACE_HIGH := 1.3    # and this high at most (a counter, a shelf you can see onto)
const WALL_Y := 1.35         # the middle of a pinned sheet, above the floor
const REACH := 1.15          # the reporter must be able to stand this close to it, or closer
const GRID := 0.25           # how finely rooms are searched for a place to put a file

## Where a file belongs, when it isn't just "somewhere it could have been put down":
##   wall     pinned up (notices, rules, cards, charts)
##   plaque   a brass plate on the wall
##   book     a bound book: on a table or in a drawer, never pinned up
##   bed      by a bed: on a bedside table, or the cot itself
##   trunk    inside a trunk that opens
##   stone    carved on a headstone
##   scratch  scratched into a wall, low down
## Files added at run time can carry the same word as "on".
const ON := {
	"visitor_rules": "wall", "door_lamps": "wall", "line_card": "wall", "warden_rule": "wall",
	"portrait_plaque": "plaque", "gallery_label": "plaque", "lift_notice": "wall", "bunk_roster": "wall",
	"gate_notice": "wall", "lab_placard": "wall", "bath_orders": "wall", "ward_chart": "wall", "shift_notice": "wall",
	"drawer_index": "wall", "choir_rule": "wall", "kitchen_rota": "wall", "bell_card": "wall",
	"clippings": "wall",
	"desk_log": "book", "dosing_log": "book", "pryce_1987": "book", "pryce_1991": "book",
	"observer_log": "book", "last_notebook": "book", "ashgrove_1930": "book", "study_ledger": "book",
	"phone_log": "book", "boat_log": "book", "gate_book": "book", "kept_roll": "book",
	"nursery_note": "bed", "bedroom_note": "bed",
	"stair_marks": "wall", "bell_tag": "wall", "attic_trunk": "trunk", "lenore_stone": "stone", "sexton_warning": "scratch",
}

## The order places are tried in, for each kind of file.
const TRY := {
	"wall": ["wall", "surface", "stand", "shelf"],
	"plaque": ["plaque", "wall", "surface", "stand", "shelf"],
	"book": ["surface", "drawer", "stand", "shelf"],
	"bed": ["bedside", "stand", "surface", "shelf"],
	"trunk": ["trunk", "drawer", "stand", "shelf"],
	"stone": ["stone"],
	"scratch": ["scratch", "wall", "shelf"],
	"": ["surface", "drawer", "stand", "shelf"],
}

const LAB := ["Lab Corridor", "Trial Ward", "Monitor Room", "Staff Lounge", "Cold Storage", "Bath Hall", "Infirmary"]
const CRYPT := ["Basement Stairs", "Ossuary", "Choir Nave", "Ashgrove's Sanctum"]

var _clutter := {}           # room -> [AABB]: what the room's dressing takes up, read before it's merged
var _floor := {}             # room -> floor points (main._floor_points), kept for the night


## Notes where every bit of dressing stands in the rooms that hold files tonight. The rooms'
## looks are merged into a few big meshes after they're built, so this must run before that.
func survey() -> void:
	var rooms := {}
	var files := all_files()
	for id in files:
		var room: String = files[id].room
		if main._bounds.has(room):
			rooms[room] = (main._bounds[room] as AABB).grow(0.3)
	_clutter.clear()
	for room in rooms:
		_clutter[room] = []
	for node in main.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.visible or not mi.is_inside_tree():
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		if maxf(box.size.x, maxf(box.size.y, box.size.z)) > BIG:
			continue
		for room in rooms:
			if (rooms[room] as AABB).intersects(box):
				(_clutter[room] as Array).append(box)


## Lays tonight's files in the rooms that exist. Call after the other pickups are placed.
func spawn() -> void:
	# Places are found by casting rays, so the rooms' shapes must be in the physics world first
	# (when every room's cameras come from the cache, nothing has waited)
	await main.get_tree().physics_frame
	await main.get_tree().physics_frame
	_raise_leads()
	var r := GameState.rng("lore")
	var taken: Array = GameState.flags.get("files", [])
	var have: Array = GameState.meta.get("files", [])
	var files := all_files()
	var by_room := {}
	for id in files:
		var f: Dictionary = files[id]
		var room: String = f.room
		if room == "start" or not main._bounds.has(room):
			continue
		var when: String = f.get("when", "")
		if when.ends_with("later") and GameState.meta.history.is_empty():
			continue
		if taken.has(id) or (have.has(id) and not when.begins_with("fresh")):
			continue
		if not by_room.has(room):
			by_room[room] = []
		by_room[room].append(id)
	var used := []
	for room in by_room:
		var found := {}      # kind of place -> its candidates, worked out the first time it's asked for
		var kinds := []      # kinds already used in this room, so a second file goes elsewhere
		for id in by_room[room]:
			await main._breath(minf(main._breath_done + 0.001, 0.87))
			var f: Dictionary = files[id]
			if f.has("at"):
				var a: Array = f.at
				# The room's centre on its floor (a room's node can be named apart from the room)
				var box: AABB = main._bounds[room]
				var pos: Vector3 = Vector3(box.get_center().x, box.position.y + 1.0, box.get_center().z) + Vector3(a[0], a[1], a[2])
				used.append(pos)
				place(id, pos, r.randf() * TAU)
				continue
			var on := _on(id)
			var order: Array = (TRY.get(on, TRY[""]) as Array).duplicate()
			if on == "" and r.randf() < 0.4:
				order = ["drawer", "surface", "stand", "shelf"]
			# A kind not yet used here comes first, so two files in a room sit on different things
			var fresh := order.filter(func(k) -> bool: return not kinds.has(_family(k)))
			var tries: Array = fresh + order.filter(func(k) -> bool: return not fresh.has(k))
			var done := false
			# A crowded room: try again with things allowed closer together
			for pass_ in 2:
				if pass_ == 1:
					_tight = TIGHT
					found = {}
				for kind in tries:
					if not found.has(kind):
						found[kind] = _candidates(room, kind)
					var pool: Array = (found[kind] as Array).filter(func(c: Dictionary) -> bool:
						return _apart(c.pos, used) and _apart(c.get("front", c.pos), used))
					if pool.is_empty():
						continue
					# Places a camera shows come first
					var seen := pool.filter(func(c: Dictionary) -> bool: return c.seen)
					if not seen.is_empty():
						pool = seen
					var c: Dictionary = pool[r.randi() % pool.size()]
					used.append(c.pos)
					kinds.append(_family(kind))
					_mount(id, kind, c, r)
					done = true
					break
				if pass_ == 1:
					_tight = 1.0
					found = {}
				if done:
					break
			if not done:
				# Nothing in the room will take it: on the floor by a wall, as before
				if not found.has("floor"):
					found["floor"] = _free_spots(room).map(func(p: Vector3) -> Dictionary: return {"pos": p, "seen": true})
				var pool: Array = (found["floor"] as Array).filter(func(c: Dictionary) -> bool: return _apart(c.pos, used))
				if pool.is_empty():
					continue
				var c: Dictionary = pool[r.randi() % pool.size()]
				used.append(c.pos)
				place(id, c.pos, r.randf() * TAU)
				push_warning("lore: %s lies on the floor of %s (nowhere else to put it)" % [id, room])


## Evidence pages left on a floor spot go up onto a table or shelf in the same room. Its own
## stream, so the files and everything else land where they did.
func _raise_leads() -> void:
	var r := GameState.rng("lead_places")
	for it in main.interactables.duplicate():
		if not it.has("lead"):
			continue
		var at: Array = it.lead.at
		var p: Vector3 = at[0]
		var room := ""
		for n in main._bounds:
			if (main._bounds[n] as AABB).has_point(p + Vector3(0, 0.1, 0)):
				room = n
				break
		if room == "" or p.y - _floor_y(room, p) > 0.2:
			continue
		var pool: Array = _surface_spots(room, SURFACE_LOW, SURFACE_HIGH)
		var seen := pool.filter(func(c: Dictionary) -> bool: return c.seen)
		if not seen.is_empty():
			pool = seen
		var shelf := false
		var crate := false
		if pool.is_empty() and _style(room) == "grounds":
			# out of doors, a crate to put it on rather than a shelf on a hedge
			pool = _build_sites(room, "stand")
			crate = true
		if pool.is_empty():
			pool = _shelf_spots(room)
			shelf = true
			crate = false
			seen = pool.filter(func(c: Dictionary) -> bool: return c.seen)
			if not seen.is_empty():
				pool = seen
		if pool.is_empty():
			push_warning("lore: a lead lies on the floor of %s (nowhere else to put it)" % room)
			continue
		var c: Dictionary = pool[r.randi() % pool.size()]
		if crate:
			_build("stand", "grounds", c.base, c.normal, room)
			c.pos += Vector3(0, 0.003, 0)
		elif shelf:
			_build_shelf(c, room)
			(it.lead.node as Node3D).rotation.y = D.yaw_to(c.normal)
		at[0] = c.pos
		(it.lead.node as Node3D).global_position = c.pos
		if it.lead.blob != null:
			(it.lead.blob as Node3D).queue_free()


func _on(id: String) -> String:
	var f := info(id)
	if f.has("on"):
		return str(f.on)
	return str(ON.get(id, ""))


## Kinds that look alike count as one when spreading a room's files out.
static func _family(kind: String) -> String:
	match kind:
		"drawer", "trunk":
			return "drawer"
		"wall", "plaque", "scratch":
			return "wall"
		"bedside", "surface", "shelf":
			return "surface"
	return kind


## The room's style, for things built to hold a file.
func _style(room: String) -> String:
	if main.random_rooms.has(room):
		match str(main.random_rooms[room].region):
			"lab":
				return "lab"
			"crypt":
				return "crypt"
			"grounds":
				return "grounds"
		return "house"
	if LAB.has(room):
		return "lab"
	if CRYPT.has(room):
		return "crypt"
	return "house"


# ---------------------------------------------------------------- finding places

func _candidates(room: String, kind: String) -> Array:
	match kind:
		"surface":
			return _surface_spots(room, SURFACE_LOW, SURFACE_HIGH)
		"bedside":
			return _surface_spots(room, SURFACE_LOW, 0.85)
		"wall", "plaque":
			return _wall_spots(room, WALL_Y, 0.2, 0.2)
		"scratch":
			return _wall_spots(room, 0.6, 0.22, 0.12)
		"shelf":
			return _shelf_spots(room)
		"drawer", "trunk", "stand", "stone":
			return _build_sites(room, kind)
	return []


## Far enough from doors, things you can use and the other files.
func _apart(p: Vector3, used: Array) -> bool:
	for u in used:
		if Vector2(p.x - u.x, p.z - u.z).length() < FILE_CLEAR * _tight:
			return false
	return _clear_of_things(p)


func _clear_of_things(p: Vector3) -> bool:
	for d in main.doors:
		if Vector2(p.x - d.pos.x, p.z - d.pos.z).length() < DOOR_CLEAR:
			return false
	for it in main.interactables:
		var o: Vector3 = it.pos.call()
		if Vector2(p.x - o.x, p.z - o.z).length() < THING_CLEAR * _tight:
			return false
	return true


func _floor_of(room: String) -> Array:
	if not _floor.has(room):
		_floor[room] = main._floor_points(room)
	return _floor[room]


## The floor's height under (or nearest to) a point.
func _floor_y(room: String, p: Vector3) -> float:
	var best := INF
	var y := (main._bounds[room] as AABB).position.y + 1.0
	if room != "Basement Stairs":
		return y   # every other room has one flat floor, one metre above its bounds' base
	for f in _floor_of(room):
		var d := Vector2(f.x - p.x, f.z - p.z).length_squared()
		if d < best:
			best = d
			y = f.y - 0.05
	return y


## Does any bit of dressing take up `box`?
func _cluttered(room: String, box: AABB) -> bool:
	for c in _clutter.get(room, []):
		if (c as AABB).intersects(box):
			return true
	return false


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	if main.player != null:
		q.exclude = [main.player.get_rid()]
	return main.get_world_3d().direct_space_state.intersect_ray(q)


## Somewhere the reporter can stand within REACH of `p` (on the floor, with room for them).
func _standable(room: String, p: Vector3, reach := REACH) -> bool:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.28
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	if main.player != null:
		q.exclude = [main.player.get_rid()]
	var floor_y := _floor_y(room, p)
	for rad: float in [0.45, 0.7, 0.95, reach]:
		for i in 12:
			var a := TAU * i / 12.0
			var at := Vector3(p.x + cos(a) * rad, p.y, p.z + sin(a) * rad)
			var hit := _ray(at + Vector3(0, 2.5, 0), at + Vector3(0, -2.0, 0))
			if hit.is_empty() or absf(hit.position.y - floor_y) > 0.25:
				continue
			q.transform = Transform3D(Basis(), hit.position + Vector3(0, 0.9, 0))
			if space.intersect_shape(q, 1).is_empty():
				return true
	return false


func _seen(room: String, p: Vector3) -> bool:
	for z in main.zones:
		if z.room == room and is_instance_valid(z.camera) and main._cam_sees(z.camera, p):
			return true
	return false


## Flat tops of furniture between `low` and `high` above the floor, with room for a file and
## nothing already on that spot.
func _surface_spots(room: String, low: float, high: float) -> Array:
	var b: AABB = main._bounds[room]
	var out := []
	var x := b.position.x + 0.2
	while x <= b.end.x - 0.2:
		var z := b.position.z + 0.2
		while z <= b.end.z - 0.2:
			var p := Vector3(x, 0, z)
			z += GRID
			var hit := _ray(Vector3(x, b.end.y - 0.3, p.z), Vector3(x, b.position.y - 0.5, p.z))
			if hit.is_empty() or (hit.normal as Vector3).y < 0.95:
				continue
			var top: float = hit.position.y
			var floor_y := _floor_y(room, hit.position)
			if top - floor_y < low or top - floor_y > high:
				continue
			# the whole sheet must lie on the same top
			var flat := true
			for o: Vector3 in [Vector3(0.14, 0, 0), Vector3(-0.14, 0, 0), Vector3(0, 0, 0.16), Vector3(0, 0, -0.16)]:
				var h := _ray(Vector3(x, top + 0.3, p.z) + o, Vector3(x, top - 0.3, p.z) + o)
				if h.is_empty() or absf(h.position.y - top) > 0.02:
					flat = false
					break
			if not flat:
				continue
			# A cloth or a top drawn a little above its shape: rest on what's drawn
			var rest := top
			for c in _clutter.get(room, []):
				var cb := c as AABB
				if cb.end.y > top - 0.01 and cb.end.y < top + 0.06 and cb.position.y < top \
						and x > cb.position.x and x < cb.end.x and p.z > cb.position.z and p.z < cb.end.z:
					rest = maxf(rest, cb.end.y)
			var at := Vector3(x, rest + 0.003, p.z)
			if _cluttered(room, AABB(at + Vector3(-0.17, 0.008, -0.19), Vector3(0.34, 0.3, 0.38))):
				continue
			if not b.has_point(at + Vector3(0, 0.1, 0)) or not _clear_of_things(at):
				continue
			if not _standable(room, at) or _on_wellhead(at):
				continue
			out.append({"pos": at, "seen": _seen(room, at + Vector3(0, 0.05, 0))})
		x += GRID
	return out


## The wellhead's rim is kept clear: the cups are hers, and the water is where she shows.
func _on_wellhead(at: Vector3) -> bool:
	for w in main.get_tree().get_nodes_in_group("wellhead"):
		var d := (w as Node3D).global_position - at
		if Vector2(d.x, d.z).length() < 0.9:
			return true
	return false


## Bare wall at `height` above the floor, `half_w` either side and `half_h` above and below,
## facing into the room, with floor in front of it to stand on.
func _wall_spots(room: String, height: float, half_w: float, half_h: float) -> Array:
	var b: AABB = main._bounds[room]
	var out := []
	for p in _floor_of(room):
		for dir: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var from: Vector3 = p + Vector3(0, height - 0.05, 0)
			var hit := _ray(from, from + dir * 0.95)
			if hit.is_empty():
				continue
			var n: Vector3 = hit.normal
			if n.dot(-dir) < 0.97:
				continue
			var d: float = (hit.position as Vector3).distance_to(from)
			var side := Vector3(dir.z, 0, -dir.x)
			var flat := true
			for o: Vector3 in [side * half_w, -side * half_w, Vector3(0, half_h, 0), Vector3(0, -half_h, 0)]:
				var h := _ray(from + o, from + o + dir * 1.2)
				if h.is_empty() or absf((h.position as Vector3).distance_to(from + o) - d) > 0.03:
					flat = false
					break
			if not flat:
				continue
			var at: Vector3 = hit.position + n * 0.012
			var box := AABB(at - side.abs() * half_w - Vector3(0, half_h, 0) - n.abs() * 0.0, side.abs() * half_w * 2 + Vector3(0, half_h * 2, 0)).grow(0.06)
			box = box.merge(AABB(at + n * 0.12, Vector3.ZERO))
			if _cluttered(room, box) or not b.grow(0.05).has_point(at):
				continue
			if not _clear_of_things(at):
				continue
			out.append({"pos": at, "normal": n, "seen": _seen(room, at)})
	return out


## Bare floor against a wall where something small can stand: a nightstand, a side table,
## a trunk or a headstone. The reporter must still get past it and stand in front of it.
func _build_sites(room: String, kind: String) -> Array:
	var b: AABB = main._bounds[room]
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var out := []
	var size := _build_size(kind, _style(room))
	var pts := _floor_of(room)
	for p in pts:
		for dir: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var from: Vector3 = p + Vector3(0, 0.4, 0)
			var hit := _ray(from, from + dir * 0.75)
			if hit.is_empty() or (hit.normal as Vector3).dot(-dir) < 0.97:
				continue
			var n: Vector3 = hit.normal
			var side := Vector3(dir.z, 0, -dir.x)
			# the wall goes on behind it the whole width
			var flat := true
			for s: float in [-1.0, 1.0]:
				var o := from + side * s * (size.x / 2 + 0.05)
				var h := _ray(o, o + dir * 1.0)
				if h.is_empty() or absf((h.position as Vector3).distance_to(o) - (hit.position as Vector3).distance_to(from)) > 0.05:
					flat = false
			if not flat:
				continue
			var centre: Vector3 = Vector3(hit.position.x, p.y - 0.05, hit.position.z) + n * (size.z / 2 + 0.02)
			var foot := AABB(centre - side.abs() * size.x / 2 - n.abs() * size.z / 2 + Vector3(0, 0.05, 0),
				side.abs() * size.x + n.abs() * size.z + Vector3(0, size.y + 0.1, 0))
			if _cluttered(room, foot.grow(0.05)) or not b.has_point(centre + Vector3(0, 0.1, 0)):
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			var shape := BoxShape3D.new()
			shape.size = foot.size
			q.shape = shape
			q.transform = Transform3D(Basis(), foot.get_center())
			if main.player != null:
				q.exclude = [main.player.get_rid()]
			if not space.intersect_shape(q, 1).is_empty():
				continue
			# floor under every corner
			var ok := true
			for cx: float in [-1.0, 1.0]:
				for cz: float in [-1.0, 1.0]:
					var c := centre + side * cx * size.x / 2 + n * cz * size.z / 2
					var h := _ray(c + Vector3(0, 0.5, 0), c + Vector3(0, -0.4, 0))
					if h.is_empty() or absf(h.position.y - centre.y) > 0.06:
						ok = false
			if not ok:
				continue
			# a clear way in front: the reporter walks up to it without squeezing
			var front := centre + n * (size.z / 2 + 0.75)
			var fh := _ray(front + Vector3(0, 2.0, 0), front + Vector3(0, -0.5, 0))
			if fh.is_empty() or absf(fh.position.y - centre.y) > 0.1:
				continue
			var ball := SphereShape3D.new()
			ball.radius = 0.4
			q.shape = ball
			q.transform = Transform3D(Basis(), front + Vector3(0, 0.9, 0))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			var top := centre + Vector3(0, size.y, 0)
			# where you read it from: its top, or in front of its drawer
			if not _clear_of_things(top) or not _clear_of_things(centre + n * 0.25):
				continue
			out.append({"pos": top, "base": centre, "front": centre + n * 0.25, "normal": n, "seen": _seen(room, top)})
	return out


## How much floor a built thing takes: x across its front, y up, z deep.
static func _build_size(kind: String, style: String) -> Vector3:
	match kind:
		"stone":
			return Vector3(0.6, 0.85, 0.2)
		"trunk":
			return Vector3(0.8, 0.5, 0.48)
		"drawer":
			return Vector3(0.52, 0.75, 0.48) if style == "lab" else (Vector3(0.7, 0.45, 0.42) if style == "crypt" or style == "grounds" else Vector3(0.5, 0.62, 0.42))
		"stand":
			match style:
				"lab":
					return Vector3(0.55, 0.85, 0.42)
				"crypt":
					return Vector3(0.45, 1.0, 0.4)
				"grounds":
					return Vector3(0.6, 0.55, 0.5)
			return Vector3(0.5, 0.7, 0.42)
	return Vector3(0.5, 0.6, 0.4)


# ---------------------------------------------------------------- putting it there

func _mount(id: String, kind: String, c: Dictionary, r: RandomNumberGenerator) -> void:
	var looks := "book" if _on(id) == "book" else "sheet"
	var room: String = info(id).room
	match kind:
		"surface", "bedside":
			place(id, c.pos, r.randf_range(-0.5, 0.5) + (PI / 2 if r.randf() < 0.5 else 0.0), looks)
		"wall", "plaque", "scratch":
			_mount_wall(id, kind, c, r)
		"stand", "stone":
			var n: Vector3 = c.normal
			var style := "grounds" if kind == "stone" else _style(room)
			var body := _build(kind, style, c.base, n, room)
			if kind == "stone":
				place(id, c.base + n * 0.35, 0.0, "none", "Read the headstone", body)
			else:
				var top: Vector3 = c.pos
				if style == "crypt":
					# a lectern: the file lies on its sloped top
					place(id, top + Vector3(0, 0.02, 0), D.yaw_to(n), looks, "Read", body, Vector3(-0.35, 0, 0))
				else:
					place(id, top + Vector3(0, 0.003, 0), D.yaw_to(n) + r.randf_range(-0.4, 0.4), looks, "Read", body)
		"drawer", "trunk":
			_mount_container(id, kind, c, r, looks)
		"shelf":
			var body := _build_shelf(c, room)
			place(id, c.pos, D.yaw_to(c.normal) + r.randf_range(-0.25, 0.25), looks, "Read", body)
	if placed.has(id):
		placed[id].entry.mount = kind


## A sheet pinned up, a brass plate, or words scratched into the plaster.
func _mount_wall(id: String, kind: String, c: Dictionary, r: RandomNumberGenerator) -> void:
	var n: Vector3 = c.normal
	var node := Node3D.new()
	node.name = "File_" + id
	main.add_child(node)
	node.global_position = c.pos
	node.rotation.y = D.yaw_to(n)    # local +z faces into the room
	var prompt := "Read"
	match kind:
		"plaque":
			P.W.plate(node, Vector3.ZERO, Vector3(0, 0, 1), {"portrait_plaque": ["SILAS", "ASHGROVE"], "gallery_label": ["THE FIRST", "EIGHT"]}.get(id, ["READ"]), 0.013)
		"scratch":
			var dark := D.flat(Color(0.12, 0.1, 0.09))
			for i in 6:
				D.box(node, Vector3(0.2 + 0.05 * (i % 3), 0.012, 0.006), Vector3(r.randf_range(-0.05, 0.05), 0.1 - i * 0.04, 0.0), dark, Vector3(0, 0, r.randf_range(-0.15, 0.15)))
			prompt = "Read the scratches"
		_:
			var tilt := r.randf_range(-0.08, 0.08)
			D.box(node, Vector3(0.21, 0.28, 0.004), Vector3(0, 0, 0.0), D.mat("note", Vector2(0.21, 0.28), Color(0.95, 0.93, 0.86), 0.45), Vector3(0, 0, tilt))
			D.box(node, Vector3(0.025, 0.025, 0.02), Vector3(0, 0.12, 0.006), D.mat("brass"))   # the tack
	var pos: Vector3 = c.pos
	_finish(id, node, pos, 1.4, prompt, kind != "scratch")


## A drawer to slide open or a lid to lift, with the file inside. One press opens it and reads.
func _mount_container(id: String, kind: String, c: Dictionary, r: RandomNumberGenerator, looks: String) -> void:
	var room: String = info(id).room
	var style := _style(room)
	var n: Vector3 = c.normal
	var lid := kind == "trunk" or style == "crypt" or style == "grounds"
	var body := _build("trunk" if kind == "trunk" else "drawer", style, c.base, n, room)
	var moving: Node3D = body.get_meta("moving")
	# The file lies in the drawer, so it comes out with it; under a lid, in the box itself
	var sheet := Node3D.new()
	(body if lid else moving).add_child(sheet)
	sheet.position = body.get_meta("inside")
	sheet.rotation.y = r.randf_range(-0.3, 0.3)
	if looks == "book":
		_book_look(sheet)
	else:
		look(sheet)
	var what := "trunk" if kind == "trunk" else ("box" if lid else "drawer")
	var opened := [false]
	var node := Node3D.new()
	node.name = "File_" + id
	main.add_child(node)
	node.global_position = c.base + Vector3(0, 0.3, 0)
	var glint := OmniLight3D.new()
	glint.light_color = Color(1.0, 0.92, 0.7)
	glint.light_energy = 0.2
	glint.omni_range = 0.7
	node.add_child(glint)
	glint.global_position = c.base + n * 0.45 + Vector3(0, body.get_meta("height") * 0.8, 0)
	var pos: Vector3 = c.base + n * 0.25
	var entry: Dictionary = main._add_interactable(
		func() -> Vector3: return pos,
		1.4,
		func() -> String: return "Read" if opened[0] else "Open the " + what,
		Callable())
	entry.map = "item"
	entry.mount = kind
	entry.action = func() -> void:
		if not opened[0]:
			opened[0] = true
			main._busy = true
			Sfx.play("door_open" if lid else "scrape", -6.0, 1.3)
			var t := main.create_tween()
			if lid:
				t.tween_property(moving, "rotation:x", -1.9, 0.45).set_trans(Tween.TRANS_SINE)
			else:
				t.tween_property(moving, "position:z", float(body.get_meta("slide")), 0.35).set_trans(Tween.TRANS_SINE)
			await t.finished
			await main.get_tree().create_timer(0.15).timeout
			main._busy = false
		sheet.queue_free()
		take(id)
	placed[id] = {"node": node, "entry": entry, "body": body}


## Builds something to hold a file, its back to the wall at `base`, facing `n`. Solid, so the
## reporter walks round it. Meta on the node: "moving" (drawer or lid), "inside" (where the
## file lies, in the mover's space), "slide" (how far a drawer comes out), "height".
func _build(kind: String, style: String, base: Vector3, n: Vector3, room: String) -> Node3D:
	var size := _build_size(kind, style)
	var root := Node3D.new()
	root.name = "Holder_" + kind
	main.add_child(root)
	root.global_position = base
	root.rotation.y = D.yaw_to(n)    # local +z is its front
	root.set_meta("height", size.y)
	var wood := D.mat("wood_dark")
	var steel := D.mat("steel")
	match kind:
		"stone":
			var stone := D.mat("stone")
			D.box(root, Vector3(0.7, 0.12, 0.3), Vector3(0, 0.06, 0), stone)
			D.box(root, Vector3(0.55, 0.62, 0.14), Vector3(0, 0.43, 0), stone)
			D.cyl(root, 0.275, 0.14, Vector3(0, 0.74, 0), stone, 8, -1.0, Vector3(PI / 2, 0, 0))
			P.W.plate(root, Vector3(0, 0.52, 0.07), Vector3(0, 0, 1), ["LENORE"], 0.0115, "stone")
		"trunk":
			var leather := D.mat("leather")
			D.box(root, Vector3(size.x, size.y - 0.12, size.z), Vector3(0, (size.y - 0.12) / 2, 0), leather)
			for sx: float in [-0.3, 0.3]:
				D.box(root, Vector3(0.04, size.y - 0.1, size.z + 0.02), Vector3(sx, (size.y - 0.12) / 2, 0), D.mat("iron"))
			var hinge := Node3D.new()
			root.add_child(hinge)
			hinge.position = Vector3(0, size.y - 0.12, -size.z / 2)
			D.box(hinge, Vector3(size.x + 0.02, 0.12, size.z + 0.02), Vector3(0, 0.06, size.z / 2), leather)
			D.box(hinge, Vector3(0.08, 0.1, 0.03), Vector3(0, 0.03, size.z + 0.01), D.mat("brass"))
			D.box(root, Vector3(size.x - 0.08, 0.02, size.z - 0.08), Vector3(0, size.y - 0.2, 0), D.flat(Color(0.12, 0.08, 0.05)))
			_meta_lid(root, hinge, Vector3(0, size.y - 0.188, 0))
		"drawer":
			if style == "crypt" or style == "grounds":
				# an old box with a hinged lid
				var m := D.mat("crate") if style == "grounds" else wood
				D.box(root, Vector3(size.x, size.y - 0.08, size.z), Vector3(0, (size.y - 0.08) / 2, 0), m)
				var hinge := Node3D.new()
				root.add_child(hinge)
				hinge.position = Vector3(0, size.y - 0.08, -size.z / 2)
				D.box(hinge, Vector3(size.x + 0.02, 0.08, size.z + 0.02), Vector3(0, 0.04, size.z / 2), m)
				D.box(hinge, Vector3(0.06, 0.08, 0.03), Vector3(0, 0.0, size.z + 0.01), D.mat("iron"))
				D.box(root, Vector3(size.x - 0.06, 0.02, size.z - 0.06), Vector3(0, size.y - 0.16, 0), D.flat(Color(0.1, 0.07, 0.05)))
				_meta_lid(root, hinge, Vector3(0, size.y - 0.148, 0))
			else:
				# a nightstand (or a steel two-drawer cabinet in the lab): the top drawer opens
				var m := steel if style == "lab" else wood
				var top_m := steel if style == "lab" else D.mat("wood")
				D.box(root, Vector3(size.x, size.y - 0.04, size.z - 0.03), Vector3(0, (size.y - 0.04) / 2, -0.015), m)
				D.box(root, Vector3(size.x + 0.04, 0.04, size.z + 0.02), Vector3(0, size.y - 0.02, 0), top_m)
				D.box(root, Vector3(size.x - 0.08, 0.2, 0.02), Vector3(0, 0.18, size.z / 2 - 0.02), m)        # the lower drawer
				D.box(root, Vector3(0.1, 0.025, 0.03), Vector3(0, 0.2, size.z / 2), D.mat("brass"))
				var drawer := Node3D.new()
				root.add_child(drawer)
				drawer.position = Vector3(0, size.y - 0.17, 0)
				D.box(drawer, Vector3(size.x - 0.08, 0.17, 0.02), Vector3(0, 0, size.z / 2 - 0.02), m)      # its front
				D.box(drawer, Vector3(0.1, 0.025, 0.03), Vector3(0, 0.01, size.z / 2), D.mat("brass"))
				D.box(drawer, Vector3(size.x - 0.12, 0.02, size.z - 0.08), Vector3(0, -0.07, 0.0), D.flat(Color(0.14, 0.1, 0.07)))  # its floor
				for sx: float in [-1.0, 1.0]:
					D.box(drawer, Vector3(0.02, 0.12, size.z - 0.08), Vector3(sx * (size.x / 2 - 0.06), -0.02, 0.0), m)
				drawer.set_meta("keep", true)
				root.set_meta("moving", drawer)
				root.set_meta("inside", Vector3(0, -0.055, -0.02))
				root.set_meta("slide", 0.32)
		"stand":
			match style:
				"lab":
					P.table(root, Vector3.ZERO, size, "steel")
				"crypt":
					# a stone lectern with a sloped top
					var stone := D.mat("stone")
					D.box(root, Vector3(0.4, 0.08, 0.36), Vector3(0, 0.04, 0), stone)
					D.box(root, Vector3(0.22, size.y - 0.16, 0.2), Vector3(0, (size.y - 0.08) / 2, 0), stone)
					D.box(root, Vector3(size.x, 0.06, size.z), Vector3(0, size.y - 0.03, 0), stone, Vector3(-0.35, 0, 0))
				"grounds":
					P.crate(root, Vector3(0, size.y / 2, 0), size)
				_:
					P.table(root, Vector3.ZERO, size, "wood")
	_solid_box(root, size)
	(_clutter.get(room, []) as Array).append(AABB(base - Vector3(size.x, 0, size.x) * 0.6, Vector3(size.x * 1.2, size.y + 0.1, size.x * 1.2)))
	return root


func _meta_lid(root: Node3D, hinge: Node3D, inside: Vector3) -> void:
	hinge.set_meta("keep", true)
	root.set_meta("moving", hinge)
	root.set_meta("inside", inside)


## Bare wall for a small shelf at chest height, with room in front of it for the shelf and
## the file on it. Each spot is where the file lies, on the shelf.
func _shelf_spots(room: String) -> Array:
	var out := []
	for w in _wall_spots(room, SHELF_Y, 0.3, 0.12):
		var n: Vector3 = w.normal
		var side := Vector3(n.z, 0, -n.x).abs()
		var shelf := AABB(w.pos - side * 0.3 + Vector3(0, -0.12, 0), side * 0.6 + Vector3(0, 0.4, 0))
		shelf = shelf.merge(AABB(w.pos + n * 0.3, Vector3.ZERO))
		if _cluttered(room, shelf):
			continue
		var top: Vector3 = w.pos + n * 0.13 + Vector3(0, SHELF_TOP, 0)
		if not _clear_of_things(top):
			continue
		out.append({"pos": top, "normal": n, "wall": w.pos, "seen": _seen(room, top + Vector3(0, 0.05, 0))})
	return out


const SHELF_Y := 1.05      # a wall shelf's top, above the floor, less SHELF_TOP
const SHELF_TOP := 0.02


## A plank on two iron brackets, screwed to the wall.
func _build_shelf(c: Dictionary, room: String) -> Node3D:
	var n: Vector3 = c.normal
	var root := Node3D.new()
	root.name = "Shelf"
	main.add_child(root)
	root.global_position = c.wall
	root.rotation.y = D.yaw_to(n)     # local +z out of the wall
	var style := _style(room)
	var m := D.mat("steel") if style == "lab" else (D.mat("stone") if style == "crypt" else D.mat("wood"))
	D.box(root, Vector3(0.56, 0.035, 0.26), Vector3(0, SHELF_TOP - 0.0175, 0.13), m)
	for sx: float in [-1.0, 1.0]:
		D.box(root, Vector3(0.025, 0.16, 0.02), Vector3(sx * 0.2, -0.1, 0.012), D.mat("iron"))
		D.box(root, Vector3(0.025, 0.02, 0.2), Vector3(sx * 0.2, -0.012, 0.11), D.mat("iron"))
		D.box(root, Vector3(0.025, 0.02, 0.2), Vector3(sx * 0.2, -0.09, 0.07), D.mat("iron"), Vector3(-0.75, 0, 0))
	var body := StaticBody3D.new()
	root.add_child(body)
	body.position = Vector3(0, SHELF_TOP - 0.0175, 0.13)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.56, 0.035, 0.26)
	cs.shape = shape
	body.add_child(cs)
	(_clutter.get(room, []) as Array).append(AABB(c.wall - Vector3(0.35, 0.2, 0.35), Vector3(0.7, 0.45, 0.7)))
	return root


func _solid_box(root: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	root.add_child(body)
	body.position = Vector3(0, size.y / 2, 0)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)


## Floor spots in a room away from doors and from other things you can use, nearest the
## walls first. Only for a file nothing in the room will take.
func _free_spots(room: String) -> Array:
	var b: AABB = main._bounds[room]
	var out := []
	for p in _floor_of(room):
		if _clear_of_things(p):
			out.append(p)
	var wall := func(p: Vector3) -> float:
		return minf(minf(p.x - b.position.x, b.end.x - p.x), minf(p.z - b.position.z, b.end.z - p.z))
	out.sort_custom(func(a: Vector3, c: Vector3) -> bool: return wall.call(a) < wall.call(c))
	return out.slice(0, maxi(1, (out.size() + 1) / 2))


## Puts a file where it can be picked up and read. `looks`: sheet, book or none (the thing it's
## on says it, like a headstone). `holder` is something built to hold it, kept after it's taken.
func place(id: String, pos: Vector3, yaw := 0.0, looks := "sheet", prompt := "Read", holder: Node3D = null, tilt := Vector3.ZERO) -> void:
	if placed.has(id):
		return
	var node := Node3D.new()
	node.name = "File_" + id
	main.add_child(node)
	node.global_position = pos
	node.rotation.y = yaw
	var paper := Node3D.new()
	node.add_child(paper)
	paper.rotation = tilt
	match looks:
		"book":
			_book_look(paper)
		"sheet":
			look(paper)
	_finish(id, node, pos, 1.4, prompt, looks != "none")
	if holder != null:
		placed[id]["body"] = holder


func _finish(id: String, node: Node3D, pos: Vector3, range_: float, prompt: String, glints: bool) -> void:
	if glints:
		var glint := OmniLight3D.new()
		glint.light_color = Color(1.0, 0.92, 0.7)
		glint.light_energy = 0.35
		glint.omni_range = 0.8
		glint.position.y = 0.15
		node.add_child(glint)
	var entry: Dictionary = main._add_interactable(
		func() -> Vector3: return pos,
		range_,
		func() -> String: return prompt,
		Callable())
	entry.map = "item"
	entry.action = func() -> void: take(id)
	placed[id] = {"node": node, "entry": entry}


## A few loose sheets, one a little askew.
static func look(n: Node3D) -> void:
	var g := 0.45
	D.box(n, Vector3(0.21, 0.006, 0.28), Vector3(0, 0.003, 0), D.mat("note", Vector2(0.21, 0.28), Color(0.95, 0.93, 0.86), g))
	D.box(n, Vector3(0.21, 0.006, 0.28), Vector3(0.025, 0.009, -0.02), D.mat("note", Vector2(0.21, 0.28), Color(0.88, 0.86, 0.78), g), Vector3(0, -0.3, 0))


## A bound book, shut, with a slip of paper marking a page.
static func _book_look(n: Node3D) -> void:
	D.box(n, Vector3(0.2, 0.045, 0.27), Vector3(0, 0.0225, 0), D.mat("leather", Vector2(0.2, 0.27), Color.WHITE, 0.3))
	D.box(n, Vector3(0.185, 0.035, 0.255), Vector3(0.01, 0.0225, 0), D.mat("paper", Vector2(0.185, 0.255), Color.WHITE, 0.35))
	D.box(n, Vector3(0.04, 0.004, 0.06), Vector3(0.02, 0.047, -0.15), D.mat("note", Vector2(0.04, 0.06), Color.WHITE, 0.45))


## Picks a file up and reads it. It goes in the folder.
func take(id: String) -> void:
	if placed.has(id):
		main.interactables.erase(placed[id].entry)
		placed[id].node.queue_free()
		placed.erase(id)
	if not GameState.flags.has("files"):
		GameState.flags["files"] = []
	if not GameState.flags.files.has(id):
		GameState.flags.files.append(id)
	GameState.log_event("file", {"id": id, "room": main._room})
	Sfx.play("paper", -4.0)
	Voices.learn(byline(id) + " " + text(id))   # who's who, once it's been read
	await read(id)
	if not GameState.meta.get("hint_files", false):
		GameState.meta["hint_files"] = true
		GameState.save_meta()
		main.hud.flash_hint("Kept in your Files, on the item screen [{inventory}].", 6.0)


## Shows a file, page by page, with the game paused.
func read(id: String) -> void:
	main._busy = true
	main.get_tree().paused = true
	var ps := world_pages(id)
	var pic := picture_for(id)
	var i := 0
	while i < ps.size():
		var last := i == ps.size() - 1
		var opts := ["Close"] if last else ["Next page", "Close"]
		var title := str(info(id).title)
		var head := byline(id) + ("" if ps.size() == 1 else "   (%d/%d)" % [i + 1, ps.size()])
		main.hud.paper_next()
		if pic != null:
			main.hud.picture_next(pic)
		var c: int = await main.hud.choose(title, opts, true, head + "\n\n" + ps[i])
		if last or c != 0:
			break
		i += 1
	if pic != null:
		pic.queue_free()
	main.get_tree().paused = false
	main._busy = false
	main._ui_cd = 0.3
