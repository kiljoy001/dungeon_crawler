implement Vaultfall;

include "sys.m";
	sys: Sys;

include "draw.m";

include "game.m";

include "rumor.m";


include "history.m";
include "spice.m";
include "pub.m";
	pubmod: Pub;
include "lore.m";
	lore: Lore;
include "folk.m";
	folkmod: Folk;
include "event.m";

spice: Spice;
rngmod: Rng;

include "draw9.m";

include "input.m";

include "ui.m";

include "screen.m";
include "icons.m";
	icons: Icons;
include "keepers.m";

include "battleui.m";

include "dialog.m";

Vaultfall: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
	bagTap: fn(g: ref Game->State, kind, index, member: int): string;
	stackTest: fn(): int;
	battleTest: fn(g: ref Game->State, w, h: int): int;
	dialogTest: fn(r: ref Dialog->Runner, w, h: int): int;
	uiTest: fn(w, h: int): int;
	createTest: fn(): ref Game->State;
	sceneRow: fn(w: ref Explore->Walk, y: int): string;
	sceneText: fn(g: ref Game->State, w: ref Explore->Walk): string;
	roomText: fn(): string;
	counterTest: fn(g: ref Game->State, step: ref Explore->Step): (string, string);
	offersTest:	fn(g: ref Game->State, yes: int): int;
	stepTest: fn(g: ref Game->State, step: ref Explore->Step): string;
	lookTest: fn(g: ref Game->State): string;
	messageTest: fn(g: ref Game->State, step: ref Explore->Step): string;
	eventTest: fn(g: ref Game->State, id: string, yes: int): string;
	risenTest: fn(g: ref Game->State): string;
	partyStatTest: fn(g: ref Game->State, w, h, member, stat: int): int;
	partyTechTest: fn(g: ref Game->State, w, h, caster, k, target: int): string;
	shopTest: fn(g: ref Game->State, trade: string, w, h: int, taps: list of string): string;
	createCycleTest: fn(): int;
	createSeedTest: fn(): int;
	rumorTest: fn(g: ref Game->State): int;
	talkTest: fn(g: ref Game->State): int;
	townTalkTest: fn(g: ref Game->State): int;
	stepTestTalks: fn(g: ref Game->State): int;
	talkText: fn(g: ref Game->State): string;
	purposeTest: fn(g: ref Game->State, npcid: string): string;
	townNpcAtTest: fn(g: ref Game->State): string;
	titleTapTest: fn(g: ref Game->State, w, h, row: int): int;
	menuTapTest: fn(g: ref Game->State, dir: string, w, h, row: int): int;
	pendingTest: fn(): ref Game->State;
	confirmTapTest: fn(g: ref Game->State, w, h, choice: int): int;
	fxClearTest: fn(): int;
	padTurnTest: fn(g: ref Game->State, d, now: int);
	resultsTest: fn(g: ref Game->State, w, h: int): int;
	resultsLevelTest: fn(g: ref Game->State, w, h: int): int;
	resultsDefeatTest: fn(g: ref Game->State, w, h: int): int;
	turnsTest: fn(g: ref Game->State, w, h: int): string;
	shownTest: fn(g: ref Game->State, w, h: int): string;
	innTest: fn(g: ref Game->State): int;
	pubTest: fn(g: ref Game->State, dir: string): string;
	ambushTest: fn(g: ref Game->State): string;
	wipedTest: fn(g: ref Game->State, dir: string, w, h: int): int;
};

stderr: ref Sys->FD;
datadir: string;
savepath: string;
checkonly: int;
bench: int;
soak: int;	# play by itself for this many actions
stillpath: string;
stillfloor: string;
stillfacing: int;
stillbattle: int;
stilltown: int;
stilltrail: int;
use3d: int;
mapdirty: int;
stripdrawn: string;	# the party's numbers as last drawn
fxseq: int;
fxtag: string;
fxability: string;
fxenemies: int;
fxdmg: int;
fxparty: int;
fxstruck: int;	# the monsters the turn reached, by place, a bit each
fxfell: int;	# those of them it beat, a bit each
fxhurts: string;	# what each place on the stage lost, with commas between
fxmiss: int;	# whom on the stage a blow missed, a bit each
fxmissed: int;	# and which heroes a foe's did
fxheroes: string;	# and what each hero still standing lost to a foe's turn, or got back in a hero's
fxaim: int;	# the place of the one it was aimed at, or -1
turnat: int;	# when the next foe takes its turn, by animms
heldrow, heldranks: string;	# the monsters as they stood before the turn
throwms: int;	# how much longer the turn being shown takes, for a throw
helduntil: int;	# and until when they are shown so; 0 for not
sfxseq: int;
sfxtag: string;
battleover: int;
overat: int;
resultres: int;
resultlines: list of string;
resultseq: int;
resultat: int;	# when they began to be told, by animms
resulttold: int;	# and how many have been
resulttitle: string;
lastsave: ref Game->State;	# what a lost fight can go back to
scenefd: ref Sys->FD;
scenefloor: string;
sceneopened: int;
scenemap: string;
scenedrop: string;
# The burden the floor shows (History->floorburden), sent as a burden line.
sceneburden: string;
burdenfloor: string;	# the floor sceneburden was found for
scenetown: string;	# the town's trouble, on the town's scene (history problemslug)
offer: list of ref Save->Quest;	# the board's work still to be answered
boardread := 0;	# town board notices read this visit, in turn
mode: int;
screens: list of int;
bagsel: int;
bagoff: int;
partysel: int;
logsel: int;
loglines: list of string;
dlg: ref Dialog->Runner;
dlgpage: int;
cat: ref Data->Catalog;
nextgame: ref Game->State;
quitting: int;
animms: int;
runserial: int;
chance: big;	# from outside the game, so no two visits begin alike
confirmPrompt: string;
confirmAction: int;
levelmember: int;
risenrun: ref Save->Run;	# whose levels were last looked at,
risenlevels := 0;	# and all of them together
endtitle: string;
endlines: list of string;
townsel: int;
towntrade: string;	# which shop's shelf the town screen shows
townmsg: string;
keepersays: string;	# what the shop's keeper is saying
keepers: Keepers;
lastnotice: string;
# Dungeon text waiting to be read in the message window, first first.
says: list of string;
# The party screen's field technique waiting for a target, and its caster.
techid := "";
techcaster := -1;
partymsg := "";
bagmsg: string;
pnames: array of string;
namerng: ref Rng->State;
picks: array of int;	# the calling in each place of a new party
pickslot: int;		# and the place the next tap fills
data: Data;
game: Game;
exploremod: Explore;
rules: Rules;
draw9: Draw9;
input: Input;
uimod: Ui;
screenmod: Screen;
bui: BattleUI;
dialogmod: Dialog;
flowmod: Flow;
battlemod: Battle;
rumor: Rumor;
history: History;
eventmod: Event;
asked: ref Event->Happening;	# what the party is being asked
foes: ref Explore->Step;	# whom an event has left them fighting, once it is read
after := "";		# what has just been: a fight won, a night's rest
wasfloor := "";		# where the last step was
	ITEM, FEATURE: import rumor;

EXPLORE, BAG, LOG, BATTLE, DIALOG, PARTY, CREATE, TITLE, MENU, CONFIRM, LEVELUP, RUNEND, TOWN, RESULTS, MESSAGE: con iota;
CA_SAVE, CA_LOAD, CA_DESCEND, CA_DEEPDROP, CA_QUEST, CA_CLIMB, CA_EVENT: con iota;

BG:	con int 16r0B0E14FF;
CARD:	con int 16r1A2230FF;
CARD2:	con int 16r263040FF;
FG:	con int 16rEAE4D6FF;
DIM:	con int 16r8E8A80FF;
ACCENT:	con int 16rE8A040FF;
BORDER:	con int 16r2E3A4AFF;
GOLD:	con int 16rE8C060FF;

Rect: adt {
	x, y, w, h: int;
};

DLayout: adt {
	header, body, choicearea: Rect;
	rows: array of Rect;
};

aboutsrc: con "schema=dialog\n"+
	"\tcol=id\n"+
	"\tcol=text\n"+
	"\tcol=next\n"+
	"\tcol=choices\n"+
	"\n"+
	"id=about\n"+
	"\ttext=\"Vaultfall.  A party crawler for the stair.  "+
	"Fill four places with any callings, then descend.  "+
	"Tap a turn button twice, quickly, to step sideways.  "+
	"Play testing: Joe and Joseph, the BILs.\"\n"+
	"# end\n";

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	datadir = "/data";
	savepath = "/n/private/vaultfall";
	checkonly = 0;
	stillfacing = -1;
	levelmember = -1;
	for(l := tl args; l != nil; l = tl l){
		a := hd l;
		if(a == "-check")
			checkonly = 1;
		else if(a == "-bench")
			bench = 1;
		else if(len a > 6 && a[0:6] == "-soak=")
			soak = int a[6:];
		else if(len a > 7 && a[0:7] == "-still=")
			stillpath = a[7:];
		else if(len a > 7 && a[0:7] == "-floor=")
			stillfloor = a[7:];
		else if(a == "-battle")
			stillbattle = 1;
		else if(a == "-town")
			stilltown = 1;
		else if(a == "-trail")
			stilltrail = 1;
		else if(a == "-3d")
			use3d = 1;
		else if(len a > 8 && a[0:8] == "-facing=")
			stillfacing = facecode(a[8:]);
		else if(len a > 6 && a[0:6] == "-data=")
			datadir = a[6:];
		else if(len a > 6 && a[0:6] == "-save=")
			savepath = a[6:];
		else if(len a > 6 && a[0:6] == "-seed=")
			chance = big a[6:];
	}
	data = load Data Data->PATH;
	game = load Game Game->PATH;
	exploremod = load Explore Explore->PATH;
	rules = load Rules Rules->PATH;
	draw9 = load Draw9 Draw9->PATH;
	input = load Input Input->PATH;
	flowmod = load Flow Flow->PATH;
	battlemod = load Battle Battle->PATH;
	bui = load BattleUI BattleUI->PATH;
	uimod = load Ui Ui->PATH;
	screenmod = load Screen Screen->PATH;
	icons = load Icons Icons->PATH;
	keepers = load Keepers Keepers->PATH;
	pubmod = load Pub Pub->PATH;
	lore = load Lore Lore->PATH;
	folkmod = load Folk Folk->PATH;
	eventmod = load Event Event->PATH;
	rumor = load Rumor Rumor->PATH;
	history = load History History->PATH;
	spice = load Spice Spice->PATH;
	rngmod = load Rng Rng->PATH;
	if(data == nil || game == nil || exploremod == nil || rules == nil ||
		draw9 == nil || input == nil ||
		flowmod == nil || battlemod == nil || bui == nil ||
		uimod == nil || screenmod == nil){
		sys->fprint(stderr, "vaultfall: cannot load a module: %r\n");
		return;
	}
	(cat0, err) := data->loaddir(datadir);
	cat = cat0;
	if(err != nil){
		sys->fprint(stderr, "vaultfall: data: %s\n", err);
		return;
	}
	if(checkonly){
		sys->fprint(stderr, "vaultfall: data ok\n");
		return;
	}
	if(bench){
		benchmode();
		return;
	}
	if(stillpath != ""){
		stillmode();
		return;
	}
	if(soak > 0){
		soakmode();
		return;
	}
	(g, err2) := game->loadrun(cat, savepath);
	mode = TITLE;
	screens = nil;
	quitting = 0;
	bagsel = 0;
	bagoff = 0;
	partysel = 0;
	logsel = 0;
	if(g == nil)
		loglines = "No save.  Choose New run." :: nil;
	else
		loglines = "A cold stair." :: nil;
	run(g);
}

facecode(s: string): int
{
	case s {
	"N" or "n" =>	return Explore->NORTH;
	"E" or "e" =>	return Explore->EAST;
	"S" or "s" =>	return Explore->SOUTH;
	"W" or "w" =>	return Explore->WEST;
	}
	return -1;
}

apptofloor(f: ref Data->Floor): ref Explore->Floor
{
	if(f == nil)
		return nil;
	return ref Explore->Floor(f.id, f.name, f.depth, f.width, f.height,
		f.rate, f.calm, f.encounters, f.fixedgroup, f.chests,
		f.boss, f.map, f.material, f.lightcolor, f.lightpower,
		f.lightrange, f.ambient, f.fog, f.roomseed, f.outdoor, nil);
}

stillmode()
{
	walk: ref Explore->Walk;
	sg: ref Game->State;
	if(stillfloor != ""){
		if(stillfloor == "town"){
			(g, err) := game->newrun(cat, big 12345);
			if(g == nil){
				sys->fprint(stderr, "still: %s\n", err);
				return;
			}
			if((err = game->entertown(g)) != nil){
				sys->fprint(stderr, "still: town: %s\n", err);
				return;
			}
			walk = g.walk;
			sg = g;
		}else{
			f := data->findfloor(cat, stillfloor);
			if(f == nil){
				sys->fprint(stderr, "still: no floor %s\n", stillfloor);
				return;
			}
			walk = exploremod->new(apptofloor(f));
			if(walk == nil){
				sys->fprint(stderr, "still: bad floor %s\n", stillfloor);
				return;
			}
		}
	}else{
		(g, err) := game->newrun(cat, big 12345);
		if(g == nil){
			sys->fprint(stderr, "still: %s\n", err);
			return;
		}
		walk = g.walk;
		sg = g;
	}
	if(stillfacing >= 0)
		walk.facing = stillfacing;
	b := draw9->new(1024, 600);
	if(stilltrail){
		(g, err) := game->newrun(cat, big 12345);
		if(g == nil){
			sys->fprint(stderr, "still: %s\n", err);
			return;
		}
		e := game->expedition(g);
		if(e != nil){
			sys->fprint(stderr, "still: trail: %s\n", e);
			return;
		}
		walk = g.walk;
		sg = g;
	}
	if(stillbattle || stilltown){
		(g, err) := game->newrun(cat, big 12345);
		if(g == nil){
			sys->fprint(stderr, "still: %s\n", err);
			return;
		}
		if(stilltown){
			screenmod->drawTown(b,
				screenmod->townLayout(1024, 600,
					towncount(g)), townlist(g), townleft(g), g.run.bag,
				g.run.gold, 0, 0, 0, "Choose supplies.", "goods", "Old Tobin",
				"Come in, come in!");
		}else{
			step := ref Explore->Step(Explore->FIXED, 0, 1, "",
				"stair-ambush");
			e := game->startbattle(g, step);
			if(e != nil){
				sys->fprint(stderr, "still: battle: %s\n", e);
				return;
			}
			bui->draw(b, bui->layout(1024, 600, g.battle), g, 0);
		}
	}else{
		l := uimod->exploreLayout(1024, 600, walk.f.width,
			walk.f.height);
		ps: array of ref Ui->Member;
		if(sg != nil)
			ps = uistrip(sg);
		uimod->drawExplore(b, l, walk, cat, 0, ps);
	}
	by := draw9->bytes(b);
	fd := sys->create(stillpath, Sys->OWRITE, 8r666);
	if(fd == nil){
		sys->fprint(stderr, "still: %s: %r\n", stillpath);
		return;
	}
	if(sys->write(fd, by, len by) != len by)
		sys->fprint(stderr, "still: short write\n");
	else
		sys->fprint(stderr, "still: %d bytes\n", len by);
}

benchmode()
{
	sizes := array[2] of (int, int);
	sizes[0] = (1024, 600);
	sizes[1] = (600, 1024);
	for(i := 0; i < len sizes; i++){
		(w, h) := sizes[i];
		(g, err) := game->newrun(cat, big 12345);
		if(g == nil){
			sys->fprint(stderr, "bench: %s\n", err);
			return;
		}
		b := draw9->new(w, h);
		l := uimod->exploreLayout(w, h, g.walk.f.width,
			g.walk.f.height);
		ps := uistrip(g);
		uimod->drawExplore(b, l, g.walk, g.cat, 0, ps);
		nframes := 30;
		t0 := sys->millisec();
		for(f := 0; f < nframes; f++){
			draw9->reset(b);
			uimod->drawExplore(b, l, g.walk, g.cat, f*100, ps);
		}
		t1 := sys->millisec();
		bytes := len draw9->bytes(b);
		ms := t1 - t0;
		per := 0;
		if(nframes > 0)
			per = ms * 1000 / nframes;
		sys->fprint(stderr,
			"bench %dx%d frames=%d ms=%d us_per_frame=%d bytes=%d\n",
			w, h, nframes, ms, per, bytes);
	}
}

bagTap(g: ref Game->State, kind, index, member: int): string
{
	if(game == nil)
		game = load Game Game->PATH;
	if(game == nil)
		return "game module missing";
	return game->bagAction(g, kind, index, member);
}

initcreate()
{
	picks = array[] of {0, 1, 2, 4};	# warden, wayfarer, arcwright, mender
	pickslot = 0;
	namerng = rngmod->new(newseed() * big 7919);
	pnames = array[len picks] of string;
	for(i := 0; i < len pnames; i++)
		nextname(i);
}

partynames(): array of string
{
	a := array[len pnames] of string;
	for(i := 0; i < len a; i++)
		a[i] = pnames[i];
	return a;
}

# A new name, which nobody in the party has.
nextname(slot: int)
{
	for(;;){
		n := spice->person(namerng);
		used := 0;
		for(j := 0; j < len pnames; j++)
			if(pnames[j] == n)
				used = 1;
		if(!used){
			pnames[slot] = n;
			return;
		}
	}
}

# A number no other run or party begins from.  The clock alone will not
# do: in the browser it starts from nothing at each visit.
# The time in ms: a self-played game's own, so that its seed plays it again.
now(): int
{
	if(soak > 0)
		return animms;
	return sys->millisec();
}

newseed(): big
{
	if(chance == big 0){
		fd := sys->open("/dev/random", Sys->OREAD);
		b := array[4] of byte;
		if(fd != nil && sys->read(fd, b, len b) == len b)
			for(i := 0; i < len b; i++)
				chance = chance * big 256 + big int b[i];
	}
	runserial++;
	s := (chance + big now() + big runserial * big 7919) % big 2147483647;
	if(s < big 0)
		s = -s;
	return s;
}

beginrun()
{
	callings: list of string;
	names: list of string;
	nms := partynames();
	for(i := 0; i < len nms; i++){
		callings = appendstr(callings, data->callingat(cat, picks[i]).id);
		names = appendstr(names, nms[i]);
	}
	seed := newseed() + History->MADENAMES;
	(ng, err) := game->newrunwith(cat, seed, callings, names);
	if(ng == nil){
		logmsg(err);
		sys->fprint(stderr, "vaultfall: beginrun: %s\n", err);
		return;
	}
	nextgame = ng;
	forget();
	e := game->entertown(ng);
	if(e != nil){
		logmsg(e);
		sys->fprint(stderr, "vaultfall: beginrun: town: %s\n", e);
	} else
		showtownline(ng);
	e = game->save(ng, savepath);
	if(e != nil)
		logmsg("autosave: "+e);
	mode = EXPLORE;
	screens = nil;
	levelmember = -1;
	townsel = 0;
	townmsg = "Choose supplies, then set out.";
	loglines = "Threshold.  The vault road waits." :: nil;
	# What there is to do, told once, before the first step.
	says = nil;
	say("Under the hills past this town a stair goes down into the Vault.  "+
		"Find the way down on every floor, and at the bottom beat the Custodian, who keeps it.");
	say("The town gate is straight ahead, up this street, and the stair is past it.  "+
		"The shops, the inn and the town board are around the square on the way.");
	showsays();
	bagsel = 0;
	bagoff = 0;
	partysel = 0;
}

createTap(x, y, w, h: int)
{
	a := screenmod->tapCreate(screenmod->createLayout(w, h), x, y);
	if(a == nil)
		return;
	case a.kind {
	Screen->C_SLOT =>
		pickslot = a.index;
	Screen->C_CARD =>
		if(a.index < data->callingcount(cat)){
			picks[pickslot] = a.index;
			pickslot = (pickslot + 1) % len picks;
		}
	Screen->C_NAME =>
		nextname(a.index);
	Screen->C_START =>
		beginrun();
	}
}

createTest(): ref Game->State
{
	if(cat == nil)
		return nil;
	initcreate();
	l := screenmod->createLayout(1024, 600);
	# A cantor first, another after it, and the last place too.
	createTap(l.cards[3].x + 5, l.cards[3].y + 5, 1024, 600);
	createTap(l.cards[3].x + 5, l.cards[3].y + 5, 1024, 600);
	createTap(l.slots[3].x + 5, l.slots[3].y + 5, 1024, 600);
	createTap(l.cards[0].x + 5, l.cards[0].y + 5, 1024, 600);
	createTap(l.name[0].x + 5, l.name[0].y + 5, 1024, 600);
	createTap(l.start.x + 5, l.start.y + 5, 1024, 600);
	g := nextgame;
	nextgame = nil;
	return g;
}

createCycleTest(): int
{
	if(cat == nil)
		return 0;
	initcreate();
	for(i := 0; i < 200; i++){
		was := pnames[0];
		nextname(0);
		if(len pnames[0] < 3 || pnames[0] == was)
			return 0;
		for(j := 1; j < len pnames; j++)
			if(pnames[j] == pnames[0])
				return 0;
	}
	return 1;
}

createSeedTest(): int
{
	a := createTest();
	b := createTest();
	if(a == nil || b == nil)
		return 0;
	if(a.run.seed == b.run.seed)
		return 0;
	# The same clock and count on another visit, but another chance.
	(c0, n0) := (chance, runserial);
	(runserial, chance) = (7, big 1000);
	s1 := newseed();
	(runserial, chance) = (7, big 900000000);
	s2 := newseed();
	(chance, runserial) = (c0, n0);
	d := s2 - s1;
	if(d < big 899000000)
		return 0;
	return 1;
}

getenv(name: string): string
{
	fd := sys->open("/env/"+name, Sys->OREAD);
	if(fd == nil)
		return "";
	buf := array[512] of byte;
	n := sys->read(fd, buf, len buf);
	if(n <= 0)
		return "";
	s := string buf[0:n];
	while(len s > 0 && (s[len s-1] == '\n' || s[len s-1] == ' ' ||
		s[len s-1] == '\t'))
		s = s[0:len s-1];
	return s;
}

partysummary(g: ref Game->State): string
{
	if(g == nil || g.run == nil)
		return "";
	out := "";
	for(i := 0; i < len g.run.party; i++){
		m := g.run.party[i];
		if(m == nil || m.c == nil)
			continue;
		if(out != "")
			out += ", ";
		out += m.c.name+" "+string m.c.level;
	}
	return out;
}

rumorcount(g: ref Game->State, npcid: string): int
{
	if(g == nil || g.run == nil)
		return 0;
	n := 0;
	for(l := g.run.rumors; l != nil; l = tl l)
		if((hd l).npcid == npcid)
			n++;
	return n;
}

rumortold(g: ref Game->State, npcid, topic: string): int
{
	if(g == nil || g.run == nil)
		return 0;
	for(l := g.run.rumors; l != nil; l = tl l){
		r := hd l;
		if(r.npcid == npcid && r.topic == topic)
			return 1;
	}
	return 0;
}

# What nearspot calls the i-th of those walking about.
WALKING: con "walk ";

# Whoever is at a place nearspot gives.
spotnpc(g: ref Game->State, where: string): ref Data->NPC
{
	if(len where <= len WALKING || where[0:len WALKING] != WALKING)
		return data->npcfor(cat, where);
	who := folk(g);
	i := int where[len WALKING:];
	if(i >= len who)
		return nil;
	return ref Data->NPC(lore->id(who[i]), who[i].title, "", where, "");
}

# How far a townsperson stands from the party and still hears a word:
# on their spot or a step beside it.
TALKREACH: con 1;

# Whose place in the town's streets is within a word of the party, the
# one it faces before the others: the guards at the gate, the merchant by
# the shop, the keeper in the square, the villager by the inn, where
# game->townplaces puts them and the 3D town stands them.
nearspot(g: ref Game->State): (string, int, int)
{
	best := "";
	bx := by := -1;
	bestd := 2 * TALKREACH + 1;
	(fx, fy) := exploremod->deltas(g.walk.facing);
	for(pl := game->townplaces(g.run.seed); pl != nil; pl = tl pl){
		p := hd pl;
		if(len p.name <= 4 || p.name[0:4] != "npc ")
			continue;
		dx := p.x - g.walk.x;
		dy := p.y - g.walk.y;
		d := dx;
		if(d < 0)
			d = -d;
		if(dy < 0)
			d -= dy;
		else
			d += dy;
		d *= 2;
		if(dx == fx && dy == fy)
			d--;
		if(d < bestd){
			bestd = d;
			(best, bx, by) = (p.name[4:], p.x, p.y);
		}
	}
	# Someone in the street, unless one with a place is as near.
	st := streetof(g);
	i := -1;
	if(st != nil)
		i = folkmod->near(st, g.walk.x, g.walk.y, fx, fy);
	if(i >= 0){
		w := st.who[i];
		faced := w.x == g.walk.x + fx && w.y == g.walk.y + fy;
		if(best == "" || faced && bestd == 2)
			return (WALKING + string i, w.x, w.y);
	}
	return (best, bx, by);
}

# Tell the prompts who is near enough to talk to.
seefolk(g: ref Game->State)
{
	if(uimod == nil)
		return;
	if(g != nil && g.walk != nil && g.walk.f.id == "town" && cat != nil){
		(where, x, y) := nearspot(g);
		if(where != ""){
			npc := spotnpc(g, where);
			if(npc != nil){
				uimod->nearby(npc.name, x, y);
				return;
			}
		}
	}else{
		npc := picknpc(g);
		if(npc != nil){
			p := game->resident(g);
			uimod->nearby(npc.name, p.x, p.y);
			return;
		}
	}
	uimod->nearby("", -1, -1);
}

picknpc(g: ref Game->State): ref Data->NPC
{
	if(g == nil || g.walk == nil || cat == nil)
		return nil;
	if(g.walk.f.id == "town"){
		(best, nil, nil) := nearspot(g);
		if(len best > 0)
			return spotnpc(g, best);
		# No one stands near enough to hear the party.
		return nil;
	}
	# Below ground, whoever stands on this floor and is within a word.
	p := game->resident(g);
	if(p == nil || abs(p.x - g.walk.x) + abs(p.y - g.walk.y) > TALKREACH)
		return nil;
	for(l := cat.npcs; l != nil; l = tl l)
		if("npc " + (hd l).id == p.name)
			return hd l;
	return nil;
}

abs(n: int): int
{
	if(n < 0)
		return -n;
	return n;
}

# What somebody can tell of the floor they stand on: where its stair down is
# from there, and what on it is worth the fight.
floorfacts(g: ref Game->State): list of ref Save->Fact
{
	p := game->resident(g);
	if(p == nil || rumor == nil)
		return nil;
	out: list of ref Save->Fact;
	h := rumor->holder(cat, g.walk.f);
	if(h != nil && !marked(g, "holder", "holder:" + g.walk.f.id))
		out = ref Save->Fact("prize", h.name, h.itemname, "", 0) :: out;
	from := ref *g.walk;
	(from.x, from.y) = (p.x, p.y);
	for(y := 0; y < len from.rows; y++)
		for(x := 0; x < len from.rows[y]; x++)
			if(from.rows[y][x] == '>')
				return ref Save->Fact("way", "", rumor->hintfor(from, x, y), "", 0) :: out;
	return out;
}


chronicle(g: ref Game->State): ref History->Chronicle
{
	if(g == nil || g.run == nil || cat == nil || history == nil)
		return nil;
	if(chron == nil || chronseed != g.run.seed || chroncat != cat){
		chron = history->generate(cat, g.run.seed);
		chronseed = g.run.seed;
		chroncat = cat;
	}
	return chron;
}

