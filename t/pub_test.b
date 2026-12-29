implement PubTest;

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "game.m";
	game: Game;
	data: Data;
	rules: Rules;
	explore: Explore;
	save: Save;

include "history.m";
	history: History;

include "pub.m";
	pub: Pub;

PubTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;

has(s, w: string): int
{
	for(i := 0; i + len w <= len s; i++)
		if(s[i:i + len w] == w)
			return 1;
	return 0;
}

pre(s, w: string): int
{
	return len s >= len w && s[0:len w] == w;
}

count(m: string, c: int): int
{
	n := 0;
	for(i := 0; i < len m; i++)
		if(m[i] == c)
			n++;
	return n;
}

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	data = load Data Data->PATH;
	rules = load Rules Rules->PATH;
	explore = load Explore Explore->PATH;
	save = load Save Save->PATH;
	game = load Game Game->PATH;
	history = load History History->PATH;
	pub = load Pub Pub->PATH;
	if(testing == nil || data == nil || rules == nil || explore == nil || save == nil ||
		game == nil || history == nil || pub == nil){
		sys->fprint(stderr, "pub_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("pub");
	(cat, err) := data->loaddir("/data");
	t.assert(err == nil, "the data loads");
	if(err == nil){
		people(t);
		news(t, cat);
		tables(t, cat);
		drinks(t, cat);
		caches(t, cat);
		deeds(t);
		quarters(t, cat);
	}
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:pub tests failed";
}

people(t: ref T)
{
	seen: list of string;
	same := 1;
	for(day := 0; day < 40; day++){
		l := pub->present(big 77, day);
		n := len l;
		if(n != 3 && n != 4)
			same = 0;
		for(; l != nil; l = tl l){
			new := 1;
			for(s := seen; s != nil; s = tl s)
				if(hd s == hd l)
					new = 0;
			if(new)
				seen = hd l :: seen;
		}
	}
	t.assert(same, "three or four regulars are in on any day");
	t.asserteq(len seen, 5, "and all five of them on some day");
	for(l := seen; l != nil; l = tl l){
		t.assert(pub->name(hd l) != pub->name("") && pub->name(hd l) != "a stranger", "each has a name: " + hd l);
		t.assert(pub->greet(hd l, nil, 0) != "" && pub->spent(hd l) != "", "and something to say");
	}
}

news(t: ref T, cat: ref Data->Catalog)
{
	kinds := array[4] of { * => 0 };
	a := pub->world(cat, big 5, 3);
	b := pub->world(cat, big 5, 3);
	same := len a == len b;
	for(; a != nil && b != nil; (a, b) = (tl a, tl b))
		if((hd a).seed != (hd b).seed || (hd a).who != (hd b).who)
			same = 0;
	t.assert(same, "the news of a day is the same however often it is asked");
	good := 1;
	for(day := 0; day < 60; day++)
		for(l := pub->world(cat, big 5, day); l != nil; l = tl l){
			d := hd l;
			kinds[d.kind]++;
			if(d.who == "" || d.foe == "" || d.depth < 1 || d.depth > 8 || d.left > d.size || d.seed <= 0 ||
				(d.kind == Pub->FELL && d.left != 0) || (d.kind == Pub->FLED && (d.left < 1 || d.left >= d.size)) ||
				pub->prize(cat, d.seed, d.depth) == nil)
				good = 0;
		}
	t.assert(good, "every party in the news has a leader, a foe, a floor and a prize");
	t.assert(kinds[0] > 0 && kinds[1] > 0 && kinds[2] > 0 && kinds[3] > 0, "some win, some fall, some flee, some hide gold");
}

newgame(t: ref T, cat: ref Data->Catalog, seed: big): ref Game->State
{
	(g, e) := game->newrun(cat, seed);
	t.assert(g != nil && e == nil, "new run");
	return g;
}

tables(t: ref T, cat: ref Data->Catalog)
{
	ids := array[] of { "hunter", "delver", "gambler", "singer", "clerk" };
	g := newgame(t, cat, big 77);
	ch := history->generate(cat, g.run.seed);
	free := 0;
	lies := truths := 0;
	twice := 0;
	good := 1;
	for(day := 0; day < 30; day++){
		g.run.sold = nil;
		for(i := 0; i < len ids; i++){
			g.run.gold = 1000;
			first := pub->sit(cat, ch, g.run, ids[i], nil, day);
			if(first != nil)
				free++;
			if(g.run.gold != 1000 || pub->sit(cat, ch, g.run, ids[i], nil, day) != nil)
				good = 0;
			for(k := 0; k < Pub->ASKS; k++){
				had := g.run.gold;
				(tale, e) := pub->treat(cat, ch, g.run, ids[i], nil, day);
				if(tale == nil){
					if(e != "" || g.run.gold != had)
						good = 0;
					continue;
				}
				if(tale.text == "" || has(tale.text, "{") || g.run.gold != had - pub->round(pub->levelof(g.run)))
					good = 0;
				if(ids[i] == "gambler"){
					if(tale.truth)
						truths++;
					else
						lies++;
				}else if(!tale.truth)
					good = 0;
			}
			had := g.run.gold;
			(over, nil) := pub->treat(cat, ch, g.run, ids[i], nil, day);
			if(over != nil || g.run.gold != had)
				good = 0;
		}
	}
	for(l := g.run.rumors; l != nil; l = tl l)
		for(m := tl l; m != nil; m = tl m)
			if((hd m).topic == (hd l).topic)
				twice++;
	t.assert(good, "a round is paid for only when it buys a tale, and only two a visit");
	t.assert(free > 20 && free < 90, "now and then one is overheard for nothing: " + string free);
	t.asserteq(twice, 0, "nothing is told twice");
	t.assert(lies > 0 && truths > 0, "only the gambler lies, and not always");
	g.run.gold = 0;
	g.run.sold = nil;
	(nil, e) := pub->treat(cat, ch, g.run, "hunter", nil, 99);
	t.assertseq(e, "NOT ENOUGH GOLD", "no gold, no round");
	mine := ref Pub->Deed(Pub->FELL, 9, "Oson", 4, 0, 2, "Grout rat", 1, 0) :: nil;
	(tale, nil) := (pub->tale(cat, ch, "singer", mine, nil, big 1, 0, 0), 0);
	t.assert(tale != nil && has(tale.text, "your whole party died"), "the singer has heard what became of the party");
}

drinks(t: ref T, cat: ref Data->Catalog)
{
	g := newgame(t, cat, big 78);
	n := 0;
	for(l := cat.items; l != nil; l = tl l){
		it := hd l;
		(mp, pp, after) := rules->pour(it.use);
		if(mp + pp == 0)
			continue;
		n++;
		t.assertseq(game->shoptrade(cat, it.id), "pub", it.name + " is sold at the public house");
		t.assert(!game->stocks(g, "camp", it) && !game->stocks(g, "relief", it), "and nowhere else");
		t.assert(game->shelfsize(g, "pub", it.id) > 0, "which has some in");
		for(; after != nil; after = tl after)
			t.assert(data->findeffect(cat, hd after) != nil, "what it does to them is a real effect: " + hd after);
	}
	t.asserteq(n, 5, "five drinks");

	c := g.run.party[0].c;
	c.magic = 0;
	c.psycho = 0;
	agi := rules->effective_stat(c, Rules->AGI);
	g.run.bag = ("dead-mans-rum", 2) :: g.run.bag;
	t.assert(game->use(g, 0, "dead-mans-rum") == nil, "rum is drunk from the bag");
	t.assert(c.magic == min(30, rules->charmaxmagic(c)) && c.psycho == min(30, rules->charmaxpsycho(c)), "and gives back magic and psycho");
	t.assert(rules->effective_stat(c, Rules->AGI) < agi, "and slows the drinker");
	(r, e) := save->decode(save->encode(g.run));
	t.assert(e == nil && r != nil && rules->effective_stat(r.party[0].c, Rules->AGI) < agi, "a saved game does not sober them up");
	c.hp = 0;
	t.assert(game->use(g, 0, "dead-mans-rum") != nil, "nothing is poured into the fallen");
	c.hp = 1;
	g.run.gold = 100;
	game->rest(g);
	t.asserteq(rules->effective_stat(c, Rules->AGI), agi, "a night's sleep does");
}

inbag(l: list of (string, int), id: string): int
{
	for(; l != nil; l = tl l)
		if((hd l).t0 == id)
			return 1;
	return 0;
}

min(a, b: int): int
{
	if(a < b)
		return a;
	return b;
}

# A true tale and a lie of the first floor: both have their place, and
# only one has anything in it.
caches(t: ref T, cat: ref Data->Catalog)
{
	g := newgame(t, cat, big 79);
	game->entertown(g);
	game->expedition(g);
	g.run.rumors = ref Save->Rumor("pub-gambler", "cache:1:4242", "x", 0, 0) ::
		ref Save->Rumor("pub-delver", "cache:1:777", "y", 0, 1) :: nil;
	e := game->descend(g);
	t.assert(e == nil, "the first floor is entered");
	if(e != nil)
		return;
	m := g.walk.f.map;
	t.asserteq(count(m, 'b'), 2, "each tale has its place on the floor");
	w := g.walk.f.width;
	truths := lies := 0;
	gold := g.run.gold;
	flat := 0;
	for(i := 0; i < len m; i++){
		if(m[i] == '\n')
			continue;
		if(m[i] == 'b'){
			(truth, it) := game->cachefound(g, flat);
			if(truth == 1){
				truths++;
				t.assert(it != nil && inbag(g.run.bag, it.id), "the true one's prize is in the bag");
			}else if(truth == 0)
				lies++;
			(truth, nil) = game->cachefound(g, flat);
			t.asserteq(truth, -1, "and is not found twice");
		}
		flat++;
	}
	t.assert(truths == 1 && lies == 1, "one true, one not");
	t.assert(g.run.gold > gold, "and some gold with it");
	t.assert(w > 0, "a floor");
	dir := "/tmp/pubsave";
	sys->create(dir, Sys->OREAD, Sys->DMDIR | 8r755);
	t.assert(game->save(g, dir) == nil, "saved");
	(g2, nil) := game->loadrun(cat, dir);
	t.assert(g2 != nil && g2.walk.f.map == m, "the same dungeon keeps the places where they were");
	game->entertown(g);
	game->expedition(g);
	game->descend(g);
	t.asserteq(count(g.walk.f.map, 'b'), 0, "and the next has neither");
}

deeds(t: ref T)
{
	dir := "/tmp/pubdeeds";
	sys->create(dir, Sys->OREAD, Sys->DMDIR | 8r755);
	sys->remove(dir + "/deeds");
	t.assert(pub->loaddeeds(dir) == nil, "no deeds yet");
	for(i := 1; i <= Pub->KEEP + 3; i++)
		t.assert(pub->adddeed(dir, ref Pub->Deed(Pub->SLEW, i, "Oson \"the Tall\"", 4, 3, 2, "The Ash Warden", 1, i)) == nil, "written");
	l := pub->loaddeeds(dir);
	t.asserteq(len l, Pub->KEEP, "only so many are kept");
	t.assert(l != nil && (hd l).seed == Pub->KEEP + 3 && (hd l).who == "Oson \"the Tall\"" && (hd l).foe == "The Ash Warden" &&
		(hd l).left == 3 && (hd l).ours, "the latest first, and whole");
	sys->remove(dir + "/deeds");
}

quarters(t: ref T, cat: ref Data->Catalog)
{
	good := 1;
	words := 1;
	orders: list of string;
	for(s := 1; s <= 60; s++){
		ch := history->generate(cat, big s * big 7919);
		all := "";
		for(n := 0; n < History->QUARTERS; n++){
			(style, why) := history->quarter(ch, n);
			if(style == "" || has(all, style + " "))
				good = 0;
			if(len why < 40 || has(why, "{") || has(why, "  the ") || has(why, " 0"))
				words = 0;
			all += style + " ";
		}
		if(!has(all, "stone "))
			good = 0;
		new := 1;
		for(l := orders; l != nil; l = tl l)
			if(hd l == all)
				new = 0;
		if(new)
			orders = all :: orders;
	}
	t.assert(good, "every quarter of a town is built its own way, and the square of stone");
	t.assert(words, "and its history says why");
	t.assert(len orders >= 6, "another history builds another town: " + string len orders);
	(none, nil) := history->quarter(history->generate(cat, big 1), History->QUARTERS);
	t.assertseq(none, "", "a town has no more quarters than that");
}
