implement FolkTest;

# Those who go about the town (folk), walked for hours over many towns: on
# the streets, one to a cell, never on the party, and with somewhere to go.

include "sys.m";
	sys: Sys;

include "draw.m";

include "testing.m";
	testing: Testing;
	T: import testing;

include "game.m";
	game: Game;
	data: Data;

include "history.m";
	history: History;

include "pub.m";

include "lore.m";
	lore: Lore;

include "folk.m";
	folk: Folk;

FolkTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

abs(n: int): int
{
	if(n < 0)
		return -n;
	return n;
}

rowsof(m: string): array of string
{
	(nil, l) := sys->tokenize(m, "\n");
	a := array[len l] of string;
	for(i := 0; l != nil; l = tl l)
		a[i++] = hd l;
	return a;
}

street(cat: ref Data->Catalog, seed: big, px, py: int): ref Folk->Street
{
	(m, nil, nil, pl) := game->towngen(seed);
	who := lore->people(cat, history->generate(cat, seed), seed);
	spots: list of (string, int, int);
	shut: list of (int, int);
	for(; pl != nil; pl = tl pl){
		p := hd pl;
		spots = (p.name, (p.x + p.x2) / 2, (p.y + p.y2) / 2) :: spots;
		if(game->isperson(p))
			shut = (p.x, p.y) :: shut;
	}
	looks := array[Lore->PEOPLE] of int;
	stops := array[Lore->PEOPLE] of list of string;
	for(i := 0; i < len looks; i++)
		(looks[i], stops[i]) = (who[i].look, who[i].stops);
	return folk->start(rowsof(m), spots, shut, looks, stops, seed, px, py);
}

wrong(st: ref Folk->Street, px, py: int): string
{
	for(i := 0; i < len st.who; i++){
		w := st.who[i];
		if(w == nil)
			return "someone has no place";
		case st.rows[w.y][w.x] {
		'.' or 'S' or 'W' or 'A' or 'R' or 'I' =>
			;
		* =>
			return "someone stands in " + st.rows[w.y][w.x:w.x+1];
		}
		if(w.stay > 0 && st.rows[w.y][w.x] != '.')
			return "someone stops in a doorway";
		if(w.x == px && w.y == py)
			return "someone is where the party is";
		for(l := st.shut; l != nil; l = tl l)
			if((hd l).t0 == w.x && (hd l).t1 == w.y)
				return "someone is where another stands all day";
		for(j := 0; j < i; j++)
			if(st.who[j].x == w.x && st.who[j].y == w.y)
				return "two in one place";
	}
	return "";
}

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	testing = load Testing Testing->PATH;
	data = load Data Data->PATH;
	game = load Game Game->PATH;
	history = load History History->PATH;
	lore = load Lore Lore->PATH;
	folk = load Folk Folk->PATH;
	if(testing == nil || data == nil || game == nil || history == nil || lore == nil || folk == nil){
		sys->fprint(sys->fildes(2), "folk_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("folk");
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: " + err);
		finish(t);
		return;
	}
	bad := "";
	fewest := 1000;
	for(s := 1; s <= 40 && bad == ""; s++){
		seed := big s * big 104729 + big 7;
		(m, w, h, pl) := game->towngen(seed);
		rows := rowsof(m);
		# The party stands on the stair a while, then goes off to a
		# corner: at either, they go about their errands.
		px, py: int;
		for(; pl != nil; pl = tl pl)
			if((hd pl).name == "stair")
				(px, py) = ((hd pl).x, (hd pl).y);
		st := street(cat, seed, px, py);
		bad = wrong(st, px, py);
		errands := array[len st.who] of { * => 0 };
		for(b := 0; b < 400 && bad == ""; b++){
			was := array[len st.who] of (int, int, string);
			for(i := 0; i < len st.who; i++)
				was[i] = (st.who[i].x, st.who[i].y, st.who[i].bound);
			ch := folk->beat(st, px, py);
			bad = wrong(st, px, py);
			any := 0;
			for(i = 0; i < len st.who; i++){
				v := st.who[i];
				(ox, oy, obound) := was[i];
				d := abs(v.x - ox) + abs(v.y - oy);
				if(d > 1)
					bad = "someone leaps";
				if(d > 0)
					any = 1;
				if(d != (v.dir != 'o'))
					bad = "someone is seen to walk who does not";
				if(d > 0 && abs(ox - px) + abs(oy - py) <= 1)
					bad = "someone walks off from the party";
				if(v.bound != obound)
					errands[i]++;
			}
			if(any && !ch)
				bad = "someone moved and it was not said";
			if(b == 200)
				for(y := h - 2; y > 0; y--)
					for(x := w - 2; x > 0; x--)
						if(rows[y][x] == '.'){
							free := 1;
							for(i = 0; i < len st.who; i++)
								if(st.who[i].x == x && st.who[i].y == y)
									free = 0;
							if(free)
								(px, py) = (x, y);
						}
		}
		for(i := 0; i < len errands; i++)
			if(errands[i] < fewest)
				fewest = errands[i];
		if(bad != "")
			bad += " (seed " + string seed + ")\n" + m;
	}
	t.assertseq(bad, "", "they keep to the streets, one to a place");
	t.assert(fewest >= 8, "each of them goes from one errand to another: " + string fewest);

	# The party walks up to one, and into them.
	st := street(cat, big 77, 0, 0);
	(DX, DY) := (array[] of { 0, 1, 0, -1 }, array[] of { -1, 0, 1, 0 });
	v := st.who[0];
	px := py := -1;
	for(k := 0; k < 4; k++){
		(x, y) := (v.x + DX[k], v.y + DY[k]);
		if(st.rows[y][x] == '.' && folk->near(st, x, y, 0, 0) >= 0){
			free := 1;
			for(i := 1; i < len st.who; i++)
				if(st.who[i].x == x && st.who[i].y == y)
					free = 0;
			for(l := st.shut; l != nil; l = tl l)
				if((hd l).t0 == x && (hd l).t1 == y)
					free = 0;
			if(free)
				(px, py) = (x, y);
		}
	}
	t.assert(px >= 0, "there is room beside someone");
	(vx, vy) := (v.x, v.y);
	for(i := 0; i < 30; i++)
		folk->beat(st, px, py);
	t.assert(v.x == vx && v.y == vy, "one the party stands by stays to be talked to");
	t.asserteq(folk->near(st, px, py, vx - px, vy - py), 0, "and is the one it faces");
	t.asserteq(folk->giveway(st, vx, vy, px, py), 0, "the party walks into them");
	t.assert(v.x == px && v.y == py, "and they change places");
	t.asserteq(folk->giveway(st, vx, vy, px, py), -1, "once");
	t.asserteq(folk->near(st, 0, 0, 0, 0), -1, "no one is near a corner of the wall");
	(n, nil) := sys->tokenize(folk->lines(st), "\n");
	t.asserteq(n, Lore->PEOPLE, "a line for each of them");
	astray(t);
	passenger(t);
	finish(t);
}