# The run's chronicle, and its town's people: made once, and asked after at
# every step anyone takes in the street.
chron: ref History->Chronicle;
chronseed: big;
chroncat: ref Data->Catalog;
townsfolk: array of ref Lore->Person;
folkof: ref History->Chronicle;

folk(g: ref Game->State): array of ref Lore->Person
{
	ch := chronicle(g);
	if(ch == nil || lore == nil)
		return nil;
	if(townsfolk == nil || folkof != ch){
		townsfolk = lore->people(cat, ch, g.run.seed);
		folkof = ch;
	}
	return townsfolk;
}

# Those of them who are out and about, on this visit to the town: the street
# is laid out anew each time the party comes to it.
street: ref Folk->Street;
streetwalk: ref Explore->Walk;
beatat := 0;
nearseen: (string, int, int);

streetof(g: ref Game->State): ref Folk->Street
{
	if(g == nil || g.run == nil || g.walk == nil || g.walk.f.id != "town" || folkmod == nil)
		return nil;
	if(street != nil && streetwalk == g.walk)
		return street;
	who := folk(g);
	if(who == nil)
		return nil;
	spots: list of (string, int, int);
	shut: list of (int, int);
	for(pl := game->townplaces(g.run.seed); pl != nil; pl = tl pl){
		p := hd pl;
		spots = (p.name, (p.x + p.x2) / 2, (p.y + p.y2) / 2) :: spots;
		if(game->isperson(p))
			shut = (p.x, p.y) :: shut;
	}
	looks := array[Lore->PEOPLE] of int;
	stops := array[Lore->PEOPLE] of list of string;
	for(i := 0; i < Lore->PEOPLE; i++){
		looks[i] = who[i].look;
		stops[i] = who[i].stops;
	}
	street = folkmod->start(g.walk.rows, spots, shut, looks, stops,
		g.run.seed + big (game->restocks(g) * 7919), g.walk.x, g.walk.y);
	streetwalk = g.walk;
	(wasx, wasy) = (g.walk.x, g.walk.y);
	beatat = animms + Folk->BEAT;
	return street;
}

# Somebody lost on this floor, if there is anybody: they wander until the party
# comes on them, and what they want is asked then.
astray: ref Folk->Street;
astraywalk: ref Explore->Walk;
astraywho: string;
metat := 0;		# when what they want is asked; 0 for not yet met
metbehind := 0;
JUMPS: con 1100;	# ms they are left to jump in
TURNS: con 450;		# and to turn round in

astrayof(g: ref Game->State): ref Folk->Street
{
	if(g == nil || g.run == nil || g.walk == nil || g.walk.f == nil || folkmod == nil || eventmod == nil || lore == nil)
		return nil;
	f := g.walk.f;
	if(astraywalk == g.walk)
		return astray;
	astraywalk = g.walk;
	astray = nil;
	astraywho = "";
	metat = 0;
	if(f.id == "town" || f.outdoor || f.depth < 1 || len f.levels > 1 || game->resident(g) != nil)
		return nil;
	n := eventmod->astray(g, lore->known(chronicle(g), g.run, pubmod->loaddeeds(savepath)));
	if(n == nil)
		return nil;
	astray = folkmod->lost(g.walk.rows, nil, n.look, g.run.seed + big (f.depth * 7919), g.walk.x, g.walk.y);
	if(astray == nil)
		return nil;
	astraywho = n.id;
	beatat = animms + Folk->BEAT;
	(wasx, wasy) = (g.walk.x, g.walk.y);
	return astray;
}

# What is in the shadows on this floor's walls, if anything is.
shadow: ref Folk->Haunt;
shadowwalk: ref Explore->Walk;
wallsays: string;	# what is seen on the wall once it is beaten, for the next step

shadowof(g: ref Game->State): ref Folk->Haunt
{
	if(g == nil || g.walk == nil || folkmod == nil)
		return nil;
	if(shadowwalk != g.walk){
		shadowwalk = g.walk;
		shadow = nil;
		seed := game->haunted(g);
		if(seed != big 0)
			shadow = folkmod->haunt(g.walk.rows, nil, seed, g.walk.x, g.walk.y);
	}
	return shadow;
}

# The party has taken a step, and it another.  Whether it has come off the wall.
stalked(g: ref Game->State): int
{
	h := shadowof(g);
	if(h == nil || says != nil || mode != EXPLORE)
		return 0;
	case folkmod->stalk(h, g.walk.rows, nil, game->haunted(g), g.walk.x, g.walk.y, g.walk.facing) {
	Folk->WENT =>
		mapdirty = 1;
	Folk->COMES =>
		# They all turn to look.
		g.walk.facing = (h.dir + 2) % 4;
		mapdirty = 1;
		say("Your shadows are on the wall, and there is one too many.");
		foes = ref Explore->Step(Explore->ENCOUNTER, 0, 1, "passenger", "dark-passenger");
		return 1;
	}
	return 0;
}

# It is beaten.  Whose shadow it was, from the chronicle.
unshadowed(g: ref Game->State)
{
	shadow = nil;
	facts := lore->known(chronicle(g), g.run, nil);
	for(l := facts; l != nil; l = tl l)
		if((hd l).verb == "casts")
			wallsays = "There is nothing on the floor where it fell.  On the wall is the outline of somebody " +
				"with a seal-tool in their hand.  " + (hd l).who + " is said to have carried one like it.  " +
				"It turns its head, as if somebody had called from the other side, and then it is only a wall.";
}

# The party is beside them: they jump, or turn round, and then ask.  Whether
# anything is to be drawn.
comeon(g: ref Game->State): int
{
	st := astrayof(g);
	if(st == nil || astraywho == "" || mode != EXPLORE || says != nil)
		return 0;
	if(metat == 0){
		if(folkmod->near(st, g.walk.x, g.walk.y, 0, 0) < 0)
			return 0;
		w := st.who[0];
		metbehind = folkmod->behind(w, g.walk.x, g.walk.y);
		folkmod->meet(w, g.walk.x, g.walk.y, metbehind);
		metat = animms + TURNS;
		if(metbehind)
			metat = animms + JUMPS;
		beatat = metat + Folk->BEAT;
		return 1;
	}
	if(animms < metat)
		return 0;
	metat = 0;
	who := astraywho;
	astraywho = "";		# they ask the once
	ch := chronicle(g);
	h := eventmod->met(g, ch, lore->known(ch, g.run, pubmod->loaddeeds(savepath)), who, metbehind);
	if(h != nil)
		show(h);
	return 1;
}

# A tenth of a second of the street: whether anyone in it has moved.
tickstreet(g: ref Game->State): int
{
	if(mode != EXPLORE || animms < beatat)
		return 0;
	st := streetof(g);
	if(st == nil)
		st = astrayof(g);
	if(st == nil)
		return 0;
	beatat = animms + Folk->BEAT;
	return folkmod->beat(st, g.walk.x, g.walk.y);
}

# The party has moved in the street: whoever it walked into changes places
# with it.
wasx, wasy: int;

passby(g: ref Game->State)
{
	st := streetof(g);
	if(st == nil)
		st = astrayof(g);
	if(st == nil)
		return;
	folkmod->giveway(st, g.walk.x, g.walk.y, wasx, wasy);
	(wasx, wasy) = (g.walk.x, g.walk.y);
}

# What the party has done, for the town to hear of.
befell(g: ref Game->State, verb, who, what, place: string)
{
	if(lore == nil || g == nil || g.run == nil)
		return;
	day := game->restocks(g);
	if(g.walk != nil && g.walk.f.id != "town")
		day++;		# news when they are next in town
	if(place != "")
		place = history->midplace(history->placename(place));
	lore->add(g.run, day, verb, who, what, place);
}

# Whichever of the people, in town or below it, has this name in the rumours: what they
# have to say to the party.
townword(g: ref Game->State, id: string): ref Rumor->Record
{
	who := folk(g);
	for(i := 0; i < len who; i++){
		if(lore->id(who[i]) != id)
			continue;
		facts := lore->known(chronicle(g), g.run, pubmod->loaddeeds(savepath));
		for(fl := floorfacts(g); fl != nil; fl = tl fl)
			facts = hd fl :: facts;
		(topic, text, truth) := lore->talk(cat, chronicle(g), g.run,
			facts, who, i, game->restocks(g));
		if(text == "")
			return nil;
		if(topic != "")
			g.run.rumors = (ref Save->Rumor(id, topic, text, FEATURE, truth)) :: g.run.rumors;
		return ref Rumor->Record(id, topic, text, FEATURE, truth);
	}
	return nil;
}

showtownline(g: ref Game->State)
{
	ch := chronicle(g);
	if(ch != nil)
		logmsg(history->townline(ch));
}

baghas(g: ref Game->State, id: string): int
{
	if(g == nil || g.run == nil)
		return 0;
	for(l := g.run.bag; l != nil; l = tl l){
		(it, n) := hd l;
		if(it == id && n > 0)
			return 1;
	}
	return 0;
}

marked(g: ref Game->State, who, topic: string): int
{
	if(g == nil || g.run == nil)
		return 0;
	for(l := g.run.rumors; l != nil; l = tl l){
		r := hd l;
		if(r.npcid == who && r.topic == topic)
			return 1;
	}
	return 0;
}

mark(g: ref Game->State, who, topic: string)
{
	g.run.rumors = (ref Save->Rumor(who, topic, "",
		FEATURE, 1)) :: g.run.rumors;
}

toldprefix(g: ref Game->State, npcid, prefix: string): int
{
	if(g == nil || g.run == nil)
		return 0;
	n := 0;
	for(l := g.run.rumors; l != nil; l = tl l){
		r := hd l;
		if(r.npcid == npcid && len r.topic > len prefix &&
			r.topic[0:len prefix] == prefix)
			n++;
	}
	return n;
}

# Town NPCs have jobs.  Returns (text, topic, truth); empty text
# means this NPC has no purpose answer right now and normal talk
# takes over.  Purpose answers are work, not gossip.
npcpurpose(g: ref Game->State, npc: ref Data->NPC): (string, string, int)
{
	if(g == nil || g.run == nil || npc == nil || cat == nil ||
		history == nil)
		return ("", "", 1);
	ch := chronicle(g);
	if(ch == nil)
		return ("", "", 1);
	case npc.id {
	"threshold-keeper" =>
		# He rewards a returned relic, then tells the
		# chronicle in written order.
		for(l := ch.relics; l != nil; l = tl l){
			r := hd l;
			if(len r.itemid > 0 && baghas(g, r.itemid) &&
				marked(g, "relic", r.name) &&
				!marked(g, "turnin", r.name)){
				mark(g, "turnin", r.name);
				befell(g, "gave", partylead(g), r.name, "");
				reward := 40;
				it := data->finditem(cat, r.itemid);
				if(it != nil)
					reward += it.price / 2;
				g.run.gold += reward;
				return ("You brought back " + history->called(r.name) +
					".  It was " + r.sealer +
					"'s, lost in " + history->midplace(r.place) +
					".  Take this reward, and our thanks.",
					"turnin:" + r.name, 1);
			}
		}
		# Then his talk is work: the next seal relic
		# still out, named with the floor it sleeps on
		# and what bringing it back pays.  The chronicle
		# is for shrines; as small talk it meant
		# nothing, and every line starts near year 40.
		for(ll := ch.relics; ll != nil; ll = tl ll){
			rr := hd ll;
			if(len rr.itemid > 0 &&
				!marked(g, "relic", rr.name) &&
				!rumortold(g, npc.id, "relic:" + rr.name))
				return ("Down there still: " + history->called(rr.name) + ", in " +
					history->midplace(rr.place) + ".  Bring it back to me " +
					"and I will pay 40 gold and half " +
					"its price.", "relic:" + rr.name, 1);
		}
		if(!rumortold(g, npc.id, "purpose:gate"))
			return ("The gate north of the square is the " +
				"way out.  Rest at the inn east of here " +
				"before you go, and bring me any seal " +
				"relic you claim.", "purpose:gate", 1);
	"town-guard" =>
		# The watch trains the party for gold.
		if(g.run.gold >= 15){
			g.run.gold -= 15;
			for(i := 0; i < len g.run.party; i++){
				m := g.run.party[i];
				if(m != nil && m.c != nil)
					rules->gainxp(m.c, 30);
			}
			return ("The watch drills your party in the yard" +
				" until the light fails.  Fifteen gold," +
				" well spent.", "purpose:training", 1);
		}
		return ("Training with the watch costs 15 gold.  Come" +
			" back with coin and we will drill the party.",
			"purpose:training", 1);
	"town-merchant" =>
		# He buys relics over the odds.
		for(l := ch.relics; l != nil; l = tl l){
			r := hd l;
			if(len r.itemid > 0 && baghas(g, r.itemid) &&
				marked(g, "relic", r.name) &&
				!marked(g, "sold", r.name)){
				if(game->sell(g, r.itemid) == nil){
					mark(g, "sold", r.name);
					befell(g, "sold", partylead(g), r.name, "");
					g.run.gold += 25;
					return (npc.name + " turns the " +
						r.name + " over twice.  '" +
						r.affix + " work, and " +
						r.sealer + "'s own.  I pay" +
						" over the odds for such" +
						" pieces.'", "sold:" + r.name, 1);
				}
			}
		}
	"town-villager" =>
		# Her talk is town knowledge, each piece once:
		# the inn, the shops, and who pays for what.
		n := toldprefix(g, npc.id, "purpose:");
		if(n == 0)
			return ("That's the inn, right by me.  A bed " +
				"costs 8 gold and puts the whole party " +
				"right: health, magic, and nerve, with " +
				"every curse lifted.", "purpose:inn", 1);
		if(n == 1)
			return ("The shops are all round the square: " +
				"Threshold Goods, the Smithy and the " +
				"Relief Stall.  Bramwell, by the goods " +
				"shop, pays over the odds for a " +
				"claimed seal relic.", "purpose:shops", 1);
		if(n == 2)
			return ("The keeper in the square pays 40 " +
				"gold and half the price for a returned " +
				"seal relic.  Watchman Vance at the " +
				"north gate will drill the party for " +
				"15 gold.", "purpose:folk", 1);
	}
	return ("", "", 1);
}

# Test-only: the id of the NPC a talk here would speak to.
townNpcAtTest(g: ref Game->State): string
{
	npc := picknpc(g);
	if(npc == nil)
		return "";
	return npc.id;
}

# Test-only: run one town NPC's purpose directly.
purposeTest(g: ref Game->State, npcid: string): string
{
	if(g == nil || cat == nil)
		return "";
	for(l := cat.npcs; l != nil; l = tl l)
		if((hd l).id == npcid){
			(text, xtopic, xtruth) := npcpurpose(g, hd l);
			xtopic = xtopic;
			xtruth = xtruth;
			return text;
		}
	return "";
}

# How many of a floor's notices come before the one at a cell.
noticesbefore(w: ref Explore->Walk, index: int): int
{
	n := 0;
	for(y := 0; y < len w.rows; y++)
		for(x := 0; x < len w.rows[y] && y * w.f.width + x < index; x++)
			if(w.rows[y][x] == 'N')
				n++;
	return n;
}

# A shrine is an artifact of the chronicle: it tells one untold
# gospel, preferring one set on this floor.
shrinegospel(g: ref Game->State): string
{
	if(g == nil || g.run == nil || g.walk == nil || cat == nil ||
		history == nil)
		return "";
	ch := chronicle(g);
	if(ch == nil)
		return "";
	best := "";
	besttopic := "";
	anytext := "";
	anytopic := "";
	for(l := ch.sealers; l != nil; l = tl l){
		w := hd l;
		for(l2 := w.gospels; l2 != nil; l2 = tl l2){
			gp := hd l2;
			topic := "gospel:" + w.name + ":" + string gp.seq;
			if(rumortold(g, "shrine", gp.text))
				continue;
			told := 0;
			for(l3 := g.run.rumors; l3 != nil; l3 = tl l3)
				if((hd l3).topic == topic)
					told = 1;
			if(told)
				continue;
			if(len anytext == 0){
				anytext = gp.text;
				anytopic = topic;
			}
			if(gp.place == g.walk.f.name){
				best = gp.text;
				besttopic = topic;
			}
		}
	}
	text := best;
	topic := besttopic;
	if(len text == 0){
		text = anytext;
		topic = anytopic;
	}
	if(len text == 0)
		return "";
	g.run.rumors = (ref Save->Rumor("shrine", topic, text,
		FEATURE, 1)) :: g.run.rumors;
	return text;
}

# A chest on a relic's floor holds the relic itself, once.
claimrelic(g: ref Game->State)
{
	if(g == nil || g.run == nil || g.walk == nil || cat == nil ||
		history == nil)
		return;
	ch := chronicle(g);
	if(ch == nil)
		return;
	for(l := ch.relics; l != nil; l = tl l){
		r := hd l;
		if(r.site == g.walk.f.id && len r.itemid > 0 &&
			!marked(g, "relic", r.name)){
			if(game->chest(g, r.itemid) == nil){
				mark(g, "relic", r.name);
				befell(g, "took", partylead(g), r.name, r.place);
				say("RELIC RECOVERED: " + r.name + " (" +
					r.affix + "), set in the seal by " + r.sealer +
					" in " + r.place + ".");
			}
		}
	}
}

makerumor(g: ref Game->State): ref Rumor->Record
{
	if(g == nil || g.run == nil || g.walk == nil || cat == nil ||
		rumor == nil)
		return nil;
	npc := picknpc(g);
	if(npc == nil)
		return nil;
	if(len npc.id > 5 && npc.id[0:5] == "folk:" || g.walk.f.id != "town")
		return townword(g, npc.id);
	# The watch has the party's news from the gate, and says so before it drills.
	if(npc.id == "town-guard"){
		w := townword(g, npc.id);
		if(w != nil && w.topic != "")
			return w;
	}
	# Town NPCs have jobs, and a purpose answer is work, not
	# gossip: it does not spend the two-rumor allowance.
	(ptext, ptopic, ptruth) := npcpurpose(g, npc);
	if(len ptext > 0){
		pt := ref Rumor->Topic(FEATURE, ptopic, ptopic, "");
		prec := rumor->record(npc.id, pt, ptruth, ptext);
		g.run.rumors = (ref Save->Rumor(prec.npcid, prec.topic,
			prec.text, prec.kind, prec.truth)) :: g.run.rumors;
		return prec;
	}
	# Each NPC knows at most two rumors, and never repeats a topic:
	# after two tellings they have nothing more to say.
	# Those of the town go on to what they have heard of the party.
	if(rumorcount(g, npc.id) >= 2){
		r := townword(g, npc.id);
		if(r != nil)
			return r;
	}
	if(rumorcount(g, npc.id) >= 2)
		return ref Rumor->Record(npc.id, "",
			"I have told you all I know.  Ask another soul here.",
			-1, 0);
	# In town, a first telling is a hook from the town chronicle:
	# a lost relic and the floor it sleeps on.
	if(rumorcount(g, npc.id) == 0){
		ch := chronicle(g);
		if(ch != nil){
			(ltopic, ltext) := history->lead(ch, g.rng);
			if(len ltext > 0 && len ltopic > 6){
				lt := ref Rumor->Topic(ITEM, ltopic, ltopic[6:], "");
				lrec := rumor->record(npc.id, lt, 1, ltext);
				g.run.rumors = (ref Save->Rumor(lrec.npcid,
					lrec.topic, lrec.text, lrec.kind,
					lrec.truth)) :: g.run.rumors;
				return lrec;
			}
		}
	}
	(t, truth) := rumor->choose(cat, g.walk, g.rng);
	tries := 0;
	# A claimed holder is yesterday's news: its item is
	# never rumored again on this floor.
	while(t != nil && (rumortold(g, npc.id, t.name) ||
			(t.kind == Rumor->ITEM &&
			marked(g, "holder", "holder:" + g.walk.f.id))) &&
			tries < 8){
		(t, truth) = rumor->choose(cat, g.walk, g.rng);
		tries++;
	}
	if(t == nil)
		return nil;
	# Rumors are phrased by the procgen templates and the
	# chronicle.  There is no language model in the loop.
	text := rumor->fallback(cat, t, truth);
	rec := rumor->record(npc.id, t, truth, text);
	g.run.rumors = (ref Save->Rumor(rec.npcid, rec.topic, rec.text,
		rec.kind, rec.truth)) :: g.run.rumors;
	return rec;
}

startrumor(g: ref Game->State)
{
	rec := makerumor(g);
	if(rec == nil){
		if(g != nil && g.walk != nil && g.walk.f.id == "town")
			logmsg("No one is close enough to talk to.");
		else
			logmsg("no one here");
		return;
	}
	npc := picknpc(g);
	name := "stranger";
	if(npc != nil)
		name = npc.name;
	if(dialogmod == nil)
		dialogmod = load Dialog Dialog->PATH;
	if(dialogmod == nil){
		logmsg("dialog module missing");
		return;
	}
	logmsg(name + ": " + rec.text);
	dlg = dialogmod->single(name+": "+rec.text);
	dlgpage = 0;
	pushscreen(DIALOG);
}

inspectat(g: ref Game->State)
{
	if(g == nil || g.walk == nil)
		return;
	# First check for secret doors ('D') around the party!
	st := game->search(g);
	if(st != nil && st.kind == Explore->SECRET){
		f := lore->hiddenat(chronicle(g), g.walk.f.name);
		if(f != nil){
			say("The wall sinks into the floor.  Behind it is a small room, shut up since " +
				f.who + "'s day: " + f.what + ".");
			befell(g, "found", f.who, f.what, f.place);
		}else
			say("The wall sinks into the floor.  Behind it is a small room that somebody shut up on purpose.");
		lastnotice = "SECRET DOOR OPENED!";
		mapdirty = 1;
		playsfx("secret", g);
		return;
	}
	y := g.walk.y;
	x := g.walk.x;
	# Portals are entered on purpose: Inspect while standing
	# in the frame.  The pens' door asks nothing; the vortex asks before it drops you.
	if(y >= 0 && y < len g.walk.rows && x >= 0 &&
		x < len g.walk.rows[y] && exploremod != nil){
		ast := exploremod->activate(g.walk);
		if(ast != nil && ast.kind == Explore->EXIT){
			handlestep(g, ast);
			return;
		}
		if(ast != nil && ast.kind == Explore->CLIMB){
			handlestep(g, ast);
			return;
		}
		if(ast != nil && ast.kind == Explore->DEEPPORTAL){
			askconfirm("The portal shows a deeper dark.  " +
				"Drop two floors?", CA_DEEPDROP);
			return;
		}
	}
	# Someone the prompt offers a talk with, even from a shop's step.
	seefolk(g);
	if(uimod != nil){
		(verb, nil, nil) := uimod->contextInfo(g.walk);
		if(verb == "TALK"){
			startrumor(g);
			return;
		}
	}
	if(y >= 0 && y < len g.walk.rows && x >= 0 &&
		x < len g.walk.rows[y] && g.walk.rows[y][x] == '>' &&
		g.walk.f.id != "town"){
		# Inspect on the stair tile itself offers the descent, so
		# the portal also works when the player taps Inspect
		# instead of stepping forward onto it.
		left := 0;
		if(exploremod != nil)
			left = exploremod->leversleft(g.walk);
		if(left > 0){
			say("The way down is sealed. " + string left +
				" rune-lever(s) still sleep.");
			lastnotice = "SEALED - FIND THE LEVERS";
		}else
			askconfirm("The stair breathes cold air.  Descend?",
				CA_DESCEND);
		return;
	}
	if(y >= 0 && y < len g.walk.rows && x >= 0 &&
		x < len g.walk.rows[y] &&
		(g.walk.rows[y][x] == 'S' || g.walk.rows[y][x] == 'W' || g.walk.rows[y][x] == 'I' ||
		 (g.walk.rows[y][x] == 'A' && g.walk.f.id == "town"))){
		# A shop door (town or dungeon stall): walk into the
		# room; at the counter inside, open its shelf.
		shopdoor(g);
		return;
	}else if(g.walk.f.id == "town"){
		if(y >= 0 && y < len g.walk.rows && x >= 0 && x < len g.walk.rows[y]){
			tc := g.walk.rows[y][x];
			if(tc == 'R'){
				opencounter(g, "inn");
				return;
			}
		}
		# Facing the board, E reads it, as the button beside it says.
		if(uimod != nil){
			(verb, nil, nil) := uimod->contextInfo(g.walk);
			if(verb == "READ"){
				handlestep(g, game->movefwd(g));
				return;
			}
		}
		startrumor(g);
	}else
		logmsg("You search the walls, finding nothing hidden.");
}

rumorTest(g: ref Game->State): int
{
	if(g == nil || cat == nil || rumor == nil)
		return 0;
	g.run.rumors = nil;
	rec := makerumor(g);
	if(rec == nil || len rec.text == 0){
			return 0;
	}
	if(g.run.rumors == nil){
			return 0;
	}
	# A turn-in talk also files a mark record, so count from here.
	n1 := len g.run.rumors;
	rec2 := makerumor(g);
	if(rec2 == nil || len g.run.rumors != n1 + 1)
		return 0;
	if(rec2.text == rec.text)
		return 0;
	rec3 := makerumor(g);
	if(rec3 == nil || len rec3.text == 0)
		return 0;
	# The standing invariant: no NPC ever repeats a topic.
	# (Floor NPCs stop at two rumors; the town keeper's job is
	# to keep telling the chronicle in order.)
	for(rl := g.run.rumors; rl != nil; rl = tl rl)
		for(rl2 := tl rl; rl2 != nil; rl2 = tl rl2){
			a := hd rl;
			b := hd rl2;
			if(a.npcid == b.npcid && len a.topic > 0 &&
				a.topic == b.topic)
				return 0;
		}
	return 1;
}

# Test-only: run the real entrance talk path.  "" means no 9P address.
talkTest(g: ref Game->State): int
{
	if(g == nil || g.walk == nil || g.run == nil)
		return 0;
	before := len g.run.rumors;
	mode = EXPLORE;
	screens = nil;
	inspectat(g);
	if(len g.run.rumors > before && mode == DIALOG)
		return 1;
	return 0;
}

# Test-only: talk in town as the player does, pressing E where the
# party stands, with no 9P address.  1 when someone answered.
townTalkTest(g: ref Game->State): int
{
	if(g == nil || g.walk == nil || g.run == nil)
		return 0;
	before := len g.run.rumors;
	mode = EXPLORE;
	screens = nil;
	inspectat(g);
	if(len g.run.rumors > before && mode == DIALOG)
		return 1;
	return 0;
}

# Test-only: the steps a walk in town can give (a plain step, and the
# meeting the town used to roll): 1 if either opened a talk.
stepTestTalks(g: ref Game->State): int
{
	if(g == nil || g.walk == nil)
		return 0;
	mode = EXPLORE;
	screens = nil;
	handlestep(g, ref Explore->Step(Explore->MOVED, 0, 1, "", ""));
	if(mode == DIALOG)
		return 1;
	handlestep(g, ref Explore->Step(Explore->ENCOUNTER, 0, 1, "", "townsfolk"));
	if(mode == DIALOG)
		return 1;
	return 0;
}

# Test-only: the dialog text produced by one entrance talk, or "".
talkText(g: ref Game->State): string
{
	if(g == nil || g.walk == nil || g.run == nil)
		return "";
	mode = EXPLORE;
	screens = nil;
	dlg = nil;
	inspectat(g);
	if(mode != DIALOG || dlg == nil || dialogmod == nil)
		return "";
	return dialogmod->text(dlg);
}

