implement UiTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "draw9.m";
	draw9: Draw9;

include "input.m";

include "explore.m";
	explore: Explore;

include "data.m";
	data: Data;

include "ui.m";
	ui: Ui;

	Layout: import ui;
	Action: import ui;
	A_FORWARD, A_BACK, A_TURNLEFT, A_TURNRIGHT, A_PARTY, A_BAG, A_LOG, A_RECALL, A_MENU, A_INSPECT: import ui;
	Title: import ui;
	Menu: import ui;
	M_SAVE, M_LOAD, M_NEW, M_QUIT: import ui;
	Rect: import ui;


UiTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "ui_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	draw9 = load Draw9 Draw9->PATH;
	ui = load Ui Ui->PATH;
	explore = load Explore Explore->PATH;
	data = load Data Data->PATH;
	if(draw9 == nil || ui == nil || explore == nil || data == nil){
		sys->fprint(stderr, "ui_test: cannot load a module: %r\n");
		raise "fail:load";
	}

	t := testing->newT("ui");
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}
	fl := tofloor(data->findfloor(cat, "upper-stair"));
	t.assert(fl != nil, "floor");
	if(fl == nil){
		finish(t);
		return;
	}
	walk := explore->new(fl);
	t.assert(walk != nil, "walk");
	l: ref Layout;

	checkExplore(t, 1024, 600, 11, 7);
	checkExplore(t, 1400, 600, 11, 7);
	checkExplore(t, 600, 1024, 11, 7);
	checkExplore(t, 800, 500, 11, 7);

	checkTitle(t, 1024, 600);
	checkTitle(t, 600, 1024);
	checkTitle(t, 800, 500);

	# A wider screen gives all it adds to the view.
	narrow := ui->exploreLayout(1024, 600, 11, 7);
	wide := ui->exploreLayout(1400, 600, 11, 7);
	t.asserteq(wide.view.w - narrow.view.w, 1400 - 1024, "a wider screen is a wider view");
	t.asserteq(wide.panel.w, narrow.panel.w, "and the panel keeps its size");

	# Explore taps report intent; Game owns the state change.
	l = ui->exploreLayout(1024, 600, 11, 7);
	walk = explore->new(fl);
	right := l.dpad[1];
	ev := ref Input->Event(Input->TAP,
		right.x + right.w/2, right.y + right.h/2, 0, 0, 0, 0, "");
	act := ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_TURNRIGHT, "dpad turn right");
	t.asserteq(walk.facing, Explore->EAST, "dpad does not turn");
	ev = ref Input->Event(Input->TAP,
		l.dpad[0].x + l.dpad[0].w/2, l.dpad[0].y + l.dpad[0].h/2,
		0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_FORWARD, "dpad forward");
	ev = ref Input->Event(Input->TAP,
		l.dpad[2].x + l.dpad[2].w/2, l.dpad[2].y + l.dpad[2].h/2,
		0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_BACK, "dpad back");
	ev = ref Input->Event(Input->TAP,
		l.dpad[3].x + l.dpad[3].w/2, l.dpad[3].y + l.dpad[3].h/2,
		0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_TURNLEFT, "dpad turn left");

	# A hold on the viewport inspects; a tap does nothing.
	ev = ref Input->Event(Input->HOLD,
		l.view.x + l.view.w/2, l.view.y + l.view.h/2, 0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_INSPECT, "view hold inspects");
	ev = ref Input->Event(Input->TAP,
		l.view.x + l.view.w/2, l.view.y + l.view.h/2, 0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act == nil, "view tap is inert");

	# Tapping the party's own cell on the automap talks/inspects.
	cell := l.minimap.w / 11;
	if(cell > l.minimap.h / 7)
		cell = l.minimap.h / 7;
	if(cell < 2)
		cell = 2;
	mw := cell * 11;
	mh := cell * 7;
	mx := l.minimap.x + (l.minimap.w - mw) / 2;
	my := l.minimap.y + (l.minimap.h - mh) / 2;
	ev = ref Input->Event(Input->TAP,
		mx + walk.x*cell + cell/2, my + walk.y*cell + cell/2,
		0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_INSPECT, "automap own cell inspects");

	# Panel buttons.
	ev = ref Input->Event(Input->TAP,
		l.party.x + l.party.w/2, l.party.y + l.party.h/2,
		0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_PARTY, "party button");
	ev = ref Input->Event(Input->TAP,
		l.bag.x + l.bag.w/2, l.bag.y + l.bag.h/2,
		0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_BAG, "bag button");
	ev = ref Input->Event(Input->TAP,
		l.log.x + l.log.w/2, l.log.y + l.log.h/2,
		0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_LOG, "log button");
	ev = ref Input->Event(Input->TAP,
		l.recall.x + l.recall.w/2, l.recall.y + l.recall.h/2,
		0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_RECALL, "recall button");
	ev = ref Input->Event(Input->TAP,
		l.menu.x + l.menu.w/2, l.menu.y + l.menu.h/2,
		0, 0, 0, 0, "");
	act = ui->exploreTap(l, walk, ev);
	t.assert(act != nil && act.kind == A_MENU, "menu button");

	# Menu layout, hit testing and drawing.
	checkMenu(t, 1024, 600);
	checkMenu(t, 600, 1024);
	checkMenu(t, 800, 500);
	m := ui->menuLayout(600, 1024);
	t.asserteq(ui->menuAction(m, m.rows[0].x+2, m.rows[0].y+2), M_SAVE, "menu save hit");
	t.asserteq(ui->menuAction(m, m.rows[3].x+2, m.rows[3].y+2), M_QUIT, "menu quit hit");
	t.assertseq(ui->menuName(M_LOAD), "load", "menu name load");
	t.asserteq(ui->menuAction(m, 0, 0), -1, "menu miss");
	b := draw9->new(600, 1024);
	ui->drawMenu(b, m, M_LOAD);
	t.assert(len draw9->bytes(b) > 0, "menu draws");

	# A deep portal must say how to take the drop: standing in
	# the frame, the Look button inspects, so the verb stays
	# empty and the hint names the action.
	pf := ref Explore->Floor("portal-ui", "Portal", 1, 5, 4,
		0, 0, nil, "", nil, "", "#####\n#...#\n#.P.#\n#####", "stone",
		0, 20, 4, 170, 12, 7, 0, nil);
	pw := explore->newat(pf, 2, 2);
	# The card says what the party is after, and which way from how it faces.
	gf := ref Explore->Floor("town", "Town", 0, 5, 5, 0, 0, nil, "", nil, "",
		"#####\n#.G.#\n#...#\n#.E.#\n#####", "", 0, 0, 0, 0, 0, 0, 1, nil);
	gw := explore->new(gf);
	ways := array[] of {"AHEAD", "LEFT", "BEHIND", "RIGHT"};
	for(gi := 0; gi < 4; gi++){
		gw.facing = gi;
		(gwhat, gway) := ui->guide(gw);
		t.assertseq(gwhat, "THE TOWN GATE", "in town the party is after the gate");
		t.assertseq(gway, ways[gi], "and is told which way it is");
	}
	tf := ref Explore->Floor("trail", "Trail", 0, 5, 4, 0, 0, nil, "", nil, "",
		"#####\n#..>#\n#HE.#\n#####", "", 0, 0, 0, 0, 0, 0, 1, nil);
	(gwhat, nil) := ui->guide(explore->new(tf));
	t.assertseq(gwhat, "THE VAULT STAIR", "on the trail it is after the stair");
	gf.id = "upper-stair";
	(gwhat, nil) = ui->guide(gw);
	t.assertseq(gwhat, "FIND THE WAY", "below, a stair not yet seen is not given away");
	gw.state.seen[1] = "  >  ";
	(gwhat, nil) = ui->guide(gw);
	t.assertseq(gwhat, "THE STAIR DOWN", "one seen is pointed to");
	(pverb, nil, psub) := ui->contextInfo(pw);
	t.assertseq(pverb, "", "standing in a portal keeps the Look button");
	t.assertseq(psub, "DEEP PORTAL - TAP LOOK OR PRESS E TO DROP",
		"standing in a portal shows the drop hint");
	uf := ref Explore->Floor("upper-stair", "Stair", 1, 5, 4, 0, 0, nil, "", nil, "",
		"##<##\n#E..#\n#..>#\n#####", "stone", 0, 0, 0, 0, 0, 0, 0, nil);
	uw := explore->newat(uf, 2, 1);
	uw.facing = Explore->NORTH;
	(pverb, nil, psub) = ui->contextInfo(uw);
	t.assertseq(pverb + "/" + psub, "UP/CLIMB", "a stair up in the wall offers the climb");
	pw = explore->newat(pf, 2, 1);
	pw.facing = Explore->SOUTH;
	(pverb, nil, psub) = ui->contextInfo(pw);
	t.assertseq(pverb, "DROP", "facing a portal offers the drop");
	t.assertseq(psub, "ENTER PORTAL", "facing a portal names the action");

	# The town's doors say what they are.
	df := ref Explore->Floor("town", "Threshold", 0, 5, 5, 0, 0, nil, "", nil, "",
		"#####\n#WA.#\n#...#\n#.K.#\n#####", "", 0, 0, 0, 0, 0, 0, 1, nil);
	dw := explore->newat(df, 1, 1);
	dw.facing = Explore->NORTH;
	(pverb, nil, psub) = ui->contextInfo(dw);
	t.assertseq(pverb + "/" + psub, "SHOP/ENTER SHOP", "the smithy's door is a shop's");
	dw = explore->newat(df, 2, 1);
	dw.facing = Explore->NORTH;
	(pverb, nil, psub) = ui->contextInfo(dw);
	t.assertseq(pverb + "/" + psub, "SHOP/ENTER SHOP", "and so is the relief stall's");
	dw = explore->newat(df, 2, 2);
	dw.facing = Explore->NORTH;
	(pverb, nil, psub) = ui->contextInfo(dw);
	t.assertseq(pverb + "/" + psub, "/", "which is no shrine from the street");
	# Someone within a word is offered a talk, by name.
	ui->nearby("Bramwell", 2, 1);
	(tv, tb, ts) := ui->contextInfo(dw);
	t.assertseq(tv, "TALK", "someone ahead can be talked to, and the button says so");
	t.assertseq(tb, "BRAMWELL - CLICK TALK OR PRESS E", "the banner says who and how");
	t.assertseq(ts, "BRAMWELL", "and so does the header");
	tll := ui->exploreLayout(1024, 600, 5, 5);
	tcx := tll.dpad[Ui->UP].x + 5;
	tcy := tll.dpad[Ui->LEFT].y + 5;
	tact := ui->exploreTap(tll, dw, ref Input->Event(Input->TAP, tcx, tcy, 0, 0, 0, 0, ""));
	t.assert(tact != nil && tact.kind == Ui->A_INSPECT, "a tap on TALK talks, and does not walk into them");
	dw.x = 1;
	dw.y = 1;
	dw.facing = Explore->NORTH;
	(tv, nil, nil) = ui->contextInfo(dw);
	t.assertseq(tv, "SHOP", "a door faced comes before someone at one's side");
	dw.facing = Explore->EAST;
	(tv, nil, nil) = ui->contextInfo(dw);
	t.assertseq(tv, "TALK", "and someone faced before the door");
	ui->nearby("", -1, -1);
	(dw.x, dw.y, dw.facing) = (2, 2, Explore->NORTH);
	(tv, nil, nil) = ui->contextInfo(dw);
	t.assertseq(tv, "", "no one near, no talk");
	df.id = "upper-stair";
	(pverb, nil, nil) = ui->contextInfo(dw);
	t.assertseq(pverb, "PRAY", "a shrine below still is one");

	# Both screens produce draw9 batches.
	b = draw9->new(1024, 600);
	l = ui->exploreLayout(1024, 600, 11, 7);
	ui->drawExplore(b, l, walk, nil, 0, nil);
	t.assert(len draw9->bytes(b) > 0, "explore draws");

	# Turn-only minimap optimization: turning in place emits far fewer draw bytes
	# than a full automap redraw when stepping to a new tile.
	b = draw9->new(1024, 600);
	ui->drawExploreMap(b, l, walk);
	fullMapBytes := len draw9->bytes(b);
	t.assert(fullMapBytes > 200, "full minimap draws");
	walk.facing = (walk.facing + 1) % 4;
	b = draw9->new(1024, 600);
	ui->drawExploreMap(b, l, walk);
	turnMapBytes := len draw9->bytes(b);
	t.assert(turnMapBytes > 0 && turnMapBytes < fullMapBytes,
		"turn-only minimap redraw is smaller than full automap");

	# No map holds a maze: the well shows none of it, step or turn.
	drawn := array[4] of int;
	for(mk := 0; mk < 2; mk++){
		walk.f.name = "The Drowned Cistern (B3)";
		if(mk)
			walk.f.name = "The Drowned Cistern (B3 Maze)";
		ui->drawExplore(b, l, walk, nil, 0, nil);
		draw9->reset(b);
		ui->drawExploreMap(b, l, walk);
		drawn[mk] = len draw9->bytes(b);
		walk.facing = (walk.facing + 1) % 4;
		draw9->reset(b);
		ui->drawExploreMap(b, l, walk);
		drawn[2 + mk] = len draw9->bytes(b);
	}
	t.assert(drawn[1] < drawn[0] / 2 && drawn[3] < drawn[2], "a maze has no map");

	# A floor of many levels says which one the party is on, and says it anew
	# when a ladder takes them to another.
	tall := ref *walk.f;
	tall.name = "The Drowned Cistern (B3)";
	tall.width = 10;
	tall.height = 3;
	tall.map = "##########\n#(..##)..#\n##########";
	tall.levels = array[] of { ref Explore->Level(0, 0, 5, 3, 0, 0), ref Explore->Level(5, 0, 5, 3, 0, 0) };
	tw := explore->newat(tall, 2, 1);
	t.assertseq(ui->wherename(tw), "The Drowned Cistern (B3 L1)", "the header names the level");
	ui->drawExplore(b, l, tw, nil, 0, nil);
	draw9->reset(b);
	ui->drawExploreMap(b, l, tw);
	stepBytes := len draw9->bytes(b);
	(tw.x, tw.y) = (6, 1);
	t.assertseq(ui->wherename(tw), "The Drowned Cistern (B3 L2)", "and the one a ladder goes to");
	draw9->reset(b);
	ui->drawExploreMap(b, l, tw);
	climbBytes := len draw9->bytes(b);
	draw9->reset(b);
	tw.x = 7;
	ui->drawExploreMap(b, l, tw);
	t.assert(climbBytes > len draw9->bytes(b) + 200 && stepBytes > 0, "a climb writes the header again, and a step does not");

	b = draw9->new(600, 1024);
	title := ui->titleLayout(600, 1024);
	ui->drawTitle(b, title);
	t.assert(len draw9->bytes(b) > 0, "title draws");

	finish(t);
}

