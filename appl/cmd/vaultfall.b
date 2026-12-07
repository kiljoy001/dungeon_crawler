implement Vaultfall;

include "sys.m";
	sys: Sys;

include "draw.m";

include "game.m";

include "rumor.m";

include "rumor9p.m";

include "draw9.m";

include "input.m";

include "ui.m";

include "screen.m";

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
	createCycleTest: fn(): int;
	createSeedTest: fn(): int;
	rumorTest: fn(g: ref Game->State): int;
	titleTapTest: fn(g: ref Game->State, w, h, row: int): int;
	menuTapTest: fn(g: ref Game->State, dir: string, w, h, row: int): int;
	pendingTest: fn(): ref Game->State;
	confirmTapTest: fn(g: ref Game->State, w, h, choice: int): int;
};

stderr: ref Sys->FD;
datadir: string;
savepath: string;
checkonly: int;
bench: int;
stillpath: string;
stillfloor: string;
stillfacing: int;
stillbattle: int;
stilltown: int;
stilltrail: int;
use3d: int;
mapdirty: int;
scenefd: ref Sys->FD;
mode: int;
screens: list of int;
bagsel: int;
partysel: int;
logsel: int;
loglines: list of string;
dlg: ref Dialog->Runner;
cat: ref Data->Catalog;
nextgame: ref Game->State;
quitting: int;
animms: int;
runserial: int;
confirmPrompt: string;
confirmAction: int;
levelmember: int;
endtitle: string;
endlines: list of string;
townsel: int;
townmsg: string;
picks: array of int;
pnames: array of int;
partysz: int;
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
rumor9p: Rumor9P;
rumoraddr: string;

EXPLORE, BAG, LOG, BATTLE, DIALOG, PARTY, CREATE, TITLE, MENU, CONFIRM, LEVELUP, RUNEND, TOWN: con iota;
CA_SAVE, CA_LOAD, CA_DESCEND: con iota;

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
	"Choose three or four callings, then descend.\"\n"+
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
		else if(len a > 7 && a[0:7] == "-rumor=")
			rumoraddr = a[7:];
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
	rumor = load Rumor Rumor->PATH;
	rumor9p = load Rumor9P Rumor9P->PATH;
	if(rumoraddr == "")
		rumoraddr = getenv("VAULT_RUMOR9P");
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
	(g, err2) := game->loadrun(cat, savepath);
	mode = TITLE;
	screens = nil;
	quitting = 0;
	bagsel = 0;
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
		f.lightrange, f.ambient, f.fog, f.roomseed, f.outdoor);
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
					towncount()), cat, g.run.bag,
				g.run.gold, 0, 0, "Choose supplies.");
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
	picks = array[4] of int;
	pnames = array[4] of int;
	nc := data->callingcount(cat);
	nn := data->namecount(cat);
	for(i := 0; i < 4; i++){
		if(nc > 0)
			picks[i] = i % nc;
		if(nn > 0)
			pnames[i] = i % nn;
	}
	partysz = 3;
}

beginrun()
{
	callings: list of string;
	names: list of string;
	for(i := 0; i < partysz; i++){
		c := data->callingat(cat, picks[i]);
		if(c == nil){
			logmsg("choose a calling");
			return;
		}
		callings = appendstr(callings, c.id);
		names = appendstr(names, data->nameat(cat, pnames[i]));
	}
	seed := big (sys->millisec() + runserial);
	runserial++;
	(ng, err) := game->newrunwith(cat, seed, callings, names);
	if(ng == nil){
		logmsg(err);
		sys->fprint(stderr, "vaultfall: beginrun: %s\n", err);
		return;
	}
	nextgame = ng;
	e := game->entertown(ng);
	if(e != nil){
		logmsg(e);
		sys->fprint(stderr, "vaultfall: beginrun: town: %s\n", e);
	}
	e = game->save(ng, savepath);
	if(e != nil)
		logmsg("autosave: "+e);
	mode = EXPLORE;
	screens = nil;
	levelmember = -1;
	townsel = 0;
	townmsg = "Choose supplies, then set out.";
	loglines = "Threshold.  The vault road waits." :: nil;
	bagsel = 0;
	partysel = 0;
}