modecode(): int
{
	case mode {
	EXPLORE =>	return 1;
	TITLE =>	return 2;
	CREATE =>	return 3;
	DIALOG =>	return 4;
	MENU =>	return 5;
	CONFIRM =>	return 6;
	}
	return 0;
}

titleTap(g: ref Game->State, x, y, w, h: int)
{
	l := uimod->titleLayout(w, h);
	row := -1;
	for(i := 0; i < len l.rows; i++)
		if(inside(l.rows[i], x, y))
			row = i;
	case row {
	0 =>
		initcreate();
		mode = CREATE;
		screens = nil;
	1 =>
		# A party that fell is not gone on with: the last save is.
		if(g != nil && wiped(g)){
			(old, e) := game->loadrun(cat, savepath);
			if(old == nil)
				logmsg("no save to reload: " + e);
			else
				nextgame = old;
			g = old;
		}
		if(g != nil){
			if(atgate(g))
				gototown(g);
			else{
				mode = EXPLORE;
				screens = nil;
			}
		}else
			logmsg("no save");
	2 =>
		showabout();
	}
}

# Another run is taken up: what was picked out of the last one, whose party
# and bag were its own, is let go.
adopt(): ref Game->State
{
	g := nextgame;
	nextgame = nil;
	forget();
	partysel = 0;
	bagsel = 0;
	bagoff = 0;
	techid = "";
	techcaster = -1;
	return g;
}

wiped(g: ref Game->State): int
{
	if(g.run == nil)
		return 1;
	for(i := 0; i < len g.run.party; i++)
		if(g.run.party[i] != nil && g.run.party[i].c != nil &&
			g.run.party[i].c.hp > 0)
			return 0;
	return 1;
}

atgate(g: ref Game->State): int
{
	if(g == nil || g.walk == nil)
		return 0;
	y := g.walk.y;
	x := g.walk.x;
	if(y < 0 || y >= len g.walk.rows || x < 0 ||
		x >= len g.walk.rows[y])
		return 0;
	return g.walk.rows[y][x] == 'H';
}

# A tap on a turn button.  It turns the party at once; a second tap of the
# same button within DOUBLETAP takes that turn back and steps the party
# sideways that way instead.
DOUBLETAP: con 350;
padturned, padturnms: int;	# the last tap's turn (-1, 1; 0 none) and when

padturn(g: ref Game->State, d, now: int)
{
	if(padturned == d && now - padturnms >= 0 && now - padturnms <= DOUBLETAP){
		padturned = 0;
		game->turn(g, -d);
		handlestep(g, game->strafe(g, d));
		return;
	}
	padturned = d;
	padturnms = now;
	game->turn(g, d);
}

padTurnTest(g: ref Game->State, d, now: int)
{
	mode = EXPLORE;
	padturn(g, d, now);
}

showabout()
{
	if(dialogmod == nil)
		dialogmod = load Dialog Dialog->PATH;
	if(dialogmod == nil){
		logmsg("dialog module missing");
		return;
	}
	(r, e) := dialogmod->loadtext(aboutsrc, "about");
	if(r == nil){
		logmsg("about: "+e);
		return;
	}
	dlg = r;
	dlgpage = 0;
	pushscreen(DIALOG);
}

menuTap(g: ref Game->State, x, y, w, h: int)
{
	if(g == nil)
		return;
	l := uimod->menuLayout(w, h);
	row := uimod->menuAction(l, x, y);
	case row {
	Ui->M_SAVE =>
		askconfirm("Save the current run?", CA_SAVE);
	Ui->M_LOAD =>
		askconfirm("Load the last save?  Unsaved progress will be lost.",
			CA_LOAD);
	Ui->M_NEW =>
		if(g != nil){
			(sg, e) := game->menu(g, "save", savepath);
			if(e != nil){
				logmsg(e);
				return;
			}
		}
		initcreate();
		mode = CREATE;
		screens = nil;
	Ui->M_QUIT =>
		if(g != nil){
			(sg, e) := game->menu(g, "save", savepath);
			if(e != nil){
				logmsg(e);
				return;
			}
		}
		quitting = 1;
	}
}

askconfirm(prompt: string, action: int)
{
	confirmPrompt = prompt;
	confirmAction = action;
	pushscreen(CONFIRM);
}

# Whether a small event is asking the party something: over the view, with
# its yes and no at the foot, where other questions have a page of their own.
asking(g: ref Game->State): int
{
	return mode == CONFIRM && confirmAction == CA_EVENT && g != nil && g.walk != nil;
}

asklayout(g: ref Game->State, w, h: int): ref Screen->ConfirmLayout
{
	l := screenmod->confirmLayout(w, h);
	if(!asking(g))
		return l;
	v := uimod->exploreLayout(w, h, g.walk.f.width, g.walk.f.height).view;
	bw := (v.w - 38) / 2;
	l.yes.x = v.x + 14;
	l.no.x = l.yes.x + bw + 10;
	l.yes.y = l.no.y = v.y + v.h - 54;
	l.yes.w = l.no.w = bw;
	return l;
}

confirmTap(g: ref Game->State, x, y, w, h: int)
{
	l := asklayout(g, w, h);
	r := screenmod->tapConfirm(l, x, y);
	if(r < 0)
		return;
	if(r == 0){
		popscreen();
		if(confirmAction == CA_EVENT)
			answer(g, 0);
		if(confirmAction == CA_QUEST && offer != nil){
			offer = tl offer;
			nextoffer(g);
		}
		return;
	}
	case confirmAction {
	CA_EVENT =>
		popscreen();
		answer(g, 1);
	CA_QUEST =>
		popscreen();
		if(offer != nil){
			q := hd offer;
			offer = tl offer;
			game->takequest(g, q);
			logmsg("TAKEN: " + jobline(q));
			playsfx("notice", g);
			nextoffer(g);
		}
	CA_SAVE =>
		(sg, e) := game->menu(g, "save", savepath);
		if(e != nil){
			logmsg(e);
			return;
		}
		logmsg("SAVED");
		mode = EXPLORE;
		screens = nil;
	CA_LOAD =>
		(ng, e) := game->menu(g, "load", savepath);
		if(e != nil){
			logmsg(e);
			return;
		}
		logmsg("LOADED");
		nextgame = ng;
		mode = EXPLORE;
		screens = nil;
	CA_DESCEND =>
		e := game->descend(g);
		if(e != nil){
			logmsg(e);
			popscreen();
			return;
		}
		e = game->save(g, savepath);
		if(e != nil)
			logmsg("autosave: "+e);
		logmsg("descended to "+g.walk.f.name);
		tellmaze(g);
		telljobs(g);
		mode = EXPLORE;
		screens = nil;
	CA_CLIMB =>
		(upid, nil) := game->upto(g);
		e := game->climb(g);
		if(e != nil){
			logmsg(e);
			popscreen();
			return;
		}
		e = game->save(g, savepath);
		if(e != nil)
			logmsg("autosave: "+e);
		playsfx("climb", g);
		if(upid == "")
			say("The stair comes out into daylight.  The forest closes behind you.");
		else{
			logmsg("climbed to "+g.walk.f.name);
			tellmaze(g);
		}
		mode = EXPLORE;
		screens = nil;
	CA_DEEPDROP =>
		e := game->deepdrop(g);
		if(e != nil){
			logmsg(e);
			popscreen();
			return;
		}
		e = game->save(g, savepath);
		if(e != nil)
			logmsg("autosave: "+e);
		logmsg("the deep portal drops you to "+g.walk.f.name);
		tellmaze(g);
		telljobs(g);
		mode = EXPLORE;
		screens = nil;
	}
}

confirmTapTest(g: ref Game->State, w, h, choice: int): int
{
	mode = CONFIRM;
	l := screenmod->confirmLayout(w, h);
	r := l.no;
	if(choice == 1)
		r = l.yes;
	tap(g, ref Input->Event(Input->TAP, r.x+2, r.y+2, 0, 0, 0, 0, ""),
		w, h);
	if(nextgame != nil)
		return 8;
	return modecode();
}

titleTapTest(g: ref Game->State, w, h, row: int): int
{
	mode = TITLE;
	screens = nil;
	quitting = 0;
	l := uimod->titleLayout(w, h);
	if(row < 0 || row >= len l.rows)
		return 0;
	r := l.rows[row];
	tap(g, ref Input->Event(Input->TAP, r.x+2, r.y+2, 0, 0, 0, 0, ""),
		w, h);
	return modecode();
}

menuTapTest(g: ref Game->State, dir: string, w, h, row: int): int
{
	if(g == nil || uimod == nil)
		return 0;
	savepath = dir;
	mode = MENU;
	screens = EXPLORE :: nil;
	quitting = 0;
	nextgame = nil;
	l := uimod->menuLayout(w, h);
	if(row < 0 || row >= len l.rows)
		return 0;
	r := l.rows[row];
	tap(g, ref Input->Event(Input->TAP, r.x+2, r.y+2, 0, 0, 0, 0, ""),
		w, h);
	if(quitting)
		return 7;
	if(nextgame != nil)
		return 8;
	return modecode();
}

pendingTest(): ref Game->State
{
	g := nextgame;
	nextgame = nil;
	return g;
}

stackTest(): int
{
	mode = EXPLORE;
	screens = nil;
	pushscreen(BAG);
	if(mode != BAG)
		return 0;
	pushscreen(LOG);
	if(mode != LOG)
		return 0;
	popscreen();
	if(mode != BAG)
		return 0;
	popscreen();
	if(mode != EXPLORE)
		return 0;
	return 1;
}

uiTest(w, h: int): int
{
	if(uimod == nil)
		uimod = load Ui Ui->PATH;
	if(screenmod == nil)
		screenmod = load Screen Screen->PATH;
	if(icons == nil)
		icons = load Icons Icons->PATH;
	if(keepers == nil)
		keepers = load Keepers Keepers->PATH;
	if(pubmod == nil)
		pubmod = load Pub Pub->PATH;
	if(uimod == nil || screenmod == nil)
		return 0;
	if(uimod->exploreLayout(w, h, 11, 7) == nil)
		return 0;
	bl := screenmod->bagLayout(w, h, 4, 0);
	if(bl == nil || bl.use.w <= 0)
		return 0;
	a := screenmod->tapBag(bl, 4, 0, bl.use.x+2, bl.use.y+2);
	if(a == nil || a.kind != Screen->B_USE)
		return 0;
	lg := screenmod->logLayout(w, h, 3);
	if(lg == nil)
		return 0;
	if(screenmod->tapLog(lg, lg.rows[1].x+2, lg.rows[1].y+2) != 1)
		return 0;
	pl := screenmod->partyLayout(w, h, 3);
	if(pl == nil || screenmod->tapParty(pl, pl.tab[2].x+2, pl.tab[2].y+2) != 2)
		return 0;
	return 1;
}

battleTest(g: ref Game->State, w, h: int): int
{
	if(g == nil || g.battle == nil || g.flow == nil)
		return 0;
	if(bui == nil)
		bui = load BattleUI BattleUI->PATH;
	if(flowmod == nil)
		flowmod = load Flow Flow->PATH;
	if(bui == nil || flowmod == nil)
		return 0;
	settle(g);
	l := bui->layout(w, h, g.battle);
	if(l == nil)
		return 0;
	if(bui->tap(l, g, l.commands[0].x+2, l.commands[0].y+2) != 1)
		return 0;
	if(flowmod->modeof(g.flow) != Flow->TARGET)
		return 0;
	for(i := 0; i < len g.battle.units; i++){
		u := g.battle.units[i];
		if(u != nil && u.side == Battle->ENEMY && l.units[i].w > 0){
			bui->tap(l, g, l.units[i].x+2, l.units[i].y+2);
			return 1;
		}
	}
	return 0;
}

# A tenth of a second of a fight: whether the screen must be drawn again.
tickbattle(g: ref Game->State): int
{
	drawnow := 0;
	animms += 100;
	if(mode == BATTLE && g != nil && g.battle != nil){
		if(helduntil > 0 && animms >= helduntil){
			helduntil = 0;
			drawnow = 1;
		}
		if(!battleover && animms >= turnat &&
			flowmod->modeof(g.flow) == Flow->FOES){
			foeturn(g);
			drawnow = 1;
		}
	}
	if(mode == BATTLE && battleover && g != nil &&
		animms - overat >= OVERSHOW + throwms){
		showresults(g);
		drawnow = 1;
	}
	# A bar still falling is drawn as it falls.
	if(mode == BATTLE && bui != nil && g != nil && bui->settling(g.battle, animms))
		drawnow = 1;
	if(mode == RESULTS && telling() && animms - resultat >= TELLFIRST + resulttold * TELLEACH){
		tellnext();
		drawnow = 1;
	}
	return drawnow;
}

# What a won fight brought is told a line at a time, each with its sound.
TELLFIRST: con 500;
TELLEACH: con 250;

telling(): int
{
	return resulttold < listlenstr(resultlines);
}

tellnext()
{
	l := resultlines;
	for(i := 0; i < resulttold && l != nil; i++)
		l = tl l;
	resulttold++;
	if(l != nil)
		writeresultscene(tellsound(hd l));
}

# The sound a line of the results is told with.
tellsound(s: string): string
{
	n := len s;
	if(n > 9 && s[n-9:] == "LEVEL UP!")
		return "level";
	if(n > 4 && s[0:4] == "GOLD")
		return "gold";
	if(n > 5 && (s[0:5] == "FOUND" || s[0:4] == "LOOT"))
		return "loot";
	if(n > 3 && s[n-3:] == " XP")
		return "xp";
	return "line";
}

told(): list of string
{
	r: list of string;
	l := resultlines;
	for(i := 0; i < resulttold && l != nil; i++){
		r = appendstr(r, hd l);
		l = tl l;
	}
	return r;
}

# ---- soak: the game played by itself ------------------------------
# A seeded player taps anywhere on whatever screen is up, walks when it
# can, and lets time pass.  Every screen is drawn, and what must always
# hold is checked after every action.  The first thing wrong ends it, with
# the seed and the last actions, which find it again.

SOAKW: con 1333;
SOAKH: con 600;
STUCK: con 1500;	# actions with nothing changed

modename(m: int): string
{
	names := array[] of { "explore", "bag", "log", "battle", "dialog",
		"party", "create", "title", "menu", "confirm", "levelup",
		"runend", "town", "results", "message" };
	if(m >= 0 && m < len names)
		return names[m];
	return "mode " + string m;
}

# What is wrong with the game as it stands, or nil.
soakcheck(g: ref Game->State): string
{
	if(mode == TITLE || mode == CREATE || g == nil)
		return nil;
	if(g.run == nil)
		return "no run";
	if(g.run.gold < 0)
		return "gold " + string g.run.gold;
	alive := 0;
	for(i := 0; i < len g.run.party; i++){
		if(g.run.party[i] == nil || g.run.party[i].c == nil)
			return "no hero in place " + string i;
		c := g.run.party[i].c;
		if(c.hp > 0)
			alive++;
		if(c.hp < 0 || c.hp > rules->charmaxhp(c))
			return c.name + " hp " + string c.hp + " of " +
				string rules->charmaxhp(c);
		if(c.magic < 0 || c.magic > rules->charmaxmagic(c))
			return c.name + " magic " + string c.magic + " of " +
				string rules->charmaxmagic(c);
		if(c.psycho < 0 || c.psycho > rules->charmaxpsycho(c))
			return c.name + " psycho " + string c.psycho + " of " +
				string rules->charmaxpsycho(c);
		if(c.points < 0 || c.xp < 0 || c.level < 1)
			return c.name + " level, xp or points below what they can be";
	}
	if(mode == BATTLE && (g.battle == nil || g.flow == nil))
		return "a battle screen and no battle";
	if(mode == BATTLE)
		for(i = 0; i < len g.battle.units; i++)
			if(g.battle.units[i].c.hp < 0)
				return g.battle.units[i].c.name + " hp below nothing";
	if((mode == EXPLORE || mode == TOWN || mode == BAG || mode == PARTY) && alive == 0)
		return "everyone is down and the game goes on";
	if(mode == EXPLORE && (g.walk == nil || g.walk.x < 0 || g.walk.y < 0 ||
		g.walk.x >= g.walk.f.width || g.walk.y >= g.walk.f.height))
		return "the party is off the map";
	if(mode == MESSAGE && says == nil)
		return "a message screen and no message";
	return nil;
}

# All that a player could see change.
soaksig(g: ref Game->State): string
{
	s := modename(mode) + stripof(g) + " " + string bagsel + " " +
		string dlgpage + " " + string pickslot;
	if(mode != TITLE && mode != CREATE && g != nil && g.walk != nil)
		s += g.walk.f.id + " " + string g.walk.x + " " + string g.walk.y +
			" " + string g.walk.facing;
	if(mode == BATTLE && g != nil && g.battle != nil)
		s += " " + string g.battle.round + " " +
			string battlemod->current(g.battle);
	return s;
}

# A save read back must be the run that was saved.
soaksave(g: ref Game->State): string
{
	if((e := game->save(g, savepath)) != nil)
		return "save: " + e;
	(b, err) := game->loadrun(cat, savepath);
	if(b == nil)
		return "load: " + err;
	if(b.run.gold != g.run.gold)
		return "a save's gold came back changed";
	if(listlen(b.run.bag) != listlen(g.run.bag))
		return "a save's bag came back changed";
	if(len b.run.party != len g.run.party)
		return "a save's party came back changed";
	for(i := 0; i < len g.run.party; i++){
		c := g.run.party[i].c;
		d := b.run.party[i].c;
		if(c.name != d.name || c.level != d.level || c.xp != d.xp ||
			c.hp != d.hp || c.magic != d.magic || c.psycho != d.psycho ||
			c.weapon != d.weapon || c.armor != d.armor)
			return "a save's " + c.name + " came back changed";
	}
	return nil;
}

soakgoal := -1;	# the cell it is walking to, and on what floor
soakfloor := "";
soaktries := 0;

# Somewhere to walk to: the way on, half the time (the gate, the levers and
# the stair), or else twice in three what is not plain floor.
soakaim(w: ref Explore->Walk, r: ref Rng->State): int
{
	all, odd, on: list of int;
	na := no := 0;
	for(y := 0; y < len w.rows; y++)
		for(x := 0; x < len w.rows[y]; x++){
			c := w.rows[y][x];
			if(c == '#' || c == '~' || c == 'D' || c == 'O' || c == 'K' || c == 'o' ||
				exploremod->oneway(c) >= 0 || (c == '=' && exploremod->isshut(w, x, y)))
				continue;
			all = y * w.f.width + x :: all;
			na++;
			if(c != '.' && c != ' '){
				odd = hd all :: odd;
				no++;
				if((c == 'G' && w.f.id == "town") || c == '>' || c == 'L')
					on = hd all :: on;
			}
		}
	if(on != nil && rngmod->range(r, 2) == 0){
		all = on;
		na = 0;
		for(ol := on; ol != nil; ol = tl ol)
			na++;
	}else if(no > 0 && rngmod->range(r, 3) > 0){
		all = odd;
		na = no;
	}
	if(na == 0)
		return -1;
	for(k := rngmod->range(r, na); k > 0; k--)
		all = tl all;
	return hd all;
}

# The way to face for the next step to the goal, or -1 with no way there.
soakway(w: ref Explore->Walk, goal: int): int
{
	wide := w.f.width;
	n := wide * len w.rows;
	dist := array[n] of { * => -1 };
	q := array[n] of int;
	if(goal < 0 || goal >= n)
		return -1;
	dist[goal] = 0;
	q[0] = goal;
	here := w.y * wide + w.x;
	for(a := b := 0; a <= b && dist[here] < 0; a++){
		# the end of a ladder is come to from beside its other end
		at := q[a];
		(lx, ly) := exploremod->ladder(w.f, at % wide, at / wide);
		if(lx >= 0)
			at = ly * wide + lx;
		for(d := 0; d < 4; d++){
			(dx, dy) := exploremod->deltas(d);
			x := at % wide + dx;
			y := at / wide + dy;
			if(y < 0 || y >= len w.rows || x < 0 || x >= len w.rows[y] || x >= wide)
				continue;
			c := w.rows[y][x];
			i := y * wide + x;
			if(c == '#' || c == '~' || c == 'D' || c == 'O' || c == 'K' || c == '<' || dist[i] >= 0 ||
				exploremod->oneway(c) >= 0 || exploremod->ledge(w.rows[at / wide][at % wide], c, dy) || (c == '=' && exploremod->isshut(w, x, y)))
				continue;
			dist[i] = dist[q[a]] + 1;
			q[++b] = i;
		}
	}
	if(dist[here] <= 0)
		return -1;
	for(d := 0; d < 4; d++){
		(dx, dy) := exploremod->deltas(d);
		x := w.x + dx;
		y := w.y + dy;
		(lx, ly) := exploremod->ladder(w.f, x, y);
		if(lx >= 0)
			(x, y) = (lx, ly);
		if(y >= 0 && y < len w.rows && x >= 0 && x < wide &&
			dist[y * wide + x] == dist[here] - 1)
			return d;
	}
	return -1;
}

# Half the seeds play heroes who do not tire, and half of those meet foes
# a blow from falling, to see the deep floors.
soakbless(g: ref Game->State)
{
	if(int (chance % big 2) != 0 || g == nil || g.run == nil ||
		(mode != EXPLORE && mode != BATTLE) || battleover)
		return;
	if(int (chance % big 4) == 0 && mode == BATTLE && g.battle != nil)
		for(j := 0; j < len g.battle.units; j++){
			u := g.battle.units[j];
			if(u.side == Battle->ENEMY && u.c.hp > 1)
				u.c.hp = 1;
		}
	for(i := 0; i < len g.run.party; i++){
		c := g.run.party[i].c;
		if(c.hp <= 0 && mode == BATTLE)
			continue;
		c.hp = rules->charmaxhp(c);
		c.magic = rules->charmaxmagic(c);
		c.psycho = rules->charmaxpsycho(c);
	}
}

# One action of the player's: the run it leaves, and what it did.
soakact(g: ref Game->State, r: ref Rng->State): (ref Game->State, string)
{
	animms += 100;
	k := rngmod->range(r, 100);
	if(mode == MESSAGE){
		closesay(g);
		return (g, "read");
	}
	if(mode == BATTLE && (battleover || g.flow == nil ||
		flowmod->modeof(g.flow) == Flow->FOES || k < 10)){
		tickbattle(g);
		return (g, "wait");
	}
	if(mode == BATTLE && k < 50){
		# Strike, and then at whom.
		x := SOAKW * 9 / 100;
		y := SOAKH * 94 / 100;
		if(flowmod->modeof(g.flow) == Flow->TARGET){
			x = SOAKW * (45 + rngmod->range(r, 50)) / 100;
			y = SOAKH * (40 + rngmod->range(r, 30)) / 100;
		}
		tap(g, ref Input->Event(Input->TAP, x, y, x, y, 0, 0, ""), SOAKW, SOAKH);
		return (g, "strike " + string x + "," + string y);
	}
	if(mode == EXPLORE && k == 99){
		m := array[] of { BAG, BAG, PARTY, PARTY, LOG, MENU };
		pushscreen(m[rngmod->range(r, len m)]);
		return (g, "open " + modename(mode));
	}
	if(mode == LEVELUP && k < 8){
		levelDone(g);
		return (g, "done");
	}
	if(mode == EXPLORE && k < 92){
		if(soakfloor != g.walk.f.id || soakgoal < 0){
			soakfloor = g.walk.f.id;
			soakgoal = soakaim(g.walk, r);
			soaktries = 0;
		}
		if(++soaktries > 150)
			soakgoal = -1;		# something is in the way
		way := soakway(g.walk, soakgoal);
		if(way < 0){
			soakgoal = -1;
			inspectat(g);
			return (g, "inspect");
		}
		if(way != g.walk.facing){
			game->turn(g, 1);
			return (g, "turn");
		}
		handlestep(g, game->movefwd(g));
		return (g, "forward");
	}
	if(mode == EXPLORE && k < 96){
		if(k < 93){
			handlestep(g, game->movefwd(g));
			return (g, "forward");
		}
		if(k < 95){
			d := 1;
			if(k < 94)
				d = -1;
			game->turn(g, d);
			return (g, "turn " + string d);
		}
		inspectat(g);
		return (g, "inspect");
	}
	x := rngmod->range(r, SOAKW);
	y := rngmod->range(r, SOAKH);
	if(mode == CONFIRM && k < 25){
		yes := asklayout(g, SOAKW, SOAKH).yes;
		x = yes.x + yes.w/2;
		y = yes.y + yes.h/2;
	}else if((k >= 96 || (mode == TOWN && k >= 85)) && mode != BATTLE){
		# the corner that closes a screen
		x = SOAKW - 20;
		y = 20;
	}
	tap(g, ref Input->Event(Input->TAP, x, y, x, y, 0, 0, ""), SOAKW, SOAKH);
	if(nextgame != nil){
		g = adopt();
	}
	return (g, "tap " + string x + "," + string y);
}

soakmode()
{
	r := rngmod->new(chance);
	batch := draw9->new(SOAKW, SOAKH);
	null := sys->open("/dev/null", Sys->OWRITE);
	if(null == nil){
		sys->fprint(stderr, "soak: /dev/null: %r\n");
		return;
	}
	use3d = 1;
	scenefd = null;
	mode = TITLE;
	g: ref Game->State;
	seen := array[15] of { * => 0 };
	floors: list of string;
	last := array[16] of { * => "" };
	sig := "";
	same := 0;
	bad := "";
	n := 0;
	for(; n < soak && bad == nil; n++){
		was := mode;
		what := "";
		{
			(g, what) = soakact(g, r);
			risen(g);
			soakbless(g);
			bad = soakcheck(g);
			if(bad == nil)
				redraw(null, batch, g, SOAKW, SOAKH);
			if(bad == nil && n % 200 == 0 && mode == EXPLORE)
				bad = soaksave(g);
		}exception e {
		"*" =>
			bad = "broke: " + e;
		}
		last[n % len last] = modename(was) + ": " + what;
		seen[mode]++;
		if(mode == EXPLORE && g != nil && g.walk != nil){
			for(fl := floors; fl != nil && hd fl != g.walk.f.id; fl = tl fl)
				;
			if(fl == nil)
				floors = g.walk.f.id :: floors;
		}
		s := soaksig(g);
		same++;
		if(s != sig)
			same = 0;
		sig = s;
		if(bad == nil && same >= STUCK)
			bad = "stuck: nothing changed in " + string STUCK + " actions";
		quitting = 0;
	}
	if(bad != nil){
		sys->print("soak: seed %bd action %d, %s: %s\n", chance, n - 1,
			modename(mode), bad);
		for(i := n; i < n + len last; i++)
			if(last[i % len last] != "")
				sys->print("	%s\n", last[i % len last]);
		return;
	}
	out := "";
	for(i := 0; i < len seen; i++)
		if(seen[i] > 0)
			out += " " + modename(i) + "=" + string seen[i];
	fs := "";
	for(; floors != nil; floors = tl floors)
		fs += " " + hd floors;
	if(eventmod != nil && g != nil && g.run != nil)
		out += sys->sprint("; %d events in %d steps", eventmod->happened(g), int g.run.playtime);
	sys->print("soak: seed %bd ok, %d actions:%s; floors:%s\n", chance, n, out, fs);
}

