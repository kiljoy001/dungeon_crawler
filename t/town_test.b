implement TownTest;

# The town each run's seed lays out (game->towngen), checked over many
# seeds: whole, the same for the same seed, different between seeds, its
# doors where a party can use them, and its places where they belong.

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "game.m";
	game: Game;
	data: Data;
	explore: Explore;
	TownPlace: import game;

TownTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
cat: ref Data->Catalog;

SEEDS: con 200;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	data = load Data Data->PATH;
	explore = load Explore Explore->PATH;
	game = load Game Game->PATH;
	if(testing == nil || data == nil || explore == nil || game == nil){
		sys->fprint(stderr, "town_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("town");
	(c, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}
	cat = c;

	maps: list of string;
	widths := 0;
	lastw := -1;
	bad := 0;
	for(s := 1; s <= SEEDS && bad < 5; s++){
		seed := big s * big 7919 + big 13;
		(m, w, h, pl) := game->towngen(seed);
		# another seed's town between, so the second is made again, not remembered
		game->towngen(seed + big 1);
		(m2, nil, nil, nil) := game->towngen(seed);
		why := checkone(m, w, h, pl);
		if(why == "" && m2 != m)
			why = "not the same twice";
		if(why != ""){
			t.assert(0, "town for seed " + string seed + ": " + why + "\n" + m);
			bad++;
		}
		if(!member(m, maps))
			maps = m :: maps;
		if(w != lastw){
			widths++;
			lastw = w;
		}
	}
	t.assert(bad == 0, "every town is whole, its doors usable and its places where they belong");
	t.assert(len maps >= SEEDS * 9 / 10, "towns differ from seed to seed: " + string len maps);
	t.assert(widths > 1, "towns differ in size");

	# A run walks its own town: entering puts the party on its stair,
	# and talk finds the town's people where the town put them.
	(g, ge) := game->newrun(cat, big 77);
	t.assert(g != nil && ge == nil, "new run");
	if(g != nil && game->entertown(g) == nil){
		(m, w, nil, nil) := game->towngen(g.run.seed);
		t.assertseq(join(g.walk.rows), m, "the run's town is its seed's town");
		t.asserteq(g.walk.f.width, w, "and as wide");
		t.asserteq(int g.walk.rows[g.walk.y][g.walk.x], 'E', "the party comes into town on the stair");
		# No one is walked through, from any side or backward.
		for(pl := game->townplaces(g.run.seed); pl != nil; pl = tl pl){
			p := hd pl;
			if(p.name != "npc town")
				continue;
			for(f := 0; f < 4; f++){
				(dx, dy) := explore->deltas(f);
				g.walk.x = p.x - dx;
				g.walk.y = p.y - dy;
				g.walk.facing = f;
				st := game->movefwd(g);
				t.assert(st.kind == Explore->BLOCKED && st.item == "person" &&
					g.walk.x == p.x - dx && g.walk.y == p.y - dy, "no one walks through the keeper");
				g.walk.facing = (f + 2) % 4;
				t.assert(game->moveback(g).item == "person", "nor backs through them");
				g.walk.facing = (f + 3) % 4;
				t.assert(game->strafe(g, 1).item == "person", "nor sidesteps through them");
			}
		}
	}
	finish(t);
}

# Why the town is wrong, or "".
checkone(m: string, w, h: int, pl: list of ref TownPlace): string
{
	(nr, rl) := sys->tokenize(m, "\n");
	if(nr != h)
		return "rows";
	rows := array[h] of string;
	for(y := 0; y < h; y++){
		rows[y] = hd rl;
		rl = tl rl;
		if(len rows[y] != w)
			return "row width";
	}
	if(w < 19 || w > 25 || h < 17 || h > 21)
		return "size " + string w + "x" + string h;
	tw := ref Data->Town("town", "Town", m, "", w, h, 10, 10, 0, 100, 5, 80, 40, 1);
	e := data->checktown(tw);
	if(e != nil)
		return "the catalog's checker: " + e;
	# its wall whole all round
	for(x := 0; x < w; x++)
		if(rows[0][x] != '#' || rows[h-1][x] != '#')
			return "the north or south wall has a hole";
	for(y = 0; y < h; y++)
		if(rows[y][0] != '#' || rows[y][w-1] != '#')
			return "the east or west wall has a hole";
	# one of each door, each with a wall to walk into
	for(dl := "SWARGIEK"; dl != ""; dl = dl[1:]){
		n := 0;
		for(y = 0; y < h; y++)
			for(x = 0; x < w; x++)
				if(rows[y][x] == dl[0]){
					n++;
					if(dl[0] != 'E' && dl[0] != 'K' && !wallby(rows, w, h, x, y))
						return "door " + dl[0:1] + " has no wall to walk into";
				}
		if(n != 1)
			return string n + " of " + dl[0:1];
	}
	if(!together(rows, w, h))
		return "the town comes apart";
	# and does not where its people, who are walked around, stand
	crowd := array[h] of string;
	for(y = 0; y < h; y++)
		crowd[y] = rows[y][0:];
	for(cl := pl; cl != nil; cl = tl cl)
		if(len (hd cl).name >= 4 && (hd cl).name[0:4] == "npc ")
			crowd[(hd cl).y][(hd cl).x] = '#';
	if(!together(crowd, w, h))
		return "its people shut a street";
	# its board beside the street from the stair, by the square's middle
	for(y = 0; y < h; y++)
		for(x = 0; x < w; x++)
			if(rows[y][x] == 'K')
				for(ql := pl; ql != nil; ql = tl ql){
					q := hd ql;
					if(q.name == "square" && (x < q.x - 2 || x > q.x2 + 2 || y < q.y - 2 || y > q.y2 + 2))
						return "the board is not in the square, or by it";
				}
	# its places
	need := array[] of { "npc town-gate", "npc town-shop", "npc town", "npc town-inn",
		"gate", "stair", "square", "hatch", "well", "barn", "lowstreet", "pub" };
	for(i := 0; i < len need; i++){
		n := 0;
		for(l := pl; l != nil; l = tl l)
			if((hd l).name == need[i])
				n++;
		if(n == 0)
			return "no " + need[i];
		if(need[i] == "npc town-gate" && n != 2)
			return "guards " + string n;
	}
	for(l := pl; l != nil; l = tl l){
		p := hd l;
		if(p.x < 0 || p.y < 0 || p.x2 >= w || p.y2 >= h || p.x2 < p.x || p.y2 < p.y)
			return p.name + " off the map";
		c := rows[p.y][p.x];
		if(len p.name > 4 && p.name[0:4] == "npc " && c != '.')
			return p.name + " stands on " + rows[p.y][p.x:p.x+1];
		if(len p.name > 4 && p.name[0:4] == "npc ")
			for(l3 := tl l; l3 != nil; l3 = tl l3)
				if((hd l3).name[0:4] == "npc " && (hd l3).x == p.x && (hd l3).y == p.y)
					return p.name + " and " + (hd l3).name + " stand on one cell";
		case p.name {
		"gate" =>	if(c != 'G') return "gate place";
		"stair" =>	if(c != 'E') return "stair place";
		"well" =>	if(c != 'O') return "well place";
		"hatch" =>
			if(c != '.')
				return "hatch on " + rows[p.y][p.x:p.x+1];
			for(l2 := pl; l2 != nil; l2 = tl l2)
				if((hd l2).name[0:1] == "n" && (hd l2).x == p.x && (hd l2).y == p.y)
					return (hd l2).name + " stands on the hatch";
		"barn" =>
			if(p.x < 1 || p.y < 1 || p.x2 > w - 2 || p.y2 > h - 2)
				return "the barn is in the town wall";
			for(y = p.y; y <= p.y2; y++)
				for(x = p.x; x <= p.x2; x++)
					if(rows[y][x] != '#')
						return "the barn is not houses";
		"square" =>
			for(y = p.y; y <= p.y2; y++)
				for(x = p.x; x <= p.x2; x++)
					if(rows[y][x] == '#')
						return "a house in the square";
		}
	}
	return "";
}

wallby(rows: array of string, w, h, x, y: int): int
{
	return (y > 0 && rows[y-1][x] == '#') || (y < h - 1 && rows[y+1][x] == '#') ||
		(x > 0 && rows[y][x-1] == '#') || (x < w - 1 && rows[y][x+1] == '#');
}

# Whether a party reaches every cell it can stand on from the stair.
together(rows: array of string, w, h: int): int
{
	seen := array[w * h] of { * => 0 };
	open := 0;
	start := -1;
	for(y := 0; y < h; y++)
		for(x := 0; x < w; x++)
			if(rows[y][x] != '#' && rows[y][x] != 'O' && rows[y][x] != 'K'){
				open++;
				if(rows[y][x] == 'E')
					start = y * w + x;
			}
	if(start < 0)
		return 0;
	st := start :: nil;
	seen[start] = 1;
	n := 0;
	while(st != nil){
		k := hd st;
		st = tl st;
		n++;
		(cx, cy) := (k % w, k / w);
		for(d := 0; d < 4; d++){
			(nx, ny) := (cx, cy);
			case d {
			0 => ny--;
			1 => nx++;
			2 => ny++;
			* => nx--;
			}
			if(nx < 0 || ny < 0 || nx >= w || ny >= h || seen[ny * w + nx])
				continue;
			if(rows[ny][nx] == '#' || rows[ny][nx] == 'O' || rows[ny][nx] == 'K')
				continue;
			seen[ny * w + nx] = 1;
			st = (ny * w + nx) :: st;
		}
	}
	return n == open;
}

join(rows: array of string): string
{
	s := "";
	for(i := 0; i < len rows; i++){
		if(i > 0)
			s += "\n";
		s += rows[i];
	}
	return s;
}

member(s: string, l: list of string): int
{
	for(; l != nil; l = tl l)
		if(hd l == s)
			return 1;
	return 0;
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:town tests failed";
}