# Somebody lost below: round and round one part of the floor.
astray(t: ref T)
{
	rows := array[] of {
		"####################",
		"#........#.........#",
		"#.######.#.#######.#",
		"#.#....#...#.....#.#",
		"#.#.##.#####.###.#.#",
		"#...##.......###...#",
		"####################",
	};
	near := far := through := walls := still := 0;
	does := array[128] of { * => 0 };
	for(seed := 1; seed <= 40; seed++){
		st := folk->lost(rows, nil, 6, big seed, 1, 1);
		if(st == nil){
			t.error("a floor with room has nobody");
			return;
		}
		w := st.who[0];
		(x0, y0) := (w.x, w.y);
		if(abs(w.x - 1) + abs(w.y - 1) < 3)
			near++;
		steps := 0;
		for(i := 0; i < 300; i++){
			(x, y) := (w.x, w.y);
			folk->beat(st, 1, 1);
			if(abs(w.x - 1) + abs(w.y - 1) <= 1){
				steps += 5;	# come upon the party
				break;
			}
			if(rows[w.y][w.x] != '.' || abs(x - w.x) + abs(y - w.y) > 1)
				through++;
			if(x != w.x || y != w.y)
				steps++;
			if(abs(w.x - x0) + abs(w.y - y0) > 12)
				far++;
			does[w.dir]++;
			if(w.dir == 'h'){
				(dx, dy) := (0, 0);
				case w.face {
				'n' =>	dy = -1;
				's' =>	dy = 1;
				'e' =>	dx = 1;
				'w' =>	dx = -1;
				}
				if(rows[w.y + dy][w.x + dx] != '#')
					walls++;
			}
		}
		if(steps < 5)
			still++;
	}
	t.asserteq(near, 0, "whoever is lost is not met at the foot of the stair");
	t.asserteq(through, 0, "they go by the floor, a cell at a time");
	t.asserteq(far, 0, "and keep to one part of it");
	t.asserteq(walls, 0, "a wall is felt along where there is one");
	t.asserteq(still, 0, "nobody only stands");
	t.assert(does['k'] > 0 && does['h'] > 0 && does['c'] > 0 && does['i'] > 0, "they look about, feel the wall, crouch and sit");
	t.assert(folk->lost(array[] of { "###", "#.#", "###" }, nil, 6, big 1, 1, 1) == nil, "there is nobody where there is no room");

	st := folk->lost(rows, nil, 6, big 3, 1, 1);
	w := st.who[0];
	w.face = 'n';
	t.assert(folk->behind(w, w.x, w.y + 1), "behind them is not seen");
	t.assert(!folk->behind(w, w.x, w.y - 1), "before them is");
	folk->meet(w, w.x, w.y + 1, 1);
	t.assert(w.dir == 'j' && w.face == 's', "they jump, and turn to the party");
	folk->meet(w, w.x, w.y + 1, 0);
	t.asserteq(w.dir, 'o', "or only turn");
}