run(g: ref Game->State)
{
	fd := sys->open("/dev/draw/new", Sys->OREAD);
	if(fd == nil){
		sys->fprint(stderr, "vaultfall: draw/new: %r\n");
		return;
	}
	buf := array[256] of byte;
	n := sys->read(fd, buf, len buf);
	if(n <= 0){
		sys->fprint(stderr, "vaultfall: draw geometry: %r\n");
		return;
	}
	(id, w, h, ok) := geometry(string buf[0:n]);
	if(!ok){
		sys->fprint(stderr, "vaultfall: bad draw geometry\n");
		return;
	}
	datafd := sys->open(sys->sprint("/dev/draw/%d/data", id), Sys->OWRITE);
	mouse := sys->open("/dev/mouse", Sys->OREAD);
	if(use3d)
		scenefd = sys->open(sys->sprint("/dev/draw/%d/scene", id),
			Sys->OWRITE);
	if(datafd == nil || mouse == nil){
		sys->fprint(stderr, "vaultfall: device: %r\n");
		return;
	}
	batch := draw9->new(w, h);
	redraw(datafd, batch, g, w, h);
	evc := chan of ref Input->Event;
	tick := chan of int;
	spawn readmouse(mouse, evc);
	spawn ticker(tick);
	for(; !quitting; ){
		drawnow := 0;
		alt {
		ev := <-evc =>
			if(ev.kind == Input->SCREEN){
				if(ev.w > 0 && ev.h > 0){
					w = ev.w;
					h = ev.h;
					batch = draw9->new(w, h);
				}
				drawnow = 1;
			}else if(mode == MESSAGE){
				# A held walking key must not skip what was found.
				if(ev.kind == Input->TAP || (ev.kind == Input->KEY &&
					(ev.key == "interact" || ev.key == "e" ||
					 ev.key == " " || ev.key == "enter" ||
					 ev.key == "back" || ev.key == "menu"))){
					closesay(g);
					drawnow = 1;
				}
			}else if(ev.kind == Input->KEY &&
				(ev.key == "back" || ev.key == "menu")){
				# Escape opens the pause menu while exploring and
				# closes the current screen everywhere else, matching
				# the "back / esc to close" hint.
				key := ev.key;
				if(key == "menu" && mode != EXPLORE &&
					mode != CREATE && mode != TITLE)
					key = "back";
				if(key == "back" && mode == CONFIRM && confirmAction == CA_EVENT){
					popscreen();
					answer(g, 0);
				}else if(key == "back" && mode == BATTLE){
					if(g.flow != nil &&
						flowmod->modeof(g.flow) != Flow->OVER)
						flowmod->cancel(g.flow);
					else
						finishbattle(g);
				}else if(key == "back" && mode == TOWN){
					# Closing the shop returns to the street; the
					# pause menu is where a run is abandoned.
					e := game->save(g, savepath);
					if(e != nil)
						logmsg("autosave: "+e);
					popscreen();
				}else if(key == "back" && mode == RESULTS){
				lastsave = nil;		# to the title, if lost
				dismissresults(g);
			}else if(key == "back" && mode == RUNEND){
					mode = TITLE;
					screens = nil;
				}else if(key == "back" && mode == LEVELUP)
					levelDone(g);
				else if(key == "back" && mode != EXPLORE &&
					mode != CREATE && mode != TITLE)
					popscreen();
				else if(key == "menu" && mode == EXPLORE)
					pushscreen(MENU);
				drawnow = 1;
			}else if(ev.kind == Input->KEY && mode == TITLE &&
				(ev.key == "interact" || ev.key == "e" ||
				 ev.key == " " || ev.key == "enter")){
				# the row the arrow points at
				r := uimod->titleLayout(w, h).rows[0];
				titleTap(g, r.x + 2, r.y + 2, w, h);
				drawnow = 1;
			}else if(ev.kind == Input->KEY && mode != EXPLORE &&
				(ev.key == "interact" || ev.key == "e" ||
				 ev.key == " " || ev.key == "enter")){
				if(mode == DIALOG)
					dialogTap(w/2, h - 60, w, h);
				else if(mode == RESULTS && telling())
					resulttold = listlenstr(resultlines);
				else if(mode == RESULTS)
					dismissresults(g);
				else if(mode == LEVELUP)
					levelDone(g);
				drawnow = 1;
			}else if(ev.kind == Input->KEY && mode == EXPLORE){
				ox := -1;
				oy := -1;
				ofacing := -1;
				ofloor := "";
				onotice := lastnotice;
				if(g != nil && g.walk != nil){
					ox = g.walk.x;
					oy = g.walk.y;
					ofacing = g.walk.facing;
					ofloor = g.walk.f.id;
				}
				case ev.key {
				"up" or "w" =>
					handlestep(g, game->movefwd(g));
				"down" or "s" =>
					handlestep(g, game->moveback(g));
				"left" or "a" =>
					game->turn(g, -1);
				"right" or "d" =>
					game->turn(g, 1);
				"interact" or "e" or " " or "enter" =>
					inspectat(g);
				"bag" or "b" or "i" =>
					bagmsg = "";
					pushscreen(BAG);
				"party" or "p" =>
					pushscreen(PARTY);
				"log" or "l" =>
					pushscreen(LOG);
				"recall" or "r" =>
					re := game->recallskill(g);
					if(re == "recall"){
						playsfx("waystone", g);
						gototown(g);
					}else
						logmsg(re);
				}
				if(use3d && mode == EXPLORE && g != nil &&
					g.walk != nil){
					moved := g.walk.x != ox ||
						g.walk.y != oy ||
						g.walk.facing != ofacing;
					writescene(g, g.walk);
					if(!moved && lastnotice == onotice)
						;
					else if(g.walk.f.id != ofloor){
						mapdirty = 0;
						drawnow = 1;
					}else
						mapdirty = 1;
				}else
					drawnow = 1;
			}else if(ev.kind == Input->TAP ||
				ev.kind == Input->HOLD){
				omode := mode;
				ox := -1;
				oy := -1;
				ofacing := -1;
				ofloor := "";
				onotice := lastnotice;
				if(g != nil && g.walk != nil){
					ox = g.walk.x;
					oy = g.walk.y;
					ofacing = g.walk.facing;
					ofloor = g.walk.f.id;
				}
				tap(g, ev, w, h);
				if(nextgame != nil){
					g = adopt();
				}
				if(use3d && mode == EXPLORE && g != nil &&
					g.walk != nil){
					moved := g.walk.x != ox ||
						g.walk.y != oy ||
						g.walk.facing != ofacing;
					if(mode != omode || moved || g.walk.f.id != ofloor || lastnotice != onotice){
						writescene(g, g.walk);
						if(mode == omode && moved && g.walk.f.id == ofloor)
							mapdirty = 1;
						else
							drawnow = 1;
					}
				}else
					drawnow = 1;
			}
		<-tick =>
			drawnow = tickbattle(g);
			if(comeon(g) + tickstreet(g)){
				# The prompt goes with whoever it is for.
				(was, nil, nil) := nearseen;
				(nearseen.t0, nearseen.t1, nearseen.t2) = nearspot(g);
				if(use3d)
					writescene(g, g.walk);
				if(!use3d || nearseen.t0 != was)
					mapdirty = 1;
				# What they ask is seen as it is asked, not at the next key.
				if(mode != EXPLORE)
					drawnow = 1;
			}
			# In 3D mode the WebGPU scene animates itself.  The minimap is
			# repainted on the next timer tick, after the scene write has
			# reached the presenter, so a step never waits on the HUD.
			if(use3d && mode == EXPLORE){
				if(mapdirty && g != nil && g.walk != nil && stripstale(g)){
					mapdirty = 0;
					drawnow = 1;
				}else if(mapdirty && g != nil && g.walk != nil){
					mapdirty = 0;
					redrawmap(datafd, batch, g, w, h);
				}
			}else if(use3d && mode == BATTLE){
				# WebGPU animates the 3D battle arena and monsters at 60 fps.
			}else if((mode == EXPLORE && g != nil && g.walk != nil) ||
				mode == BATTLE)
				drawnow = 1;
		}
		if(says != nil && mode != MESSAGE){
			showsays();
			drawnow = 1;
		}
		if(risen(g))
			drawnow = 1;
		if(drawnow){
			mapdirty = 0;
			redraw(datafd, batch, g, w, h);
		}
	}
}

readmouse(fd: ref Sys->FD, evc: chan of ref Input->Event)
{
	p := input->new();
	line := "";
	buf := array[1024] of byte;
	for(;;){
		n := sys->read(fd, buf, len buf);
		if(n <= 0)
			return;
		line += string buf[0:n];
		for(;;){
			i := indexof(line, '\n');
			if(i < 0)
				break;
			ev := input->feed(p, line[0:i]);
			line = line[i+1:];
			if(ev != nil)
				evc <-= ev;
		}
	}
}

ticker(tick: chan of int)
{
	for(;;){
		sys->sleep(100);
		tick <-= 1;
	}
}

pushscreen(m: int)
{
	screens = mode :: screens;
	mode = m;
	if(m == PARTY){
		techid = "";
		techcaster = -1;
		partymsg = "";
	}
}

popscreen()
{
	if(screens == nil)
		mode = EXPLORE;
	else{
		mode = hd screens;
		screens = tl screens;
	}
}

# Every fight begins here, however the party came to it.
joinbattle(g: ref Game->State, step: ref Explore->Step)
{
	clearfx();
	battleover = 0;
	turnat = animms + HEROSHOW;
	e := game->startbattle(g, step);
	if(e == nil)
		pushscreen(BATTLE);
	else
		logmsg(e);
}

# The Wayfarer speaks once of each secret door they feel.
felt: list of string;

feeldraught(g: ref Game->State)
{
	(who, at) := game->draught(g);
	if(at < 0)
		return;
	id := g.walk.f.id + ":" + string g.walk.f.roomseed + ":" + string at;
	for(l := felt; l != nil; l = tl l)
		if(hd l == id)
			return;
	felt = id :: felt;
	say(who + " stops.  \"Wait.  There's a draught here, and it's coming out of the wall.\"");
	lastnotice = "A DRAUGHT - SEARCH THE WALLS HERE";
}

# Another run: nothing of the last is waiting.
forget()
{
	asked = nil;
	foes = nil;
	wallsays = "";
	shadowwalk = nil;
	after = wasfloor = "";
}

# The small things that happen as the party goes about (data/events.tab).
happen(g: ref Game->State)
{
	if(eventmod == nil || g == nil || g.walk == nil || g.run == nil)
		return;
	g.run.playtime++;
	f := g.walk.f;
	at := "step";
	if(wallsays != ""){
		say(wallsays);
		wallsays = "";
		return;
	}
	if(f.id == "town")
		at = "street";
	else if(f.outdoor)
		at = "trail";
	else if(f.depth < 1)
		return;		# in a shop
	here := f.id + ":" + string f.depth + ":" + string f.roomseed;
	first := after;
	if(here != wasfloor && wasfloor != ""){
		if(at == "step")
			first = "floor";
		else if(at == "street")
			first = "town";
	}
	wasfloor = here;
	after = "";
	if(says != nil || mode != EXPLORE)
		return;
	if(first != "" && begin(g, eventmod->rolled(g, first)))
		return;
	begin(g, eventmod->rolled(g, at));
}

begin(g: ref Game->State, l: list of ref Data->Event): int
{
	if(l == nil || lore == nil)
		return 0;
	h := eventmod->choose(g, chronicle(g), lore->known(chronicle(g), g.run, pubmod->loaddeeds(savepath)), l);
	if(h == nil)
		return 0;
	show(h);
	return 1;
}

show(h: ref Event->Happening)
{
	mapdirty = 1;
	if(eventmod->asks(h)){
		asked = h;
		logmsg(h.text);
		askconfirm(h.text, CA_EVENT);
	}else
		say(h.text);
}

# The party has said yes or no to it.
answer(g: ref Game->State, yes: int)
{
	h := asked;
	asked = nil;
	if(h == nil)
		return;
	(text, foe, many) := eventmod->settle(g, h, yes);
	if(text != "")
		say(text);
	mapdirty = 1;
	if(foe != "")
		foes = ref Explore->Step(Explore->ENCOUNTER, 0, many, "", foe);
}

# The window with what happened is shut; whoever was waiting comes on.
closesay(g: ref Game->State)
{
	dismisssay();
	if(says == nil && mode == EXPLORE && foes != nil && g != nil){
		step := foes;
		foes = nil;
		joinbattle(g, step);
	}
}

handlestep(g: ref Game->State, step: ref Explore->Step)
{
	if(step == nil)
		return;
	passby(g);
	if(step.kind == Explore->MOVED && g.walk != nil &&
		g.walk.y >= 0 && g.walk.y < len g.walk.rows &&
		g.walk.x >= 0 && g.walk.x < len g.walk.rows[g.walk.y]){
		pc := g.walk.rows[g.walk.y][g.walk.x];
		if(pc == 'X')
			lastnotice = "THE PEN DOOR - INSPECT TO LEAVE";
		else if(pc == 'Y')
			lastnotice = "A SEALED DOOR - FACE IT AND STEP IN";
		else if(pc == 'P')
			lastnotice = "VORTEX - INSPECT TO DROP";
	}
	if(step.kind == Explore->MOVED && stalked(g))
		return;
	if(step.kind == Explore->MOVED){
		feeldraught(g);
		happen(g);
	}
	if(step.kind == Explore->ENCOUNTER && g.walk.f.id == "town"){
		# The town rolls no meetings; talk waits on the party.
		;
	}else if(step.kind == Explore->ENCOUNTER ||
		step.kind == Explore->FIXED ||
		step.kind == Explore->BOSS){
		if(step.item == "leak")
			say("A leak has drifted through the walls onto you.");
		else if(step.item == "keeper")
			say("Something has kept this room a long time.  It turns from the chests.");
		joinbattle(g, step);
	}else if(step.kind == Explore->SHOP){
		shopdoor(g);
	}else if(step.kind == Explore->LOST){
		e := game->enterpens(g);
		if(e != nil)
			logmsg(e);
		else{
			say("The seal gives.  Beyond it the walls are warm, and something small runs from the light.");
			lastnotice = "THE LOWER PENS";
			playsfx("seal", g);
			mode = EXPLORE;
			screens = nil;
			mapdirty = 1;
		}
	}else if(step.kind == Explore->REST){
		opencounter(g, "inn");
	}else if(step.kind == Explore->LEVER){
		if(step.item == "sealed"){
			say("The way down is sealed. " + string step.count +
				" rune-lever(s) still sleep.");
			lastnotice = "SEALED - FIND THE LEVERS (" +
				string step.count + " LEFT)";
		}else if(step.count > 0){
			say("A rune-lever clunks down. " + string step.count +
				" to go.");
			lastnotice = "LEVER TURNED - " + string step.count + " TO GO";
		}else{
			say("The last lever turns. Stone grinds open below.");
			lastnotice = "THE SEAL BREAKS - THE STAIR IS OPEN";
		}
		if(step.item == "sealed")
			playsfx("sealed", g);
		else if(step.count > 0)
			playsfx("lever", g);
		else
			playsfx("seal", g);
		mapdirty = 1;
	}else if(step.kind == Explore->GATE){
		setout(g);
	}else if(step.kind == Explore->EXIT && g.returnwalk != nil){
		e := game->leaveinterior(g);
		if(e != nil)
			logmsg(e);
		else{
			lastnotice = "BACK OUTSIDE";
			if(g.walk.y >= 0 && g.walk.y < len g.walk.rows &&
				g.walk.x >= 0 && g.walk.x < len g.walk.rows[g.walk.y] &&
				g.walk.rows[g.walk.y][g.walk.x] == 'Y')
				lastnotice = "BACK THROUGH THE SEALED DOOR";
			mode = EXPLORE;
			screens = nil;
			mapdirty = 1;
		}
	}else if(step.kind == Explore->EXIT){
		e := game->returnTrail(g, 0);
		if(e != nil){
			logmsg(e);
		}else{
			e = game->save(g, savepath);
			if(e != nil)
				logmsg("autosave: "+e);
			say("a way out.  The forest closes behind you.");
			mode = EXPLORE;
			screens = nil;
		}
	}else if(step.kind == Explore->TOWN){
		gototown(g);
	}else if(step.kind == Explore->CHEST){
		e := game->chest(g, step.item);
		if(e == nil)
			claimrelic(g);
		if(e != nil){
			logmsg(e);
		}else if(g.drops != nil){
			say("OPENED CHEST: "+hd g.drops);
			e = game->save(g, savepath);
			if(e != nil)
				logmsg("autosave: "+e);
		}else{
			it := data->finditem(cat, step.item);
			name := step.item;
			if(it != nil)
				name = it.name;
			say("OPENED CHEST: "+name);
		}
	}else if(step.kind == Explore->TRAP){
		(tmsg, ambush) := game->trap(g, step.index);
		if(tmsg != ""){
			say(tmsg);
			lastnotice = tmsg;
		}
		if(len tmsg > 0 && tmsg[0] == 'T')
			playsfx("trap", g);
		else
			playsfx("disarm", g);
		if(ambush && g.walk != nil && g.walk.f != nil && g.walk.f.encounters != nil){
			(eid, nil) := hd g.walk.f.encounters;
			ast := ref Explore->Step(Explore->ENCOUNTER, step.index, 2, "", eid);
			joinbattle(g, ast);
		}
	}else if(step.kind == Explore->SHRINE){
		smsg := game->shrine(g, step.index);
		if(smsg != ""){
			say(smsg);
			lastnotice = smsg;
		}
		sg := shrinegospel(g);
		if(sg != "")
			say("The shrine tells: " + sg);
		playsfx("shrine", g);
	}else if(step.kind == Explore->FOUNTAIN){
		(fmsg, isCurse) := game->fountain(g, step.index);
		if(fmsg != ""){
			say(fmsg);
			lastnotice = fmsg;
		}
		if(isCurse)
			playsfx("curse", g);
		else
			playsfx("fountain", g);
	}else if(step.kind == Explore->NOTICE){
		# A notice on the wall, from the age the floor belongs to.
		ch := chronicle(g);
		text := "";
		if(ch != nil)
			text = history->sign(cat, ch, g.walk.f.name, g.walk.f.depth, step.index,
				noticesbefore(g.walk, step.index));
		if(text == "")
			text = "A notice was nailed here once.  The nails are left.";
		say(text);
		playsfx("notice", g);
	}else if(step.kind == Explore->BOARD){
		# The town board's notices, one each time the party
		# stands at it, in turn.
		if(boardwork(g))
			return;
		ch := chronicle(g);
		text := "";
		if(ch != nil)
			text = history->board(cat, ch, boardread, partylead(g), floorswalked(g));
		boardread++;
		if(text == "")
			text = "The town board is bare.";
		say(text);
		playsfx("notice", g);
	}else if(step.kind == Explore->STAIRS)
		askconfirm("The stair breathes cold air.  Descend?", CA_DESCEND);
	else if(step.kind == Explore->UPSTAIR){
		(upid, upname) := game->upto(g);
		if(upid == "")
			askconfirm("Daylight falls down this stair.  Climb out to the surface?", CA_CLIMB);
		else
			askconfirm("The stair climbs to " + upname + ".  Go up?", CA_CLIMB);
	}else if(step.kind == Explore->DEEPPORTAL)
		askconfirm("The portal shows a deeper dark.  Drop two floors?",
			CA_DEEPDROP);
	else if(step.kind == Explore->CLIMB){
		if(step.item == "")
			logmsg("You climb the ladder, slow and exposed.");
		else{
			logmsg("You climb " + step.item + " the ladder to level " + string exploremod->level(g.walk.f, g.walk.x, g.walk.y) + ".");
			lastnotice = "LEVEL " + string exploremod->level(g.walk.f, g.walk.x, g.walk.y);
			mapdirty = 1;
		}
		playsfx("climb", g);
	}
	else if(step.kind == Explore->BLOCKED){
		if(step.item == "ledge" && exploremod->raised(g.walk.rows, g.walk.x, g.walk.y))
			lastnotice = "THE RAIL - THE LADDER IS THE WAY DOWN";
		else if(step.item == "ledge" && exploremod->overlooks(g.walk.rows, g.walk.x, g.walk.y))
			lastnotice = "THE RAIL - IT IS A LONG WAY DOWN";
		else if(step.item == "hollow")
			lastnotice = "HOLLOW WALL - PRESS E / SPACE TO SEARCH";
		else if(step.item == "gate")
			lastnotice = "IRON GATE - ITS CHAIN RUNS DOWN TO A WHEEL";
		else if(step.item == "oneway")
			lastnotice = "NO HANDLE ON THIS SIDE";
		else if(step.item == "door")
			lastnotice = "A SHUT DOOR - FACE IT TO OPEN IT";
		else if(step.item == "person"){
			near := picknpc(g);
			who := "SOMEONE";
			if(near != nil)
				who = near.name;
			lastnotice = who + " IS IN THE WAY";
		}else
			lastnotice = "BLOCKED";
	}else if(step.kind == Explore->QUEST){
		q := game->questfound(g, step.index);
		if(q != nil){
			if(q.kind == Save->QFETCH)
				say("Here it is: " + q.name + ", and nobody near it.  You wrap it and take it along.  The town board will pay for it.");
			else
				say(q.name + " is here, thin and blinking at your light.  You point out the way back, and stay until the footsteps fade upward.  The town board will want to know.");
			lastnotice = "FOUND: " + q.name;
			playsfx("chest", g);
		}else{
			(truth, it) := game->cachefound(g, step.index);
			if(truth == 1){
				got := "a purse";
				if(it != nil)
					got = it.name;
				say("Bones, a dead lamp, and a pack nobody came back for.  The tale was true.  You put stones over them, and take " +
					got + " and " + string (10 * g.walk.f.depth) + " gold.");
				lastnotice = "FOUND: " + got;
				playsfx("chest", g);
				mapdirty = 1;
			}else if(truth == 0){
				say("An empty crate, with a playing card pinned to it: the two of cups.  There was never anything here.  Somebody at the Low Lantern is laughing.");
				lastnotice = "NOTHING HERE BUT A CARD";
				mapdirty = 1;
			}
		}
	}else if(step.kind == Explore->SPIN){
		lastnotice = "THE FLOOR TURNS UNDER YOU";
		playsfx("spin", g);
	}else if(step.kind == Explore->DOOR){
		if(step.item == "oneway"){
			say("The door swings to behind you.  There is no handle on this side.");
			lastnotice = "THE DOOR SHUTS BEHIND YOU";
			playsfx("door", g);
		}else if(step.item != "wheel"){
			lastnotice = "THE DOOR SWINGS OPEN";
			playsfx("door", g);
		}else{
			say("The wheel turns, hand over hand.  Somewhere above, iron lifts.");
			lastnotice = "THE GATE ABOVE IS OPEN";
			playsfx("gate", g);
		}
		mapdirty = 1;
	}else if(step.kind == Explore->MOVED && (lastnotice == "BLOCKED" ||
		lastnotice == "THE DOOR SWINGS OPEN" ||
		lastnotice == "THE DOOR SHUTS BEHIND YOU" ||
		lastnotice == "NO HANDLE ON THIS SIDE" ||
		lastnotice == "THE FLOOR TURNS UNDER YOU" ||
		lastnotice == "A SHUT DOOR - FACE IT TO OPEN IT" ||
		lastnotice == "IRON GATE - ITS CHAIN RUNS DOWN TO A WHEEL" ||
		lastnotice == "HOLLOW WALL - PRESS E / SPACE TO SEARCH"))
		lastnotice = "";
}

tap(g: ref Game->State, ev: ref Input->Event, w, h: int)
{
	if(mode == TITLE){
		titleTap(g, ev.x, ev.y, w, h);
		return;
	}
	if(mode == MENU){
		if(ev.x >= w - 98 && ev.y < 46){
			popscreen();
			return;
		}
		menuTap(g, ev.x, ev.y, w, h);
		return;
	}
	if(mode == CONFIRM){
		confirmTap(g, ev.x, ev.y, w, h);
		return;
	}
	if(mode == TOWN){
		townTap(g, ev.x, ev.y, w, h);
		return;
	}
	if(mode == RUNEND){
		l := screenmod->endLayout(w, h, listlenstr(endlines), 1);
		if(screenmod->tapEnd(l, ev.x, ev.y)){
			mode = TITLE;
			screens = nil;
		}
		return;
	}
	if(mode == CREATE){
		createTap(ev.x, ev.y, w, h);
		return;
	}
	if(mode == LEVELUP){
		levelTap(g, ev.x, ev.y, w, h);
		return;
	}
	if(mode == EXPLORE){
		l := uimod->exploreLayout(w, h, g.walk.f.width, g.walk.f.height);
		seefolk(g);
		a := uimod->exploreTap(l, g.walk, ev);
		if(a == nil)
			return;
		if(a.kind != Ui->A_TURNLEFT && a.kind != Ui->A_TURNRIGHT)
			padturned = 0;
		case a.kind {
		Ui->A_FORWARD =>
			handlestep(g, game->movefwd(g));
		Ui->A_BACK =>
			handlestep(g, game->moveback(g));
		Ui->A_TURNLEFT =>
			padturn(g, -1, now());
		Ui->A_TURNRIGHT =>
			padturn(g, 1, now());
		Ui->A_PARTY =>
			pushscreen(PARTY);
		Ui->A_BAG =>
			bagmsg = "";
			pushscreen(BAG);
		Ui->A_LOG =>
			pushscreen(LOG);
		Ui->A_RECALL =>
			e := game->recallskill(g);
			if(e == "recall"){
				playsfx("waystone", g);
				gototown(g);
			}else
				logmsg(e);
		Ui->A_MENU =>
			pushscreen(MENU);
		Ui->A_INSPECT =>
			inspectat(g);
		}
		return;
	}
	if(mode == RESULTS){
		if(resultres == Battle->DEFEAT){
			# The last blow's tap must not choose what comes next.
			bs := resultbuttons();
			l := screenmod->endLayout(w, h, listlenstr(resultlines),
				len bs);
			k := screenmod->tapEnd(l, ev.x, ev.y);
			if(k != 1 && k != 2)
				return;
			if(k == 2)
				lastsave = nil;
		}
		if(telling()){
			resulttold = listlenstr(resultlines);	# all of it, at once
			return;
		}
		dismissresults(g);
		return;
	}
	if(mode == BATTLE){
		battleTap(g, ev.x, ev.y, w, h);
		return;
	}
	if(mode == DIALOG){
		dialogTap(ev.x, ev.y, w, h);
		return;
	}
	if(mode == BAG){
		if(ev.x >= w - 98 && ev.y < 46){
			popscreen();
			return;
		}
		n := listlen(g.run.bag);
		l := screenmod->bagLayout(w, h, n, bagoff);
		bagoff = l.off;
		ba := screenmod->tapBag(l, n, bagsel, ev.x, ev.y);
		if(ba == nil)
			return;
		case ba.kind {
		Screen->B_SELECT =>
			bagsel = ba.index;
			bagmsg = "";
		Screen->B_SCROLL =>
			bagoff = ba.index;
		Screen->B_MEMBER =>
			if(ba.index >= 0 && ba.index < len g.run.party){
				partysel = ba.index;
				if(g.run.party[partysel] != nil && g.run.party[partysel].c != nil)
					bagmsg = "TARGET: " + g.run.party[partysel].c.name;
			}
		Screen->B_USE =>
			iname := bagitemname(g, ba.index);
			mname := partymembername(g, partysel);
			e := bagTap(g, Game->BAG_USE, ba.index, partysel);
			if(e == "recall"){
				playsfx("waystone", g);
				gototown(g);
				return;
			}
			if(e != nil){
				bagmsg = e;
				logmsg(e);
			}else{
				bagmsg = "USED " + iname + " ON " + mname;
				logmsg(bagmsg);
				playsfx("use", g);
			}
		Screen->B_EQUIP =>
			iname := bagitemname(g, ba.index);
			mname := partymembername(g, partysel);
			e := bagTap(g, Game->BAG_EQUIP, ba.index, partysel);
			if(e != nil){
				bagmsg = e;
				logmsg(e);
			}else{
				bagmsg = "EQUIPPED " + iname + " ON " + mname;
				logmsg(bagmsg);
				playsfx("equip", g);
			}
		}
		return;
	}
	if(mode == PARTY){
		if(ev.x >= w - 98 && ev.y < 46){
			popscreen();
			return;
		}
		pl := screenmod->partyLayout(w, h, len g.run.party);
		i := screenmod->tapParty(pl, ev.x, ev.y);
		if(i >= 0){
			partysel = i;
			if(techid != ""){
				id := techid;
				techid = "";
				usetech(g, techcaster, i, id);
			}
			return;
		}
		# Points left over from a level are spent here.
		i = screenmod->tapPartyStat(pl, ev.x, ev.y);
		if(i >= 0){
			c := g.run.party[partysel].c;
			if(c.points > 0 && game->level(g, partysel, i)){
				playsfx("equip", g);
				e := game->save(g, savepath);
				if(e != nil)
					logmsg("autosave: "+e);
			}
			return;
		}
		ids := game->fieldtechs(g, partysel);
		k := screenmod->tapPartyTech(pl, listlenstr(ids), ev.x, ev.y);
		for(; k > 0 && ids != nil; k--)
			ids = tl ids;
		if(k == 0 && ids != nil){
			id := hd ids;
			ab := data->findability(g.cat, id);
			if(techid == id && techcaster == partysel){
				techid = "";
				partymsg = "";
			}else if(game->fieldtargeted(g, id)){
				techid = id;
				techcaster = partysel;
				partymsg = ab.name + ": TAP WHO IT IS FOR";
			}else
				usetech(g, partysel, -1, id);
		}
		return;
	}
	if(mode == LOG){
		if(ev.x >= w - 98 && ev.y < 46){
			popscreen();
			return;
		}
		l := screenmod->logLayout(w, h, listlenstr(loglines));
		i := screenmod->tapLog(l, ev.x, ev.y);
		if(i >= 0)
			logsel = i;
	}
}