createTap(x, y, w, h: int)
{
	l := screenmod->createLayout(w, h, partysz);
	a := screenmod->tapCreate(l, x, y);
	if(a == nil)
		return;
	case a.kind {
	Screen->C_CALLING =>
		if(a.index >= 0 && a.index < partysz){
			nc := data->callingcount(cat);
			if(nc > 0)
				picks[a.index] = nextcalling(a.index, nc);
		}
	Screen->C_NAME =>
		if(a.index >= 0 && a.index < partysz){
			nn := data->namecount(cat);
			if(nn > 0)
				pnames[a.index] = (pnames[a.index] + 1) % nn;
		}
	Screen->C_SIZE =>
		if(partysz == 3)
			partysz = 4;
		else
			partysz = 3;
	Screen->C_START =>
		beginrun();
	}
}

createTest(): ref Game->State
{
	if(cat == nil)
		return nil;
	initcreate();
	picks[0] = 1;
	picks[1] = 0;
	pnames[0] = 4;
	partysz = 3;
	beginrun();
	g := nextgame;
	nextgame = nil;
	return g;
}

nextcalling(slot, nc: int): int
{
	for(k := 1; k <= nc; k++){
		cand := (picks[slot] + k) % nc;
		used := 0;
		for(j := 0; j < partysz; j++)
			if(j != slot && picks[j] == cand)
				used = 1;
		if(!used)
			return cand;
	}
	return picks[slot];
}