checkExplore(t: ref T, w, h, cols, rows: int)
{
	l := ui->exploreLayout(w, h, cols, rows);
	t.assert(l != nil, "layout");
	if(l == nil)
		return;
	t.asserteq(l.w, w, "layout width");
	t.asserteq(l.h, h, "layout height");
	t.asserteq(inrect(l.header, w, h), 1, "header inside");
	t.asserteq(inrect(l.view, w, h), 1, "view inside");
	t.asserteq(inrect(l.minimap, w, h), 1, "minimap inside");
	t.asserteq(inrect(l.panel, w, h), 1, "panel inside");
	t.asserteq(overlap(l.view, l.panel), 0, "view/panel separate");
	t.asserteq(inrect(l.dpad[0], w, h), 1, "dpad up inside");
	t.asserteq(inrect(l.dpad[1], w, h), 1, "dpad right inside");
	t.asserteq(inrect(l.dpad[2], w, h), 1, "dpad down inside");
	t.asserteq(inrect(l.dpad[3], w, h), 1, "dpad left inside");
	t.asserteq(inrect(l.party, w, h), 1, "party inside");
	t.asserteq(inrect(l.bag, w, h), 1, "bag inside");
	t.asserteq(inrect(l.log, w, h), 1, "log inside");
	t.asserteq(inrect(l.recall, w, h), 1, "recall inside");
	t.asserteq(inrect(l.menu, w, h), 1, "menu inside");
	t.asserteq(overlap(l.dpad[0], l.dpad[1]), 0, "dpad up/right");
	t.asserteq(overlap(l.dpad[1], l.dpad[2]), 0, "dpad right/down");
	t.asserteq(overlap(l.dpad[2], l.dpad[3]), 0, "dpad down/left");
	t.asserteq(overlap(l.dpad[3], l.dpad[0]), 0, "dpad left/up");
	t.asserteq(overlap(l.dpad[0], l.party), 0, "dpad/buttons");
	t.asserteq(overlap(l.party, l.bag), 0, "party/bag");
	t.asserteq(overlap(l.bag, l.log), 0, "bag/log");
	t.asserteq(overlap(l.log, l.recall), 0, "log/recall");
	t.asserteq(overlap(l.recall, l.menu), 0, "recall/menu");
	if(w >= 1024 && h == 600){
		t.assert(l.view.w*100/w >= 68, "the view takes most of the screen");
		# On a phone this is all shrunk to half: the words are twice size.
		t.assert(l.dpad[3].w >= 6*12 + 8 && l.dpad[1].w >= 6*12 + 8,
			"the turn buttons fit their words at twice the size");
		t.assert(l.party.w >= 5*12 + 4 && l.recall.w >= 6*12 + 4 &&
			l.menu.w >= 4*12 + 4, "the bottom row fits its words at twice the size");
		t.assert(l.dpad[1].x + l.dpad[1].w <= l.panel.x + l.panel.w,
			"the pad keeps to its panel");
	}
}