battleTap(g: ref Game->State, x, y, w, h: int)
{
	if(g == nil || g.flow == nil || g.battle == nil)
		return;
	if(battleover)
		return;
	if(flowmod->modeof(g.flow) == Flow->FOES)
		return;		# the foes' turns are being shown
	st := g.battle;
	aim := -1;
	if(flowmod->modeof(g.flow) == Flow->TARGET)
		aim = g.flow.target;
	prevlog := st.log;
	actor := battlemod->current(st);
	stood := standing(st);
	(row, ranks) := foerow(st, -1);
	rc := bui->tap(bui->layout(w, h, st), g, x, y);
	if(st.log != prevlog){
		holdrow(row, ranks);
		showturn(g, prevlog, actor, stood, aim);
		# What was done, and not what was chosen when the tap came: a skill
		# that needs no target is chosen and used by the same one.
		if(g.flow.did != nil)
			herofx(g, prevlog, actor, g.flow.did.kind, g.flow.did.ability);
		if(fxfell != 0)
			turnat = helduntil;
		sayturn(g, prevlog);
	}
	if(rc == 2)
		endturns(g);
	checkover(g);
}

# How long a hero's turn and a foe's are each shown before the next, and how
# long a beaten monster stays to take the blow, in ms.
HEROSHOW: con 900;	# the blow lands 300 in (LAND, webgpu/webgpu3d.js)
THROWSHOW: con 400;	# longer for what is thrown, and must come back (THROWN, webgpu/moves.js)
JOINSHOW: con 500;	# and what two skills became, after the second (JOIN there)
FOESHOW: con 600;
FALLSHOW: con 800;
DISSOLVE: con 800;	# and as long again to come apart (webgpu/scene-mesh.js)
OVERSHOW: con 1400;	# the last blow, before the results

# One foe takes its turn, and it is shown.
foeturn(g: ref Game->State)
{
	if(g == nil || g.battle == nil || g.flow == nil || battleover ||
		flowmod->modeof(g.flow) != Flow->FOES)
		return;
	st := g.battle;
	prevlog := st.log;
	actor := battlemod->current(st);
	stood := standing(st);
	(row, ranks) := foerow(st, -1);
	flowmod->foe(g.flow);
	turnat = animms + FOESHOW;
	if(st.log != prevlog){
		holdrow(row, ranks);
		showturn(g, prevlog, actor, stood, -1);
		foefx(g, prevlog, actor, stood);
		if(fxfell != 0)
			turnat = helduntil;
		sayturn(g, prevlog);
	}
	checkover(g);
}

# Every foe's turn before the next hero's, with none of it shown.
settle(g: ref Game->State)
{
	while(g != nil && g.flow != nil && !battleover &&
		flowmod->modeof(g.flow) == Flow->FOES)
		foeturn(g);
}

checkover(g: ref Game->State)
{
	if(flowmod->modeof(g.flow) == Flow->OVER ||
		battlemod->result(g.battle) != Battle->ONGOING)
		endturns(g);
}

# The final blow must play out first: hold the finished battle (and its fx)
# on screen, then show the results.  finishbattle waits in dismissresults.
endturns(nil: ref Game->State)
{
	if(!battleover){
		battleover = 1;
		overat = animms;
	}
}

# Who was up before a turn, by unit.
standing(st: ref Battle->State): array of int
{
	a := array[len st.units] of int;
	for(i := 0; i < len a; i++){
		u := st.units[i];
		a[i] = u != nil && u.c != nil && u.c.hp > 0;
	}
	return a;
}

# The place unit i had among those of its side who stood, or -1.
placeof(st: ref Battle->State, stood: array of int, i: int): int
{
	if(i < 0 || i >= len stood || !stood[i])
		return -1;
	n := 0;
	for(j := 0; j < i; j++)
		if(stood[j] && st.units[j].side == st.units[i].side)
			n++;
	return n;
}

# The monsters as they stood stay on the stage while the blow lands.
holdrow(row, ranks: string)
{
	heldrow = row;
	heldranks = ranks;
	helduntil = animms + FALLSHOW;
}

# Which monsters the turn reached, and the one it was aimed at.
showturn(g: ref Game->State, prevlog: list of ref Battle->Event, actor: int,
	stood: array of int, aim: int)
{
	st := g.battle;
	fxseq++;
	fxtag = "";
	fxability = "";
	fxenemies = 0;
	fxdmg = 0;
	fxparty = -1;
	fxstruck = 0;
	fxaim = -1;
	fxfell = 0;
	throwms = 0;
	fxhurts = "";
	fxheroes = "";
	fxmiss = 0;
	fxmissed = 0;
	for(i := 0; i < len st.units; i++){
		p := placeof(st, stood, i);
		if(p < 0 || p > 15 || st.units[i].side != Battle->ENEMY)
			continue;
		lost := 0;
		for(hl := st.log; hl != nil && hl != prevlog; hl = tl hl)
			if((hd hl).kind == Battle->EVDAMAGE && (hd hl).target == i)
				lost += (hd hl).amount;
		if(p > 0)
			fxhurts += ",";
		fxhurts += string lost;
		if(st.units[i].c.hp <= 0)
			fxfell |= 1 << p;
	}
	if(fxfell != 0)
		helduntil = animms + FALLSHOW + DISSOLVE;
	n := 0;
	one := -1;
	for(l := st.log; l != nil && l != prevlog; l = tl l){
		e := hd l;
		if(e == nil || (e.kind != Battle->EVDAMAGE && e.kind != Battle->EVMISS &&
			e.kind != Battle->EVEFFECT))
			continue;
		if(e.target < 0 || e.target >= len st.units ||
			st.units[e.target].side != Battle->ENEMY)
			continue;
		if(e.actor != e.target && st.units[actor].side == Battle->ENEMY)
			continue;
		k := placeof(st, stood, e.target);
		if(k < 0 || k > 15)
			continue;
		if(e.kind == Battle->EVMISS)
			fxmiss |= 1 << k;
		if(fxstruck & (1 << k))
			continue;
		fxstruck |= 1 << k;
		one = k;
		n++;
	}
	k := placeof(st, stood, aim);
	if(k >= 0 && st.units[aim].side == Battle->ENEMY)
		fxaim = k;
	else if(n == 1)
		fxaim = one;
}

# Whether a turn is done with the weapon itself: a plain attack, or a skill of
# the body, which with something thrown is a throw (webgpu/moves.js, FAR).
flies(cmd: int, ability: string): int
{
	if(ability == "")
		return cmd == Battle->ATTACK;
	ab := data->findability(cat, ability);
	return ab != nil && ab.class == "physical" && ab.arm == "";
}

herofx(g: ref Game->State, prevlog: list of ref Battle->Event, actor, cmd: int,
	ability: string)
{
	st := g.battle;
	au: ref Battle->Combatant;
	if(actor >= 0 && actor < len st.units)
		au = st.units[actor];
	healed := 0;
	dmg := 0;
	heal := 0;
	for(l := st.log; l != nil && l != prevlog; l = tl l){
		e := hd l;
		if(e == nil || e.target < 0 || e.target >= len st.units ||
			st.units[e.target] == nil)
			continue;
		if(e.kind == Battle->EVHEAL){
			healed = 1;
			if(st.units[e.target].side == Battle->PARTY)
				heal += e.amount;
		}else if(e.kind == Battle->EVDAMAGE &&
			st.units[e.target].side == Battle->ENEMY)
			dmg += e.amount;
	}
	if(dmg > 0)
		fxdmg = dmg;
	else
		fxdmg = -heal;
	if(heal > 0)
		fxheroes = heroessum(st, prevlog, actor, Battle->EVHEAL);
	art := cmd == Battle->PSYCHO || cmd == Battle->MAGIC;
	if(art && au != nil && au.c != nil &&
		(au.c.calling == "cantor" || au.c.calling == "Cantor"))
		fxtag = "chant";
	else if(art && healed)
		fxtag = "windspirit";
	else
		case cmd {
		Battle->MAGIC =>	fxtag = "magic";
		Battle->PSYCHO =>	fxtag = "psycho";
		Battle->ITEM =>		fxtag = "item";
		Battle->GUARD =>	fxtag = "guard";
		* =>			fxtag = "hit";
		}
	# Which of the members on the stage acted, so the view can swing that
	# member's weapon.  The fallen are not on it.
	fxparty = 0;
	for(i := 0; i < actor; i++)
		if(st.units[i] != nil && st.units[i].side == Battle->PARTY &&
			st.units[i].c.hp > 0)
			fxparty++;
	# Name the move for its own visual.
	if(ability != "")
		fxability = ability;
	else if(cmd == Battle->ATTACK && au != nil && au.c != nil){
		# A weapon swing reads by its family: send it so the view can
		# slash, thrust, smash or cast as the weapon demands.
		wit := data->finditem(cat, au.c.weapon);
		if(wit != nil)
			fxability = battlemod->weapontype(wit);
	}
	turnat = animms + HEROSHOW;
	if(au != nil && au.c != nil && flies(cmd, ability) &&
		battlemod->thrown(data->finditem(cat, au.c.weapon))){
		throwms = THROWSHOW;
		turnat += throwms;
		if(helduntil > 0)
			helduntil += throwms;
	}
	# Skills that met: the one just used, and then what they became.
	if(st.combo != ""){
		fxability += "+" + st.combo;
		if(fxdmg > 0)
			fxtag = "magic";
		turnat += JOINSHOW;
		if(helduntil > 0)
			helduntil += JOINSHOW;
	}
}

# What each hero on the stage lost to a turn (EVDAMAGE) or got back in it
# (EVHEAL), in the order they stand there, with commas between.  The fallen are
# not on it.
heroessum(st: ref Battle->State, prevlog: list of ref Battle->Event, actor, kind: int): string
{
	s := "";
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u == nil || u.side != Battle->PARTY || u.c == nil || u.c.hp <= 0)
			continue;
		lost := 0;
		for(l := st.log; l != nil && l != prevlog; l = tl l)
			if((hd l).kind == kind && (hd l).target == i && (hd l).actor == actor)
				lost += (hd l).amount;
		if(s != "")
			s += ",";
		s += string lost;
	}
	return s;
}

# Which of the heroes still standing a turn missed.
heroesmissed(st: ref Battle->State, prevlog: list of ref Battle->Event, actor: int): int
{
	m := 0;
	n := 0;
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u == nil || u.side != Battle->PARTY || u.c == nil || u.c.hp <= 0)
			continue;
		for(l := st.log; l != nil && l != prevlog; l = tl l)
			if((hd l).kind == Battle->EVMISS && (hd l).target == i && (hd l).actor == actor)
				m |= 1 << n;
		n++;
	}
	return m;
}

foefx(g: ref Game->State, prevlog: list of ref Battle->Event, actor: int,
	stood: array of int)
{
	st := g.battle;
	for(l := st.log; l != nil && l != prevlog; l = tl l){
		e := hd l;
		if(e == nil || e.actor != actor)
			continue;
		if(e.kind == Battle->EVDAMAGE && e.target == actor){
			# What ails it, and not a move of its own.
			fxdmg += e.amount;
			continue;
		}
		if(e.kind == Battle->EVHIT || e.kind == Battle->EVMISS ||
			e.kind == Battle->EVDAMAGE || e.kind == Battle->EVEFFECT ||
			e.kind == Battle->EVHEAL){
			k := placeof(st, stood, actor);
			if(k >= 0 && k < 16)
				fxenemies = 1 << k;
			if(e.kind == Battle->EVDAMAGE || e.kind == Battle->EVMISS)
				fxability = e.text;
		}
	}
	if(fxenemies != 0){
		fxheroes = heroessum(st, prevlog, actor, Battle->EVDAMAGE);
		fxmissed = heroesmissed(st, prevlog, actor);
		fxtag = "foe";
		fxaim = placeof(st, stood, actor);
	}else if(fxdmg > 0)
		fxtag = "hit";
}

# The turn in words: the move, and what each it reached lost or got back.
# A monster is not named, as nowhere else but where it is selected.
sayturn(g: ref Game->State, prevlog: list of ref Battle->Event)
{
	if(g.flow.message != "" && g.flow.message != "battle over")
		return;
	st := g.battle;
	out := "";
	first: list of ref Battle->Event;
	for(l := st.log; l != nil && l != prevlog; l = tl l)
		first = hd l :: first;
	move := "";
	for(; first != nil; first = tl first){
		e := hd first;
		if(e == nil || e.text == "")
			continue;
		who := "";
		if(e.target >= 0 && e.target < len st.units &&
			st.units[e.target].side == Battle->PARTY)
			who = st.units[e.target].c.name;
		say := e.text;
		case e.kind {
		Battle->EVDAMAGE or Battle->EVMISS =>
			say = "";
			if(e.text != move)
				say = e.text;
			move = e.text;
			if(e.actor == e.target){
				# What ails it is counted out, a monster's too.
				if(who != "")
					who += " ";
				say = who + e.text + " -" + string e.amount;
				break;
			}
			if(who != ""){
				if(say != "")
					say += ": ";
				if(e.kind == Battle->EVMISS)
					say += who + " UNHURT";
				else
					say += who + " LOSES " + string e.amount;
				if(e.kind == Battle->EVDAMAGE && rules->ward(st.units[e.target].c) > 0)
					say += " (WARDED)";
			}else if(e.kind == Battle->EVMISS){
				if(say != "")
					say += ": ";
				say += "MISS";
			}
		Battle->EVEFFECT =>
			ef := data->findeffect(cat, e.text);
			if(ef != nil)
				say = ef.name;
			if(who != "")
				say = who + " " + say;
		Battle->EVRESOURCE =>
			say = "";
		Battle->EVDOWN =>
			if(who == "")
				say = "";
			else
				say = who + " IS DOWN";
		}
		if(say == "")
			continue;
		if(out != "")
			out += "  |  ";
		out += say;
	}
	if(out != "")
		g.flow.message = out;
}

# A level can come of a trap, a shrine or an event as well as of a fight.
# The step-up screen opens for it once what brought it has been read; points
# kept back do not open it again.
risen(g: ref Game->State): int
{
	if(g == nil || g.run == nil || mode != EXPLORE || says != nil || foes != nil)
		return 0;
	n := 0;
	for(i := 0; i < len g.run.party; i++)
		if(g.run.party[i] != nil && g.run.party[i].c != nil)
			n += g.run.party[i].c.level;
	up := g.run == risenrun && n > risenlevels;
	risenrun = g.run;
	risenlevels = n;
	return up && startlevelup(g);
}

startlevelup(g: ref Game->State): int
{
	if(g == nil || g.run == nil)
		return 0;
	for(i := 0; i < len g.run.party; i++){
		m := g.run.party[i];
		if(m != nil && m.c != nil && m.c.points > 0){
			popscreen();
			levelmember = i;
			pushscreen(LEVELUP);
			logmsg("level up: "+m.c.name);
			return 1;
		}
	}
	return 0;
}

levelDone(g: ref Game->State)
{
	nextlevel(g);
}

nextlevel(g: ref Game->State)
{
	if(g == nil || g.run == nil)
		return;
	for(i := levelmember + 1; i < len g.run.party; i++){
		m := g.run.party[i];
		if(m != nil && m.c != nil && m.c.points > 0){
			levelmember = i;
			return;
		}
	}
	e := game->save(g, savepath);
	if(e != nil)
		logmsg("autosave: "+e);
	popscreen();
}

levelTap(g: ref Game->State, x, y, w, h: int)
{
	if(g == nil || levelmember < 0 || levelmember >= len g.run.party)
		return;
	l := screenmod->levelLayout(w, h);
	a := screenmod->tapLevel(l, x, y);
	if(a == nil)
		return;
	case a.kind {
	Screen->L_PLUS =>
		if(game->level(g, levelmember, a.index)){
			fxseq++;
			if(use3d)
				writevictoryscene(fxseq);
		}else
			logmsg("cannot raise that stat");
	Screen->L_DONE =>
		levelDone(g);
	}
}

stockmatch(g: ref Game->State, it: ref Rules->Item): int
{
	return game->shelfsize(g, towntrade, it.id) > 0;
}

towncount(g: ref Game->State): int
{
	if(cat == nil)
		return 0;
	n := 0;
	for(l := cat.items; l != nil; l = tl l)
		if(stockmatch(g, hd l))
			n++;
	return n;
}

# What the shop screen lists: the shop's stock, or, when selling, each
# thing the party carries that has a price, in the bag's order.
townselling := 0;

townlist(g: ref Game->State): array of ref Rules->Item
{
	out: list of ref Rules->Item;
	n := 0;
	if(townselling){
		if(g == nil || g.run == nil)
			return array[0] of ref Rules->Item;
		for(bl := g.run.bag; bl != nil; bl = tl bl){
			(id, k) := hd bl;
			it := data->finditem(cat, id);
			if(it == nil || it.price <= 0 || k <= 0)
				continue;
			out = it :: out;
			n++;
		}
	}else
		for(l := cat.items; l != nil; l = tl l)
			if(stockmatch(g, hd l)){
				out = hd l :: out;
				n++;
			}
	a := array[n] of ref Rules->Item;
	for(; out != nil; out = tl out)
		a[--n] = hd out;
	return a;
}

# How many of each row the shelf still holds; nil when selling.
townleft(g: ref Game->State): array of int
{
	if(townselling)
		return nil;
	items := townlist(g);
	out := array[len items] of int;
	for(i := 0; i < len items; i++)
		out[i] = game->instock(g, towntrade, items[i].id);
	return out;
}

townitemat(g: ref Game->State, n: int): string
{
	if(cat == nil || n < 0)
		return "";
	for(l := cat.items; l != nil; l = tl l)
		if(stockmatch(g, hd l)){
			if(n == 0)
				return (hd l).id;
			n--;
		}
	return "";
}

keepersay(g: ref Game->State, what: int, id: string)
{
	it: ref Rules->Item;
	if(id != "")
		it = data->finditem(cat, id);
	keepersays = keepers->speak(towntrade, what, g.run.party, it, g.run.steps);
}

# Of the thing chosen, bought or sold: whom it would better, if anyone.
keeperadvise(g: ref Game->State, id: string)
{
	it := data->finditem(cat, id);
	(i, old) := game->bestfor(g, it);
	who := "";
	if(i >= 0)
		who = g.run.party[i].c.name;
	keepersays = keepers->advise(towntrade, g.run.party, it, who, old);
}

tradename(trade: string): string
{
	case trade {
	"smith" =>	return "The Smithy - weapons & armor";
	"relief" =>	return "The Relief Stall - cures & charms";
	"camp" =>	return "Camp Trader - cures and gear for the road down";
	"inn" =>	return "";
	"pub" =>	return "Good for the spirit.  Less so for the feet.";
	* =>		return "Threshold Goods - rings, amulets and oddments";
	}
}

# At a shop's door: straight to its counter.
shopdoor(g: ref Game->State)
{
	if(g == nil || g.walk == nil || g.walk.f == nil)
		return;
	id := g.walk.f.id;
	if(len id > 5 && id[0:5] == "shop-"){
		# A game saved in the days when a shop was a floor of its own.
		opencounter(g, id[5:]);
		return;
	}
	trade := "goods";
	case g.walk.rows[g.walk.y][g.walk.x] {
	'I' =>	trade = "pub";
	'W' =>	trade = "smith";
	'A' =>	trade = "relief";
	'S' =>
		if(id != "town")
			trade = "camp";
	}
	opencounter(g, trade);
}

opencounter(g: ref Game->State, trade: string)
{
	towntrade = trade;
	townsel = 0;
	townselling = 0;
	townair = game->shopair(g, trade);
	townmsg = tradename(trade);
	pubtables = 0;
	pubwho = "";
	keepersay(g, Keepers->GREET, "");
	pushscreen(TOWN);
}

# ---- the public house ---------------------------------------------

townair: string;	# the shop's mood as the party came in (Game->shopair)
pubtables: int;	# the party is among the tables, not at the bar
pubwho: string;	# the regular they sit with, or ""

pubhere(g: ref Game->State): array of string
{
	l := pubmod->present(g.run.seed, game->restocks(g));
	a := array[len l] of string;
	for(i := 0; l != nil; l = tl l)
		a[i++] = hd l;
	return a;
}

pubseat(g: ref Game->State): int
{
	a := pubhere(g);
	for(i := 0; i < len a; i++)
		if(a[i] == pubwho)
			return i;
	return -1;
}

pubnames(g: ref Game->State): array of string
{
	a := pubhere(g);
	for(i := 0; i < len a; i++)
		a[i] = pubmod->name(a[i]);
	return a;
}

# They tell it: said, logged, and kept with the run.
pubtell(g: ref Game->State, t: ref Pub->Tale)
{
	keepersays = t.text;
	logmsg(pubmod->name(pubwho) + ": " + t.text);
	e := game->save(g, savepath);
	if(e != nil)
		townmsg = "save: " + e;
}

pubsit(g: ref Game->State, id: string)
{
	pubwho = id;
	townmsg = "";
	keepersays = pubmod->greet(id, g.run.party, g.run.steps);
	t := pubmod->sit(cat, chronicle(g), g.run, id, pubmod->loaddeeds(savepath), game->restocks(g));
	if(t != nil){
		townmsg = "OVERHEARD AS YOU SIT DOWN";
		pubtell(g, t);
	}
	playsfx("chair", g);
}

pubround(g: ref Game->State)
{
	(t, e) := pubmod->treat(cat, chronicle(g), g.run, pubwho, pubmod->loaddeeds(savepath), game->restocks(g));
	if(t == nil){
		townmsg = e;
		if(e == "")
			keepersays = pubmod->spent(pubwho);
		return;
	}
	townmsg = "";
	pubtell(g, t);
	playsfx("mugs", g);
}

pubTap(g: ref Game->State, a: ref Screen->TownAction)
{
	case a.kind {
	Screen->T_SELECT =>
		here := pubhere(g);
		if(a.index >= 0 && a.index < len here && here[a.index] != pubwho)
			pubsit(g, here[a.index]);
	Screen->T_BUY =>
		if(pubwho != "")
			pubround(g);
		else
			townmsg = "CHOOSE SOMEONE TO SIT WITH";
	Screen->T_SELL =>
		pubtables = 0;
		pubwho = "";
		townmsg = tradename("pub");
		keepersay(g, Keepers->BUYING, "");
		playsfx("chair", g);
	}
}

# What the party did, or what became of it, for others to tell.
recorddeed(g: ref Game->State, res: int)
{
	if(g == nil || g.run == nil || g.battle == nil || g.walk == nil || g.walk.f == nil ||
		g.walk.f.depth < 1 || len g.run.party == 0)
		return;
	foe := "";
	best := -1;
	boss := 0;
	for(i := 0; i < len g.battle.units; i++){
		u := g.battle.units[i];
		if(u == nil || u.c == nil || u.side != Battle->ENEMY)
			continue;
		if(u.boss)
			boss = 1;
		if(u.maxhp + 100000 * u.boss > best){
			best = u.maxhp + 100000 * u.boss;
			foe = u.c.name;
		}
	}
	up := 0;
	for(i = 0; i < len g.run.party; i++)
		if(g.run.party[i].c.hp > 0)
			up++;
	kind := Pub->FELL;
	if(res == Battle->VICTORY){
		if(!boss)
			return;
		kind = Pub->SLEW;
	}else if(res == Battle->FLED){
		if(!boss && up == len g.run.party)
			return;	# nobody sings of a strategic withdrawal
		kind = Pub->FLED;
	}else
		up = 0;
	seed := (int g.run.playtime ^ g.run.steps * 7919 ^ g.run.trailseed) & 16r3FFFFFFF;
	e := pubmod->adddeed(savepath, ref Pub->Deed(kind, seed + 1, g.run.party[0].c.name,
		len g.run.party, up, g.walk.f.depth, foe, 1, game->restocks(g)));
	if(e != nil)
		logmsg("deeds: " + e);
}

# The counter's screen: over the room's picture when there is a view to
# show it.  The inn has no shelf.
counterlayout(g: ref Game->State, w, h: int): ref Screen->TownLayout
{
	if(towntrade == "inn" || (towntrade == "pub" && pubtables)){
		l: ref Screen->TownLayout;
		if(towntrade == "inn")
			l = screenmod->roomLayout(w, h, -1);
		else
			l = screenmod->tableLayout(w, h, len pubhere(g));
		l.room = use3d;
		return l;
	}
	if(use3d)
		return screenmod->roomLayout(w, h, len townlist(g));
	return screenmod->townLayout(w, h, len townlist(g));
}

# A night at the inn, if the party can pay.
staynight(g: ref Game->State)
{
	e := game->rest(g);
	if(e != nil){
		townmsg = "NOT ENOUGH GOLD";
		keepersays = keepers->inn(0, g.run.steps);
		return;
	}
	logmsg("rested at the inn");
	after = "rest";
	townmsg = "HP, MP & PP RESTORED";
	keepersays = keepers->inn(1, g.run.steps);
	playsfx("rest", g);
	e = game->save(g, savepath);
	if(e != nil)
		logmsg("autosave: "+e);
}

gototown(g: ref Game->State)
{
	if(g == nil || g.run == nil)
		return;
	e := game->entertown(g);
	if(e != nil){
		logmsg(e);
		return;
	}
	e = game->save(g, savepath);
	if(e != nil)
		logmsg("autosave: "+e);
	mode = EXPLORE;
	screens = nil;
	townsel = 0;
	townmsg = "";
	showtownline(g);
}

setout(g: ref Game->State)
{
	e := game->expedition(g);
	if(e != nil){
		logmsg(e);
		return;
	}
	e = game->save(g, savepath);
	if(e != nil)
		logmsg("autosave: "+e);
	animms = 0;
	mode = EXPLORE;
	screens = nil;
}

