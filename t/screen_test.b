implement ScreenTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "draw9.m";
	draw9: Draw9;

include "flow.m";
	flow: Flow;

include "screen.m";
	screen: Screen;
	PartyMember: import screen;
	PartyLayout: import screen;
	BagLayout: import screen;
	BagAction: import screen;
	B_SELECT, B_USE, B_EQUIP, B_SCROLL: import screen;
	LogLayout: import screen;
	CreateLayout: import screen;
	CreateAction: import screen;
	C_SLOT, C_CARD, C_NAME, C_START: import screen;
	TownLayout: import screen;
	TownAction: import screen;
	T_SELECT, T_BUY, T_SELL, T_LEAVE: import screen;
	EndLayout: import screen;
	LevelLayout: import screen;
	LevelAction: import screen;
	L_PLUS, L_MINUS, L_DONE: import screen;
	Rect: import screen;

ScreenTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
data: Data;
rules: Rules;
battle: Battle;
rng: Rng;
cat: ref Data->Catalog;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	if(testing == nil){
		sys->fprint(stderr, "screen_test: cannot load %s: %r\n", Testing->PATH);
		raise "fail:load";
	}
	testing->init();
	screen = load Screen Screen->PATH;
	data = load Data Data->PATH;
	rules = load Rules Rules->PATH;
	draw9 = load Draw9 Draw9->PATH;
	battle = load Battle Battle->PATH;
	flow = load Flow Flow->PATH;
	rng = load Rng Rng->PATH;
	if(screen == nil || data == nil || rules == nil || draw9 == nil || battle == nil || flow == nil || rng == nil){
		sys->fprint(stderr, "screen_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	(cat0, err) := data->loaddir("/data");
	cat = cat0;
	if(err != nil){
		t0 := testing->newT("screen");
		t0.assert(0, "load /data: "+err);
		finish(t0);
		return;
	}

	t := testing->newT("screen");
	party := array[3] of ref PartyMember;
	party[0] = ref PartyMember(rules->newcharacter("Bram", "warden",
		Rules->Stats(26, 16, 20, 14, 14), "cleave"),
		"cleave" :: nil);
	party[1] = ref PartyMember(rules->newcharacter("Ily", "arcwright",
		Rules->Stats(12, 16, 20, 16, 28), "ember-lance"),
		"ember-lance" :: "ash-ward" :: nil);
	party[2] = ref PartyMember(rules->newcharacter("Maud", "cantor",
		Rules->Stats(14, 18, 20, 28, 14), "dread-note"),
		"dread-note" :: nil);
	party[1].c.hp = 9;
	party[1].c.magic = 11;
	party[1].c.psycho = 13;

	checkParty(t, 1024, 600, 3);
	checkParty(t, 600, 1024, 3);
	checkParty(t, 800, 500, 3);

	l := screen->partyLayout(1024, 600, 3);
	b := draw9->new(1024, 600);
	screen->drawParty(b, l, party, 1, cat);
	t.assert(len draw9->bytes(b) > 0, "party draws");

	# The Mender has her own portrait, not the blank default:
	# a colour of her face must reach the draw stream.
	mdparty := array[1] of ref PartyMember;
	mdparty[0] = ref PartyMember(rules->newcharacter("Sella", "mender",
		Rules->Stats(14, 16, 28, 20, 18), "mend"), "mend" :: nil);
	b = draw9->new(1024, 600);
	screen->drawParty(b, screen->partyLayout(1024, 600, 1), mdparty, 0, cat);
	mb := draw9->bytes(b);
	t.assert(hascolor(mb, 225, 237, 141, 255), "the mender's face is drawn");

	# Bars sit with the member details, not pinned to the
	# bottom of the panel with a dead gap under the gear.
	lb := screen->partyLayout(1024, 600, 1);
	t.asserteq(lb.hpbar.y, lb.body.y + 322, "hp bar under the details");
	t.asserteq(lb.mpbar.y, lb.hpbar.y + 24, "mp bar one step down");
	t.asserteq(lb.ppbar.y, lb.mpbar.y + 24, "pp bar one step down");
	t.asserteq(lb.ppbar.y + lb.ppbar.h <= lb.body.y + lb.body.h, 1,
		"pp bar inside the panel");

	# Skills are per class: the Mender lists only her own
	# arts, never the other callings' lists.
	nmend := 0;
	nforeign := 0;
	for(al := cat.abilities; al != nil; al = tl al){
		ab := hd al;
		if(screen->skilllisted(mdparty[0].c, ab)){
			if(ab.owner == "Mender")
				nmend++;
			else
				nforeign++;
		}
	}
	t.asserteq(nmend, 23, "all of the Mender's skills are hers to list");
	t.asserteq(nforeign, 0, "no foreign class skills listed");

	# Selecting each member is in range; no crash on a single tab.
	for(i := 0; i < 3; i++){
		b = draw9->new(1024, 600);
		screen->drawParty(b, l, party, i, cat);
		t.assert(len draw9->bytes(b) > 0, "party member "+string i);
	}
	one := screen->partyLayout(600, 1024, 1);
	t.asserteq(len one.tab, 1, "one tab");

	# Bag/equipment and log layouts.
	bag := ("salve", 2) :: ("iron-shard", 1) :: nil;
	bagl := screen->bagLayout(1024, 600, 2, 0);
	checkBag(t, bagl, 1024, 600, 2);
	b = draw9->new(1024, 600);
	screen->drawBag(b, bagl, bag, cat, party, 0, 1);
	t.assert(len draw9->bytes(b) > 0, "bag draws");

	# Bag taps select rows or act on the selected item.
	a := screen->tapBag(bagl, 2, 0, bagl.rows[1].x + 2, bagl.rows[1].y + 2);
	t.assert(a != nil && a.kind == B_SELECT, "bag row select kind");
	t.asserteq(a.index, 1, "bag row select index");
	a = screen->tapBag(bagl, 2, 0, bagl.use.x + 2, bagl.use.y + 2);
	t.assert(a != nil && a.kind == B_USE, "bag use kind");
	t.asserteq(a.index, 0, "bag use keeps selection");
	a = screen->tapBag(bagl, 2, 0, bagl.equip[1].x + 2, bagl.equip[1].y + 2);
	t.assert(a != nil && a.kind == B_EQUIP, "bag equip kind");
	t.asserteq(a.index, 0, "bag equip keeps selection");
	t.assert(screen->tapBag(bagl, 2, 0, 0, 0) == nil, "bag miss");

	# A long bag scrolls: the bar sits on the left of the
	# list, rows show one window, and track taps page it.
	bwin := screen->bagLayout(1024, 320, 16, 0);
	t.assert(bwin.track.w > 0, "bag scrollbar track drawn");
	t.asserteq(bwin.track.x < bwin.entries.x, 1, "scrollbar left of list");
	t.asserteq(bwin.off, 0, "bag starts at top");
	t.assert(len bwin.rows < 16, "bag shows a window of rows");
	t.asserteq(bwin.thumb.x, bwin.track.x, "thumb rides the track");
	blast := screen->bagLayout(1024, 320, 16, 99);
	t.asserteq(blast.off + len blast.rows, 16,
		"bag offset clamps to the last window");
	sa := screen->tapBag(blast, 16, 0, blast.track.x + 2, blast.track.y + 2);
	t.assert(sa != nil && sa.kind == B_SCROLL, "scrollbar tap kind");
	t.assert(sa.index < blast.off, "tap above thumb pages up");
	sd := screen->tapBag(bwin, 16, 0, bwin.track.x + 2,
		bwin.track.y + bwin.track.h - 2);
	t.assert(sd != nil && sd.kind == B_SCROLL && sd.index > 0,
		"tap below thumb pages down");
	sw := screen->tapBag(blast, 16, 0, blast.rows[0].x + 2,
		blast.rows[0].y + 2);
	t.assert(sw != nil && sw.kind == B_SELECT, "scrolled row kind");
	t.asserteq(sw.index, blast.off, "scrolled row selects its item");
	b = draw9->new(1024, 320);
	screen->drawBag(b, blast, bag, cat, party, 0, 1);
	t.assert(hascolor(draw9->bytes(b), 255, 139, 210, 245),
		"scrollbar thumb drawn gold");

	lg := screen->logLayout(600, 1024, 4);
	checkLog(t, lg, 600, 1024, 4);
	b = draw9->new(600, 1024);
	loglines := "first line" :: "second line" :: "third line" :: nil;
	screen->drawLog(b, lg, loglines, 1);
	t.assert(len draw9->bytes(b) > 0, "log draws");
	t.asserteq(screen->tapLog(lg, lg.rows[2].x + 2, lg.rows[2].y + 2), 2,
		"log row tap");
	t.asserteq(screen->tapLog(lg, 0, 0), -1, "log miss");

	pl := screen->partyLayout(1024, 600, 3);
	t.asserteq(screen->tapParty(pl, pl.tab[2].x + 2, pl.tab[2].y + 2), 2,
		"party tab tap");
	t.asserteq(screen->tapParty(pl, 0, 0), -1, "party miss");
	for(ps := 0; ps < 5; ps++)
		t.asserteq(screen->tapPartyStat(pl, pl.plus[ps].x + 2, pl.plus[ps].y + 2), ps, "party stat + tap");
	t.asserteq(screen->tapPartyStat(pl, 0, 0), -1, "party stat + miss");

	# Battle layout and drawing with pools and six commands.
	bp := array[1] of ref Battle->Member;
	bp[0] = ref Battle->Member(party[0].c, "cleave" :: nil);
	be := array[1] of ref Data->Enemy;
	be[0] = data->findenemy(cat, "grout-rat");
	st := battle->start(bp, be, cat, battle->newbag(), rng->new(big 3));
	t.assert(st != nil, "battle start");
	bl := screen->battleLayout(1024, 600);
	checkBattle(t, bl, 1024, 600);
	bl2 := screen->battleLayout(600, 1024);
	checkBattle(t, bl2, 600, 1024);
	b = draw9->new(1024, 600);
	screen->drawBattle(b, bl, st, 2);
	t.assert(len draw9->bytes(b) > 0, "battle draws");
	b = draw9->new(600, 1024);
	screen->drawBattle(b, bl2, st, 0);
	t.assert(len draw9->bytes(b) > 0, "portrait battle draws");

	# Screen taps drive the headless Flow: command, ability, target.
	f := flow->new(st);
	ev := screen->tapBattle(bl, f, bl.commands[0].x + 2, bl.commands[0].y + 2);
	t.assert(flow->modeof(f) == Flow->TARGET, "tap attack enters target");
	hp := st.units[1].c.hp;
	ev = screen->tapBattle(bl, f, bl.enemy.x + 20, bl.enemy.y + 20);
	t.assert(ev != nil, "tap enemy resolves attack");
	t.assert(st.units[1].c.hp <= hp, "attack does not heal");

	# Magic: command -> overlay ability row -> target.
	em := rules->newcharacter("Ember", "arcwright",
		Rules->Stats(12, 16, 20, 16, 28), "ember-lance");
	mp := array[1] of ref Battle->Member;
	mp[0] = ref Battle->Member(em, "ember-lance" :: nil);
	me := array[1] of ref Data->Enemy;
	me[0] = data->findenemy(cat, "grout-rat");
	mst := battle->start(mp, me, cat, battle->newbag(), rng->new(big 4));
	mf := flow->new(mst);
	bl = screen->battleLayout(1024, 600);
	screen->tapBattle(bl, mf, bl.commands[1].x + 2, bl.commands[1].y + 2);
	t.assert(flow->modeof(mf) == Flow->ABILITY, "tap magic enters abilities");
	b = draw9->new(1024, 600);
	screen->drawFlow(b, bl, mf);
	t.assert(len draw9->bytes(b) > 0, "ability overlay draws");
	screen->tapBattle(bl, mf, bl.overlayrows[0].x + 2, bl.overlayrows[0].y + 2);
	t.assert(flow->modeof(mf) == Flow->TARGET, "ability enters target");
	mp0 := mst.units[0].c.magic;
	screen->tapBattle(bl, mf, bl.enemy.x + 20, bl.enemy.y + 20);
	t.assert(mst.units[0].c.magic < mp0, "magic cost from screen flow");

	# Making a party: four places, and a card for every calling.
	checkCreate(t, screen->createLayout(1024, 600), 1024, 600);
	checkCreate(t, screen->createLayout(800, 500), 800, 500);
	cl := screen->createLayout(1024, 600);
	b = draw9->new(1024, 600);
	screen->drawCreate(b, cl, cat, array[] of {0, 0, 2, 4}, array[] of {"Bram", "Ily", "Maud", "Sable"}, 0);
	t.assert(drew(draw9->bytes(b), "BEGIN") && drew(draw9->bytes(b), "HEALER") &&
		drew(draw9->bytes(b), "MIND"), "every calling has a card");
	ca := screen->tapCreate(cl, cl.cards[1].x + 2, cl.cards[1].y + 2);
	t.assert(ca != nil && ca.kind == C_CARD && ca.index == 1, "a card can be tapped");
	ca = screen->tapCreate(cl, cl.slots[3].x + 2, cl.slots[3].y + 2);
	t.assert(ca != nil && ca.kind == C_SLOT && ca.index == 3, "a place can be tapped");
	ca = screen->tapCreate(cl, cl.name[2].x + 2, cl.name[2].y + 2);
	t.assert(ca != nil && ca.kind == C_NAME && ca.index == 2, "name tap kind");
	ca = screen->tapCreate(cl, cl.start.x + 2, cl.start.y + 2);
	t.assert(ca != nil && ca.kind == C_START, "start tap");
	t.assert(screen->tapCreate(cl, 0, 0) == nil, "create miss");
	warden := data->findcalling(cat, "warden");
	t.assert(warden != nil, "warden calling");
	if(warden != nil)
		t.assertseq(screen->callingkit(warden), "iron-sword scale-coat pot-helm riveted-mitts hobnail-boots salve",
			"calling kit text");

	# Confirmation overlay.
	cf := screen->confirmLayout(1024, 600);
	t.assert(cf != nil, "confirm layout");
	if(cf != nil){
		t.asserteq(inrect(cf.header, 1024, 600), 1, "confirm header");
		t.asserteq(inrect(cf.body, 1024, 600), 1, "confirm body");
		t.asserteq(inrect(cf.yes, 1024, 600), 1, "confirm yes");
		t.asserteq(inrect(cf.no, 1024, 600), 1, "confirm no");
		t.asserteq(overlap(cf.yes, cf.no), 0, "confirm buttons separate");
		b = draw9->new(1024, 600);
		screen->drawConfirm(b, cf, "Save the current run?");
		t.assert(len draw9->bytes(b) > 0, "confirm draws");
		t.asserteq(screen->tapConfirm(cf, cf.yes.x+2, cf.yes.y+2), 1,
			"confirm yes tap");
		t.asserteq(screen->tapConfirm(cf, cf.no.x+2, cf.no.y+2), 0,
			"confirm no tap");
		t.asserteq(screen->tapConfirm(cf, 0, 0), -1, "confirm miss");
	}

	# Level-up layout, draw and hit test.
	checkLevel(t, 1024, 600);
	checkLevel(t, 600, 1024);
	checkLevel(t, 800, 500);
	ll := screen->levelLayout(1024, 600);
	party[0].c.points = 2;
	b = draw9->new(1024, 600);
	screen->drawLevel(b, ll, cat, party[0].c);
	t.assert(len draw9->bytes(b) > 0, "level draws");
	la := screen->tapLevel(ll, ll.plus[2].x+2, ll.plus[2].y+2);
	t.assert(la != nil && la.kind == L_PLUS && la.index == 2, "level plus hit");
	la = screen->tapLevel(ll, ll.done.x+2, ll.done.y+2);
	t.assert(la != nil && la.kind == L_DONE, "level done hit");
	t.assert(screen->tapLevel(ll, 0, 0) == nil, "level miss");

	# Town layout and hit tests.
	twn := screen->townLayout(1024, 600, 6);
	t.assert(twn != nil, "town layout");
	if(twn != nil){
		t.asserteq(inrect(twn.header, 1024, 600), 1, "town header");
		t.asserteq(inrect(twn.art, 1024, 600), 1, "town art");
		t.asserteq(inrect(twn.stock, 1024, 600), 1, "town stock");
		t.asserteq(inrect(twn.detail, 1024, 600), 1, "town detail");
		t.asserteq(inrect(twn.buy, 1024, 600), 1, "town buy");
		b = draw9->new(1024, 600);
		stock := array[1] of ref Rules->Item;
		stock[0] = data->finditem(cat, "salve");
		screen->drawTown(b, twn, stock, nil, ("salve", 2) :: nil, 40, 0, 0, 0,
			"choose", "smith", "Hedda", "Which one?");
		t.assert(len draw9->bytes(b) > 0, "town draws");
		b = draw9->new(1024, 600);
		screen->drawTown(b, twn, stock, nil, ("salve", 2) :: nil, 40, 0, 0, 1,
			"sell", "smith", "Hedda", "Which one?");
		t.assert(len draw9->bytes(b) > 0, "town draws its sell list");
		# The rows are the list given, not the whole catalog.
		first: ref Rules->Item;
		for(il := cat.items; il != nil && first == nil; il = tl il)
			if((hd il).price > 0 && !(hd il).generated && (hd il).id != "salve" && (hd il).id != "ash-tonic")
				first = hd il;
		two := array[2] of ref Rules->Item;
		two[0] = stock[0];
		two[1] = data->finditem(cat, "ash-tonic");
		b = draw9->new(1024, 600);
		# A sold-out row says so; one with stock says how much is left.
		lefts := array[] of {0, 3};
		b = draw9->new(1024, 600);
		screen->drawTown(b, twn, two, lefts, nil, 40, 0, 0, 0, "", "smith", "Hedda", "Which one?");
		t.assert(drew(draw9->bytes(b), "SOLD OUT  x0"), "a sold-out row says so");
		t.assert(drew(draw9->bytes(b), "3 LEFT  x0"), "a row with stock says how many are left");
		b = draw9->new(1024, 600);
		screen->drawTown(b, twn, two, nil, nil, 40, 0, 0, 0, "", "smith", "Hedda", "Which one?");
		by := draw9->bytes(b);
		t.assert(drew(by, two[0].name) && two[1] != nil && drew(by, two[1].name),
			"a shop's rows show the items it sells, one a row");
		t.assert(first != nil && !drew(by, first.name),
			"a shop does not show the catalog's other wares");
		ta := screen->tapTown(twn, 6, 0, twn.rows[1].x+2, twn.rows[1].y+2);
		t.assert(ta != nil && ta.kind == T_SELECT && ta.index == 1,
			"town select");
		ta = screen->tapTown(twn, 6, 0, twn.buy.x+2, twn.buy.y+2);
		t.assert(ta != nil && ta.kind == T_BUY, "town buy hit");
		ta = screen->tapTown(twn, 6, 0, twn.sell.x+2, twn.sell.y+2);
		t.assert(ta != nil && ta.kind == T_SELL, "town sell hit");
		for(bx := 0; bx < 1024; bx += 4){
			ta = screen->tapTown(twn, 6, 0, bx, twn.buy.y+2);
			if(ta != nil && ta.kind != T_BUY && ta.kind != T_SELL &&
				ta.kind != T_LEAVE)
				t.assert(0, "a shop has only buy, sell and leave");
		}
		ta = screen->tapTown(twn, 6, 0, twn.retire.x+2, twn.retire.y+2);
		t.assert(ta != nil && ta.kind == T_LEAVE, "town leave hit");
	}

	# Over a room's picture: the wares at the left, the keeper left in view.
	widths := array[] of { 1024, 1200, 1400 };
	for(wi := 0; wi < len widths; wi++){
		rw := widths[wi];
		rl := screen->roomLayout(rw, 600, 25);
		t.asserteq(rl.room, 1, "a layout over a room");
		t.asserteq(inrect(rl.stock, rw, 600) & inrect(rl.art, rw, 600) &
			inrect(rl.detail, rw, 600) & inrect(rl.retire, rw, 600), 1, "a room's windows are on the screen");
		t.assert(rl.stock.x + rl.stock.w <= rw * 55 / 100, "the wares leave the keeper in view");
		t.assert(rl.stock.y + rl.stock.h <= rl.art.y && rl.art.y + rl.art.h <= rl.buy.y,
			"a room's windows do not cover each other");
		t.assert(rl.art.y >= 600 * 60 / 100, "what the keeper says is along the foot");
		il2 := screen->roomLayout(rw, 600, -1);
		t.asserteq(len il2.rows, 0, "the inn has no shelf");
		ia := screen->tapTown(il2, 0, 0, il2.buy.x+2, il2.buy.y+2);
		t.assert(ia != nil && ia.kind == T_BUY, "the inn's bed can be taken");
		ia = screen->tapTown(il2, 0, 0, il2.retire.x+2, il2.retire.y+2);
		t.assert(ia != nil && ia.kind == T_LEAVE, "or left");
		b = draw9->new(rw, 600);
		screen->drawTown(b, il2, nil, nil, nil, 40, 0, 0, 0, "", "inn", "Isolde", "Staying?");
		iby := draw9->bytes(b);
		t.assert(drew(iby, "STAY THE NIGHT") && drew(iby, "Isolde") && drew(iby, "THE INN"), "the inn asks");
	}

	# A long shelf has pages, and every ware is on one of them.
	many := array[25] of ref Rules->Item;
	mi := 0;
	for(ml := cat.items; ml != nil && mi < len many; ml = tl ml)
		many[mi++] = hd ml;
	tl12 := screen->townLayout(1024, 600, len many);
	sel := 0;
	seen := 0;
	for(pg := 0; pg < 3; pg++){
		b = draw9->new(1024, 600);
		screen->drawTown(b, tl12, many, nil, nil, 40, sel, 0, 0, "", "smith", "Hedda", "Which one?");
		pby := draw9->bytes(b);
		for(k := sel; k < sel + Screen->TOWNROWS-1 && k < len many; k++){
			r := tl12.rows[k - sel];
			ka := screen->tapTown(tl12, len many, sel, r.x+2, r.y+2);
			if(drew(pby, many[k].name) && ka != nil && ka.index == k)
				seen++;
		}
		mr := tl12.rows[Screen->TOWNROWS-1];
		na := screen->tapTown(tl12, len many, sel, mr.x+2, mr.y+2);
		t.assert(na != nil && na.kind == T_SELECT, "MORE turns the page");
		if(na != nil)
			sel = na.index;
	}
	t.asserteq(seen, len many, "every ware of a long shelf can be seen and chosen");
	t.asserteq(sel, 0, "the last page's MORE goes back to the first");
	b = draw9->new(1024, 600);
	screen->drawTown(b, tl12, array[1] of { * => data->finditem(cat, "shod-boots") },
		nil, nil, 40, 0, 0, 0, "", "smith", "Hedda", "Which one?");
	t.assert(drew(draw9->bytes(b), "boots   DEFENCE 2   PHYSICAL +2") &&
		drew(draw9->bytes(b), "NEEDS  physical 36"), "a shop says what a thing worn gives");

	# End-of-run screen.
	el := screen->endLayout(1024, 600, 4, 1);
	t.assert(el != nil, "end layout");
	if(el != nil){
		t.asserteq(inrect(el.header, 1024, 600), 1, "end header");
		t.asserteq(inrect(el.title, 1024, 600), 1, "end title");
		t.asserteq(inrect(el.body, 1024, 600), 1, "end body");
		t.asserteq(inrect(el.prompt, 1024, 600), 1, "end prompt");
		b = draw9->new(1024, 600);
		screen->drawEnd(b, el, "THE VAULT IS SILENT",
			"Bram" :: "gold 40" :: nil, "TITLE" :: nil);
		t.assert(len draw9->bytes(b) > 0, "end draws");
		t.asserteq(screen->tapEnd(el, el.prompt.x+2,
			el.prompt.y+2), 1, "end prompt hit");
		two := screen->endLayout(1024, 600, 4, 2);
		b = draw9->new(1024, 600);
		screen->drawEnd(b, two, "GAME OVER", "Bram" :: nil,
			"CONTINUE" :: "TITLE" :: nil);
		t.assert(drew(draw9->bytes(b), "CONTINUE") &&
			drew(draw9->bytes(b), "TITLE"), "game over offers the last save and the title");
		t.assert(screen->tapEnd(two, two.prompt.x+2, two.prompt.y+2) == 1 &&
			screen->tapEnd(two, two.other.x+2, two.other.y+2) == 2 &&
			two.other.x >= two.prompt.x + two.prompt.w &&
			inrect(two.other, 1024, 600), "and its two buttons are told apart");
	}

	finish(t);
}

checkBag(t: ref T, l: ref BagLayout, w, h, n: int)
{
	t.assert(l != nil, "bag layout");
	if(l == nil)
		return;
	t.asserteq(l.w, w, "bag width");
	t.asserteq(l.h, h, "bag height");
	t.asserteq(inrect(l.header, w, h), 1, "bag header");
	t.asserteq(inrect(l.entries, w, h), 1, "bag entries");
	t.asserteq(inrect(l.detail, w, h), 1, "bag detail");
	t.asserteq(inrect(l.use, w, h), 1, "bag use button");
	t.asserteq(len l.rows, n, "bag rows");
	for(i := 0; i < n; i++)
		t.asserteq(inrect(l.rows[i], w, h), 1, "bag row inside");
	t.asserteq(len l.members, 4, "bag has 4 member tabs");
	for(i = 0; i < 4; i++)
		t.asserteq(inrect(l.members[i], w, h), 1, "bag member tab inside");
	t.asserteq(len l.equip, 8, "bag has 8 equipment slots");
	for(i = 0; i < 8; i++)
		t.asserteq(inrect(l.equip[i], w, h), 1, "equipment slot inside");
	t.asserteq(l.equip[4].x, l.equip[1].x, "boots centered under armor");
}

checkLog(t: ref T, l: ref LogLayout, w, h, n: int)
{
	t.assert(l != nil, "log layout");
	if(l == nil)
		return;
	t.asserteq(l.w, w, "log width");
	t.asserteq(l.h, h, "log height");
	t.asserteq(inrect(l.header, w, h), 1, "log header");
	t.asserteq(inrect(l.body, w, h), 1, "log body");
	t.asserteq(len l.rows, n, "log rows");
	for(i := 0; i < n; i++)
		t.asserteq(inrect(l.rows[i], w, h), 1, "log row inside");
}

hascolor(b: array of byte, c0, c1, c2, c3: int): int
{
	for(i := 0; i + 4 <= len b; i++)
		if(int b[i] == c0 && int b[i+1] == c1 &&
			int b[i+2] == c2 && int b[i+3] == c3)
			return 1;
	return 0;
}

checkBattle(t: ref T, l: ref screen->BattleLayout, w, h: int)
{
	t.assert(l != nil, "battle layout");
	if(l == nil)
		return;
	t.asserteq(l.w, w, "battle width");
	t.asserteq(l.h, h, "battle height");
	t.asserteq(inrect(l.header, w, h), 1, "battle header");
	t.asserteq(inrect(l.enemy, w, h), 1, "enemy area");
	t.asserteq(inrect(l.log, w, h), 1, "log strip");
	t.asserteq(inrect(l.party, w, h), 1, "party area");
	t.asserteq(inrect(l.command, w, h), 1, "command area");
	t.asserteq(len l.commands, 6, "six commands");
	for(i := 0; i < 6; i++){
		t.asserteq(inrect(l.commands[i], w, h), 1, "command inside");
		if(i > 0)
			t.asserteq(overlap(l.commands[i-1], l.commands[i]), 0,
				"commands separate");
	}
	t.asserteq(inrect(l.overlay, w, h), 1, "overlay inside");
	t.asserteq(len l.overlayrows, 8, "overlay rows");
}

checkParty(t: ref T, w, h, n: int)
{
	l := screen->partyLayout(w, h, n);
	t.assert(l != nil, "party layout");
	if(l == nil)
		return;
	t.asserteq(l.w, w, "layout width");
	t.asserteq(l.h, h, "layout height");
	t.asserteq(inrect(l.header, w, h), 1, "header");
	t.asserteq(inrect(l.body, w, h), 1, "body");
	t.asserteq(inrect(l.tabs, w, h), 1, "tabs");
	t.asserteq(len l.tab, n, "tab count");
	for(i := 0; i < n; i++){
		t.asserteq(inrect(l.tab[i], w, h), 1, "tab inside");
		if(i > 0)
			t.asserteq(overlap(l.tab[i-1], l.tab[i]), 0, "tabs separate");
	}
	for(i = 0; i < 5; i++)
{
		t.asserteq(inrect(l.stats[i], w, h), 1, "stat row");
		t.asserteq(overlap(l.stats[i], l.hpbar), 0, "stats and bars separate");
		t.asserteq(inrect(l.plus[i], w, h), 1, "stat plus");
	}
	t.asserteq(inrect(l.hpbar, w, h), 1, "hp bar");
	t.asserteq(inrect(l.mpbar, w, h), 1, "mp bar");
	t.asserteq(inrect(l.ppbar, w, h), 1, "pp bar");
	t.asserteq(inrect(l.abilities, w, h), 1, "abilities panel");
	t.asserteq(overlap(l.hpbar, l.mpbar), 0, "hp/mp separate");
	t.asserteq(overlap(l.mpbar, l.ppbar), 0, "mp/pp separate");
}

checkCreate(t: ref T, l: ref CreateLayout, w, h: int)
{
	t.assert(l != nil, "create layout");
	if(l == nil)
		return;
	t.asserteq(inrect(l.header, w, h), 1, "create header");
	t.asserteq(len l.cards, 5, "create cards");
	t.asserteq(len l.slots, 4, "create places");
	for(i := 0; i < len l.slots; i++){
		t.asserteq(inrect(l.slots[i], w, h), 1, "place inside");
		t.asserteq(inrect(l.name[i], w, h), 1, "name inside");
		t.asserteq(overlap(l.slots[i], l.name[i]), 0, "place/name separate");
	}
	for(i = 0; i < len l.cards; i++){
		t.asserteq(inrect(l.cards[i], w, h), 1, "card inside");
		t.asserteq(overlap(l.cards[i], l.start), 0, "card/start separate");
		for(k := 0; k < len l.slots; k++)
			t.asserteq(overlap(l.cards[i], l.name[k]), 0, "card/name separate");
		if(i > 0)
			t.asserteq(overlap(l.cards[i-1], l.cards[i]), 0, "cards separate");
	}
	t.asserteq(inrect(l.start, w, h), 1, "start inside");
}

checkLevel(t: ref T, w, h: int)
{
	l := screen->levelLayout(w, h);
	t.assert(l != nil, "level layout");
	if(l == nil)
		return;
	t.asserteq(inrect(l.header, w, h), 1, "level header");
	t.asserteq(inrect(l.body, w, h), 1, "level body");
	for(i := 0; i < 5; i++){
		t.asserteq(inrect(l.rows[i], w, h), 1, "level row");
		t.asserteq(inrect(l.plus[i], w, h), 1, "level plus");
	}
	t.asserteq(inrect(l.done, w, h), 1, "level done");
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
	raise "fail:screen tests failed";
}

# Whether the batch draws text s (its glyphs as 16-bit little-endian
# indices after a length).
drew(by: array of byte, s: string): int
{
	n := len s;
	if(n == 0)
		return 1;
	k := 2 * n;
	for(i := 2; i + k <= len by; i++){
		if(int by[i-2] != (n & 255) || int by[i-1] != (n >> 8))
			continue;
		ok := 1;
		for(j := 0; j < n && ok; j++)
			if(int by[i + 2*j] != (s[j] & 255) || int by[i + 2*j + 1] != (s[j] >> 8))
				ok = 0;
		if(ok)
			return 1;
	}
	return 0;
}