# The dark passenger, on the wall: it goes off twice, and then it does not.
passenger(t: ref T)
{
	rows := array[] of {
		"####################",
		"#........#.........#",
		"#.######.#.#######.#",
		"#.#....#...#.....#.#",
		"#.#.##.#####.###.#.#",
		"#...##.......###...#",
		"####################",
	};
	dx := array[] of { 0, 1, 0, -1 };
	dy := array[] of { -1, 0, 1, 0 };
	early := offwall := close := never := 0;
	for(seed := 1; seed <= 30; seed++){
		h := folk->haunt(rows, nil, big seed, 1, 1);
		if(h == nil){
			t.error("a floor with walls has nothing on them");
			return;
		}
		if(abs(h.x - 1) + abs(h.y - 1) < 4)
			close++;
		came := went := 0;
		(x, y) := (1, 1);
		way := 1;
		for(i := 0; i < 600 && !came; i++){
			# about the floor, by the left hand
			for(k := 0; k < 4; k++){
				d := (way + 3 + k) % 4;
				if(rows[y + dy[d]][x + dx[d]] == '.'){
					way = d;
					break;
				}
			}
			(x, y) = (x + dx[way], y + dy[way]);
			case folk->stalk(h, rows, nil, big seed, x, y, way) {
			Folk->WENT =>
				went++;
				if(abs(h.x - x) + abs(h.y - y) < 2)
					close++;
			Folk->COMES =>
				came = 1;
				if(h.slips < Folk->SLIPS)
					early++;
			}
			if(rows[h.y][h.x] != '.' || rows[h.y - dy[h.dir]][h.x - dx[h.dir]] != '#')
				offwall++;
		}
		if(!came || went < Folk->SLIPS)
			never++;
	}
	t.asserteq(offwall, 0, "the passenger is always on a wall over open floor");
	t.asserteq(close, 0, "it is never put down beside the party");
	t.asserteq(early, 0, "it goes off along the wall twice before it stays");
	t.asserteq(never, 0, "it finds a party that walks on");
	hall := array[] of { "#########", "#.......#", "#.......#", "#.......#", "#.......#", "#########" };
	h := ref Folk->Haunt(4, 1, 2, 0, 0);
	folk->stalk(h, hall, nil, big 1, 4, 3, 2);
	t.asserteq(h.near, 0, "it does not go from a party that looks the other way");
	folk->stalk(h, hall, nil, big 1, 4, 3, 0);
	t.asserteq(h.near, 1, "it goes when it is seen");
	h = ref Folk->Haunt(4, 1, 2, 0, Folk->SLIPS);
	t.asserteq(folk->stalk(h, hall, nil, big 1, 5, 1, 0), Folk->STAYED, "it does not come at a party beside it");
	t.asserteq(folk->stalk(h, hall, nil, big 1, 4, 3, 2), Folk->COMES, "it comes at a party straight before it");
	h = ref Folk->Haunt(7, 3, 2, 0, Folk->SLIPS);
	t.assertseq(folk->shade(h), "place shade:2:1 7 2 7 2\n", "the scene has its wall, its side and that it stays");
	t.asserteq(folk->stalk(h, array[] of { "###", "#.#", "###" }, nil, big 1, 1, 1, 0), Folk->STAYED, "what cannot be reached does nothing");
	t.assert(folk->haunt(array[] of { "###", "#.#", "###" }, nil, big 1, 1, 1) == nil, "a cell has no wall for it");
}

finish(t: ref T)
{
	if(testing->done(t)){
		testing->summary(1, 0, 0);
		return;
	}
	testing->summary(1, 1, 0);
	raise "fail:folk tests failed";
}