townTap(g: ref Game->State, x, y, w, h: int)
{
	items := townlist(g);
	n := len items;
	l := counterlayout(g, w, h);
	if(towntrade == "pub" && pubtables)
		n = len pubhere(g);
	a := screenmod->tapTown(l, n, townsel, x, y);
	if(a == nil)
		return;
	if(towntrade == "pub" && a.kind != Screen->T_LEAVE){
		if(pubtables){
			pubTap(g, a);
			return;
		}
		if(a.kind == Screen->T_SELL){
			pubtables = 1;
			pubwho = "";
			townsel = 0;
			townmsg = "";
			keepersays = "Sit where you like.  They'll talk if you're lucky, and they'll talk if you're buying.";
			return;
		}
	}
	id := "";
	if(townsel >= 0 && townsel < n)
		id = items[townsel].id;
	case a.kind {
	Screen->T_SELECT =>
		townsel = a.index;
		if(a.index >= 0 && a.index < n)
			keeperadvise(g, items[a.index].id);
	Screen->T_BUY =>
		if(towntrade == "inn"){
			staynight(g);
			return;
		}
		if(townselling){
			townselling = 0;
			townsel = 0;
			townmsg = "What will you buy?";
			keepersay(g, Keepers->BUYING, "");
			return;
		}
		if(id == ""){
			townmsg = "Choose something to buy.";
			keepersay(g, Keepers->NOTHING, "");
			return;
		}
		e := game->buyfrom(g, towntrade, id);
		if(e != nil){
			townmsg = e;
			if(e == "sold out")
				keepersay(g, Keepers->NONELEFT, id);
			else
				keepersay(g, Keepers->POOR, id);
		}else{
			playsfx("coin", g);
			keepersay(g, Keepers->BOUGHT, id);
			it := data->finditem(cat, id);
			if(it != nil)
				townmsg = "Bought "+it.name;
			else
				townmsg = "Bought "+id;
			e = game->save(g, savepath);
			if(e != nil)
				townmsg += "  save: "+e;
		}
	Screen->T_SELL =>
		if(!townselling){
			townselling = 1;
			townsel = 0;
			townmsg = "What will you sell?  Half its price.";
			keepersay(g, Keepers->SELLING, "");
			return;
		}
		if(id == ""){
			townmsg = "Choose something to sell.";
			keepersay(g, Keepers->NOTHING, "");
			return;
		}
		e := game->sell(g, id);
		if(e != nil)
			townmsg = e;
		else{
			playsfx("coin", g);
			keepersay(g, Keepers->SOLD, id);
			it := data->finditem(cat, id);
			if(it != nil)
				townmsg = "Sold "+it.name;
			else
				townmsg = "Sold "+id;
			if(townsel >= len townlist(g))
				townsel = len townlist(g) - 1;
			if(townsel < 0)
				townsel = 0;
			e = game->save(g, savepath);
			if(e != nil)
				townmsg += "  save: "+e;
		}
	Screen->T_LEAVE =>
		e := game->save(g, savepath);
		if(e != nil)
			logmsg("autosave: "+e);
		popscreen();
	}
}

showend(g: ref Game->State)
{
	endtitle = "THE VAULT IS SILENT";
	endlines = "The ash warden is down." :: nil;
	if(g != nil && g.run != nil){
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil)
				endlines = appendstr(endlines,
					m.c.name+"  level "+string m.c.level);
		}
		endlines = appendstr(endlines,
			"gold "+string g.run.gold);
	}
	mode = RUNEND;
	screens = nil;
}

finishbattle(g: ref Game->State)
{
	# Ending a battle now means showing its results;
	# the rest of the old finish waits in dismissresults.
	if(g != nil && g.battle != nil)
		showresults(g);
}

# What the end of the party says: where it fell, and who was in it.
fallen(g: ref Game->State): list of string
{
	out: list of string;
	where := "";
	if(g.walk != nil && g.walk.f != nil)
		where = g.walk.f.name;
	if(where != "")
		out = "The party fell in " + where + "." :: nil;
	else
		out = "The party has fallen." :: nil;
	if(g.run != nil)
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil)
				out = appendstr(out, m.c.name + "  " + m.c.calling +
					"  level " + string m.c.level);
		}
	return out;
}

# The buttons under a fight's results.  A lost one offers the last save, if
# there is one, and the title.
resultbuttons(): list of string
{
	if(resultres != Battle->DEFEAT)
		return "CONTINUE" :: nil;
	if(lastsave != nil)
		return "CONTINUE" :: "TITLE" :: nil;
	return "TITLE" :: nil;
}

showresults(g: ref Game->State)
{
	if(g == nil || g.battle == nil)
		return;
	res := battlemod->result(g.battle);
	recorddeed(g, res);
	resulttitle = "VICTORY";
	if(res == Battle->DEFEAT)
		resulttitle = "GAME OVER";
	else if(res == Battle->FLED)
		resulttitle = "FLED";
	lines: list of string;
	gold := 0;
	for(l := g.battle.log; l != nil; l = tl l){
		ev := hd l;
		if(ev == nil)
			continue;
		case ev.kind {
		Battle->EVXP =>
			lines = (ev.text + "  +" + string ev.amount + " XP") :: lines;
		Battle->EVMESSAGE =>
			if(ev.text == "level up" && ev.actor >= 0 &&
				ev.actor < len g.battle.units &&
				g.battle.units[ev.actor] != nil &&
				g.battle.units[ev.actor].c != nil)
				lines = (g.battle.units[ev.actor].c.name +
					"  LEVEL UP!") :: lines;
		Battle->EVGOLD =>
			gold += ev.amount;
		Battle->EVLOOT =>
			nm := ev.text;
			it := data->finditem(cat, ev.text);
			if(it != nil)
				nm = it.name;
			lines = ("FOUND  " + nm) :: lines;
		}
	}
	if(res == Battle->DEFEAT)
		lines = fallen(g);
	if(gold > 0 && res != Battle->DEFEAT)
		lines = appendstr(lines, "GOLD  +" + string gold);
	bosses: list of string;
	for(i := 0; i < len g.battle.units; i++){
		u := g.battle.units[i];
		if(u != nil && u.side == Battle->ENEMY && u.boss && u.c.hp <= 0)
			bosses = u.c.name :: bosses;
	}
	passenger := g.bst != nil && g.bst.item == "passenger";
	resultres = game->endbattle(g);
	if(passenger && resultres == Battle->VICTORY){
		unshadowed(g);
		befell(g, "slew", partylead(g), "the Dark Passenger", g.walk.f.name);
	}else if(passenger)
		shadowwalk = nil;	# it goes back into the walls
	if(resultres == Battle->VICTORY)
		for(; bosses != nil; bosses = tl bosses)
			befell(g, "slew", partylead(g), history->midplace(hd bosses), g.walk.f.name);
	if(resultres != Battle->DEFEAT)
		for(i = 0; i < len g.run.party; i++)
			if(g.run.party[i].c.hp <= 0)
				befell(g, "lost", g.run.party[i].c.name, "", g.walk.f.name);
	if(resultres != Battle->DEFEAT)
		for(i = 0; i < len g.run.party; i++)
			if(g.run.party[i].c.hp <= 0)
				lines = appendstr(lines, g.run.party[i].c.name +
					"  IS DOWN: RAISE THEM OR REST AT AN INN");
	lastsave = nil;
	if(resultres == Battle->DEFEAT){
		e: string;
		(lastsave, e) = game->loadrun(cat, savepath);
		if(lastsave == nil)
			logmsg("no save to reload: " + e);
	}
	for(dl := g.drops; dl != nil; dl = tl dl)
		lines = appendstr(lines, "LOOT  " + hd dl);
	resultlines = lines;
	resultat = animms;
	resulttold = listlenstr(lines);
	battleover = 0;
	clearfx();
	if(bui != nil)
		bui->quiet();
	pushscreen(RESULTS);
	if(resultres == Battle->VICTORY && use3d && soak == 0){
		resulttold = 0;
		writeresultscene("won");
	}
}

dismissresults(g: ref Game->State)
{
	popscreen();
	res := resultres;
	if(res == Battle->VICTORY && g != nil && g.run != nil &&
		g.run.complete){
		e := game->returnTrail(g, 1);
		if(e != nil){
			logmsg(e);
			e = game->save(g, savepath);
			showend(g);
			return;
		}
		e = game->save(g, savepath);
		if(e != nil)
			logmsg("autosave: "+e);
		logmsg("a path out of the vault opens");
		mode = EXPLORE;
		screens = nil;
		return;
	}
	if(res == Battle->VICTORY || res == Battle->FLED){
		if(res == Battle->VICTORY){
			logmsg("battle won");
			after = "win";
		}else
			logmsg("battle fled");
		for(dl := g.drops; dl != nil; dl = tl dl)
			logmsg("loot: "+hd dl);
		e := game->save(g, savepath);
		if(e != nil)
			logmsg("autosave: "+e);
		if(res == Battle->VICTORY && startlevelup(g))
			return;
		popscreen();
		return;
	}
	if(res == Battle->DEFEAT){
		logmsg("party defeated");
		screens = nil;
		mode = TITLE;
		if(lastsave != nil){
			nextgame = lastsave;
			lastsave = nil;
			mode = EXPLORE;
			logmsg("reloaded the last save");
		}
		return;
	}
	popscreen();
}

drawBattle(b: ref Draw9->Batch, g: ref Game->State, w, h: int)
{
	if(g == nil || g.battle == nil || g.flow == nil)
		return;
	if(use3d)
		bui->draw3d(b, bui->layout(w, h, g.battle), g, animms);
	else
		bui->draw(b, bui->layout(w, h, g.battle), g, animms);
}

shapecode(id, s: string, targeted: int): int
{
	c := 'r';
	case id {
	"grout-rat" =>		c = 'r';
	"briar-hound" or "bone-stalker" =>	c = 'h';
	"glowmoth" or "cinder-wisp" =>		c = 'm';
	"carrion-crow" or "ash-drake" =>	c = 'c';
	"cistern-eel" or "mire-leech" =>	c = 'e';
	"hollow-pilgrim" or "drowned-cantor" =>	c = 'p';
	"vault-sentinel" or "iron-reaver" =>	c = 's';
	"ash-warden" =>		c = 'w';
	"pen-whelp" =>		c = 'k';
	"stitched-hound" =>	c = 'd';
	"vat-born" =>		c = 'v';
	"graft-mother" =>	c = 'g';
	"first-litter" =>	c = 'l';
	"rust-tender" =>	c = 't';
	"lens-wisp" =>		c = 'o';
	"pale-attendant" =>	c = 'a';
	"custodian" =>		c = 'z';
	"dark-passenger" =>	c = 'n';
	* =>
		case s {
		"flyer" =>	c = 'm';
		"eel" =>	c = 'e';
		"pilgrim" =>	c = 'p';
		"sentinel" =>	c = 's';
		"warden" =>	c = 'w';
		}
	}
	if(targeted)
		c = c - 'a' + 'A';
	return c;
}

# Drop any battle fx tag from the last fight.  The scene kind
# carries fxtag/fxseq to the web view, and fxseq also advances
# outside battle (level-up taps), so a surviving tag fired a
# phantom spell on the first frame of the next battle.
clearfx()
{
	fxseq++;
	fxtag = "";
	fxability = "";
	fxenemies = 0;
	fxdmg = 0;
	fxparty = -1;
	fxfell = 0;
	throwms = 0;
	fxhurts = "";
	fxheroes = "";
	fxmiss = 0;
	fxmissed = 0;
	fxstruck = 0;
	fxaim = -1;
	helduntil = 0;
	turnat = 0;
}

resultsTest(g: ref Game->State, w, h: int): int
{
	if(g == nil || g.battle == nil || g.flow == nil)
		return 0;
	if(bui == nil)
		bui = load BattleUI BattleUI->PATH;
	if(flowmod == nil)
		flowmod = load Flow Flow->PATH;
	if(battlemod == nil)
		battlemod = load Battle Battle->PATH;
	if(bui == nil || flowmod == nil || battlemod == nil)
		return 0;
	mode = EXPLORE;
	screens = nil;
	pushscreen(BATTLE);
	battleover = 0;
	for(i := 0; i < len g.battle.units; i++){
		u := g.battle.units[i];
		if(u != nil && u.side == Battle->ENEMY && u.c != nil)
			u.c.hp = 1;
	}
	for(tries := 0; tries < 24 &&
		battlemod->result(g.battle) == Battle->ONGOING; tries++){
		settle(g);
		if(battleover)
			break;
		l := bui->layout(w, h, g.battle);
		if(l == nil)
			return 0;
		if(flowmod->modeof(g.flow) == Flow->TARGET){
			for(i = 0; i < len g.battle.units; i++){
				u := g.battle.units[i];
				if(u != nil && u.side == Battle->ENEMY &&
					u.c != nil && u.c.hp > 0){
					battleTap(g, l.units[i].x + 2,
						l.units[i].y + 2, w, h);
					break;
				}
			}
		}else
			battleTap(g, l.commands[0].x + 2,
				l.commands[0].y + 2, w, h);
	}
	bits := 0;
	if(battlemod->result(g.battle) != Battle->ONGOING &&
		g.battle != nil && battleover && fxtag != "")
		bits |= 1;
	showresults(g);
	hasxp := 0;
	for(rl := resultlines; rl != nil; rl = tl rl)
		if(hd rl != nil && len (hd rl) > 3 &&
			(hd rl)[len (hd rl) - 2:] == "XP")
			hasxp = 1;
	if(mode == RESULTS && hasxp && tellingtest(g, w, h))
		bits |= 2;
	dismissresults(g);
	if(g.battle == nil && mode == EXPLORE)
		bits |= 4;
	return bits;
}

# The results are told a line at a time, and a tap tells the rest and
# leaves them up.
tellingtest(g: ref Game->State, w, h: int): int
{
	n := listlenstr(resultlines);
	resulttold = 0;
	resultat = animms;
	if(!telling() || told() != nil)
		return 0;
	tickbattle(g);
	if(resulttold != 0)
		return 0;
	for(i := 0; i < 10 && resulttold == 0; i++)
		tickbattle(g);
	if(resulttold != 1 || listlenstr(told()) != 1 || hd told() != hd resultlines)
		return 0;
	tap(g, ref Input->Event(Input->TAP, w/2, h/2, w/2, h/2, 0, 0, ""), w, h);
	return mode == RESULTS && resulttold == n && !telling() &&
		tellsound("A  LEVEL UP!") == "level" && tellsound("GOLD  +5") == "gold" &&
		tellsound("FOUND  CAP") == "loot" && tellsound("LOOT  CAP") == "loot" && tellsound("A  +5 XP") == "xp";
}

# Victory with level-up points waiting: results show, dismiss
# enters the level-up screen, spending and finishing returns
# to explore.  Bits: 1 results shown, 2 level-up entered,
# 4 back in explore with the battle cleared.
resultsLevelTest(g: ref Game->State, w, h: int): int
{
	if(g == nil || g.battle == nil || g.flow == nil)
		return 0;
	if(bui == nil)
		bui = load BattleUI BattleUI->PATH;
	if(flowmod == nil)
		flowmod = load Flow Flow->PATH;
	if(battlemod == nil)
		battlemod = load Battle Battle->PATH;
	if(bui == nil || flowmod == nil || battlemod == nil)
		return 0;
	mode = EXPLORE;
	screens = nil;
	pushscreen(BATTLE);
	battleover = 0;
	if(g.run != nil)
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil)
				m.c.xp = 100000;
		}
	for(j := 0; j < len g.battle.units; j++){
		u := g.battle.units[j];
		if(u != nil && u.side == Battle->ENEMY && u.c != nil)
			u.c.hp = 1;
	}
	for(tries := 0; tries < 24 &&
		battlemod->result(g.battle) == Battle->ONGOING; tries++){
		settle(g);
		if(battleover)
			break;
		l := bui->layout(w, h, g.battle);
		if(l == nil)
			return 0;
		if(flowmod->modeof(g.flow) == Flow->TARGET){
			for(i = 0; i < len g.battle.units; i++){
				u := g.battle.units[i];
				if(u != nil && u.side == Battle->ENEMY &&
					u.c != nil && u.c.hp > 0){
					battleTap(g, l.units[i].x + 2,
						l.units[i].y + 2, w, h);
					break;
				}
			}
		}else
			battleTap(g, l.commands[0].x + 2,
				l.commands[0].y + 2, w, h);
	}
	bits := 0;
	showresults(g);
	if(mode == RESULTS)
		bits |= 1;
	dismissresults(g);
	if(mode == LEVELUP)
		bits |= 2;
	for(guard := 0; mode == LEVELUP && guard < 40; guard++){
		spent := 0;
		if(g.run != nil && levelmember >= 0 &&
			levelmember < len g.run.party){
			m := g.run.party[levelmember];
			if(m != nil && m.c != nil)
				for(s := 0; s < 5 && m.c.points > 0; s++)
					if(game->level(g, levelmember, s))
						spent = 1;
		}
		if(!spent)
			break;
		levelDone(g);
	}
	if(g.battle == nil && mode == EXPLORE)
		bits |= 4;
	return bits;
}

# A lost battle: results show, dismiss reloads the last save
# or falls back to the title, never a dead screen.
# Bits: 1 results shown, 2 dismissed to a clean mode.
resultsDefeatTest(g: ref Game->State, w, h: int): int
{
	if(g == nil || g.battle == nil || g.flow == nil)
		return 0;
	if(bui == nil)
		bui = load BattleUI BattleUI->PATH;
	if(flowmod == nil)
		flowmod = load Flow Flow->PATH;
	if(battlemod == nil)
		battlemod = load Battle Battle->PATH;
	if(bui == nil || flowmod == nil || battlemod == nil)
		return 0;
	mode = EXPLORE;
	screens = nil;
	pushscreen(BATTLE);
	battleover = 0;
	if(g.run != nil)
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil){
				m.c.hp = 1;
				m.c.stats.physical = 1;
			}
		}
	for(j := 0; j < len g.battle.units; j++){
		u := g.battle.units[j];
		if(u != nil && u.side == Battle->ENEMY && u.c != nil)
			u.c.hp = 100000;
	}
	for(tries := 0; tries < 60 &&
		battlemod->result(g.battle) == Battle->ONGOING; tries++){
		settle(g);
		if(battleover)
			break;
		l := bui->layout(w, h, g.battle);
		if(l == nil)
			return 0;
		if(flowmod->modeof(g.flow) == Flow->TARGET){
			for(i = 0; i < len g.battle.units; i++){
				u := g.battle.units[i];
				if(u != nil && u.side == Battle->ENEMY &&
					u.c != nil && u.c.hp > 0){
					battleTap(g, l.units[i].x + 2,
						l.units[i].y + 2, w, h);
					break;
				}
			}
		}else
			battleTap(g, l.commands[0].x + 2,
				l.commands[0].y + 2, w, h);
	}
	if(battlemod->result(g.battle) != Battle->DEFEAT)
		return 0;
	bits := 0;
	showresults(g);
	if(resulttitle == "GAME OVER" && resultlines != nil)
		bits |= 4;
	# A tap off the buttons leaves it up; a button closes it.
	tap(g, ref Input->Event(Input->TAP, 2, h/2, 2, h/2, 0, 0, ""), w, h);
	if(mode == RESULTS)
		bits |= 8;
	if(mode == RESULTS)
		bits |= 1;
	dismissresults(g);
	if((mode == EXPLORE || mode == TITLE) && screens == nil)
		bits |= 2;
	return bits;
}

# A night at the inn after the hurt party was drawn: 1 it is whole, 2 and its
# strip is due to be drawn again.
# A trap's ambush, won: the screens it leaves.
ambushTest(g: ref Game->State): string
{
	mode = EXPLORE;
	screens = nil;
	battleover = 1;		# as the fight before it left it
	joinbattle(g, ref Explore->Step(Explore->ENCOUNTER, 0, 2, "", "grout-rat"));
	if(mode != BATTLE || battleover || g.battle == nil)
		return "no fight";
	for(i := 0; i < len g.battle.units; i++)
		if(g.battle.units[i].side == Battle->ENEMY)
			g.battle.units[i].c.hp = 0;
	g.battle.result = Battle->VICTORY;
	# The last hero, who was being looked at, goes down in it.
	partysel = len g.run.party - 1;
	g.battle.units[partysel].c.hp = 0;
	showresults(g);
	dismissresults(g);
	if(partysel >= len g.run.party)
		return "looking at no one";
	return modename(mode);
}

# An evening at the public house, by its buttons: "" if it went as it should.
pubTest(g: ref Game->State, dir: string): string
{
	savepath = dir;
	if(game->entertown(g) != nil)
		return "no town";
	for(pl := game->townplaces(g.run.seed); pl != nil; pl = tl pl)
		if((hd pl).name == "pub"){
			g.walk.x = (hd pl).x;
			g.walk.y = (hd pl).y;
		}
	mode = EXPLORE;
	screens = nil;
	shopdoor(g);
	if(mode != TOWN || towntrade != "pub" || roomText()[0:13] != "kind shop-pub")
		return "the door does not open";
	if(len townlist(g) != 5)
		return "the bar sells " + string len townlist(g);
	l := counterlayout(g, 1024, 600);
	g.run.gold = 100;
	townTap(g, l.buy.x + 2, l.buy.y + 2, 1024, 600);
	if(g.run.gold >= 100)
		return "no drink bought";
	townTap(g, l.sell.x + 2, l.sell.y + 2, 1024, 600);
	if(!pubtables)
		return "no tables";
	l = counterlayout(g, 1024, 600);
	here := pubhere(g);
	gold := g.run.gold;
	townTap(g, l.buy.x + 2, l.buy.y + 2, 1024, 600);
	if(g.run.gold != gold)
		return "a round for nobody";
	for(i := 0; i < len here; i++){
		townTap(g, l.rows[i].x + 2, l.rows[i].y + 2, 1024, 600);
		want := "kind shop-pub-" + here[i];
		if(pubwho != here[i] || roomText()[0:len want] != want || g.run.gold != gold)
			return "not sitting with " + here[i];
	}
	n := len g.run.rumors;
	townTap(g, l.buy.x + 2, l.buy.y + 2, 1024, 600);
	if(g.run.gold >= gold || len g.run.rumors != n + 1 || keepersays != (hd g.run.rumors).text)
		return "the round bought nothing";
	townTap(g, l.sell.x + 2, l.sell.y + 2, 1024, 600);
	if(pubtables || pubwho != "" || towntrade != "pub")
		return "not back at the bar";
	townTap(g, l.retire.x + 2, l.retire.y + 2, 1024, 600);
	if(mode != EXPLORE)
		return "still inside";
	return "";
}

# CONTINUE on the title with a party that fell: how many of the run it
# goes on with are alive.
wipedTest(g: ref Game->State, dir: string, w, h: int): int
{
	savepath = dir;
	if(game->save(g, savepath) != nil)
		return -1;
	for(i := 0; i < len g.run.party; i++)
		g.run.party[i].c.hp = 0;
	mode = TITLE;
	nextgame = nil;
	r := uimod->titleLayout(w, h).rows[1];
	titleTap(g, r.x + r.w/2, r.y + r.h/2, w, h);
	if(nextgame == nil || mode != EXPLORE)
		return -2;
	partysel = 3;
	b := adopt();
	if(partysel != 0 || nextgame != nil)
		return -3;
	n := 0;
	for(i = 0; i < len b.run.party; i++)
		if(b.run.party[i].c.hp > 0)
			n++;
	return n;
}

innTest(g: ref Game->State): int
{
	if(g == nil || g.run == nil)
		return 0;
	mode = EXPLORE;
	c := g.run.party[0].c;
	c.hp = 1;
	g.run.gold = 20;
	stripdrawn = stripof(g);
	if(stripstale(g))
		return 0;
	screens = nil;
	handlestep(g, ref Explore->Step(Explore->REST, 0, 1, "", ""));
	# The door only asks: nothing is paid or healed yet.
	bits := 0;
	if(mode == TOWN && towntrade == "inn" && c.hp == 1 && g.run.gold == 20)
		bits |= 4;
	l := counterlayout(g, 1024, 600);
	townTap(g, l.buy.x + 2, l.buy.y + 2, 1024, 600);
	if(c.hp == rules->charmaxhp(c) && g.run.gold == 12)
		bits |= 1;
	if(stripstale(g))
		bits |= 2;
	return bits;
}

partyhp(st: ref Battle->State, but: int): int
{
	n := 0;
	for(i := 0; i < len st.units; i++)
		if(i != but && st.units[i].side == Battle->PARTY)
			n += st.units[i].c.hp;
	return n;
}

# A skill that needs no target, used by tapping it, and then a guard: what is
# wrong with what each is shown as, or "".
shownTest(g: ref Game->State, w, h: int): string
{
	if(g == nil || g.battle == nil || g.flow == nil)
		return "no battle";
	mode = BATTLE;
	battleover = 0;
	clearfx();
	st := g.battle;
	used := "";
	for(k := 0; k < 40 && used == ""; k++){
		settle(g);
		if(flowmod->modeof(g.flow) != Flow->COMMAND)
			return "no hero to command";
		who := battlemod->current(st);
		l := bui->layout(w, h, st);
		if(st.units[who].c.calling != "mender" && st.units[who].c.calling != "Mender"){
			battleTap(g, l.commands[Battle->GUARD].x + 2, l.commands[Battle->GUARD].y + 2, w, h);
			continue;
		}
		for(i := 0; i < len st.units; i++)
			if(st.units[i].side == Battle->PARTY)
				st.units[i].c.hp = 1 + i;
		st.units[who].c.magic = 50;
		battleTap(g, l.commands[Battle->MAGIC].x + 2, l.commands[Battle->MAGIC].y + 2, w, h);
		row := 0;
		for(ids := flowmod->abilities(g.flow); ids != nil && hd ids != "field-dressing"; ids = tl ids)
			row++;
		if(ids == nil)
			return "the mender knows no field dressing";
		r := bui->choices(l, listlenstr(flowmod->abilities(g.flow)))[row];
		battleTap(g, r.x + 30, r.y + r.h/2, w, h);
		used = fxability;
		if(used == "")
			used = "nothing";
	}
	if(used != "field-dressing")
		return "field dressing was shown as " + used;
	n := 0;
	(nil, got) := sys->tokenize(fxheroes, ",");
	for(; got != nil; got = tl got)
		if(int hd got > 0)
			n++;
	if(n < 2)
		return "what each hero got back was not sent: " + fxheroes;
	settle(g);
	l := bui->layout(w, h, st);
	battleTap(g, l.commands[Battle->GUARD].x + 2, l.commands[Battle->GUARD].y + 2, w, h);
	if(fxtag != "guard" || fxability != "")
		return "a guard was shown as " + fxtag + " " + fxability;
	return "";
}