checkMenu(t: ref T, w, h: int)
{
	m := ui->menuLayout(w, h);
	t.assert(m != nil, "menu layout");
	if(m == nil)
		return;
	t.asserteq(inrect(m.header, w, h), 1, "menu header");
	t.asserteq(len m.rows, 4, "menu rows");
	for(i := 0; i < 4; i++){
		t.asserteq(inrect(m.rows[i], w, h), 1, "menu row inside");
		if(i > 0)
			t.asserteq(overlap(m.rows[i-1], m.rows[i]), 0, "menu rows separate");
	}
}

checkTitle(t: ref T, w, h: int)
{
	title := ui->titleLayout(w, h);
	t.assert(title != nil, "title layout");
	if(title == nil)
		return;
	t.asserteq(inrect(title.title, w, h), 1, "title inside");
	t.asserteq(inrect(title.subtitle, w, h), 1, "subtitle inside");
	for(i := 0; i < len title.rows; i++){
		t.asserteq(inrect(title.rows[i], w, h), 1, "title row inside");
		if(i > 0)
			t.asserteq(overlap(title.rows[i-1], title.rows[i]), 0, "title rows separate");
	}
}

tofloor(f: ref Data->Floor): ref Explore->Floor
{
	if(f == nil)
		return nil;
	return ref Explore->Floor(f.id, f.name, f.depth, f.width, f.height,
		f.rate, f.calm, f.encounters, f.fixedgroup, f.chests, f.boss, f.map,
		f.material, f.lightcolor, f.lightpower, f.lightrange, f.ambient,
		f.fog, f.roomseed, f.outdoor, nil);
}

inrect(r: Rect, w, h: int): int
{
	return r.x >= 0 && r.y >= 0 && r.w > 0 && r.h > 0 &&
		r.x + r.w <= w && r.y + r.h <= h;
}

overlap(a, b: Rect): int
{
	if(a.x + a.w <= b.x || b.x + b.w <= a.x)
		return 0;
	if(a.y + a.h <= b.y || b.y + b.h <= a.y)
		return 0;
	return 1;
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:ui tests failed";
}