createCycleTest(): int
{
	if(cat == nil)
		return 0;
	initcreate();
	nc := data->callingcount(cat);
	if(nc < 3)
		return 0;
	picks[0] = 0;
	picks[1] = 0;
	picks[2] = 1;
	n := nextcalling(0, nc);
	if(n == 0 || n == picks[1] || n == picks[2])
		return 0;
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

findrumor(g: ref Game->State, npcid: string): ref Save->Rumor
{
	if(g == nil || g.run == nil)
		return nil;
	for(l := g.run.rumors; l != nil; l = tl l)
		if((hd l).npcid == npcid)
			return hd l;
	return nil;
}

makerumor(g: ref Game->State): ref Rumor->Record
{
	if(g == nil || g.run == nil || g.walk == nil || cat == nil ||
		rumor == nil)
		return nil;
	npc := data->npcfor(cat, g.walk.f.id);
	if(npc == nil)
		return nil;
	old := findrumor(g, npc.id);
	if(old != nil)
		return ref Rumor->Record(old.npcid, old.topic, old.text,
			old.kind, old.truth);
	(t, truth) := rumor->choose(cat, g.walk, g.rng);
	if(t == nil)
		return nil;
	text := "";
	if(rumoraddr != "" && rumor9p != nil){
		(tx, err) := rumor9p->ask(rumoraddr,
			rumor->world(cat, g.walk, t, truth, npc,
				partysummary(g)),
			npc.voice, rumor->request(t, npc));
		if(err == nil && len tx > 0)
			text = tx;
	}
	if(text == "")
		text = rumor->fallback(cat, t, truth);
	rec := rumor->record(npc.id, t, truth, text);
	g.run.rumors = (ref Save->Rumor(rec.npcid, rec.topic, rec.text,
		rec.kind, rec.truth)) :: g.run.rumors;
	return rec;
}

startrumor(g: ref Game->State)
{
	rec := makerumor(g);
	if(rec == nil){
		logmsg("no one here");
		return;
	}
	npc := data->npcfor(cat, g.walk.f.id);
	name := "stranger";
	if(npc != nil)
		name = npc.name;
	if(dialogmod == nil)
		dialogmod = load Dialog Dialog->PATH;
	if(dialogmod == nil){
		logmsg("dialog module missing");
		return;
	}
	dlg = dialogmod->single(name+": "+rec.text);
	pushscreen(DIALOG);
}

inspectat(g: ref Game->State)
{
	if(g == nil || g.walk == nil)
		return;
	y := g.walk.y;
	x := g.walk.x;
	if(y >= 0 && y < len g.walk.rows && x >= 0 &&
		x < len g.walk.rows[y] && g.walk.rows[y][x] == 'E')
		startrumor(g);
	else
		logmsg("inspect");
}

rumorTest(g: ref Game->State): int
{
	if(g == nil || cat == nil || rumor == nil)
		return 0;
	savedaddr := rumoraddr;
	rumoraddr = "";
	g.run.rumors = nil;
	rec := makerumor(g);
	if(rec == nil || len rec.text == 0){
		rumoraddr = savedaddr;
		return 0;
	}
	if(g.run.rumors == nil){
		rumoraddr = savedaddr;
		return 0;
	}
	rec2 := makerumor(g);
	rumoraddr = savedaddr;
	if(rec2 == nil || len g.run.rumors != 1)
		return 0;
	if(rec2.text != rec.text)
		return 0;
	return 1;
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

confirmTap(g: ref Game->State, x, y, w, h: int)
{
	l := screenmod->confirmLayout(w, h);
	r := screenmod->tapConfirm(l, x, y);
	if(r < 0)
		return;
	if(r == 0){
		popscreen();
		return;
	}
	case confirmAction {
	CA_SAVE =>
		(sg, e) := game->menu(g, "save", savepath);
		if(e != nil){
			logmsg(e);
			return;
		}
		mode = EXPLORE;
		screens = nil;
	CA_LOAD =>
		(ng, e) := game->menu(g, "load", savepath);
		if(e != nil){
			logmsg(e);
			return;
		}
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
	if(uimod == nil || screenmod == nil)
		return 0;
	if(uimod->exploreLayout(w, h, 11, 7) == nil)
		return 0;
	bl := screenmod->bagLayout(w, h, 4);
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
			}else if(ev.kind == Input->KEY &&
				(ev.key == "back" || ev.key == "menu")){
				# Escape opens the pause menu while exploring and
				# closes the current screen everywhere else, matching
				# the "back / esc to close" hint.
				key := ev.key;
				if(key == "menu" && mode != EXPLORE &&
					mode != CREATE && mode != TITLE)
					key = "back";
				if(key == "back" && mode == BATTLE){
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
			}else if(ev.kind == Input->KEY && mode == EXPLORE){
				ox := -1;
				oy := -1;
				ofacing := -1;
				ofloor := "";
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
				}
				if(use3d && mode == EXPLORE && g != nil &&
					g.walk != nil){
					moved := g.walk.x != ox ||
						g.walk.y != oy ||
						g.walk.facing != ofacing;
					writescene(g.walk);
					if(!moved)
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
				ox := -1;
				oy := -1;
				ofacing := -1;
				ofloor := "";
				if(g != nil && g.walk != nil){
					ox = g.walk.x;
					oy = g.walk.y;
					ofacing = g.walk.facing;
					ofloor = g.walk.f.id;
				}
				tap(g, ev, w, h);
				if(nextgame != nil){
					g = nextgame;
					nextgame = nil;
				}
				if(use3d && mode == EXPLORE && g != nil &&
					g.walk != nil){
					moved := g.walk.x != ox ||
						g.walk.y != oy ||
						g.walk.facing != ofacing;
					writescene(g.walk);
					if(moved && g.walk.f.id == ofloor)
						mapdirty = 1;
					else
						drawnow = 1;
				}else
					drawnow = 1;
			}
		<-tick =>
			animms += 100;
			# In 3D mode the WebGPU scene animates itself.  The minimap is
			# repainted on the next timer tick, after the scene write has
			# reached the presenter, so a step never waits on the HUD.
			if(use3d && mode == EXPLORE){
				if(mapdirty && g != nil && g.walk != nil){
					mapdirty = 0;
					redrawmap(datafd, batch, g, w, h);
				}
			}else if((mode == EXPLORE && g != nil && g.walk != nil) ||
				mode == BATTLE)
				drawnow = 1;
		}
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

handlestep(g: ref Game->State, step: ref Explore->Step)
{
	if(step == nil)
		return;
	if(step.kind == Explore->ENCOUNTER &&
		g.walk.f.id == "town"){
		startrumor(g);
	}else if(step.kind == Explore->ENCOUNTER ||
		step.kind == Explore->FIXED ||
		step.kind == Explore->BOSS){
		e := game->startbattle(g, step);
		if(e == nil)
			pushscreen(BATTLE);
		else
			logmsg(e);
	}else if(step.kind == Explore->SHOP){
		townsel = 0;
		pushscreen(TOWN);
	}else if(step.kind == Explore->REST){
		e := game->rest(g);
		if(e != nil)
			logmsg(e);
		else{
			logmsg("rested at the inn");
			e = game->save(g, savepath);
			if(e != nil)
				logmsg("autosave: "+e);
		}
	}else if(step.kind == Explore->GATE){
		setout(g);
	}else if(step.kind == Explore->EXIT){
		e := game->returnTrail(g, 0);
		if(e != nil){
			logmsg(e);
		}else{
			e = game->save(g, savepath);
			if(e != nil)
				logmsg("autosave: "+e);
			logmsg("a way out.  The forest closes behind you.");
			mode = EXPLORE;
			screens = nil;
		}
	}else if(step.kind == Explore->TOWN){
		gototown(g);
	}else if(step.kind == Explore->CHEST){
		e := game->chest(g, step.item);
		if(e != nil){
			logmsg(e);
		}else if(g.drops != nil){
			logmsg("found "+hd g.drops);
			e = game->save(g, savepath);
			if(e != nil)
				logmsg("autosave: "+e);
		}else{
			it := data->finditem(cat, step.item);
			name := step.item;
			if(it != nil)
				name = it.name;
			logmsg("found "+name);
		}
	}else if(step.kind == Explore->STAIRS)
		askconfirm("The stair breathes cold air.  Descend?", CA_DESCEND);
}

tap(g: ref Game->State, ev: ref Input->Event, w, h: int)
{
	if(mode == TITLE){
		titleTap(g, ev.x, ev.y, w, h);
		return;
	}
	if(mode == MENU){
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
		l := screenmod->endLayout(w, h, listlenstr(endlines));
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
		a := uimod->exploreTap(l, g.walk, ev);
		if(a == nil)
			return;
		case a.kind {
		Ui->A_FORWARD =>
			handlestep(g, game->movefwd(g));
		Ui->A_BACK =>
			handlestep(g, game->moveback(g));
		Ui->A_TURNLEFT =>
			game->turn(g, -1);
		Ui->A_TURNRIGHT =>
			game->turn(g, 1);
		Ui->A_PARTY =>
			pushscreen(PARTY);
		Ui->A_BAG =>
			pushscreen(BAG);
		Ui->A_LOG =>
			pushscreen(LOG);
		Ui->A_RECALL =>
			e := game->recallskill(g);
			if(e == "recall")
				gototown(g);
			else
				logmsg(e);
		Ui->A_MENU =>
			pushscreen(MENU);
		Ui->A_INSPECT =>
			inspectat(g);
		}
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
		n := listlen(g.run.bag);
		l := screenmod->bagLayout(w, h, n);
		ba := screenmod->tapBag(l, n, bagsel, ev.x, ev.y);
		if(ba == nil)
			return;
		case ba.kind {
		Screen->B_SELECT =>
			bagsel = ba.index;
		Screen->B_USE =>
			e := bagTap(g, Game->BAG_USE, ba.index, partysel);
			if(e == "recall"){
				gototown(g);
				return;
			}
			if(e != nil) logmsg(e);
		Screen->B_EQUIP =>
			e := bagTap(g, Game->BAG_EQUIP, ba.index, partysel);
			if(e != nil) logmsg(e);
		}
		return;
	}
	if(mode == PARTY){
		pl := screenmod->partyLayout(w, h, len g.run.party);
		i := screenmod->tapParty(pl, ev.x, ev.y);
		if(i >= 0)
			partysel = i;
		return;
	}
	if(mode == LOG){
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
	l := bui->layout(w, h, g.battle);
	if(bui->tap(l, g, x, y) == 2)
		finishbattle(g);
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
	if(g != nil && g.run != nil && levelmember >= 0 &&
		levelmember < len g.run.party){
		m := g.run.party[levelmember];
		if(m != nil && m.c != nil && m.c.points > 0){
			logmsg("spend all points first");
			return;
		}
	}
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
		if(!game->level(g, levelmember, a.index))
			logmsg("cannot raise that stat");
	Screen->L_DONE =>
		levelDone(g);
	}
}

towncount(): int
{
	if(cat == nil)
		return 0;
	n := 0;
	for(l := cat.items; l != nil; l = tl l)
		if((hd l).price > 0 && (hd l).generated == 0)
			n++;
	return n;
}

townitemat(n: int): string
{
	if(cat == nil || n < 0)
		return "";
	for(l := cat.items; l != nil; l = tl l)
		if((hd l).price > 0 && (hd l).generated == 0){
			if(n == 0)
				return (hd l).id;
			n--;
		}
	return "";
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
	logmsg("Threshold.");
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
	n := towncount();
	l := screenmod->townLayout(w, h, n);
	a := screenmod->tapTown(l, n, x, y);
	if(a == nil)
		return;
	case a.kind {
	Screen->T_SELECT =>
		townsel = a.index;
	Screen->T_BUY =>
		id := townitemat(townsel);
		e := game->buy(g, id);
		if(e != nil)
			townmsg = e;
		else{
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
		id := townitemat(townsel);
		e := game->sell(g, id);
		if(e != nil)
			townmsg = e;
		else{
			it := data->finditem(cat, id);
			if(it != nil)
				townmsg = "Sold "+it.name;
			else
				townmsg = "Sold "+id;
			e = game->save(g, savepath);
			if(e != nil)
				townmsg += "  save: "+e;
		}
	Screen->T_REST =>
		e := game->rest(g);
		if(e != nil)
			townmsg = e;
		else{
			townmsg = "Rested.  8 gold.";
			e = game->save(g, savepath);
			if(e != nil)
				townmsg += "  save: "+e;
		}
	Screen->T_SETOUT =>
		setout(g);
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
	res := game->endbattle(g);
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
		if(res == Battle->VICTORY)
			logmsg("battle won");
		else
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
		(ng, e) := game->loadrun(cat, savepath);
		if(ng != nil){
			nextgame = ng;
			mode = EXPLORE;
			screens = nil;
			logmsg("reloaded the last save");
		}else{
			mode = TITLE;
			screens = nil;
			if(e == nil)
				logmsg("no save to reload");
			else
				logmsg("no save to reload: "+e);
		}
		return;
	}
	popscreen();
}

drawBattle(b: ref Draw9->Batch, g: ref Game->State, w, h: int)
{
	if(g == nil || g.battle == nil || g.flow == nil)
		return;
	bui->draw(b, bui->layout(w, h, g.battle), g, animms);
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

writescene(w: ref Explore->Walk)
{
	if(scenefd == nil || w == nil || w.f == nil)
		return;
	kind := "dungeon";
	if(w.f.id == "town")
		kind = "town";
	else if(w.f.outdoor)
		kind = "trail";
	yaw := 0;
	case w.facing {
	Explore->NORTH =>	yaw = 0;
	Explore->EAST =>	yaw = 1571;
	Explore->SOUTH =>	yaw = 3142;
	Explore->WEST =>	yaw = -1571;
	}
	cx := w.x*1000 + 500;
	cz := w.y*1000 + 500;
	text := sys->sprint("kind %s\nmap %d %d\n",
		kind, w.f.width, w.f.height);
	for(y := 0; y < len w.rows; y++)
		text += "row " + w.rows[y] + "\n";
	text += sys->sprint("camera %d 1600 %d %d 0\n", cx, cz, yaw);
	text += sys->sprint("light %d 2400 %d 1000 700 350 1000\n",
		cx, cz);
	by := array of byte text;
	if(sys->write(scenefd, by, len by) != len by)
		sys->fprint(stderr, "vaultfall: short scene write\n");
}

# A step repaints only the minimap well; the rest of the HUD stays on
# screen.  This keeps a key press well under the cost of a full frame.
redrawmap(fd: ref Sys->FD, b: ref Draw9->Batch, g: ref Game->State, w, h: int)
{
	if(b == nil || g == nil || g.walk == nil)
		return;
	draw9->reset(b);
	uimod->drawExploreMap(b, uimod->exploreLayout(w, h,
		g.walk.f.width, g.walk.f.height), g.walk);
	by := draw9->bytes(b);
	if(len by > 0 && sys->write(fd, by, len by) != len by)
		sys->fprint(stderr, "vaultfall: short draw: %r\n");
}

redraw(fd: ref Sys->FD, b: ref Draw9->Batch, g: ref Game->State, w, h: int)
{
	if(use3d && mode == EXPLORE && g != nil && g.walk != nil)
		writescene(g.walk);
	if(b == nil || b.w != w || b.h != h)
		b = draw9->new(w, h);
	draw9->reset(b);
	if(mode == TITLE)
		uimod->drawTitle(b, uimod->titleLayout(w, h));
	else if(mode == MENU)
		uimod->drawMenu(b, uimod->menuLayout(w, h), -1);
	else if(mode == CONFIRM)
		screenmod->drawConfirm(b, screenmod->confirmLayout(w, h),
			confirmPrompt);
	else if(mode == CREATE)
		screenmod->drawCreate(b,
			screenmod->createLayout(w, h, partysz),
			cat, picks, pnames, partysz);
	else if(mode == EXPLORE){
		l := uimod->exploreLayout(w, h, g.walk.f.width, g.walk.f.height);
		if(use3d)
			uimod->drawExplore3d(b, l, g.walk, g.cat, animms,
				uistrip(g));
		else
			uimod->drawExplore(b, l, g.walk, g.cat, animms,
				uistrip(g));
	}else if(mode == TOWN)
		screenmod->drawTown(b,
			screenmod->townLayout(w, h, towncount()), cat,
			g.run.bag, g.run.gold, townsel, g.run.complete,
			townmsg);
	else if(mode == RUNEND)
		screenmod->drawEnd(b,
			screenmod->endLayout(w, h, listlenstr(endlines)),
			endtitle, endlines);
	else if(mode == LEVELUP){
		if(levelmember >= 0 && levelmember < len g.run.party &&
			g.run.party[levelmember] != nil &&
			g.run.party[levelmember].c != nil)
			screenmod->drawLevel(b,
				screenmod->levelLayout(w, h),
				g.run.party[levelmember].c);
	}else if(mode == BAG){
		party := screenparty(g);
		l := screenmod->bagLayout(w, h, listlen(g.run.bag));
		screenmod->drawBag(b, l, g.run.bag, g.cat, party, bagsel, partysel);
	}else if(mode == PARTY){
		party := screenparty(g);
		l := screenmod->partyLayout(w, h, len g.run.party);
		screenmod->drawParty(b, l, party, partysel, g.cat);
	}else if(mode == BATTLE)
		drawBattle(b, g, w, h);
	else if(mode == DIALOG)
		drawDialog(b, dlg, w, h);
	else
		screenmod->drawLog(b,
			screenmod->logLayout(w, h, listlenstr(loglines)),
			loglines, logsel);
	by := draw9->bytes(b);
	if(len by > 0 && sys->write(fd, by, len by) != len by)
		sys->fprint(stderr, "vaultfall: short draw: %r\n");
}

dialogLayout(w, h, n: int): ref DLayout
{
	if(n < 0) n = 0;
	bh := 44;
	ch := n*bh;
	body := rect(8, 48, w-16, h-48-ch-8);
	if(body.h < 40) body.h = 40;
	choicearea := rect(8, body.y+body.h+4, w-16, ch);
	rows := array[n] of Rect;
	for(i := 0; i < n; i++)
		rows[i] = rect(8, choicearea.y+i*bh, w-16, bh-4);
	return ref DLayout(rect(0,0,w,40), body, choicearea, rows);
}

drawDialog(b: ref Draw9->Batch, r: ref Dialog->Runner, w, h: int)
{
	if(r == nil)
		return;
	ch := dialogmod->choices(r);
	n := listlenstr(ch);
	l := dialogLayout(w, h, n);
	draw9->rect(b, 0, 0, w, h, BG);
	draw9->rect(b, 0, 0, w, 40, BG);
	draw9->rect(b, 0, 38, w, 2, ACCENT);
	draw9->text(b, 16, 12, 2, GOLD, "DIALOG");
	draw9->rect(b, l.body.x, l.body.y, l.body.w, l.body.h, CARD);
	draw9->rect(b, l.body.x, l.body.y, l.body.w, 1, BORDER);
	draw9->rect(b, l.body.x, l.body.y + l.body.h - 1, l.body.w, 1,
		BORDER);
	lines := wrap(dialogmod->text(r), (l.body.w-32)/2);
	y := l.body.y+14;
	for(; lines != nil; lines = tl lines){
		if(y+14 > l.body.y+l.body.h)
			break;
		draw9->text(b, l.body.x+16, y, 2, FG, hd lines);
		y += 22;
	}
	i := 0;
	for(; ch != nil; ch = tl ch){
		button(b, l.rows[i], hd ch);
		i++;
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
				return 1;
			}
		return 0;
	}
	if(dialogmod->done(r))
		return -1;
	e := dialogmod->advance(r);
	if(e != nil) logmsg(e);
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

logmsg(s: string)
{
	loglines = s :: loglines;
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