# A fight taken a turn at a time: what is wrong with how it is shown, or "".
turnsTest(g: ref Game->State, w, h: int): string
{
	if(g == nil || g.battle == nil || g.flow == nil)
		return "no battle";
	if(bui == nil)
		bui = load BattleUI BattleUI->PATH;
	if(flowmod == nil)
		flowmod = load Flow Flow->PATH;
	if(battlemod == nil)
		battlemod = load Battle Battle->PATH;
	mode = BATTLE;
	battleover = 0;
	clearfx();
	st := g.battle;
	hurt := 0;
	aimed := 0;
	for(i := 0; i < len st.units; i++)
		if(st.units[i].side == Battle->ENEMY){
			st.units[i].back = 0;
			st.units[i].c.hp += 60;
		}
	for(turns := 0; turns < 40 && !battleover; turns++){
		seq := fxseq;
		log := st.log;
		who := battlemod->current(st);
		if(flowmod->modeof(g.flow) == Flow->FOES){
			hp := partyhp(st, -1);
			l := bui->layout(w, h, st);
			battleTap(g, l.commands[0].x + 2, l.commands[0].y + 2, w, h);
			if(st.log != log || flowmod->modeof(g.flow) != Flow->FOES)
				return "a tap acted on a foe's turn";
			foeturn(g);
			for(el := st.log; el != nil && el != log; el = tl el)
				if((hd el).actor >= 0 && (hd el).actor != who)
					return "two took one turn";
			if(partyhp(st, -1) < hp){
				hurt++;
				if(fxseq == seq || fxtag != "foe" || fxenemies == 0)
					return "a hero was hurt with no attacker shown";
				if(g.flow.message == "")
					return "a hero was hurt with nothing said";
			}
			continue;
		}
		hp := partyhp(st, who);
		l := bui->layout(w, h, st);
		battleTap(g, l.commands[0].x + 2, l.commands[0].y + 2, w, h);
		aim := -1;
		place := -1;
		n := 0;
		for(i = 0; i < len st.units; i++)
			if(st.units[i].side == Battle->ENEMY && st.units[i].c.hp > 0){
				aim = i;
				place = n++;
			}
		if(aim < 0)
			return "no one to fight";
		x := l.units[aim].x + 2;
		y := l.units[aim].y + 2;
		if(g.flow.target != aim)
			battleTap(g, x, y, w, h);
		if(g.flow.target != aim)
			return "the last monster was not selected";
		battleTap(g, x, y, w, h);
		if(st.log == log)
			return "the hero did nothing";
		if(partyhp(st, who) < hp)
			return "a hero was hurt on another hero's turn";
		if(fxtag != "hit" || fxaim != place)
			return "the blow was shown on place " + string fxaim +
				" and not " + string place;
		if((st.units[aim].c.hp <= 0) != ((fxfell >> place) & 1))
			return "a beaten monster was not shown to fall, or one was that stands";
		if(fxfell != 0 && (helduntil - animms < FALLSHOW + DISSOLVE || turnat < helduntil))
			return "the next turn does not wait for the fallen";
		if(helduntil == 0 || len heldrow != n)
			return "the monsters did not stay for the blow";
		if(n > 1)
			aimed++;
	}
	if(hurt == 0)
		return "no foe ever hurt a hero";
	if(aimed == 0)
		return "there was never a choice of monster";
	return "";
}

fxClearTest(): int
{
	fxtag = "hit";
	fxability = "cleave";
	fxenemies = 3;
	fxdmg = 12;
	old := fxseq;
	clearfx();
	return fxtag == "" && fxability == "" && fxenemies == 0 &&
		fxdmg == 0 && fxseq != old;
}

# The standing monsters as the scene has them: a letter each, a capital for the
# one being aimed at, and how each stands.
foerow(st: ref Battle->State, tgt: int): (string, string)
{
	erow := "";
	# How each stands: 1 in the back row, and 2 more for a boss or 4 more
	# for one under half its health, which the music goes by.
	ranks := "";
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u == nil || u.side != Battle->ENEMY || u.c == nil || u.c.hp <= 0)
			continue;
		ch := array[1] of byte;
		ch[0] = byte shapecode(u.c.calling, u.shape, i == tgt);
		erow += string ch;
		rank := battlemod->covered(st, i);
		if(u.boss && u.c.hp * 2 < u.maxhp)
			rank += 4;
		else if(u.boss)
			rank += 2;
		ranks += string rank;
	}
	if(erow == ""){
		erow = ".";
		ranks = "0";
	}
	return (erow, ranks);
}

writebattlescene(g: ref Game->State)
{
	if(scenefd == nil || g == nil || g.battle == nil)
		return;
	kind := "battle-dungeon";
	if(g.walk != nil && g.walk.f != nil){
		if(g.walk.f.outdoor || g.walk.f.id == "trail")
			kind = "battle-trail";
		else if(g.walk.f.id == "cistern" || g.walk.f.material == "plank")
			kind = "battle-cistern";
		else if(g.walk.f.material == "alloy")
			kind = "battle-ruin";
		else if(g.walk.f.material == "brood")
			kind = "battle-pens";
		else if(g.walk.f.id == "ash-vault" || g.walk.f.material == "metal")
			kind = "battle-vault";
	}
	st := g.battle;
	tgt := -1;
	if(g.flow != nil && flowmod->modeof(g.flow) == Flow->TARGET)
		tgt = g.flow.target;
	(erow, ranks) := foerow(st, tgt);
	if(helduntil > 0 && tgt < 0)
		(erow, ranks) = (heldrow, heldranks);
	if(fxseq > 0 && fxtag != ""){
		kind += ":" + fxtag + ":" + string fxseq + ":" + string fxenemies + ":" + string fxdmg;
		if(fxability != "")
			kind += ":" + fxability;
		else
			kind += ":";
		kind += ":" + string fxparty + ":" + string fxaim +
			":" + string fxstruck + ":" + string fxfell + ":" + fxhurts +
			":" + fxheroes + ":" + string fxmiss + ":" + string fxmissed;
	}
	# The party stands on the battle stage too (backs to the
	# camera, Phantasy Star style): send living members' callings.
	prow := "";
	if(g.run != nil)
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m == nil || m.c == nil || m.c.hp <= 0)
				continue;
			if(prow != "")
				prow += " ";
			prow += m.c.calling;
			# and what is in their hand
			held := battlemod->weapontype(data->finditem(g.cat, m.c.weapon));
			prow += "/" + held;
			# and what they wear, for the view to dress them in
			prow += battlemod->worn(g.cat, m.c);
		}
	# The whole party's hit points, fallen members counting 0, for the
	# view to weigh a blow by; its music goes by the odds.
	hp := 0;
	hpmax := 0;
	if(g.run != nil && rules != nil)
		for(i = 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m == nil || m.c == nil)
				continue;
			if(m.c.hp > 0)
				hp += m.c.hp;
			hpmax += rules->charmaxhp(m.c);
		}
	text := sys->sprint("kind %s\nmap %d 2\nrow %s\nrow %s\nparty %s\nhp %d %d\nodds %d\ncamera 0 1900 3900 0 0\nlight 0 2600 2200 1000 720 380 1000\n",
		kind, len erow, erow, ranks, prow, hp, hpmax, battlemod->odds(st));
	by := array of byte text;
	if(sys->write(scenefd, by, len by) != len by)
		sys->fprint(stderr, "vaultfall: short battle scene write\n");
}

screenparty(g: ref Game->State): array of ref Screen->PartyMember
{
	if(g == nil || g.run == nil)
		return nil;
	a := array[len g.run.party] of ref Screen->PartyMember;
	for(i := 0; i < len a; i++){
		m := g.run.party[i];
		if(m == nil)
			continue;
		a[i] = ref Screen->PartyMember(m.c, m.abilities);
	}
	return a;
}

uistrip(g: ref Game->State): array of ref Ui->Member
{
	if(g == nil || g.run == nil || rules == nil)
		return nil;
	a := array[len g.run.party] of ref Ui->Member;
	for(i := 0; i < len a; i++){
		m := g.run.party[i];
		if(m == nil || m.c == nil)
			continue;
		c := m.c;
		a[i] = ref Ui->Member(c.name, c.calling, c.level, c.xp, c.hp,
			rules->charmaxhp(c),
			c.magic, rules->charmaxmagic(c), c.psycho,
			rules->charmaxpsycho(c));
	}
	return a;
}

writetitlescene()
{
	if(scenefd == nil)
		return;
	if(scenefloor == "title")
		return;
	scenefloor = "title";
	scenemap = "";
	by := array of byte "kind title\n";
	sys->write(scenefd, by, len by);
}

writevictoryscene(statping: int)
{
	if(scenefd == nil)
		return;
	tag := "victory";
	if(statping > 0)
		tag = "victory:stat:" + string statping;
	if(statping == 0 && scenefloor == "victory")
		return;
	scenefloor = "victory";
	scenemap = "";
	by := array of byte ("kind " + tag + "\n");
	sys->write(scenefd, by, len by);
}

# A won fight's results, as they are told: what the line is, for its sound.
writeresultscene(what: string)
{
	if(scenefd == nil || !use3d)
		return;
	scenefloor = "results";
	scenemap = "";
	by := array of byte ("kind victory:" + what + ":" + string ++resultseq + "\n");
	sys->write(scenefd, by, len by);
}

# The party's end has a song of its own.
writeoverscene()
{
	if(scenefd == nil || scenefloor == "gameover")
		return;
	scenefloor = "gameover";
	scenemap = "";
	by := array of byte "kind gameover\n";
	sys->write(scenefd, by, len by);
}

# A sound goes with the scene as it is, whoever is in it.
playsfx(tag: string, g: ref Game->State)
{
	sfxseq++;
	sfxtag = tag;
	if(use3d && mode == TOWN)
		writeroomscene();
	else if(use3d && g != nil && g.walk != nil)
		writescene(g, g.walk);
}

# What the view is told at a counter: whose room it is, any sound, and the
# shop's mood, which its music goes by: "shop-smith:buy:7:high".
roomText(): string
{
	s := "kind shop-" + towntrade;
	if(towntrade == "pub" && pubwho != "")
		s += "-" + pubwho;
	if(sfxseq > 0 && sfxtag != "")
		s += ":" + sfxtag + ":" + string sfxseq;
	else
		s += "::";
	return s + ":" + townair + "\n";
}

writeroomscene()
{
	if(scenefd == nil)
		return;
	by := array of byte roomText();
	if(sys->write(scenefd, by, len by) != len by)
		sys->fprint(stderr, "vaultfall: scene: %r\n");
}

floorkind(f: ref Explore->Floor): string
{
	if(f.material == "alloy")
		return "ruin";
	if(f.material == "brood")
		return "pens";
	if(f.depth >= 7)
		return "abyss";
	if(f.id == "town")
		return "town";
	if(f.outdoor)
		return "trail";
	if(f.material == "plank")
		return "cistern";
	if(f.material == "metal")
		return "vault";
	if(f.material == "stone")
		return "stair";
	return "dungeon";
}

writescene(g: ref Game->State, w: ref Explore->Walk)
{
	if(scenefd == nil || w == nil || w.f == nil)
		return;
	by := array of byte sceneText(g, w);
	if(sys->write(scenefd, by, len by) != len by)
		sys->fprint(stderr, "vaultfall: short scene write\n");
}

# The scene record for a walk: what writescene sends the 3D view.
# The name the party goes by: its first member's.
partylead(g: ref Game->State): string
{
	if(g == nil || g.run == nil || g.run.party == nil || len g.run.party == 0 ||
		g.run.party[0] == nil || g.run.party[0].c == nil)
		return "";
	return g.run.party[0].c.name;
}

# The dungeon floors the run has walked: every floor it has a state
# for but the town and the trail.
floorswalked(g: ref Game->State): int
{
	if(g == nil || g.run == nil)
		return 0;
	n := 0;
	for(l := g.run.floors; l != nil; l = tl l){
		id := (hd l).id;
		if(id != "town" && !(len id >= 5 && id[0:5] == "trail"))
			n++;
	}
	return n;
}

# Hand a step to the game as play would, and say what the party is told.
# A step as the loop runs it, and what the message window shows after:
# "MESSAGE <n>: <text>" while it is up, then "EXPLORE" once each message
# has been closed by a tap.
# One small event, answered and read to its end: what was shown, and where
# it leaves the party.
eventTest(g: ref Game->State, id: string, yes: int): string
{
	mode = EXPLORE;
	screens = nil;
	says = nil;
	forget();
	e := eventmod->paired(cat, id);
	if(e == nil || !begin(g, e :: nil))
		return "NOTHING";
	out := "";
	if(mode == CONFIRM){
		out = "ASKED: " + confirmPrompt + "\n";
		cl := asklayout(g, 640, 480);
		r := cl.no;
		if(yes)
			r = cl.yes;
		confirmTap(g, r.x + 2, r.y + 2, 640, 480);
	}
	showsays();
	for(n := 0; mode == MESSAGE && n < 10; n++){
		out += "MESSAGE: " + hd says + "\n";
		closesay(g);
	}
	return out + modename(mode);
}

# The party learns enough for a level outside a fight, with something to read
# about it: the screens that follow, and what comes once points are kept back.
risenTest(g: ref Game->State): string
{
	mode = EXPLORE;
	screens = nil;
	says = nil;
	foes = nil;
	risen(g);
	c := g.run.party[0].c;
	c.level++;
	c.points += 2;
	say("A trap is disarmed.");
	showsays();
	risen(g);
	out := modename(mode);
	closesay(g);
	risen(g);
	out += " " + modename(mode);
	for(n := 0; mode == LEVELUP && n < 10; n++)
		levelDone(g);
	risen(g);
	out += " " + modename(mode);
	if(c.points > 0)
		out += " kept";
	return out;
}

messageTest(g: ref Game->State, step: ref Explore->Step): string
{
	mode = EXPLORE;
	screens = nil;
	says = nil;
	handlestep(g, step);
	showsays();
	out := "";
	for(n := 0; mode == MESSAGE && n < 10; n++){
		out += "MESSAGE " + string len says + ": " + hd says + "\n";
		dismisssay();
	}
	if(mode == EXPLORE)
		out += "EXPLORE";
	return out;
}

# The party screen with member selected: tap the + of a stat.  Returns the
# points they have left.
partyStatTest(g: ref Game->State, w, h, member, stat: int): int
{
	mode = EXPLORE;
	screens = nil;
	pushscreen(PARTY);
	partysel = member;
	r := screenmod->partyLayout(w, h, len g.run.party).plus[stat];
	tap(g, ref Input->Event(Input->TAP, r.x+2, r.y+2, 0, 0, 0, 0, ""), w, h);
	return g.run.party[member].c.points;
}

# The party screen with the caster selected: tap technique button k,
# then (target >= 0) that member's tab.  Returns the screen's message.
partyTechTest(g: ref Game->State, w, h, caster, k, target: int): string
{
	mode = EXPLORE;
	screens = nil;
	pushscreen(PARTY);
	partysel = caster;
	pl := screenmod->partyLayout(w, h, len g.run.party);
	r := screenmod->partyTechRects(pl, listlenstr(game->fieldtechs(g, caster)));
	if(k < 0 || k >= len r)
		return "no button";
	tap(g, ref Input->Event(Input->TAP, r[k].x+2, r[k].y+2, 0, 0, 0, 0, ""), w, h);
	if(target >= 0 && target < len pl.tab)
		tap(g, ref Input->Event(Input->TAP, pl.tab[target].x+2,
			pl.tab[target].y+2, 0, 0, 0, 0, ""), w, h);
	return partymsg;
}

# A shop's screen as a player taps it: taps are "buy", "sell", "leave"
# or a row number.  Returns the shop's last message.
shopTest(g: ref Game->State, trade: string, w, h: int, taps: list of string): string
{
	mode = EXPLORE;
	screens = nil;
	towntrade = trade;
	townsel = 0;
	townselling = 0;
	townmsg = "";
	pushscreen(TOWN);
	for(; taps != nil; taps = tl taps){
		l := counterlayout(g, w, h);
		r := l.buy;
		case hd taps {
		"buy" =>	r = l.buy;
		"sell" =>	r = l.sell;
		"leave" =>	r = l.retire;
		* =>
			k := int hd taps;
			if(k < 0 || k >= len l.rows)
				return "no row " + hd taps;
			r = l.rows[k];
		}
		townTap(g, r.x + 2, r.y + 2, w, h);
	}
	return townmsg;
}

# Test-only: whose counter a step opens, or "", and what its keeper says.
counterTest(g: ref Game->State, step: ref Explore->Step): (string, string)
{
	mode = EXPLORE;
	screens = nil;
	handlestep(g, step);
	if(mode != TOWN)
		return ("", "");
	return (towntrade, keepersays);
}

stepTest(g: ref Game->State, step: ref Explore->Step): string
{
	lastnotice = "";
	handlestep(g, step);
	return lastnotice;
}

# Test-only: what the party reads on pressing E where it stands.
lookTest(g: ref Game->State): string
{
	lastnotice = "";
	inspectat(g);
	return lastnotice;
}

# How each part of the town is built: "place build:brick 0 0 11 8", the
# first that covers a house being the one it is in.
quarterlines(g: ref Game->State, w, h: int): string
{
	ch := chronicle(g);
	if(ch == nil)
		return "";
	sq, gate: ref Game->TownPlace;
	for(pl := game->townplaces(g.run.seed); pl != nil; pl = tl pl)
		case (hd pl).name {
		"square" =>	sq = hd pl;
		"gate" =>	gate = hd pl;
		}
	if(sq == nil || gate == nil)
		return "";
	mx := gate.x;
	my := (sq.y + sq.y2) / 2;
	(x, y, x2, y2) := (array[] of { 0, mx, 0, mx, sq.x - 1 }, array[] of { 0, 0, my, my, sq.y - 1 },
		array[] of { mx, w - 1, mx, w - 1, sq.x2 + 1 }, array[] of { my, my, h - 1, h - 1, sq.y2 + 1 });
	out := "";
	for(n := History->QUARTERS - 1; n >= 0; n--){
		(style, nil) := history->quarter(ch, n);
		if(style != "")
			out += sys->sprint("place build:%s %d %d %d %d\n", style, x[n], y[n], x2[n], y2[n]);
	}
	return out;
}

# Where a floor's levels are on its map, for the 3D view to stand them one on
# the other: "level 39 0 20 14 5 3" is the next one up, 20 by 14 cells from
# (39, 0) of the map, over the ground from its cell (5, 3).
levellines(f: ref Explore->Floor): string
{
	out := "";
	for(i := 0; i < len f.levels; i++){
		l := f.levels[i];
		out += sys->sprint("level %d %d %d %d %d %d\n", l.x, l.y, l.w, l.h, l.gx, l.gy);
	}
	return out;
}

sceneText(g: ref Game->State, w: ref Explore->Walk): string
{
	kind := floorkind(w.f);
	yaw := 0;
	case w.facing {
	Explore->NORTH =>	yaw = 0;
	Explore->EAST =>	yaw = 1571;
	Explore->SOUTH =>	yaw = 3142;
	Explore->WEST =>	yaw = -1571;
	}
	# The eye is over the ground, as many storeys up as the party has climbed.
	(gx, gy) := exploremod->ground(w.f, w.x, w.y);
	up := 3200 * (exploremod->level(w.f, w.x, w.y) - 1);
	cx := gx*1000 + 500;
	cz := gy*1000 + 500;
	ocnt := 0;
	if(w.state != nil)
		for(ol := w.state.opened; ol != nil; ol = tl ol)
			ocnt++;
	# Found once a floor, when the run is at hand; a new run (the
	# map reset) finds it again.
	if(scenemap == "" || burdenfloor != w.f.id){
		sceneburden = "";
		scenetown = "";
		burdenfloor = "";
		boardread = 0;
		if(g != nil){
			burdenfloor = w.f.id;
			if(!w.f.outdoor && w.f.id != "town" && w.f.depth > 0){
				ch := chronicle(g);
				if(ch != nil)
					sceneburden = history->floorburden(ch, w.f.name, w.f.depth);
			}
			if(w.f.id == "town"){
				ch := chronicle(g);
				if(ch != nil)
					scenetown = history->problemslug(ch);
			}
		}
	}
	if(scenemap == "" || scenefloor != w.f.id || sceneopened != ocnt){
		m := sys->sprint("map %d %d\n", w.f.width, w.f.height);
		# A stair up that comes out on another floor has no daylight in it.
		(upid, nil) := game->upto(g);
		for(y := 0; y < len w.rows; y++){
			row := sceneRow(w, y);
			for(x := 0; upid != "" && x < len row; x++)
				if(row[x] == '<')
					row[x] = 'u';
			m += "row " + row + "\n";
		}
		scenefloor = w.f.id;
		sceneopened = ocnt;
		scenemap = m;
		# The far side of any deep portal on this floor,
		# rebuilt only when the map is.
		scenedrop = "";
		hasp := 0;
		for(dy := 0; dy < len w.rows && !hasp; dy++)
			for(dx := 0; dx < len w.rows[dy]; dx++)
				if(w.rows[dy][dx] == 'P')
					hasp = 1;
		if(hasp && g != nil){
			tf := game->droptarget(g);
			if(tf != nil){
				# the ground of it
				(dw, dh) := (tf.width, tf.height);
				if(len tf.levels > 0)
					(dw, dh) = (tf.levels[0].w, tf.levels[0].h);
				dm := sys->sprint("dmap %d %d %s\n", dw, dh, floorkind(tf));
				for(di := 0; di < dh; di++)
					dm += "drow " + tf.map[di * (tf.width + 1):di * (tf.width + 1) + dw] + "\n";
				scenedrop = dm;
			}
		}
	}
	kline := kind;
	if(sfxseq > 0 && sfxtag != "")
		kline += ":" + sfxtag + ":" + string sfxseq;
	bline := "";
	if(sceneburden != "")
		bline = "burden " + sceneburden + "\n";
	if(scenetown != "")
		bline += "town " + scenetown + "\n";
	# Where the town's people and its landmarks stand, as the town's
	# streets put them: "place npc:town-gate 6 2 6 2".
	if(w.f.id == "town" && g != nil && g.run != nil)
		for(pl := game->townplaces(g.run.seed); pl != nil; pl = tl pl){
			p := hd pl;
			nm := p.name;
			for(i := 0; i < len nm; i++)
				if(nm[i] == ' ')
					nm[i] = ':';
			bline += sys->sprint("place %s %d %d %d %d\n", nm, p.x, p.y, p.x2, p.y2);
		}
	if(w.f.id != "town" && g != nil && g.walk == w && (p := game->resident(g)) != nil)
		bline += sys->sprint("place npc:%s %d %d %d %d\n", p.name[4:], p.x, p.y, p.x, p.y);
	if(w.f.id == "town" && g != nil && g.run != nil){
		bline += quarterlines(g, w.f.width, w.f.height);
		st := streetof(g);
		if(st != nil)
			bline += folkmod->lines(st);
	}else if(g != nil && g.walk == w && (st := astrayof(g)) != nil)
		bline += folkmod->lines(st);
	if(w.f.id != "town" && g != nil && g.walk == w)
		bline += folkmod->shade(shadowof(g));
	# Up in a great hall's gallery the eye is a storey higher, and looks
	# down when it is turned to the hall.
	pitch := 0;
	(fx, fy) := exploremod->deltas(w.facing);
	if(w.y + fy >= 0 && w.y + fy < len w.rows && w.x + fx >= 0 && w.x + fx < len w.rows[w.y + fy] &&
		w.rows[w.y + fy][w.x + fx] == 'o'){
		# at the rail of a hall below, the eye leans over it
		pitch = -460;
		cx += 240 * fx;
		cz += 240 * fy;
	}
	if(exploremod->raised(w.rows, w.x, w.y)){
		up = 3200;
		if(w.facing == Explore->SOUTH && w.rows[w.y][w.x] == 'r'){
			pitch = -460;
			cz += 240;	# up to the rail, to see over it
		}else if(w.facing == Explore->SOUTH && w.rows[w.y][w.x] == 'U')
			pitch = -420;
	}
	text := "kind " + kline + "\n" + scenemap + levellines(w.f) + scenedrop + bline +
		sys->sprint("camera %d %d %d %d %d\n", cx, 1600 + up, cz, yaw, pitch) +
		sys->sprint("light %d %d %d 1000 700 350 1000\n", cx, 2400 + up, cz);
	# The living party rides along, so the music can count it.
	if(g != nil && g.run != nil){
		prow := "";
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m == nil || m.c == nil || m.c.hp <= 0)
				continue;
			if(prow != "")
				prow += " ";
			prow += m.c.calling;
		}
		if(prow != "")
			text += "party " + prow + "\n";
	}
	if(exploremod != nil)
		for(k := 0; k < exploremod->leakcount(w); k++){
			(lx, ly) := exploremod->leakpos(w, k);
			if(lx >= 0)
				text += sys->sprint("leak %d %d\n",
					lx * 1000 + 500, ly * 1000 + 500);
		}
	return text;
}

# What the party's strip shows, to know when a step has changed it: a rest, a
# spring or a shrine does.
stripof(g: ref Game->State): string
{
	s := "";
	if(g != nil && g.run != nil)
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil)
				s += sys->sprint("%d %d %d %d %d;", m.c.hp, m.c.magic,
					m.c.psycho, m.c.level, m.c.xp);
		}
	return s;
}

stripstale(g: ref Game->State): int
{
	return stripof(g) != stripdrawn;
}

# A step repaints only the minimap well; the rest of the HUD stays on
# screen.  This keeps a key press well under the cost of a full frame.
redrawmap(fd: ref Sys->FD, b: ref Draw9->Batch, g: ref Game->State, w, h: int)
{
	if(b == nil || g == nil || g.walk == nil)
		return;
	draw9->reset(b);
	l := uimod->exploreLayout(w, h, g.walk.f.width, g.walk.f.height);
	seefolk(g);
	uimod->drawExploreMap(b, l, g.walk);
	uimod->drawExploreStatus(b, l, g.walk, lastnotice, use3d);
	by := draw9->bytes(b);
	if(len by > 0 && sys->write(fd, by, len by) != len by)
		sys->fprint(stderr, "vaultfall: short draw: %r\n");
}

redraw(fd: ref Sys->FD, b: ref Draw9->Batch, g: ref Game->State, w, h: int)
{
	if(use3d && (mode == TITLE || mode == CREATE))
		writetitlescene();
	else if(use3d && mode == LEVELUP)
		writevictoryscene(0);
	else if(use3d && mode == RESULTS && resultres == Battle->DEFEAT)
		writeoverscene();
	else if(use3d && (mode == EXPLORE || mode == MESSAGE || asking(g)) && g != nil && g.walk != nil)
		writescene(g, g.walk);
	else if(use3d && mode == BATTLE && g != nil && g.battle != nil)
		writebattlescene(g);
	else if(use3d && mode == TOWN)
		writeroomscene();
	seefolk(g);
	stripdrawn = stripof(g);
	if(b == nil || b.w != w || b.h != h)
		b = draw9->new(w, h);
	draw9->reset(b);
	if(mode == TITLE)
		uimod->drawTitle(b, uimod->titleLayout(w, h));
	else if(mode == MENU)
		uimod->drawMenu(b, uimod->menuLayout(w, h), -1);
	else if(mode == CONFIRM && !asking(g))
		screenmod->drawConfirm(b, screenmod->confirmLayout(w, h),
			confirmPrompt);
	else if(mode == CREATE)
		screenmod->drawCreate(b,
			screenmod->createLayout(w, h),
			cat, picks, partynames(), pickslot);
	else if(mode == EXPLORE){
		l := uimod->exploreLayout(w, h, g.walk.f.width, g.walk.f.height);
		if(use3d)
			uimod->drawExplore3d(b, l, g.walk, g.cat, animms,
				uistrip(g));
		else
			uimod->drawExplore(b, l, g.walk, g.cat, animms,
				uistrip(g));
		uimod->drawExploreStatus(b, l, g.walk, lastnotice, use3d);
	}else if((mode == MESSAGE || asking(g)) && g != nil && g.walk != nil){
		l := uimod->exploreLayout(w, h, g.walk.f.width, g.walk.f.height);
		if(use3d)
			uimod->drawExplore3d(b, l, g.walk, g.cat, animms,
				uistrip(g));
		else
			uimod->drawExplore(b, l, g.walk, g.cat, animms,
				uistrip(g));
		uimod->drawExploreStatus(b, l, g.walk, lastnotice, use3d);
		if(asking(g)){
			a := asklayout(g, w, h);
			l = ref *l;
			l.view.h = a.yes.y - 4 - l.view.y;
			uimod->drawMessage(b, l, confirmPrompt, -1);
			screenmod->drawYesNo(b, a);
		}else if(says != nil)
			uimod->drawMessage(b, l, hd says, tl says != nil);
	}else if(mode == TOWN && towntrade == "pub" && pubtables){
		who := pubwho;
		face := "";
		treat := "";
		if(who != "")
			treat = "A ROUND  " + string pubmod->round(pubmod->levelof(g.run)) + "G";
		face = keepers->faceof(pubmod->name(who));
		screenmod->drawTables(b, counterlayout(g, w, h), pubnames(g), pubseat(g),
			g.run.gold, treat, townmsg, face, pubmod->name(who), keepersays);
	}else if(mode == TOWN)
		screenmod->drawTown(b,
			counterlayout(g, w, h), townlist(g),
			townleft(g), g.run.bag, g.run.gold, townsel, g.run.complete,
			townselling, townmsg, towntrade, keepers->name(towntrade), keepersays);
	else if(mode == RUNEND)
		screenmod->drawEnd(b,
			screenmod->endLayout(w, h, listlenstr(endlines), 1),
			endtitle, endlines, "TITLE" :: nil);
	else if(mode == RESULTS)
		screenmod->drawEnd(b,
			screenmod->endLayout(w, h, listlenstr(resultlines),
				len resultbuttons()),
			resulttitle, told(), resultbuttons());
	else if(mode == LEVELUP){
		if(levelmember >= 0 && levelmember < len g.run.party &&
			g.run.party[levelmember] != nil &&
			g.run.party[levelmember].c != nil)
			screenmod->drawLevel(b,
				screenmod->levelLayout(w, h),
				cat, g.run.party[levelmember].c);
	}else if(mode == BAG){
		party := screenparty(g);
		l := screenmod->bagLayout(w, h, listlen(g.run.bag), bagoff);
		screenmod->drawBag(b, l, g.run.bag, g.cat, party, bagsel, partysel);
		screenmod->drawBagGold(b, l, g.run.gold);
		screenmod->drawBagMsg(b, l, bagmsg);
	}else if(mode == PARTY){
		party := screenparty(g);
		l := screenmod->partyLayout(w, h, len g.run.party);
		screenmod->drawParty(b, l, party, partysel, g.cat);
		(labels, usable) := techlabels(g, partysel);
		pend := -1;
		if(techid != "" && techcaster == partysel){
			k := 0;
			for(fl := game->fieldtechs(g, partysel); fl != nil; fl = tl fl){
				if(hd fl == techid)
					pend = k;
				k++;
			}
		}
		screenmod->drawPartyTechs(b, l, labels, usable, pend, partymsg);
	}else if(mode == BATTLE)
		drawBattle(b, g, w, h);
	else if(mode == DIALOG)
		drawDialog(b, dlg, w, h);
	else
		screenmod->drawLog(b,
			screenmod->logLayout(w, h, listlenstr(loglines)),
			withjobs(joblines(g), loglines), logsel);
	by := draw9->bytes(b);
	if(len by > 0 && sys->write(fd, by, len by) != len by)
		sys->fprint(stderr, "vaultfall: short draw: %r\n");
}

dialogLayout(w, h, n: int): ref DLayout
{
	if(n < 0) n = 0;
	bh := 40;
	ch := n*bh;
	boxH := 184;
	if(boxH > h - 80 - ch)
		boxH = h - 80 - ch;
	if(boxH < 110)
		boxH = 110;
	body := rect(14, h - boxH - 12, w - 28, boxH);
	choicearea := rect(w - 340, body.y - ch - 10, 326, ch);
	if(choicearea.x < 14){
		choicearea.x = 14;
		choicearea.w = w - 28;
	}
	rows := array[n] of Rect;
	for(i := 0; i < n; i++)
		rows[i] = rect(choicearea.x, choicearea.y + i*bh, choicearea.w, bh - 6);
	return ref DLayout(rect(0, 0, w, 40), body, choicearea, rows);
}

dpx(b: ref Draw9->Batch, ox, oy, s, x, y, w, h, col: int)
{
	draw9->rect(b, ox + x*s, oy + y*s, w*s, h*s, col);
}

hasword(s, p: string): int
{
	if(len p == 0)
		return 1;
	for(i := 0; i + len p <= len s; i++){
		ok := 1;
		for(j := 0; j < len p; j++){
			a := s[i+j];
			b := p[j];
			if(a >= 'A' && a <= 'Z') a += 'a' - 'A';
			if(b >= 'A' && b <= 'Z') b += 'a' - 'A';
			if(a != b){ ok = 0; break; }
		}
		if(ok)
			return 1;
	}
	return 0;
}

drawNpcPortrait(b: ref Draw9->Batch, ox, oy, s: int, speaker: string)
{
	sz := 16 * s;
	bg := int 16r121622FF;
	ac := ACCENT;
	draw9->rect(b, ox, oy, sz, sz, bg);
	if(hasword(speaker, "merchant") || hasword(speaker, "bramwell") || hasword(speaker, "peddler")){
		# Merchant: plumed crimson cap, beard, fur-trimmed coat, gold pouch
		ac = GOLD;
		dpx(b, ox, oy, s, 4, 1, 8, 2, int 16r8C2222FF);
		dpx(b, ox, oy, s, 3, 3, 10, 1, int 16rB8322AFF);
		dpx(b, ox, oy, s, 11, 0, 2, 3, int 16rF0D060FF);
		dpx(b, ox, oy, s, 5, 4, 6, 4, int 16rE0B48AFF);
		dpx(b, ox, oy, s, 6, 5, 1, 1, int 16r1A1412FF);
		dpx(b, ox, oy, s, 9, 5, 1, 1, int 16r1A1412FF);
		dpx(b, ox, oy, s, 5, 7, 6, 2, int 16r6E4628FF);
		dpx(b, ox, oy, s, 2, 9, 12, 6, int 16r642820FF);
		dpx(b, ox, oy, s, 4, 9, 8, 2, int 16rC8B090FF);
		dpx(b, ox, oy, s, 10, 11, 3, 3, int 16rE8B838FF);
	}else if(hasword(speaker, "inn") || hasword(speaker, "mira") || hasword(speaker, "keeper")){
		# Innkeeper: warm bonnet, friendly face, amber apron & glowing lantern
		ac = int 16rF0A848FF;
		dpx(b, ox, oy, s, 4, 1, 8, 3, int 16rC89860FF);
		dpx(b, ox, oy, s, 5, 4, 6, 4, int 16rEAC29EFF);
		dpx(b, ox, oy, s, 6, 5, 1, 1, int 16r221814FF);
		dpx(b, ox, oy, s, 9, 5, 1, 1, int 16r221814FF);
		dpx(b, ox, oy, s, 7, 7, 2, 1, int 16rB85848FF);
		dpx(b, ox, oy, s, 3, 8, 10, 7, int 16r3A543CFF);
		dpx(b, ox, oy, s, 5, 9, 6, 6, int 16rE2D4B8FF);
		dpx(b, ox, oy, s, 12, 9, 2, 4, int 16rFFD050FF);
		dpx(b, ox, oy, s, 12, 8, 2, 1, int 16r484038FF);
	}else if(hasword(speaker, "guard") || hasword(speaker, "warden") || hasword(speaker, "gate") || hasword(speaker, "watch")){
		# Gate Guard: steel helm with gold visor, crimson cloak, halberd
		ac = int 16r8AA8C8FF;
		dpx(b, ox, oy, s, 4, 1, 8, 4, int 16r7C8EA0FF);
		dpx(b, ox, oy, s, 6, 0, 4, 2, int 16rA0B4C8FF);
		dpx(b, ox, oy, s, 5, 4, 6, 2, int 16r1E242CFF);
		dpx(b, ox, oy, s, 6, 4, 4, 1, int 16rE8C058FF);
		dpx(b, ox, oy, s, 5, 6, 6, 2, int 16rD8AE88FF);
		dpx(b, ox, oy, s, 2, 8, 11, 7, int 16r5A6878FF);
		dpx(b, ox, oy, s, 3, 8, 9, 2, int 16r8C2626FF);
		dpx(b, ox, oy, s, 13, 1, 1, 14, int 16r6E4E2EFF);
		dpx(b, ox, oy, s, 12, 1, 3, 4, int 16rC8D8E8FF);
	}else if(hasword(speaker, "chronicler") || hasword(speaker, "scholar") || hasword(speaker, "bell") || hasword(speaker, "vesper") || hasword(speaker, "chronicle")){
		# Scholar / Chronicler: indigo hood, luminous eyes, parchment scroll
		ac = int 16r9C78E8FF;
		dpx(b, ox, oy, s, 4, 1, 8, 7, int 16r362A64FF);
		dpx(b, ox, oy, s, 5, 3, 6, 4, int 16r18122AFF);
		dpx(b, ox, oy, s, 6, 5, 1, 1, int 16rB898FFFF);
		dpx(b, ox, oy, s, 9, 5, 1, 1, int 16rB898FFFF);
		dpx(b, ox, oy, s, 2, 8, 12, 7, int 16r46347CFF);
		dpx(b, ox, oy, s, 6, 8, 4, 7, int 16rD8B860FF);
		dpx(b, ox, oy, s, 11, 10, 3, 4, int 16rEFE4C8FF);
	}else{
		# Traveler / Hermit: weathered cloak, torchlit face
		ac = ACCENT;
		dpx(b, ox, oy, s, 4, 1, 8, 6, int 16r524234FF);
		dpx(b, ox, oy, s, 5, 3, 6, 4, int 16rCFA884FF);
		dpx(b, ox, oy, s, 6, 5, 1, 1, int 16r1E1814FF);
		dpx(b, ox, oy, s, 9, 5, 1, 1, int 16r1E1814FF);
		dpx(b, ox, oy, s, 2, 7, 12, 8, int 16r3E3228FF);
		dpx(b, ox, oy, s, 6, 8, 4, 7, int 16r68523CFF);
	}
	draw9->rect(b, ox, oy, sz, 2, ac);
	draw9->rect(b, ox, oy + sz - 2, sz, 2, ac);
	draw9->rect(b, ox, oy, 2, sz, ac);
	draw9->rect(b, ox + sz - 2, oy, 2, sz, ac);
}

splitspeaker(txt: string): (string, string)
{
	for(i := 0; i < len txt && i < 42; i++){
		if(txt[i] == ':'){
			sp := txt[0:i];
			rest := txt[i+1:];
			while(len rest > 0 && rest[0] == ' ')
				rest = rest[1:];
			if(len sp > 0 && len rest > 0)
				return (sp, rest);
			break;
		}
	}
	return ("CHRONICLE", txt);
}

drawDialog(b: ref Draw9->Batch, r: ref Dialog->Runner, w, h: int)
{
	if(r == nil)
		return;
	ch := dialogmod->choices(r);
	n := listlenstr(ch);
	l := dialogLayout(w, h, n);
	if(use3d){
		# Keep the 3D town/dungeon visible behind the JRPG text box!
		draw9->op(b, 0);
		draw9->rect(b, 0, 0, w, h, int 16r00000000);
		draw9->op(b, 1);
	}else{
		draw9->rect(b, 0, 0, w, h, BG);
	}

	(speaker, bodytxt) := splitspeaker(dialogmod->text(r));

	# Choice buttons floating cleanly above the JRPG box
	i := 0;
	for(; ch != nil; ch = tl ch){
		button(b, l.rows[i], hd ch);
		i++;
	}

	# Classic JRPG bottom dialog window with double-beveled gold frame
	bx := l.body.x;
	by := l.body.y;
	bw := l.body.w;
	bh := l.body.h;
	boxBg := int 16r101420FF;
	draw9->rect(b, bx + 3, by + 3, bw, bh, int 16r040508FF);
	draw9->rect(b, bx, by, bw, bh, boxBg);
	draw9->rect(b, bx, by, bw, 2, GOLD);
	draw9->rect(b, bx, by + bh - 2, bw, 2, GOLD);
	draw9->rect(b, bx, by, 2, bh, GOLD);
	draw9->rect(b, bx + bw - 2, by, 2, bh, GOLD);
	draw9->rect(b, bx + 4, by + 4, bw - 8, 1, BORDER);
	draw9->rect(b, bx + 4, by + bh - 5, bw - 8, 1, BORDER);

	# Floating JRPG nameplate tab on top-left of dialog box
	npw := draw9->textwidth(speaker, 2) + 28;
	if(npw < 140) npw = 140;
	if(npw > bw - 24) npw = bw - 24;
	npx := bx + 16;
	npy := by - 26;
	draw9->rect(b, npx, npy, npw, 28, int 16r1A1F30FF);
	draw9->rect(b, npx, npy, npw, 2, GOLD);
	draw9->rect(b, npx, npy, 2, 28, GOLD);
	draw9->rect(b, npx + npw - 2, npy, 2, 28, GOLD);
	draw9->text(b, npx + 14, npy + 7, 2, GOLD, speaker);

	# Framed 5x pixel-art NPC portrait (80x80) on the left inside the box
	pSize := 80;
	px := bx + 18;
	py := by + (bh - pSize) / 2;
	if(py < by + 10) py = by + 10;
	if(bh >= Icons->FACE + 20 && icons->person(b, px, by + (bh - Icons->FACE) / 2, keepers->faceof(speaker)))
		pSize = Icons->FACE;
	else
		drawNpcPortrait(b, px, py, 5, speaker);

	# Wrapped 2x dialogue prose to the right of the portrait
	tx := px + pSize + 20;
	tw := (bx + bw - 18) - tx;
	# wrap() measures at scale 1 (6 px/char); the prose draws at
	# scale 2 (12 px/char), so the wrap budget is half the box width.
	lines := wrap(bodytxt, tw / 2);
	per := (bh - 44) / 24;
	if(per < 1) per = 1;
	total := listlenstr(lines);
	pages := (total + per - 1) / per;
	if(pages < 1) pages = 1;
	if(dlgpage >= pages) dlgpage = pages - 1;
	if(dlgpage < 0) dlgpage = 0;
	for(skip := dlgpage * per; skip > 0 && lines != nil; skip--)
		lines = tl lines;
	y := by + 18;
	for(shown := 0; lines != nil && shown < per; shown++){
		if(y + 18 > by + bh - 26)
			break;
		draw9->text(b, tx, y, 2, FG, hd lines);
		lines = tl lines;
		y += 24;
	}

	# Bottom-right JRPG continue indicator
	if(n == 0){
		hint := "TAP / ENTER TO CONTINUE  v";
		if(dlgpage < pages - 1)
			hint = "TAP / ENTER FOR MORE  v  " +
				string (dlgpage + 1) + "/" + string pages;
		hw := draw9->textwidth(hint, 1);
		draw9->text(b, bx + bw - hw - 18, by + bh - 18, 1, GOLD, hint);
	}
}

# 1 acted, 0 ignored, -1 close the screen.
dialogTapRunner(r: ref Dialog->Runner, x, y, w, h: int): int
{
	if(r == nil)
		return -1;
	ch := dialogmod->choices(r);
	n := listlenstr(ch);
	if(n > 0){
		l := dialogLayout(w, h, n);
		for(i := 0; i < n; i++)
			if(inside(l.rows[i], x, y)){
				e := dialogmod->choose(r, i);
				if(e != nil) logmsg(e);
				dlgpage = 0;
				return 1;
			}
		return 0;
	}
	if(dialogmod->done(r))
		return -1;
	# Turn the text-box page first when the node's prose overflows it,
	# so a long rumor is read in full instead of cut off at the box edge.
	{
		l0 := dialogLayout(w, h, 0);
		per := (l0.body.h - 44) / 24;
		if(per < 1) per = 1;
		(nil, pagetxt) := splitspeaker(dialogmod->text(r));
		ptw := (l0.body.x + l0.body.w - 18) - (l0.body.x + 18 + 80 + 20);
		plines := wrap(pagetxt, ptw / 2);
		ppages := (listlenstr(plines) + per - 1) / per;
		if(dlgpage < ppages - 1){
			dlgpage++;
			return 1;
		}
	}
	dlgpage = 0;
	e := dialogmod->advance(r);
	if(e != nil) logmsg(e);
	if(dialogmod->done(r))
		return -1;
	return 1;
}

dialogTap(x, y, w, h: int)
{
	if(dialogTapRunner(dlg, x, y, w, h) < 0)
		popscreen();
}

# Test hook: pick the first choice and report whether the text changed.
dialogTest(r: ref Dialog->Runner, w, h: int): int
{
	if(r == nil)
		return 0;
	if(dialogmod == nil)
		dialogmod = load Dialog Dialog->PATH;
	if(dialogmod == nil)
		return 0;
	ch := dialogmod->choices(r);
	if(ch == nil)
		return 0;
	before := dialogmod->text(r);
	l := dialogLayout(w, h, listlenstr(ch));
	if(dialogTapRunner(r, l.rows[0].x+2, l.rows[0].y+2, w, h) != 1)
		return 0;
	return dialogmod->text(r) != before;
}

startdialog(start: string)
{
	if(dialogmod == nil)
		dialogmod = load Dialog Dialog->PATH;
	if(dialogmod == nil){
		logmsg("dialog module missing");
		return;
	}
	text := slurp(datadir+"/dialog.tab");
	if(text == ""){
		logmsg("dialog: no dialog.tab");
		return;
	}
	(r, e) := dialogmod->loadtext(text, start);
	if(e != nil || r == nil){
		logmsg("dialog: "+e);
		return;
	}
	dlg = r;
	dlgpage = 0;
	pushscreen(DIALOG);
}

slurp(path: string): string
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return "";
	buf := array[1048576] of byte;
	n := 0;
	for(;;){
		m := sys->read(fd, buf[n:], len buf - n);
		if(m <= 0)
			break;
		n += m;
		if(n == len buf)
			break;
	}
	return string buf[0:n];
}

wrap(s: string, maxw: int): list of string
{
	out: list of string;
	line := "";
	for(;;){
		i := indexof(s, ' ');
		word := s;
		if(i >= 0){
			word = s[0:i];
			s = s[i+1:];
		}else
			s = "";
		if(word != ""){
			if(line == "")
				line = word;
			else if(draw9->textwidth(line+" "+word, 1) <= maxw)
				line += " "+word;
			else{
				out = appendstr(out, line);
				line = word;
			}
		}
		if(i < 0)
			break;
	}
	if(line != "")
		out = appendstr(out, line);
	return out;
}

appendstr(l: list of string, s: string): list of string
{
	if(l == nil)
		return s :: nil;
	return hd l :: appendstr(tl l, s);
}

button(b: ref Draw9->Batch, r: Rect, label: string)
{
	draw9->rect(b, r.x, r.y, r.w, r.h, CARD);
	draw9->rect(b, r.x, r.y, r.w, 1, BORDER);
	draw9->rect(b, r.x, r.y + r.h - 1, r.w, 1, BORDER);
	draw9->rect(b, r.x, r.y, 1, r.h, BORDER);
	draw9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
	tw := draw9->textwidth(label, 2);
	draw9->text(b, r.x+(r.w-tw)/2, r.y+(r.h-14)/2, 2, GOLD, label);
}
rect(x, y, w, h: int): Rect
{
	return Rect(x, y, w, h);
}

inside(r: Rect, x, y: int): int
{
	return x >= r.x && x < r.x+r.w && y >= r.y && y < r.y+r.h;
}

listlen(l: list of (string, int)): int
{
	n := 0;
	for(; l != nil; l = tl l) n++;
	return n;
}

listlenstr(l: list of string): int
{
	n := 0;
	for(; l != nil; l = tl l) n++;
	return n;
}

# Row y of the floor as the 3D view gets it.  An opened chest is
# floor again; a turned lever and a found secret door keep their
# cell, lower-cased, so the view can show the lever down and the
# wall slid away.
sceneRow(w: ref Explore->Walk, y: int): string
{
	row := w.rows[y];
	out := "";
	for(x := 0; x < len row; x++){
		c := row[x];
		opened := chestopened(w, y * w.f.width + x);
		if((c == 'C' || c == 'T') && opened)
			out += ".";
		else if(c == 'D' && opened)
			out += "d";
		else if(c == 'L' && opened)
			out += "l";
		else if(c == 'J' && opened)
			out += "j";
		else if(c == '+' && opened)
			out += "-";
		else if(c == '=' && opened)
			out += "_";
		else if((c == 'g' || c == 'v' || c == 'b') && opened)
			out += ".";
		else if(c == 'h' && battlewon(w, y * w.f.width + x))
			out += ".";
		else if(c == 'Q'){
			if(opened)
				out += ".";
			else
				out += "C";
		}else if(c == 'Z')
			out += ".";
		else if(c == 'M'){
			if(battlewon(w, y * w.f.width + x))
				out += ".";
			else
				out += "!";
		}
		else
			out += row[x:x+1];
	}
	return out;
}

battlewon(w: ref Explore->Walk, idx: int): int
{
	for(l := w.state.cleared; l != nil; l = tl l)
		if(hd l == idx)
			return 1;
	return 0;
}

# One quest, as the log and the notices put it.
jobline(q: ref Save->Quest): string
{
	t := "HUNT ";
	if(q.kind == Save->QFETCH)
		t = "BRING BACK ";
	else if(q.kind == Save->QFIND)
		t = "FIND ";
	t += q.name + ", ";
	if(q.state == Save->QTAKEN)
		return t + "FLOOR B" + string q.depth;
	return t + "DONE: SEE THE TOWN BOARD";
}

withjobs(jobs, lines: list of string): list of string
{
	if(jobs == nil)
		return lines;
	return hd jobs :: withjobs(tl jobs, lines);
}

# The party's quests, for the top of the log.
joblines(g: ref Game->State): list of string
{
	out: list of string;
	if(g != nil && g.run != nil)
		for(l := g.run.quests; l != nil; l = tl l)
			if((hd l).state != Save->QPAID)
				out = jobline(hd l) :: out;
	return out;
}

# What is on this floor for the party to do.
telljobs(g: ref Game->State)
{
	for(l := game->questhere(g); l != nil; l = tl l)
		say("This is the floor the board spoke of.  " + jobline(hd l) + ".");
}

# At the board: first what is owed for work done, then each piece of work
# it has, to take or leave.  With neither, its notices are read.
boardwork(g: ref Game->State): int
{
	paid := game->payquests(g);
	for(l := paid; l != nil; l = tl l){
		(q, prize) := hd l;
		t := "";
		case q.kind {
		Save->QHUNT =>	t = "Someone strikes " + q.name + " off the board, twice.";
		Save->QFETCH =>	t = q.name + " goes back over the counter, and is counted.";
		* =>	t = q.name + " came up the stair ahead of you, and has told it better than it was.";
		}
		t += "  " + string q.gold + " gold";
		if(prize != "")
			t += ", and the " + prize;
		say(t + ".");
	}
	if(paid != nil){
		playsfx("use", g);
		return 1;
	}
	offer = game->offers(g);
	if(offer == nil)
		return 0;
	nextoffer(g);
	return 1;
}

# Answer all the board asks, and say how many there were.
offersTest(g: ref Game->State, yes: int): int
{
	n := 0;
	while(mode == CONFIRM && confirmAction == CA_QUEST && n < 10){
		l := screenmod->confirmLayout(640, 480);
		r := l.no;
		if(yes)
			r = l.yes;
		confirmTap(g, r.x + 2, r.y + 2, 640, 480);
		n++;
	}
	return n;
}

nextoffer(g: ref Game->State)
{
	if(offer == nil)
		return;
	q := hd offer;
	ch := chronicle(g);
	q.name = history->workname(cat, ch, q.kind, q.seed);
	askconfirm(history->worktext(ch, q.kind, q.seed, q.depth, q.gold, q.name) +
		"  Take it?", CA_QUEST);
}

# A maze says what it is as the party comes down into it.
tellmaze(g: ref Game->State)
{
	if(!exploremod->ismaze(g.walk.f))
		return;
	say("The stair ends in a passage no wider than your shoulders.  It turns, and turns back.  Something is kept at the heart of this place.");
	lastnotice = "A MAZE - NO MAP WILL HOLD IT";
}

chestopened(w: ref Explore->Walk, idx: int): int
{
	if(w == nil || w.state == nil)
		return 0;
	for(l := w.state.opened; l != nil; l = tl l)
		if(hd l == idx)
			return 1;
	return 0;
}

bagitemname(g: ref Game->State, idx: int): string
{
	if(g == nil || g.run == nil || idx < 0)
		return "ITEM";
	i := 0;
	for(l := g.run.bag; l != nil; l = tl l){
		if(i == idx){
			(id, nil) := hd l;
			if(cat != nil){
				it := data->finditem(cat, id);
				if(it != nil)
					return it.name;
			}
			return id;
		}
		i++;
	}
	return "ITEM";
}

partymembername(g: ref Game->State, idx: int): string
{
	if(g == nil || g.run == nil || idx < 0 || idx >= len g.run.party)
		return "PARTY";
	m := g.run.party[idx];
	if(m != nil && m.c != nil)
		return m.c.name;
	return "PARTY";
}

# The party screen's buttons: each field technique's name and price,
# and whether its caster has the price now.
techlabels(g: ref Game->State, member: int): (array of string, array of int)
{
	ids := game->fieldtechs(g, member);
	n := listlenstr(ids);
	labels := array[n] of string;
	usable := array[n] of int;
	c := g.run.party[member].c;
	for(i := 0; ids != nil; ids = tl ids){
		ab := data->findability(g.cat, hd ids);
		unit := "MP";
		pool := c.magic;
		if(ab.class == "psycho"){
			unit = "PP";
			pool = c.psycho;
		}
		labels[i] = ab.name + " " + string ab.cost + unit;
		usable[i] = pool >= ab.cost && c.hp > 0;
		if(battlemod->gives(g.cat, ab) != nil){
			labels[i] += "+HP";
			usable[i] = usable[i] && c.hp > 1;
		}
		i++;
	}
	return (labels, usable);
}

# Cast a field technique from the party screen and say what came of it.
usetech(g: ref Game->State, caster, target: int, id: string)
{
	(e, report) := game->fieldtech(g, caster, target, id);
	if(e == "recall"){
		playsfx("waystone", g);
		gototown(g);
		return;
	}
	if(e != nil){
		partymsg = e;
		logmsg(e);
		return;
	}
	partymsg = report;
	logmsg(report);
	playsfx("use", g);
}

logmsg(s: string)
{
	lastnotice = s;
	loglines = s :: loglines;
}

# Dungeon text the party reads: logged, and shown whole in the message
# window once the step that found it is done.
say(s: string)
{
	logmsg(s);
	says = appendstr(says, s);
}

# After an event: open the message window when there is text to read
# while exploring; text found on the way into another screen is in the log.
showsays()
{
	if(says == nil)
		return;
	if(mode == EXPLORE)
		pushscreen(MESSAGE);
	else if(mode != MESSAGE)
		says = nil;
}

# Close the message read; the window closes after the last.
dismisssay()
{
	if(says != nil)
		says = tl says;
	if(says == nil && mode == MESSAGE)
		popscreen();
}

geometry(s: string): (int, int, int, int)
{
	(n, toks) := sys->tokenize(s, " \t\r\n");
	if(n < 8) return (0,0,0,0);
	id := int hd toks; toks = tl toks;
	toks = tl toks; toks = tl toks; toks = tl toks;
	x0 := int hd toks; toks = tl toks;
	y0 := int hd toks; toks = tl toks;
	x1 := int hd toks; toks = tl toks;
	y1 := int hd toks;
	if(x1 <= x0 || y1 <= y0) return (0,0,0,0);
	return (id, x1-x0, y1-y0, 1);
}

indexof(s: string, c: int): int
{
	for(i := 0; i < len s; i++)
		if(int s[i] == c) return i;
	return -1;
}
