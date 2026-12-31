implement Game;

include "sys.m";
	sys: Sys;

include "game.m";

include "loot.m";
include "rumor.m";

include "trail.m";

include "history.m";

include "pub.m";

savemod: Save;
datamod: Data;
exploremod: Explore;
rngmod: Rng;
rulesmod: Rules;
battlemod: Battle;
flowmod: Flow;
trailmod: Trail;
lootmod: Loot;
rumormod: Rumor;
pubmod: Pub;

TRAILW: con 21;
TRAILH: con 15;

inits()
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	if(savemod == nil)
		savemod = load Save Save->PATH;
	if(datamod == nil)
		datamod = load Data Data->PATH;
	if(exploremod == nil)
		exploremod = load Explore Explore->PATH;
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
	if(rulesmod == nil)
		rulesmod = load Rules Rules->PATH;
	if(battlemod == nil)
		battlemod = load Battle Battle->PATH;
	if(flowmod == nil)
		flowmod = load Flow Flow->PATH;
	if(trailmod == nil)
		trailmod = load Trail Trail->PATH;
	if(lootmod == nil)
		lootmod = load Loot Loot->PATH;
	if(rumormod == nil)
		rumormod = load Rumor Rumor->PATH;
	if(pubmod == nil)
		pubmod = load Pub Pub->PATH;
}

# Parse dynamic floor id "<biome>" or "<biome>:<subfloor>"
parsefloorid(id: string): (string, int)
{
	for(i := 0; i < len id; i++){
		if(id[i] == ':'){
			sub := int id[i+1:];
			if(sub < 1)
				sub = 1;
			return (id[0:i], sub);
		}
	}
	return (id, 1);
}

makefloorid(base: string, sub: int): string
{
	if(sub <= 1)
		return base;
	return base + ":" + string sub;
}

# Randomized number of sub-floors per biome (2..4 when trailseed != 0, 1 in static tests).
# Automatically scales total dungeon depth whenever new biomes are added to floors.tab!
biomecount(trailseed, bdepth: int): int
{
	if(trailseed == 0 || bdepth <= 0)
		return 1;
	r := rngmod->new(big (trailseed ^ (bdepth * 16r27D4EB2D) ^ 16r5A17));
	return 2 + rngmod->range(r, 3);	# 2, 3, or 4 sub-floors per biome
}

absdepth(cat: ref Data->Catalog, trailseed, bdepth, sub: int): int
{
	if(trailseed == 0 || cat == nil)
		return bdepth;
	total := 0;
	for(d := 1; d < bdepth; d++){
		if(datamod->floorbydepth(cat, d) != nil)
			total += biomecount(trailseed, d);
	}
	return total + sub;
}

partylevel(party: array of ref Save->Member): int
{
	if(party == nil || len party == 0)
		return 1;
	sum := 0;
	cnt := 0;
	for(i := 0; i < len party; i++){
		m := party[i];
		if(m != nil && m.c != nil){
			lv := m.c.level;
			if(lv < 1)
				lv = 1;
			sum += lv;
			cnt++;
		}
	}
	if(cnt == 0)
		return 1;
	avg := (sum + cnt - 1) / cnt;
	if(avg < 1)
		avg = 1;
	return avg;
}

# The town, made from the run's seed (towngen): a walled town of streets
# between blocks of houses, a square where the streets meet in the middle,
# the gate in the north wall and the stair down on the south street, on
# one line through the square.  The shops and the inn open on the square,
# the board and the well stand in it, and where each of the town's people
# and its troubles belong is given with it (TownPlace).
TOWNMINW: con 19;
TOWNMINH: con 17;

# The last town made, by its seed: every scene in town asks for its places,
# and making the town again on every step is most of a step's work.
townmade := 0;
townmadeseed: big;
townmadetown: (string, int, int, list of ref TownPlace);

towngen(seed: big): (string, int, int, list of ref TownPlace)
{
	if(townmade && townmadeseed == seed)
		return townmadetown;
	townmadetown = maketown(seed);
	townmadeseed = seed;
	townmade = 1;
	return townmadetown;
}

maketown(seed: big): (string, int, int, list of ref TownPlace)
{
	inits();
	x, y, i, d, c: int;
	gl: list of (int, int);
	rng := rngmod->new(seed * big 2654435761 + big 977);
	w := TOWNMINW + 2 * rngmod->range(rng, 4);
	h := TOWNMINH + 2 * rngmod->range(rng, 3);
	g := array[h] of array of byte;
	for(y = 0; y < h; y++){
		g[y] = array[w] of byte;
		for(x = 0; x < w; x++)
			g[y][x] = byte '#';
	}

	# The town's line, gate to stair, a cross street through the square,
	# and the low street along the south wall.
	gx := w / 2 + rngmod->range(rng, 3) - 1;
	cy := h / 2 + rngmod->range(rng, 3) - 1;
	for(y = 1; y < h - 1; y++)
		g[y][gx] = byte '.';
	for(x = 1; x < w - 1; x++){
		g[cy][x] = byte '.';
		g[h-2][x] = byte '.';
	}
	# The square, about the crossing.
	sw := 3 + rngmod->range(rng, 2);
	sh := 2 + rngmod->range(rng, 2);
	sx0 := gx - sw;
	sx1 := gx + sw;
	sy0 := cy - sh;
	sy1 := cy + sh;
	if(sy0 < 4)
		sy0 = 4;
	if(sy1 > h - 5)
		sy1 = h - 5;
	for(y = sy0; y <= sy1; y++)
		for(x = sx0; x <= sx1; x++)
			g[y][x] = byte '.';
	# A yard inside the gate.
	for(y = 1; y <= 2; y++)
		for(x = gx - 1; x <= gx + 1; x++)
			g[y][x] = byte '.';

	# Each quarter of the town, split into blocks of houses by lanes.
	townsplit(g, rng, 1, 1, gx - 1, cy - 1, 0, w, h);
	townsplit(g, rng, gx + 1, 1, w - 2, cy - 1, 0, w, h);
	townsplit(g, rng, 1, cy + 1, gx - 1, h - 3, 0, w, h);
	townsplit(g, rng, gx + 1, cy + 1, w - 2, h - 3, 0, w, h);

	places: list of ref TownPlace;
	g[1][gx] = byte 'G';
	for(d = -1; d <= 1; d += 2)
		places = ref TownPlace("npc town-gate", gx + d, 2, gx + d, 2) :: places;
	places = ref TownPlace("gate", gx, 1, gx, 1) :: places;
	g[h-2][gx] = byte 'E';
	places = ref TownPlace("stair", gx, h - 2, gx, h - 2) :: places;
	places = ref TownPlace("lowstreet", 1, h - 2, w - 2, h - 2) :: places;
	places = ref TownPlace("square", sx0, sy0, sx1, sy1) :: places;
	# The old stair, sealed, in the square, off the line and the cross.
	scx := gx + 2;
	scy := cy - 1;
	if(scy < sy0)
		scy = sy0;
	places = ref TownPlace("hatch", scx, scy, scx, scy) :: places;

	# The shops, the inn and the board: doors on the square's edge, each
	# against a house, spread apart.
	doors := array[] of { 'S', 'W', 'A', 'R', 'K' };
	who := array[] of { "npc town-shop", "", "", "npc town-inn", "" };
	got: list of (int, int);
	for(d = 0; d < len doors; d++){
		bx := -1;
		by := -1;
		best := -1000;
		for(y = 3; y < h - 2; y++)
			for(x = 1; x < w - 1; x++){
				if(g[y][x] != byte '.' || x == gx || (x == scx && y == scy))
					continue;
				if(!townhouse(g, w, h, x, y))
					continue;
				near := townnear(x, y, sx0, sy0, sx1, sy1);
				if(near > 2)
					continue;
				far := 1000;
				for(gl = got; gl != nil; gl = tl gl){
					(ox, oy) := hd gl;
					dd := townabs(ox - x) + townabs(oy - y);
					if(dd < far)
						far = dd;
				}
				if(far < 3)
					continue;
				if(far > 8)
					far = 8;
				score := far * 4 - near * 8 + rngmod->range(rng, 5);
				if(score > best){
					bx = x;
					by = y;
					best = score;
				}
			}
		if(bx < 0)
			continue;
		# The board stands free by the street through the square, where
		# whoever comes up from the stair walks past it, and never where
		# it would shut a street or a door.
		if(doors[d] == 'K')
			(bx, by) = boardplace(g, w, h, gx, cy, sx0, sy0, sx1, sy1, bx, by, places, got);
		g[by][bx] = byte doors[d];
		got = (bx, by) :: got;
		if(who[d] != ""){
			(nx, ny) := townbeside(g, w, h, bx, by, scx, scy, places);
			if(nx < 0)
				continue;	# no room by the door to stand out of the way
			places = ref TownPlace(who[d], nx, ny, nx, ny) :: places;
		}
	}

	# The well, in a corner of the square no door opens beside.
	wx := -1;
	wy := -1;
	for(c = 0; c < 8 && wx < 0; c++){
		x = sx0 + 1 + (c >> 2);
		if(c & 1)
			x = sx1 - 1 - (c >> 2);
		y = sy0 + 1;
		if(c & 2)
			y = sy1 - 1;
		if(g[y][x] != byte '.' || x == gx || y == cy || (x == scx && y == scy))
			continue;
		clear := 1;
		for(gl = got; gl != nil; gl = tl gl){
			(ox, oy) := hd gl;
			if(townabs(ox - x) + townabs(oy - y) < 2)
				clear = 0;
		}
		if(!clear)
			continue;
		g[y][x] = byte 'O';
		if(towntogether(g, w, h)){
			wx = x;
			wy = y;
		}else
			g[y][x] = byte '.';
	}
	if(wx >= 0)
		places = ref TownPlace("well", wx, wy, wx, wy) :: places;

	# The keeper stands in the square by the old stair.
	kx := scx;
	ky := scy;
	kbest := 1000;
	for(y = sy0; y <= sy1; y++)
		for(x = sx0; x <= sx1; x++){
			if(g[y][x] != byte '.' || (x == scx && y == scy) || x == gx || towntaken(places, x, y) ||
				!townroom(g, w, h, x, y, places))
				continue;
			dd := townabs(x - scx) + townabs(y - scy);
			if(dd < kbest){
				kbest = dd;
				kx = x;
				ky = y;
			}
		}
	places = ref TownPlace("npc town", kx, ky, kx, ky) :: places;

	# The tithe barn: two by two of houses on a street, away from the
	# square, toward the gate.
	b0x := -1;
	b0y := -1;
	bbest := -1000;
	for(y = 2; y + 1 < h - 2; y++)
		for(x = 2; x + 1 < w - 2; x++){
			if(g[y][x] != byte '#' || g[y][x+1] != byte '#' || g[y+1][x] != byte '#' || g[y+1][x+1] != byte '#')
				continue;
			seen := 0;
			for(i = 0; i < 2; i++){
				if(g[y-1][x+i] != byte '#' || g[y+2][x+i] != byte '#')
					seen = 1;
				if(g[y+i][x-1] != byte '#' || g[y+i][x+2] != byte '#')
					seen = 1;
			}
			near := townnear(x, y, sx0, sy0, sx1, sy1);
			if(!seen || near < 3)
				continue;
			score := near - y * 2 + rngmod->range(rng, 4);
			if(score > bbest){
				b0x = x;
				b0y = y;
				bbest = score;
			}
		}
	if(b0x >= 0)
		places = ref TownPlace("barn", b0x, b0y, b0x + 1, b0y + 1) :: places;

	# The public house, off the square where the drinkers wake nobody.  It
	# has dice of its own, so the towns of runs begun before it was there
	# are otherwise as they were.
	pr := rngmod->new(seed * big 40503 + big 71);
	px := -1;
	py := -1;
	pbest := -1000;
	for(y = 2; y < h - 1; y++)
		for(x = 1; x < w - 1; x++){
			if(g[y][x] != byte '.' || x == gx || y == cy || towntaken(places, x, y) ||
				!townhouse(g, w, h, x, y) || townbarn(b0x, b0y, x, y))
				continue;
			near := townnear(x, y, sx0, sy0, sx1, sy1);
			score := rngmod->range(pr, 4) - 3 * townabs(near - 2);
			for(gl = got; gl != nil; gl = tl gl){
				(ox, oy) := hd gl;
				if(townabs(ox - x) + townabs(oy - y) < 3)
					score -= 20;
			}
			if(score > pbest){
				pbest = score;
				px = x;
				py = y;
			}
		}
	if(px >= 0){
		g[py][px] = byte 'I';
		places = ref TownPlace("pub", px, py, px, py) :: places;
	}

	m := "";
	for(y = 0; y < h; y++){
		if(y > 0)
			m += "\n";
		m += string g[y];
	}
	return (m, w, h, places);
}

# Split a quarter of the town, x0..x1 by y0..y1, into blocks of houses:
# a lane across it where it is big enough, and each side split again;
# a block left whole may have a doorway's recess in its front.
townsplit(g: array of array of byte, rng: ref Rng->State, x0, y0, x1, y1, depth, w, h: int)
{
	bw := x1 - x0 + 1;
	bh := y1 - y0 + 1;
	if(bw < 1 || bh < 1)
		return;
	small := bw <= 5 && bh <= 4;
	if(small || (depth >= 2 && rngmod->range(rng, 3) == 0)){
		townrecess(g, rng, x0, y0, x1, y1, w, h);
		return;
	}
	vertical := 0;
	if(bw >= 7 && (bw * 3 >= bh * 4 || bh < 6))
		vertical = 1;
	else if(bh < 6){
		townrecess(g, rng, x0, y0, x1, y1, w, h);
		return;
	}
	if(vertical){
		sx := x0 + 2 + rngmod->range(rng, bw - 4);
		for(y := y0; y <= y1; y++)
			g[y][sx] = byte '.';
		townsplit(g, rng, x0, y0, sx - 1, y1, depth + 1, w, h);
		townsplit(g, rng, sx + 1, y0, x1, y1, depth + 1, w, h);
	}else{
		sy := y0 + 2 + rngmod->range(rng, bh - 4);
		for(x := x0; x <= x1; x++)
			g[sy][x] = byte '.';
		townsplit(g, rng, x0, y0, x1, sy - 1, depth + 1, w, h);
		townsplit(g, rng, x0, sy + 1, x1, y1, depth + 1, w, h);
	}
}

# A recess in one front of a block, on a side that faces a street.
townrecess(g: array of array of byte, rng: ref Rng->State, x0, y0, x1, y1, w, h: int)
{
	if(x1 - x0 < 2 || y1 - y0 < 2 || rngmod->range(rng, 2) != 0)
		return;
	for(tries := 0; tries < 4; tries++){
		x := x0 + 1 + rngmod->range(rng, x1 - x0 - 1);
		y := y0 + 1 + rngmod->range(rng, y1 - y0 - 1);
		case rngmod->range(rng, 4) {
		0 =>	(x, y) = (x, y0);
			if(y0 - 1 < 1 || g[y0-1][x] == byte '#') continue;
		1 =>	(x, y) = (x, y1);
			if(y1 + 1 > h - 2 || g[y1+1][x] == byte '#') continue;
		2 =>	(x, y) = (x0, y);
			if(x0 - 1 < 1 || g[y][x0-1] == byte '#') continue;
		* =>	(x, y) = (x1, y);
			if(x1 + 1 > w - 2 || g[y][x1+1] == byte '#') continue;
		}
		if(g[y][x] == byte '#'){
			g[y][x] = byte '.';
			return;
		}
	}
}

# Whether the cell is against the tithe barn at bx, by.
townbarn(bx, by, x, y: int): int
{
	return bx >= 0 && x >= bx - 1 && x <= bx + 2 && y >= by - 1 && y <= by + 2;
}

townabs(n: int): int
{
	if(n < 0)
		return -n;
	return n;
}

# Whether every open cell of the town is reached from every other.
towntogether(g: array of array of byte, w, h: int): int
{
	seen := array[w * h] of { * => 0 };
	start := -1;
	open := 0;
	for(y := 0; y < h; y++)
		for(x := 0; x < w; x++)
			if(townopen(g[y][x])){
				open++;
				if(start < 0)
					start = y * w + x;
			}
	if(start < 0)
		return 1;
	stack := start :: nil;
	seen[start] = 1;
	n := 0;
	while(stack != nil){
		c := hd stack;
		stack = tl stack;
		n++;
		x := c % w;
		y = c / w;
		for(d := 0; d < 4; d++){
			nx := x;
			ny := y;
			case d {
			0 => ny--;
			1 => nx++;
			2 => ny++;
			* => nx--;
			}
			if(nx < 0 || ny < 0 || nx >= w || ny >= h)
				continue;
			k := ny * w + nx;
			if(!seen[k] && townopen(g[ny][nx])){
				seen[k] = 1;
				stack = k :: stack;
			}
		}
	}
	return n == open;
}

# The place nearest the crossing and beside the street at gx: in the square,
# or by it where the square is too small to stand a board in.
boardplace(g: array of array of byte, w, h, gx, cy, sx0, sy0, sx1, sy1, bx, by: int,
	places: list of ref TownPlace, got: list of (int, int)): (int, int)
{
	best := 1000;
	for(y := 2; y < h - 2; y++)
		for(x := 1; x < w - 1; x++){
			if(g[y][x] != byte '.' || x == gx || y == cy || towntaken(places, x, y))
				continue;
			off := 4 * townabs(x - gx) + townabs(y - cy) + 40 * townnear(x, y, sx0, sy0, sx1, sy1);
			for(l := got; l != nil; l = tl l){
				(ox, oy) := hd l;
				if(townabs(ox - x) + townabs(oy - y) < 2)
					off = 1000;
			}
			if(off >= best)
				continue;
			g[y][x] = byte 'K';
			if(towntogether(g, w, h)){
				best = off;
				bx = x;
				by = y;
			}
			g[y][x] = byte '.';
		}
	return (bx, by);
}

townopen(c: byte): int
{
	return c != byte '#' && c != byte 'O' && c != byte 'K';
}

# Whether the open cell has a house beside it: a wall that is not the
# town's own outer wall.
townhouse(g: array of array of byte, w, h, x, y: int): int
{
	for(d := 0; d < 4; d++){
		nx := x;
		ny := y;
		case d {
		0 => ny--;
		1 => nx++;
		2 => ny++;
		* => nx--;
		}
		if(nx <= 0 || ny <= 0 || nx >= w - 1 || ny >= h - 1)
			continue;
		if(g[ny][nx] == byte '#')
			return 1;
	}
	return 0;
}

# How many cells the cell is from the square: 0 inside it.
townnear(x, y, x0, y0, x1, y1: int): int
{
	dx := 0;
	if(x < x0)
		dx = x0 - x;
	else if(x > x1)
		dx = x - x1;
	dy := 0;
	if(y < y0)
		dy = y0 - y;
	else if(y > y1)
		dy = y - y1;
	return dx + dy;
}

# Whether one of the town's people already stands at x, y.
towntaken(pl: list of ref TownPlace, x, y: int): int
{
	for(; pl != nil; pl = tl pl)
		if((hd pl).name[0:1] == "n" && (hd pl).x == x && (hd pl).y == y)
			return 1;
	return 0;
}

# An open cell beside a door, for its keeper to stand on: not the one at
# ax, ay, nor where another of the town's people stands.
townbeside(g: array of array of byte, w, h, x, y, ax, ay: int, pl: list of ref TownPlace): (int, int)
{
	for(d := 0; d < 4; d++){
		nx := x;
		ny := y;
		case d {
		0 => nx++;
		1 => nx--;
		2 => ny++;
		* => ny--;
		}
		if(nx > 0 && ny > 0 && nx < w - 1 && ny < h - 1 && g[ny][nx] == byte '.' &&
			(nx != ax || ny != ay) && !towntaken(pl, nx, ny) &&
			townroom(g, w, h, nx, ny, pl))
			return (nx, ny);
	}
	return (-1, -1);
}

# Whether the town's streets still all meet with someone standing at x, y as
# well as those already placed: people are walked around, not through.
townroom(g: array of array of byte, w, h, x, y: int, pl: list of ref TownPlace): int
{
	was: list of (int, int, byte);
	pl = ref TownPlace("npc ", x, y, x, y) :: pl;
	for(l := pl; l != nil; l = tl l){
		p := hd l;
		if(!isperson(p))
			continue;
		was = (p.x, p.y, g[p.y][p.x]) :: was;
		g[p.y][p.x] = byte 'O';
	}
	ok := towntogether(g, w, h);
	for(; was != nil; was = tl was){
		(wx, wy, c) := hd was;
		g[wy][wx] = c;
	}
	return ok;
}

# The town's places (towngen) for the run's seed.
townplaces(seed: big): list of ref TownPlace
{
	(nil, nil, nil, pl) := towngen(seed);
	return pl;
}

# Procedural dungeon generator:
# rooms + winding corridors + loops +
# traps ('^') + shrine ('A') + fountains ('F') + chests + ambush + waystone + stairs/boss.
# A floor with levels has its halls and ladders put in by levelstack.
nethackmap(w, h, depth, hasFixed, hasBoss, levels, seed: int): string
{
	r := rngmod->new(big seed);
	grid := array[h] of array of byte;
	for(y := 0; y < h; y++){
		grid[y] = array[w] of byte;
		for(x := 0; x < w; x++)
			grid[y][x] = byte '#';
	}

	# Daggerfall-style block assembly: the floor is a lattice
	# of blocks, and most blocks hold one room fitted inside
	# them.  Deeper floors get more blocks, so the sprawl
	# grows with depth instead of being drawn by hand.
	cols := (w - 2) / 6;
	rowsn := (h - 2) / 5;
	if(cols < 1)
		cols = 1;
	if(rowsn < 1)
		rowsn = 1;
	# Stretch the pitch so the lattice fills the floor and
	# no band of dead rock is left at the far edge.
	pitchx := (w - 2) / cols;
	pitchy := (h - 2) / rowsn;
	maxrooms := cols * rowsn;
	if(maxrooms < 3)
		maxrooms = 3;
	if(maxrooms > 20)
		maxrooms = 20;
	rx := array[maxrooms] of int;
	ry := array[maxrooms] of int;
	rw := array[maxrooms] of int;
	rh := array[maxrooms] of int;
	rcx := array[maxrooms] of int;
	rcy := array[maxrooms] of int;
	nrooms := 0;

	for(by := 0; by < rowsn && nrooms < maxrooms; by++)
		for(bx := 0; bx < cols && nrooms < maxrooms; bx++){
			# One block in six stays solid rock, so the
			# lattice reads as a place, not a grid.
			if(nrooms > 0 && rngmod->range(r, 6) == 0)
				continue;
			ww := 4 + rngmod->range(r, 2);	# 4..5 wide
			hh := 3 + rngmod->range(r, 2);	# 3..4 tall
			x0 := 1 + bx * pitchx + rngmod->range(r, pitchx - ww);
			y0 := 1 + by * pitchy + rngmod->range(r, pitchy - hh);
			for(yy := y0; yy < y0 + hh; yy++)
				for(xx := x0; xx < x0 + ww; xx++)
					grid[yy][xx] = byte '.';
			if(ww >= 5 && hh >= 4)
				grid[y0 + 1][x0 + 1] = byte '#';
			rx[nrooms] = x0;
			ry[nrooms] = y0;
			rw[nrooms] = ww;
			rh[nrooms] = hh;
			rcx[nrooms] = x0 + ww / 2;
			rcy[nrooms] = y0 + hh / 2;
			nrooms++;
		}

	# Guarantee at least 3 rooms even on unusual seeds
	if(nrooms < 3){
		for(yy := 1; yy < h - 1; yy++)
			for(xx := 1; xx < w - 1; xx++)
				if(yy == 1 || yy == h - 2 || xx == 1 || xx == w - 2 || yy == h / 2)
					grid[yy][xx] = byte '.';
		rx[0] = 1; ry[0] = 1; rw[0] = 3; rh[0] = 3; rcx[0] = 2; rcy[0] = 1;
		rx[1] = w/2; ry[1] = h/2; rw[1] = 3; rh[1] = 3; rcx[1] = w/2; rcy[1] = h/2;
		rx[2] = w-4; ry[2] = h-4; rw[2] = 3; rh[2] = 3; rcx[2] = w-2; rcy[2] = h-2;
		nrooms = 3;
	}

	# Connect each room to the previous room via an L-shaped corridor
	for(i := 1; i < nrooms; i++){
		x1 := rcx[i - 1]; y1 := rcy[i - 1];
		x2 := rcx[i]; y2 := rcy[i];
		if(rngmod->range(r, 2) == 0){
			sx := 1; if(x2 < x1) sx = -1;
			for(xx := x1; xx != x2; xx += sx)
				grid[y1][xx] = byte '.';
			sy := 1; if(y2 < y1) sy = -1;
			for(yy := y1; yy != y2; yy += sy)
				grid[yy][x2] = byte '.';
			grid[y2][x2] = byte '.';
		}else{
			sy := 1; if(y2 < y1) sy = -1;
			for(yy := y1; yy != y2; yy += sy)
				grid[yy][x1] = byte '.';
			sx := 1; if(x2 < x1) sx = -1;
			for(xx := x1; xx != x2; xx += sx)
				grid[y2][xx] = byte '.';
			grid[y2][x2] = byte '.';
		}
	}

	# Add 1..2 extra loop corridors for tactical branching
	if(nrooms >= 4){
		x1 := rcx[0]; y1 := rcy[0];
		x2 := rcx[nrooms - 2]; y2 := rcy[nrooms - 2];
		sx := 1; if(x2 < x1) sx = -1;
		for(xx := x1; xx != x2; xx += sx)
			grid[y1][xx] = byte '.';
		sy := 1; if(y2 < y1) sy = -1;
		for(yy := y1; yy != y2; yy += sy)
			grid[yy][x2] = byte '.';
	}
	if(nrooms >= 7){
		x1 := rcx[2]; y1 := rcy[2];
		x2 := rcx[nrooms - 1]; y2 := rcy[nrooms - 1];
		sy := 1; if(y2 < y1) sy = -1;
		for(yy := y1; yy != y2; yy += sy)
			grid[yy][x1] = byte '.';
		sx := 1; if(x2 < x1) sx = -1;
		for(xx := x1; xx != x2; xx += sx)
			grid[y2][xx] = byte '.';
	}

	# Place core dungeon features across distinct rooms:
	# Room 0 = Entry (E), Last room = Stairs down (>) or Boss (B)
	grid[rcy[0]][rcx[0]] = byte 'E';
	if(hasBoss)
		grid[rcy[nrooms - 1]][rcx[nrooms - 1]] = byte 'B';
	else
		grid[rcy[nrooms - 1]][rcx[nrooms - 1]] = byte '>';

	# Deep floors (depth 7 and down) sprawl like the old
	# towers: a second stair in the room before last, so
	# the descent loops back on itself.  Later feature
	# placement only takes '.' cells, so it stays a stair.
	if(depth >= 7 && !hasBoss && nrooms >= 5)
		grid[rcy[nrooms - 2]][rcx[nrooms - 2]] = byte '>';

	# Place Waystone Exit (X) in a middle room
	exi := nrooms / 2;
	if(exi == 0) exi = 1;
	if(exi >= nrooms - 1) exi = nrooms - 2;
	if(exi > 0 && exi < nrooms - 1)
		grid[rcy[exi]][rcx[exi]] = byte 'X';

	# Place Fixed Ambush (!) in another room if floor has one
	ai := -1;
	if(hasFixed && nrooms >= 4){
		ai = 1;
		if(ai == exi) ai = 2;
		if(ai < nrooms - 1)
			grid[rcy[ai]][rcx[ai]] = byte '!';
	}

	# Place a Shrine ('A') in a free room center
	shrinePlaced := 0;
	for(i = 1; i < nrooms - 1 && !shrinePlaced; i++){
		if(i == exi || i == ai)
			continue;
		if(grid[rcy[i]][rcx[i]] == byte '.'){
			grid[rcy[i]][rcx[i]] = byte 'A';
			shrinePlaced = 1;
		}
	}

	# Place 1..2 Fountains ('F' — blessings & curses) in distinct rooms
	maxFountains := 1;
	if(w >= 19)
		maxFountains = 2;
	fountains := 0;
	for(i = nrooms - 2; i >= 1 && fountains < maxFountains; i--){
		if(i == exi || i == ai)
			continue;
		if(grid[rcy[i]][rcx[i]] == byte '.'){
			grid[rcy[i]][rcx[i]] = byte 'F';
			fountains++;
		}
	}
	# Fallback fountain corner placement if all room centers were occupied
	if(fountains == 0 && nrooms >= 2){
		fx := rx[1]; fy := ry[1];
		if(grid[fy][fx] == byte '.'){
			grid[fy][fx] = byte 'F';
			fountains = 1;
		}
	}

	# Tuck 2..4 treasure chests (C / T) into room corners
	maxChests := 2 + (w - 15) / 4;
	if(maxChests > 4)
		maxChests = 4;
	chests := 0;
	for(i = 1; i < nrooms && chests < maxChests; i++){
		cx := rx[i];
		cy := ry[i];
		if(rngmod->range(r, 2) == 1) cx = rx[i] + rw[i] - 1;
		if(rngmod->range(r, 2) == 1) cy = ry[i] + rh[i] - 1;
		if(cx > 0 && cx < w - 1 && cy > 0 && cy < h - 1 && grid[cy][cx] == byte '.'){
			if(chests == 0)
				grid[cy][cx] = byte 'C';
			else
				grid[cy][cx] = byte 'T';
			chests++;
		}
	}

	# Rune-lever puzzle: seal the stairs behind 2 levers on bigger
	# floors.  Stepping on a lever turns it (Explore->LEVER); the
	# stair only opens when none are left.
	if(nrooms >= 5){
		placed := 0;
		for(i := 1; i < nrooms - 1 && placed < 2; i++){
			if(i == exi || i == ai)
				continue;
			if(grid[rcy[i]][rcx[i]] == byte '.'){
				grid[rcy[i]][rcx[i]] = byte 'L';
				placed++;
			}
		}
	}

	# A great hall, on most floors with the rock for one: two storeys
	# high, its gallery looked up at from the floor and down from.
	hall := levels || greathall(grid, w, h, rx, ry, rw, rh, nrooms, seed);

	# Vertical room (absolute depth 2 and down): a gallery
	# carved into solid rock, joined to a pit room by a ladder
	# pair ('U') and by nothing else.  The gallery keeps a
	# chest for whoever climbs.
	if(!hall && depth >= 2 && nrooms >= 4){
		placed := 0;
		# As big a gallery as there is rock for: the small floors near
		# the top have room for a loft, and seldom for a hall.
		gws := array[] of { 4, 3, 2, 3, 2, 1 };
		ghs := array[] of { 3, 2, 2, 1, 1, 2 };
		for(gi := 0; gi < len gws && !placed; gi++){
		gw := gws[gi];
		gh := ghs[gi];
		for(gy0 := 1; gy0 + gh + 2 < h - 1 && !placed; gy0++)
			for(gx0 := 1; gx0 + gw + 2 < w - 1 && !placed; gx0++){
				solid := 1;
				for(yy := gy0; yy < gy0 + gh + 2 && solid; yy++)
					for(xx := gx0; xx < gx0 + gw + 2; xx++)
						if(grid[yy][xx] != byte '#')
							solid = 0;
				if(!solid)
					continue;
				# The pit end needs a free floor cell
				# in a middle room first.
				pi := nrooms / 2;
				px := -1;
				py := -1;
				for(qy := ry[pi]; qy < ry[pi] + rh[pi] && px < 0; qy++)
					for(qx := rx[pi]; qx < rx[pi] + rw[pi]; qx++)
						if(grid[qy][qx] == byte '.'){
							px = qx;
							py = qy;
							break;
						}
				if(px < 0)
					continue;
				for(ay := gy0 + 1; ay <= gy0 + gh; ay++)
					for(ax := gx0 + 1; ax <= gx0 + gw; ax++)
						grid[ay][ax] = byte '.';
				if(gh == 3){
					grid[gy0 + 2][gx0 + 2] = byte 'U';
					grid[gy0 + 1][gx0 + 4] = byte 'T';
				}else{
					grid[gy0 + gh][gx0 + 1] = byte 'U';
					grid[gy0 + 1][gx0 + gw] = byte 'T';
				}
				grid[py][px] = byte 'U';
				placed = 1;
			}
		}
		# Fallback: split a wide room with a wall row.  The
		# strip above the wall is the gallery, and the ladder
		# pair is the only way across the wall.
		if(!placed){
			for(i := 1; i < nrooms - 1 && !placed; i++){
				if(rw[i] < 5 || rh[i] < 4)
					continue;
				if(grid[rcy[i]][rcx[i]] != byte '.')
					continue;
				# The strip must not touch open floor
				# outside the room, or it is no gallery.
				sealed := 1;
				for(xx := rx[i]; xx < rx[i] + rw[i]; xx++)
					if(grid[ry[i] - 1][xx] != byte '#')
						sealed = 0;
				if(grid[ry[i]][rx[i] - 1] != byte '#' ||
					grid[ry[i]][rx[i] + rw[i]] != byte '#')
					sealed = 0;
				if(!sealed)
					continue;
				for(xx = rx[i]; xx < rx[i] + rw[i]; xx++)
					grid[ry[i] + 1][xx] = byte '#';
				grid[ry[i]][rcx[i]] = byte 'U';
				grid[ry[i] + 2][rcx[i]] = byte 'U';
				grid[ry[i]][rx[i]] = byte 'T';
				placed = 1;
			}
		}
	}

	# A deep portal (absolute depth 3 and down, never on a boss
	# floor): one room keeps a way down that skips a floor.
	if(depth >= 3 && !hasBoss){
		for(i := nrooms - 2; i >= 1; i--){
			if(grid[rcy[i]][rcx[i]] == byte '.'){
				grid[rcy[i]][rcx[i]] = byte 'P';
				break;
			}
		}
	}

	# A camp trader sets up shop inside the dungeon: always
	# in the deep floors (depth 6 and down), often from 3.
	# The stall is a room of its own when you step in.
	if(depth >= 3 && !hasBoss &&
	   (depth >= 6 || rngmod->range(r, 100) < 55)){
		for(i := nrooms - 2; i >= 1; i--){
			if(grid[rcy[i]][rcx[i]] == byte '.'){
				grid[rcy[i]][rcx[i]] = byte 'S';
				break;
			}
		}
	}

	# Place 2..6 hidden Traps ('^') in corridors & rooms away from start (E)
	maxTraps := 2 + depth / 2 + (w - 15) / 4;
	if(maxTraps > 6)
		maxTraps = 6;
	traps := 0;
	for(ttry := 0; ttry < 90 && traps < maxTraps; ttry++){
		tx := 1 + rngmod->range(r, w - 2);
		ty := 1 + rngmod->range(r, h - 2);
		if(grid[ty][tx] != byte '.')
			continue;
		# Keep spawn room safe from instant step-1 traps
		if(tx >= rx[0] && tx < rx[0] + rw[0] && ty >= ry[0] && ty < ry[0] + rh[0])
			continue;
		grid[ty][tx] = byte '^';
		traps++;
	}

	# Notices ('N'), posted on a room's back wall: the first room's
	# (at the way in) and more, for the four signs of a story and, on
	# a wide floor, one besides.  Placed last and without the rng, so
	# nothing else on the floor moves for them.
	maxNotices := 4;
	if(w >= 27)
		maxNotices = 5;
	# Every other room first, then the rest; in a room, the back
	# row's middle first, then outward along it.
	notices := 0;
	for(pass := 0; pass < 2 && notices < maxNotices; pass++)
		for(i = pass; i < nrooms && notices < maxNotices; i += 2){
			ny := ry[i];
			if(ny <= 0)
				continue;
			mid := rx[i] + rw[i] / 2;
			for(off := 0; off < rw[i]; off++){
				nx := mid + off / 2;
				if(off & 1)
					nx = mid - (off + 1) / 2;
				if(nx < rx[i] || nx >= rx[i] + rw[i])
					continue;
				if(grid[ny][nx] == byte '.' && grid[ny - 1][nx] == byte '#'){
					grid[ny][nx] = byte 'N';
					notices++;
					break;
				}
			}
		}

	out := "";
	for(y = 0; y < h; y++){
		if(y > 0)
			out += "\n";
		out += string grid[y];
	}
	return out;
}

# A floor as big as (ow, oh), which a run saved on it knows it to be: floors
# were once of other sizes.
dungeonfloor(cat: ref Data->Catalog, id: string, trailseed, ow, oh: int): ref Explore->Floor
{
	f := makefloor(cat, id, trailseed, 0, 0);
	if(f == nil || ow <= 0 || oh <= 0 || (f.width == ow && f.height == oh))
		return f;
	return makefloor(cat, id, trailseed, ow, oh);
}

makefloor(cat: ref Data->Catalog, id: string, trailseed, ow, oh: int): ref Explore->Floor
{
	(baseid, sub) := parsefloorid(id);
	f := datamod->findfloor(cat, baseid);
	if(f == nil)
		return nil;
	if(trailseed == 0 || f.depth <= 0)
		return tofloor(f);
	subcnt := biomecount(trailseed, f.depth);
	if(sub > subcnt)
		sub = subcnt;
	ad := absdepth(cat, trailseed, f.depth, sub);
	w := ow;
	h := oh;
	if(w <= 0 || h <= 0){
		# The sprawl is depth: each floor down is wider than
		# the one above it, for a party of any level.
		w = 15 + (ad - 1) * 4;
		h = 11 + (ad - 1) * 3;
		if(w > 39) w = 39;
		if(h > 29) h = 29;
	}
	fseed := trailseed ^ (f.depth * 16r45D9F3B) ^ (sub * 16r119DE1F3);
	if(fseed == 0)
		fseed = ad * 997 + 13;
	isBoss := (f.boss != "" && sub == subcnt);
	hasFix := (f.fixedgroup != "" && sub == 1);
	m: string;
	levels: array of ref Explore->Level;
	fname := f.name + " (B" + string ad + ")";
	if(ad >= 2 && !isBoss && !hasFix && mazeroll(fseed)){
		if(w > MAZEW) w = MAZEW;
		if(h > MAZEH) h = MAZEH;
		m = addupstair(mazemap(w, h, ad, fseed), w, h);
		fname = f.name + " (B" + string ad + " Maze)";
	}else{
		maps := levelstack(w, h, ad, hasFix, isBoss, fseed);
		m = addupstair(maps[0], w, h);
		m = addpensdoor(m, w, h, fseed, f.depth, isBoss);
		for(lv := 0; lv < len maps; lv++){
			rseed := fseed;
			if(lv > 0){
				m = maps[lv];
				rseed = fseed ^ ((lv + 1) * 16r3C6EF35F);
			}
			m = adddoors(m, w, h, ad, rseed);
			if(lv > 0)
				m = addkept(m, w, h, rseed);
			m = addsecret(m, w, h, rseed);
			over := "";
			if(lv + 1 < len maps)
				over = maps[lv + 1];
			maps[lv] = addpillars(m, w, h, rseed, over);
		}
		m = maps[0];
		if(len maps > 1)
			(m, w, h, levels) = onemap(maps, w, h);
	}
	if(isBoss)
		fname = f.name + " (B" + string ad + " Sanctum)";
	# The generator places its own 'C'/'T' chest cells, so the chest
	# list must come from the generated map, not the static floor
	# data.  Static indexes against a generated map made every
	# generated 'T' chest report "empty chest".
	gchests: list of (int, string);
	{
		gx := 0; gy := 0;
		for(i := 0; i < len m; i++){
			c := m[i];
			if(c == '\n'){
				gy++; gx = 0;
				continue;
			}
			if(c == 'T' || c == 'C' || c == 'Q')
				gchests = (gy * w + gx, "loot") :: gchests;
			gx++;
		}
	}
	# The descent changes genre with depth: fantasy stone up
	# top, then the old machines, then the deep wrong dark.
	# The buried works below the ash vault keep their own alloy
	# and light: they are older than the dark that took the rest.
	mat := f.material;
	lcol := f.lightcolor;
	amb := f.ambient;
	fogv := f.fog;
	if(ad >= 5 && f.material != "alloy"){
		mat = "metal";
		lcol = -1882128385;	# 16r8FD0FFFF, cold machine light
		amb = 40;
		fogv = 104;
	}
	if(ad >= 7 && f.material != "alloy"){
		lcol = -1191206913;	# 16rB8FF9FFF, sick deep glow
		amb = 24;
		fogv = 132;
	}
	return ref Explore->Floor(makefloorid(baseid, sub), fname, ad, w, h,
		f.rate, f.calm, f.encounters, f.fixedgroup, gchests, f.boss, m,
		mat, lcol, f.lightpower, f.lightrange, amb,
		fogv, fseed, f.outdoor, levels);
}

# Two upper levels in three have a room cut in the rock with two chests in it:
# behind a door, with a keeper ('M') between them, or behind an iron gate ('=')
# whose wheel ('J') is somewhere on the level.
addkept(m: string, w, h, fseed: int): string
{
	rows := splitmap(m);
	if(len rows != h)
		return m;
	r := rngmod->new(big (fseed ^ 16r4EE9E4));
	if(rngmod->range(r, 3) == 0)
		return m;
	at := findcell(rows, ')');
	if(at < 0)
		return m;
	dist := walkdist(rows, w, h, at % w, at / w);
	n := 0;
	took := -1;
	for(i := 0; i < w * h * 4; i++)
		if(secretfits(rows, w, h, i, 3, dist)){
			n++;
			if(rngmod->range(r, n) == 0)
				took = i;
		}
	if(took < 0)
		return m;
	(x, y, d) := (took / 4 % w, took / 4 / w, took % 4);
	(dx, dy) := exploremod->deltas(d);
	(door, inside) := ('+', 'M');
	if(rngmod->range(r, 2) == 0){
		(jx, jy) := wheelcell(rows, w, h, x, y, r);
		if(jx >= 0){
			(door, inside) = ('=', '.');
			rows[jy][jx] = 'J';
		}
	}
	rows[y][x] = door;
	rows[y + dy][x + dx] = inside;
	rows[y + dy + dx][x + dx + dy] = 'T';
	rows[y + dy - dx][x + dx - dy] = 'T';
	return joinmap(rows);
}

# The first cell of a kind, or -1.
findcell(rows: array of string, c: int): int
{
	for(y := 0; y < len rows; y++)
		for(x := 0; x < len rows[y]; x++)
			if(rows[y][x] == c)
				return y * len rows[y] + x;
	return -1;
}

# A room walled up: a chest or two in the rock behind a secret door ('D'),
# which is the only way in.  It goes in last, with dice of its own, so that
# nothing is cut into it after and nothing else on the floor moves for it.
# The door is off plain floor that is walked to from the entry; as big a room
# as there is rock for, down to a cupboard.
addsecret(m: string, w, h, fseed: int): string
{
	rows := splitmap(m);
	if(len rows != h)
		return m;
	ex := ey := -1;
	shut := array[h] of string;	# no way round by a gate
	for(y := 0; y < h; y++){
		row := rows[y];
		for(x := 0; x < len row; x++){
			if(row[x] == 'E' || (ex < 0 && row[x] == ')'))
				(ex, ey) = (x, y);
			if(row[x] == '=')
				row[x] = '#';
		}
		shut[y] = row;
	}
	if(ex < 0)
		return m;
	dist := walkdist(shut, w, h, ex, ey);
	r := rngmod->new(big (fseed ^ 16r5EC2E7));
	for(size := 3; size > 0; size--){
		n := 0;
		took := -1;
		for(i := 0; i < w * h * 4; i++){
			if(!secretfits(rows, w, h, i, size, dist))
				continue;
			n++;
			if(rngmod->range(r, n) == 0)
				took = i;
		}
		if(took < 0)
			continue;
		(x, y0, d) := (took / 4 % w, took / 4 / w, took % 4);
		(dx, dy) := exploremod->deltas(d);
		rows[y0][x] = 'D';
		x += dx;
		y0 += dy;
		rows[y0][x] = 'C';
		if(size > 1)
			rows[y0 + dx][x + dy] = 'T';
		if(size > 2)
			rows[y0 - dx][x - dy] = '.';
		return joinmap(rows);
	}
	return m;
}

# One room is made a great hall: as wide and deep as the rock about it lets it
# be, up to seven cells by five, with a gallery ('r') cut into the rock behind
# its back wall a storey up. The ladder goes up at one end, one 'U' right
# below the other, and at the other end the gallery runs on to a nook with a
# chest. Its dice are its own. Returns whether there is one.
greathall(grid: array of array of byte, w, h: int, rx, ry, rw, rh: array of int, nrooms, seed: int): int
{
	r := rngmod->new(big (seed ^ 16r6A1177));
	if(rngmod->range(r, 100) >= 80)
		return 0;
	took := -1;
	left := n := 0;
	for(i := 0; i < nrooms; i++)
		for(side := 0; side < 2; side++)
			if(hallfits(grid, w, h, rx[i], ry[i], rw[i], rh[i], side)){
				n++;
				if(rngmod->range(r, n) == 0){
					took = i;
					left = side;
				}
			}
	if(took < 0)
		return 0;
	(x0, y0, x1, y1) := (rx[took], ry[took], rx[took] + rw[took] - 1, ry[took] + rh[took] - 1);
	for(y := y0; y <= y1; y++)
		for(x := x0; x <= x1; x++)
			if(grid[y][x] == byte '#')
				grid[y][x] = byte '.';
	# out to the sides and down while there is rock, and rock past that
	for(grew := 1; grew;){
		grew = 0;
		if(x1 - x0 < 6 && allrock(grid, w, h, x1 + 1, y0 - 2, x1 + 3, y1 + 1)){
			x1++;
			for(y = y0; y <= y1; y++)
				grid[y][x1] = byte '.';
			grew = 1;
		}
		if(x1 - x0 < 6 && allrock(grid, w, h, x0 - 3, y0 - 2, x0 - 1, y1 + 1)){
			x0--;
			for(y = y0; y <= y1; y++)
				grid[y][x0] = byte '.';
			grew = 1;
		}
		if(y1 - y0 < 4 && allrock(grid, w, h, x0 - 1, y1 + 1, x1 + 1, y1 + 2)){
			y1++;
			for(x = x0; x <= x1; x++)
				grid[y1][x] = byte '.';
			grew = 1;
		}
	}
	(rx[took], ry[took], rw[took], rh[took]) = (x0, y0, x1 - x0 + 1, y1 - y0 + 1);
	for(x = x0; x <= x1; x++)
		grid[y0 - 1][x] = byte 'r';
	(foot, nook) := (x0, x1 + 1);
	if(!left)
		(foot, nook) = (x1, x0 - 1);
	grid[y0][foot] = byte 'U';
	grid[y0 - 1][foot] = byte 'U';
	grid[y0 - 1][nook] = byte 'T';
	return 1;
}

# A floor may be more than one level high.  They are all on the one map, each
# upper level a set of rooms walled off from the rest, over some part of the
# ground: the ladders alone lead to it.  A level is joined to the one under it
# by a hall and by ladders: the hall is a room below and open air ('o') above,
# with a gallery to walk all round it, and its ladder stands in a corner, '('
# below and ')' above.  A hall may go up through level after level.  The levels
# are made one over the other, on maps as wide as the ground, and then put side
# by side on one (onemap).
Hall: adt
{
	x0, y0, x1, y1: int;
	corner: int;	# of its ladder: 1 is the right side, 2 the near
};

MAXLEVELS: con 10;

# How many levels a floor would have, by its seed: mostly one to three, and
# seldom a tower.  The first floors down are too small for many.
levelroll(ad, fseed: int): int
{
	r := rngmod->new(big (fseed ^ 16r1E7E15));
	k := rngmod->range(r, 1000);
	n := 1;
	if(k >= 985)
		n = MAXLEVELS;
	else if(k >= 880)
		n = 4 + rngmod->range(r, 2);
	else if(k >= 700)
		n = 3;
	else if(k >= 350)
		n = 2;
	if(n > ad + 1)
		n = ad + 1;
	return n;
}

# The floor's levels, first to last, before their doors and secrets.
levelstack(w, h, ad, hasfix, isboss, fseed: int): array of string
{
	n := 1;
	if(!isboss)
		n = levelroll(ad, fseed);
	maps := array[n] of array of string;
	top := 1;
	if(n > 1){
		maps[0] = splitmap(nethackmap(w, h, ad, hasfix, isboss, 1, fseed));
		r := rngmod->new(big (fseed ^ 16r57AC4));
		hall: ref Hall;
		for(; top < n; top++){
			a := maps[top - 1];
			if(hall != nil && rngmod->range(r, 100) < 55)
				hall = ref Hall(hall.x0, hall.y0, hall.x1, hall.y1, hall.corner ^ 3);
			else
				hall = findhall(a, w, h, r);
			(cx, cy) := (w / 2, h / 2);
			if(hall != nil)
				(cx, cy) = ((hall.x0 + hall.x1) / 2, (hall.y0 + hall.y1) / 2);
			up := upperlevel(w, h, ad, top + 1, cx, cy, fseed ^ ((top + 1) * 16r2545F491));
			if(!joinlevels(a, up, w, h, hall, r))
				break;
			maps[top] = up;
		}
		if(top > 1)
			spread(maps[0:top], r);
	}
	out := array[top] of string;
	if(top == 1)
		out[0] = nethackmap(w, h, ad, hasfix, isboss, 0, fseed);
	else{
		if(top >= 4)
			hoard(maps[top - 1]);
		for(i := 0; i < top; i++)
			out[i] = joinmap(maps[i]);
	}
	return out;
}

UPW: con 20;
UPH: con 14;

# An upper level's rooms, about (cx, cy), in rock as wide as the floor.
upperlevel(w, h, ad, level, cx, cy, seed: int): array of string
{
	(bw, bh) := (UPW, UPH);
	if(bw > w)
		bw = w;
	if(bh > h)
		bh = h;
	part := splitmap(nethackmap(bw, bh, ad, 0, 0, 1, seed));
	bare(part, level);
	x0 := within(cx - bw / 2, w - bw);
	y0 := within(cy - bh / 2, h - bh);
	rows := array[h] of string;
	for(y := 0; y < h; y++){
		row := "";
		for(x := 0; x < w; x++)
			row[x] = '#';
		if(y >= y0 && y < y0 + bh)
			row = row[0:x0] + part[y - y0] + row[x0 + bw:];
		rows[y] = row;
	}
	return rows;
}

within(n, most: int): int
{
	if(n > most)
		n = most;
	if(n < 0)
		n = 0;
	return n;
}

# A lever on the ground may turn out to be upstairs: the stair down stays
# sealed until somebody has been up there.
spread(maps: array of array of string, r: ref Rng->State)
{
	ground := maps[0];
	for(y := 0; y < len ground; y++)
		for(x := 0; x < len ground[y]; x++){
			if(ground[y][x] != 'L' || rngmod->range(r, 2) == 0)
				continue;
			rows := maps[1 + rngmod->range(r, len maps - 1)];
			n := 0;
			took := -1;
			for(j := 1; j < len rows - 1; j++)
				for(i := 1; i < len rows[j] - 1; i++)
					if(rows[j][i] == '.' && roomy(rows, i, j) && !nook(rows, i, j)){
						n++;
						if(rngmod->range(r, n) == 0)
							took = j * len rows[j] + i;
					}
			if(took < 0)
				continue;
			ground[y][x] = '.';
			rows[took / len rows[0]][took % len rows[0]] = 'L';
		}
}

# The levels put on one map: the ground where it was, and each of the others
# cut out with a wall of rock round it and set down beside or below it, in rows.
MAPWIDE: con 60;

onemap(maps: array of string, w, h: int): (string, int, int, array of ref Explore->Level)
{
	levels := array[len maps] of ref Explore->Level;
	levels[0] = ref Explore->Level(0, 0, w, h, 0, 0);
	(x, y, tall) := (w, 0, 0);
	(tw, th) := (w, h);
	for(i := 1; i < len maps; i++){
		rows := splitmap(maps[i]);
		(x0, y0, x1, y1) := (w, h, 0, 0);
		for(j := 0; j < h; j++)
			for(k := 0; k < w; k++)
				if(rows[j][k] != '#'){
					if(k - 1 < x0) x0 = k - 1;
					if(k + 1 > x1) x1 = k + 1;
					if(j - 1 < y0) y0 = j - 1;
					if(j + 1 > y1) y1 = j + 1;
				}
		(lw, lh) := (x1 - x0 + 1, y1 - y0 + 1);
		if(x + lw > MAPWIDE || (y < h && y + lh > h)){
			# the next row: beside the ground while there is room, then under it
			y += tall;
			tall = 0;
			x = w;
			if(w + lw > MAPWIDE || y + lh > h){
				if(y < h)
					y = h;
				x = 0;
			}
		}
		levels[i] = ref Explore->Level(x, y, lw, lh, x0, y0);
		x += lw;
		if(lh > tall)
			tall = lh;
		if(x > tw)
			tw = x;
		if(y + lh > th)
			th = y + lh;
	}
	out := array[th] of string;
	for(y = 0; y < th; y++){
		row := "";
		for(x = 0; x < tw; x++)
			row[x] = '#';
		out[y] = row;
	}
	for(i = 0; i < len maps; i++){
		rows := splitmap(maps[i]);
		l := levels[i];
		for(j := 0; j < l.h; j++){
			row := out[l.y + j];
			out[l.y + j] = row[0:l.x] + rows[l.gy + j][l.gx:l.gx + l.w] + row[l.x + l.w:];
		}
	}
	return (joinmap(out), tw, th, levels);
}

# An upper level keeps its chests, traps and springs, and a shrine on every
# other one.
bare(rows: array of string, level: int)
{
	for(y := 0; y < len rows; y++)
		for(x := 0; x < len rows[y]; x++)
			case rows[y][x] {
			'#' or 'C' or 'T' or '^' or 'F' =>
				;
			'A' =>
				if(level % 2 == 0)
					rows[y][x] = '.';
			* =>
				rows[y][x] = '.';
			}
}

# At the top of a tower somebody kept the best of it.
hoard(rows: array of string)
{
	for(pass := 0; pass < 2; pass++)
		for(y := 0; y < len rows; y++)
			for(x := 0; x < len rows[y]; x++)
				if((pass == 0 && rows[y][x] == 'C') || (pass == 1 && rows[y][x] == 'T')){
					rows[y][x] = 'Q';
					return;
				}
}

# Join level a to b over it.  Returns whether it could be done: a floor with no
# place for it stops there.
joinlevels(a, b: array of string, w, h: int, hall: ref Hall, r: ref Rng->State): int
{
	(lx, ly) := (-1, -1);
	if(hall != nil){
		for(y := hall.y0 - 1; y <= hall.y1 + 1; y++)
			for(x := hall.x0 - 1; x <= hall.x1 + 1; x++)
				if(x >= hall.x0 && x <= hall.x1 && y >= hall.y0 && y <= hall.y1)
					b[y][x] = 'o';
				else if(b[y][x] == '#')
					b[y][x] = '.';
		(lx, ly) = hallcorner(hall, hall.corner);
		a[ly][lx] = '(';
		b[ly][lx] = ')';
		linkup(b, w, h, hall.x0 - 1, hall.y0 - 1);
	}
	# another ladder, off by itself, makes a way round
	if(hall == nil || rngmod->range(r, 100) < 45){
		n := 0;
		took := -1;
		for(y := 1; y < h - 1; y++)
			for(x := 1; x < w - 1; x++){
				if(lx >= 0 && abs(x - lx) + abs(y - ly) < 8)
					continue;
				if(!nook(a, x, y) || !nook(b, x, y))
					continue;
				n++;
				if(rngmod->range(r, n) == 0)
					took = y * w + x;
			}
		if(took >= 0){
			a[took / w][took % w] = '(';
			b[took / w][took % w] = ')';
		}else if(hall == nil)
			return 0;
	}
	return 1;
}

hallcorner(l: ref Hall, corner: int): (int, int)
{
	(x, y) := (l.x0, l.y0);
	if(corner & 1)
		x = l.x1;
	if(corner & 2)
		y = l.y1;
	return (x, y);
}

# A corner of plain floor, or the end of a passage: rock on two sides that
# meet or on three, so that a ladder there is in nobody's way.
nook(rows: array of string, x, y: int): int
{
	if(rows[y][x] != '.')
		return 0;
	open := array[4] of { * => 0 };
	n := 0;
	for(d := 0; d < 4; d++){
		(dx, dy) := exploremod->deltas(d);
		c := rows[y + dy][x + dx];
		if(c == '#')
			continue;
		if(!footing(c))
			return 0;
		open[d] = 1;
		n++;
	}
	if(n == 1)
		return 1;
	if(n != 2 || open[Explore->NORTH] == open[Explore->SOUTH])
		return 0;
	(dx, dy) := (1, 1);
	if(open[Explore->WEST])
		dx = -1;
	if(open[Explore->NORTH])
		dy = -1;
	return footing(rows[y + dy][x + dx]);
}

# The biggest room of level a that has a corner for the ladder and a ring of
# cells about it inside the floor's edge, made as wide as the rock lets it be.
findhall(a: array of string, w, h: int, r: ref Rng->State): ref Hall
{
	sizes := array[] of { (6, 4), (5, 4), (6, 3), (5, 3), (4, 4), (4, 3), (3, 3) };
	for(i := 0; i < len sizes; i++){
		(rw, rh) := sizes[i];
		n := 0;
		took: ref Hall;
		for(y := 2; y + rh < h - 1; y++)
			for(x := 2; x + rw < w - 1; x++){
				l := ref Hall(x, y, x + rw - 1, y + rh - 1, -1);
				if(!hallroom(a, l) || !ladderside(a, l, nil))
					continue;
				n++;
				if(rngmod->range(r, n) == 0)
					took = l;
			}
		if(took == nil)
			continue;
		for(y = took.y0; y <= took.y1; y++)
			for(x = took.x0; x <= took.x1; x++)
				if(a[y][x] == '#')
					a[y][x] = '.';
		widen(a, w, h, took);
		if(!ladderside(a, took, r))
			return nil;
		return took;
	}
	return nil;
}

# Open floor all over, but for the odd pillar of rock inside.
hallroom(a: array of string, l: ref Hall): int
{
	for(y := l.y0; y <= l.y1; y++)
		for(x := l.x0; x <= l.x1; x++)
			case a[y][x] {
			'.' or 'N' or 'C' or 'T' or 'E' or 'A' or 'F' or 'L' or '^' or '!' or 'X' =>
				;
			'#' =>
				if(x == l.x0 || x == l.x1 || y == l.y0 || y == l.y1)
					return 0;
			* =>
				return 0;
			}
	return 1;
}

# Which corner of a hall its ladder can stand in, by the dice when there are any.
ladderside(a: array of string, l: ref Hall, r: ref Rng->State): int
{
	n := 0;
	for(c := 0; c < 4; c++){
		(x, y) := hallcorner(l, c);
		if(!nook(a, x, y))
			continue;
		n++;
		if(r != nil && rngmod->range(r, n) == 0)
			l.corner = c;
	}
	return n > 0;
}

widen(a: array of string, w, h: int, l: ref Hall)
{
	for(grew := 1; grew;){
		grew = 0;
		if(l.x1 - l.x0 < 6 && l.x1 + 1 < w - 2 && rock(a, l.x1 + 1, l.y0 - 1, l.x1 + 2, l.y1 + 1)){
			l.x1++;
			for(y := l.y0; y <= l.y1; y++)
				a[y][l.x1] = '.';
			grew = 1;
		}
		if(l.x1 - l.x0 < 6 && l.x0 - 1 > 1 && rock(a, l.x0 - 2, l.y0 - 1, l.x0 - 1, l.y1 + 1)){
			l.x0--;
			for(y := l.y0; y <= l.y1; y++)
				a[y][l.x0] = '.';
			grew = 1;
		}
		if(l.y1 - l.y0 < 4 && l.y1 + 1 < h - 2 && rock(a, l.x0 - 1, l.y1 + 1, l.x1 + 1, l.y1 + 2)){
			l.y1++;
			for(x := l.x0; x <= l.x1; x++)
				a[l.y1][x] = '.';
			grew = 1;
		}
	}
}

rock(a: array of string, x0, y0, x1, y1: int): int
{
	for(y := y0; y <= y1; y++)
		for(x := x0; x <= x1; x++)
			if(a[y][x] != '#')
				return 0;
	return 1;
}

# Dig from what is reached from (sx, sy) to what is not, the shortest way
# through the rock, until all of the level is one place.
linkup(rows: array of string, w, h, sx, sy: int)
{
	for(;;){
		dist := walkdist(rows, w, h, sx, sy);
		from := array[w * h] of { * => -1 };
		q := array[w * h] of int;
		qh := qt := 0;
		for(i := 0; i < w * h; i++)
			if(dist[i] >= 0 && rows[i / w][i % w] != ')'){
				from[i] = i;
				q[qt++] = i;
			}
		end := -1;
		while(qh < qt && end < 0){
			c := q[qh++];
			for(d := 0; d < 4 && end < 0; d++){
				(dx, dy) := exploremod->deltas(d);
				(x, y) := (c % w + dx, c / w + dy);
				if(x < 1 || y < 1 || x > w - 2 || y > h - 2)
					continue;
				at := y * w + x;
				if(from[at] >= 0 || rows[y][x] == 'o' || rows[y][x] == ')')
					continue;
				from[at] = c;
				q[qt++] = at;
				if(rows[y][x] != '#')
					end = c;
			}
		}
		if(end < 0)
			return;
		for(; from[end] != end; end = from[end])
			rows[end / w][end % w] = '.';
	}
}

# Rock behind the back wall for the gallery, its nook and what is round them,
# and plain floor for the ladder's foot; side is 1 for a ladder at the left.
hallfits(grid: array of array of byte, w, h, x0, y0, rw, rh, side: int): int
{
	if(rw < 4 || rh < 3 || x0 + rw > w - 1 || y0 + rh > h - 1)
		return 0;
	x1 := x0 + rw - 1;
	(foot, a, b) := (x0, x0 - 1, x1 + 2);
	if(!side)
		(foot, a, b) = (x1, x0 - 2, x1 + 1);
	return grid[y0][foot] == byte '.' && allrock(grid, w, h, a, y0 - 2, b, y0 - 1);
}

allrock(grid: array of array of byte, w, h, x0, y0, x1, y1: int): int
{
	if(x0 < 0 || y0 < 0 || x1 >= w || y1 >= h)
		return 0;
	for(y := y0; y <= y1; y++)
		for(x := x0; x <= x1; x++)
			if(grid[y][x] != byte '#')
				return 0;
	return 1;
}

# Pillars ('O') hold up the open rooms, and stand in the way as rock does.
# One takes the place of plain floor with floor on all eight sides of it, so
# it is always walked round and nothing is cut off. Beside it there is at most
# one thing the party would rather not tread on: there is the other way round.
# None stands in a hall that is open to the level over it.
addpillars(m: string, w, h, fseed: int, over: string): string
{
	rows := splitmap(m);
	above := splitmap(over);
	if(len rows != h)
		return m;
	r := rngmod->new(big (fseed ^ 16r9111A2));
	for(y := 1; y < h - 1; y++)
		for(x := 1; x < w - 1; x++)
			if(pillarfits(rows, x, y) && !(over != "" && (above[y][x] == 'o' || above[y][x] == ')')) &&
				rngmod->range(r, 100) < 38)
				rows[y][x] = 'O';
	return joinmap(rows);
}

pillarfits(rows: array of string, x, y: int): int
{
	if(rows[y][x] != '.')
		return 0;
	other := 0;
	for(j := y - 1; j <= y + 1; j++)
		for(i := x - 1; i <= x + 1; i++)
			case rows[j][i] {
			'.' or 'N' or 'C' or 'T' or 'E' =>
				;
			'L' or 'A' or 'F' or 'X' or 'U' or 'S' or 'P' or '>' or '^' or '!' =>
				other++;
			* =>
				return 0;
			}
	return other <= 1;
}

# Whether rock cell i/4 can be a secret door going in the way i%4, to a room
# of so many cells: across the way in, with rock all round.
secretfits(rows: array of string, w, h, i, size: int, dist: array of int): int
{
	(x, y) := (i / 4 % w, i / 4 / w);
	(dx, dy) := exploremod->deltas(i % 4);
	(ox, oy) := (x - dx, y - dy);
	if(x < 1 || y < 1 || x > w - 2 || y > h - 2 || rows[y][x] != '#' ||
		rows[oy][ox] != '.' || dist[oy * w + ox] < 1)
		return 0;
	j: int;
	lo := hi := 0;
	if(size > 1)
		hi = 1;
	if(size > 2)
		lo = -1;
	for(k := 0; k < 3; k++)
		for(j = lo - 1; j <= hi + 1; j++){
			(cx, cy) := (x + k * dx + j * dy, y + k * dy + j * dx);
			if(cx < 0 || cy < 0 || cx >= w || cy >= h || rows[cy][cx] != '#')
				return 0;
		}
	# The room itself is inside the floor's edge.
	for(j = lo; j <= hi; j++){
		(cx, cy) := (x + dx + j * dy, y + dy + j * dx);
		if(cx < 1 || cy < 1 || cx > w - 2 || cy > h - 2)
			return 0;
	}
	return 1;
}

# The way up ('<') is a stair cut into the wall, with rock on its other
# three sides and plain floor before it, about half as far from the entry
# as the way down is.  It takes the place of the 'X' the generators put on
# the open floor, which stays only where no wall will have a stair.
addupstair(m: string, w, h: int): string
{
	rows := splitmap(m);
	if(len rows != h)
		return m;
	ex := ey := -1;
	shut := array[h] of string;	# no way round by a gate
	for(y := 0; y < h; y++){
		row := rows[y];
		for(x := 0; x < len row; x++){
			if(row[x] == 'E')
				(ex, ey) = (x, y);
			if(row[x] == '=')
				row[x] = '#';
		}
		shut[y] = row;
	}
	if(ex < 0)
		return m;
	dist := walkdist(shut, w, h, ex, ey);
	goal := 0;
	for(i := 0; i < w * h; i++){
		c := rows[i / w][i % w];
		if((c == '>' || c == 'B') && dist[i] > goal)
			goal = dist[i];
	}
	best := -1;
	near := 0;
	for(y = 0; y < h; y++)
		for(x := 0; x < w; x++){
			if(rows[y][x] != '#')
				continue;
			rock := 0;
			front := -1;
			for(d := 0; d < 4; d++){
				(dx, dy) := exploremod->deltas(d);
				(nx, ny) := (x + dx, y + dy);
				if(nx < 0 || ny < 0 || nx >= w || ny >= h || rows[ny][nx] == '#')
					rock++;
				else if(rows[ny][nx] == '.')
					front = ny * w + nx;
			}
			if(rock != 3 || front < 0 || dist[front] < 1)
				continue;
			off := abs(2 * dist[front] - goal);
			if(best < 0 || off < near){
				best = y * w + x;
				near = off;
			}
		}
	if(best < 0)
		return m;
	for(y = 0; y < h; y++){
		row := rows[y];
		for(x := 0; x < len row; x++)
			if(row[x] == 'X')
				row[x] = '.';
		if(y == best / w)
			row[best % w] = '<';
		rows[y] = row;
	}
	return joinmap(rows);
}

# A floor below the first layer may keep a sealed door ('Y') to the
# lower pens: one in four, by the floor's seed, never on a sanctum.
# The door goes on a room's back wall, on a floor cell with floor on
# either side and before it, and is drawn from a generator of its
# own, so nothing else on the floor moves for it.
PENSCHANCE: con 25;

addpensdoor(m: string, w, h, fseed, bdepth, isboss: int): string
{
	if(bdepth < 2 || isboss || w < 3 || h < 3)
		return m;
	r := rngmod->new(big (fseed ^ 16r6C8E9CF5));
	if(rngmod->range(r, 100) >= PENSCHANCE)
		return m;
	rows := splitmap(m);
	if(len rows != h)
		return m;
	n := 0;
	for(pass := 0; pass < 2; pass++){
		k := 0;
		if(pass == 1){
			if(n == 0)
				return m;
			k = rngmod->range(r, n);
		}
		for(y := 1; y < h - 1; y++)
			for(x := 1; x < w - 1; x++){
				if(!pensdoorcell(rows, x, y))
					continue;
				if(pass == 0){
					n++;
					continue;
				}
				if(k-- == 0){
					rows[y][x] = 'Y';
					return joinmap(rows);
				}
			}
	}
	return m;
}

# A maze is a floor of its own, one in four of the floors that keep no
# set fight and no sanctum, by the floor's seed.
MAZECHANCE: con 25;
MAZEW: con 25;
MAZEH: con 19;

mazeroll(fseed: int): int
{
	r := rngmod->new(big (fseed ^ 16r3A2E511));
	return rngmod->range(r, 100) < MAZECHANCE;
}

# The maze: passages one cell wide between rock, cut depth first over the
# odd cells, so every one is reached from every other on foot.  All else
# only adds to that: the one-way doors are cut through rock between two
# passages that already meet, so none can shut a party in.  At its heart a
# hall holds the hoard ('Q') past a door and a keeper.
mazemap(w, h, depth, seed: int): string
{
	r := rngmod->new(big seed);
	rows := array[h] of string;
	for(y := 0; y < h; y++){
		row := "";
		for(x := 0; x < w; x++)
			row[x] = '#';
		rows[y] = row;
	}
	mw := (w - 1) / 2 * 2 + 1;
	mh := (h - 1) / 2 * 2 + 1;

	# The heart: a three by three hall over four of the odd cells.
	hx := mw / 2 - 1 | 1;
	hy := mh / 2 - 1 | 1;
	for(y = hy; y < hy + 3; y++)
		for(x := hx; x < hx + 3; x++)
			rows[y][x] = '.';

	# Cut the passages.
	ddx := array[] of {0, 1, 0, -1};
	ddy := array[] of {-1, 0, 1, 0};
	stack := (1, 1) :: nil;
	rows[1][1] = '.';
	while(stack != nil){
		(cx, cy) := hd stack;
		n := 0;
		took := -1;
		for(d := 0; d < 4; d++){
			nx := cx + 2 * ddx[d];
			ny := cy + 2 * ddy[d];
			if(nx < 1 || ny < 1 || nx > mw - 2 || ny > mh - 2 || rows[ny][nx] != '#')
				continue;
			n++;
			if(rngmod->range(r, n) == 0)
				took = d;
		}
		if(took < 0){
			stack = tl stack;
			continue;
		}
		rows[cy + ddy[took]][cx + ddx[took]] = '.';
		rows[cy + 2 * ddy[took]][cx + 2 * ddx[took]] = '.';
		stack = (cx + 2 * ddx[took], cy + 2 * ddy[took]) :: stack;
	}

	# The way into the heart, below it or above, and what it keeps.
	kx := hx;
	ky := hy + 2;
	dy := hy + 3;
	if(dy + 1 > mh - 2 || rngmod->range(r, 2) == 0){
		ky = hy;
		dy = hy - 1;
	}
	if(rngmod->range(r, 2) == 0)
		kx = hx + 2;
	far := 2 * hy + 2 - ky;
	rows[dy][kx] = '+';
	rows[ky][kx] = 'M';
	rows[far][2 * hx + 2 - kx] = 'Q';
	rows[far][kx] = 'T';

	# The entry, the way down as far from it as the maze goes, the
	# waystone about half way, and treasure up the other dead ends.
	rows[1][1] = 'E';
	dist := walkdist(rows, w, h, 1, 1);
	best := -1;
	for(i := 0; i < w * h; i++)
		if(rows[i / w][i % w] == '.' && deadend(rows, i % w, i / w) &&
			!inheart(i % w, i / w, hx, hy) && (best < 0 || dist[i] > dist[best]))
			best = i;
	if(best < 0){
		(bx, by) := farthest(rows, w, h, 1, 1);
		best = by * w + bx;
	}
	rows[best / w][best % w] = '>';
	mid := -1;
	for(i = 0; i < w * h; i++)
		if(rows[i / w][i % w] == '.' && !inheart(i % w, i / w, hx, hy) &&
			(mid < 0 || abs(2 * dist[i] - dist[best]) < abs(2 * dist[mid] - dist[best])))
			mid = i;
	rows[mid / w][mid % w] = 'X';
	# A deep one has its camp trader too, up a dead end.
	if(depth >= 5){
		i = mazepick(rows, w, h, hx, hy, 1, r);
		if(i < 0)
			i = mazepick(rows, w, h, hx, hy, 0, r);
		if(i >= 0)
			rows[i / w][i % w] = 'S';
	}
	prizes := 2 + depth / 3;
	for(; prizes > 0; prizes--){
		i = mazepick(rows, w, h, hx, hy, 1, r);
		if(i < 0)
			break;
		rows[i / w][i % w] = 'T';
	}

	# Doors with a handle on one side, through rock between two passages.
	for(ways := 2 + depth / 3; ways > 0; ways--){
		n := 0;
		took := -1;
		for(i = 0; i < w * h; i++){
			x := i % w;
			y = i / w;
			if(x < 2 || y < 2 || x > mw - 3 || y > mh - 3 || rows[y][x] != '#' ||
				inheart(x, y, hx, hy))
				continue;
			(ax, ay, bx, by) := (x - 1, y, x + 1, y);
			if((x & 1) == (y & 1))
				continue;	# a pillar, or no wall at all
			if(x & 1)
				(ax, ay, bx, by) = (x, y - 1, x, y + 1);
			if(rows[ay][ax] != '.' || rows[by][bx] != '.' ||
				abs(dist[ay * w + ax] - dist[by * w + bx]) < 8)
				continue;
			n++;
			if(rngmod->range(r, n) == 0)
				took = i;
		}
		if(took < 0)
			break;
		x := took % w;
		y = took / w;
		way := Explore->EAST;
		if(x & 1)
			way = Explore->SOUTH;
		if(rngmod->range(r, 2) == 0)
			way = (way + 2) % 4;
		rows[y][x] = '1' + way;
	}

	# Two dark stretches, away from the way in.
	for(k := 0; k < 2; k++){
		i = mazepick(rows, w, h, hx, hy, 0, r);
		if(i >= 0 && dist[i] > 5)
			darken(rows, w, h, i, 7 + rngmod->range(r, 5), dist);
	}

	# What the floor does to those who walk it.
	spins := 2 + depth / 4;
	if(spins > 4)
		spins = 4;
	for(k = 0; k < spins + 3; k++){
		i = mazepick(rows, w, h, hx, hy, 0, r);
		if(i < 0 || dist[i] < 4)
			continue;
		c := '^';
		if(k < spins)
			c = 'Z';
		rows[i / w][i % w] = c;
	}

	# Notices, for the signs of a story: on a wall to the north.
	for(notices := 0; notices < 4; notices++){
		n := 0;
		at := -1;
		for(i = w; i < w * h; i++){
			if(rows[i / w][i % w] != '.' || rows[i / w - 1][i % w] != '#' ||
				inheart(i % w, i / w, hx, hy))
				continue;
			n++;
			if(rngmod->range(r, n) == 0)
				at = i;
		}
		if(at < 0)
			break;
		rows[at / w][at % w] = 'N';
	}
	return joinmap(rows);
}

abs(n: int): int
{
	if(n < 0)
		return -n;
	return n;
}

inheart(x, y, hx, hy: int): int
{
	return x >= hx - 1 && x <= hx + 3 && y >= hy - 1 && y <= hy + 3;
}

deadend(rows: array of string, x, y: int): int
{
	n := 0;
	if(rows[y-1][x] == '#') n++;
	if(rows[y+1][x] == '#') n++;
	if(rows[y][x-1] == '#') n++;
	if(rows[y][x+1] == '#') n++;
	return n == 3;
}

# One of the maze's plain cells outside its heart, a dead end if ends.
mazepick(rows: array of string, w, h, hx, hy, ends: int, r: ref Rng->State): int
{
	n := 0;
	took := -1;
	for(i := 0; i < w * h; i++){
		x := i % w;
		y := i / w;
		if(rows[y][x] != '.' || inheart(x, y, hx, hy) || (ends && !deadend(rows, x, y)))
			continue;
		n++;
		if(rngmod->range(r, n) == 0)
			took = i;
	}
	return took;
}

# Put out the light over up to n plain cells that run on from one.
darken(rows: array of string, w, h, from, n: int, dist: array of int)
{
	q := array[w * h] of int;
	qh := qt := 0;
	q[qt++] = from;
	rows[from / w][from % w] = ',';
	while(qh < qt && qt < n){
		c := q[qh++];
		near := array[] of {c - w, c + 1, c + w, c - 1};
		for(d := 0; d < 4 && qt < n; d++){
			i := near[d];
			if(i < 0 || i >= w * h || rows[i / w][i % w] != '.' || dist[i] < 4)
				continue;
			rows[i / w][i % w] = ',';
			q[qt++] = i;
		}
	}
}

# Doors ('+') on the mouths of rooms, and a use for the gallery a ladder
# climbs to.  Drawn from a generator of their own once the floor is made,
# so nothing else on it moves for them.
adddoors(m: string, w, h, depth, fseed: int): string
{
	r := rngmod->new(big (fseed ^ 16r2D00A5));
	rows := splitmap(m);
	if(len rows != h)
		return m;
	furnishgallery(rows, w, h, r);
	want := 2 + depth / 2;
	if(want > 6)
		want = 6;
	for(; want > 0; want--){
		n := 0;
		for(y := 1; y < h - 1; y++)
			for(x := 1; x < w - 1; x++)
				if(doorcell(rows, x, y))
					n++;
		if(n == 0)
			break;
		k := rngmod->range(r, n);
		for(y = 1; y < h - 1 && k >= 0; y++)
			for(dx := 1; dx < w - 1 && k >= 0; dx++)
				if(doorcell(rows, dx, y) && k-- == 0)
					rows[y][dx] = '+';
	}
	return joinmap(rows);
}

# Where a door can hang: passage floor with rock on both sides, floor to
# stand on before and behind it, one of those in a room.
doorcell(rows: array of string, x, y: int): int
{
	if(rows[y][x] != '.')
		return 0;
	if(rows[y-1][x] == '#' && rows[y+1][x] == '#')
		return footing(rows[y][x-1]) && footing(rows[y][x+1]) &&
			(roomy(rows, x-1, y) || roomy(rows, x+1, y));
	if(rows[y][x-1] == '#' && rows[y][x+1] == '#')
		return footing(rows[y-1][x]) && footing(rows[y+1][x]) &&
			(roomy(rows, x, y-1) || roomy(rows, x, y+1));
	return 0;
}

footing(c: int): int
{
	case c {
	'.' or '^' or 'N' or 'T' or 'C' or 'L' or 'F' =>
		return 1;
	}
	return 0;
}

roomy(rows: array of string, x, y: int): int
{
	n := 0;
	for(yy := y - 1; yy <= y + 1; yy++)
		for(xx := x - 1; xx <= x + 1; xx++)
			if(yy >= 0 && yy < len rows && xx >= 0 && xx < len rows[yy] &&
				rows[yy][xx] != '#')
				n++;
	return n >= 5;
}

# The gallery is the ladder end in a four by three hall with rock all
# round.  A wall parts its far end off, with two chests in it: behind a
# door with a keeper ('M') between them, or behind an iron gate ('=')
# whose wheel ('J') is somewhere on the floor below.
furnishgallery(rows: array of string, w, h: int, r: ref Rng->State)
{
	furnishhall(rows, w, h, r);
	for(y := 2; y < h - 2; y++)
		for(x := 2; x < w - 3; x++){
			if(rows[y][x] != 'U' || !galleryat(rows, x - 1, y - 1, w, h))
				continue;
			if(rngmod->range(r, 2) == 0){
				rows[y][x+1] = '+';
				rows[y][x+2] = 'M';
			}else{
				(jx, jy) := wheelcell(rows, w, h, x, y, r);
				if(jx < 0)
					return;
				rows[jy][jx] = 'J';
				rows[y][x+1] = '=';
			}
			rows[y-1][x+1] = '#';
			rows[y+1][x+1] = '#';
			rows[y-1][x+2] = 'T';
			rows[y+1][x+2] = 'C';
			return;
		}
}

# A great hall's gallery too, where the rock past its nook goes deep enough:
# the chest is moved on behind a keeper's door, or a gate with one more by it.
furnishhall(rows: array of string, w, h: int, r: ref Rng->State)
{
	for(y := 1; y < h - 1; y++)
		for(x := 1; x < w - 1; x++){
			if(rows[y][x] != 'T' || (rows[y][x-1] != 'r' && rows[y][x+1] != 'r'))
				continue;
			dx := 1;
			if(rows[y][x+1] == 'r')
				dx = -1;
			for(k := 1; k <= 3; k++)
				for(j := y - 1; j <= y + 1; j++)
					if(x + k * dx < 0 || x + k * dx >= w || rows[j][x + k * dx] != '#')
						return;
			if(rngmod->range(r, 3) == 0)
				return;		# a chest and no more
			if(rngmod->range(r, 2) == 0){
				rows[y][x] = '+';
				rows[y][x + dx] = 'M';
				rows[y][x + 2 * dx] = 'T';
				return;
			}
			(jx, jy) := wheelcell(rows, w, h, x, y, r);
			if(jx < 0)
				return;
			rows[jy][jx] = 'J';
			rows[y][x] = '=';
			rows[y][x + dx] = 'T';
			rows[y][x + 2 * dx] = 'C';
			return;
		}
}

galleryat(rows: array of string, x0, y0, w, h: int): int
{
	if(x0 < 1 || y0 < 1 || x0 + 4 >= w || y0 + 3 >= h)
		return 0;
	for(y := y0 - 1; y <= y0 + 3; y++)
		for(x := x0 - 1; x <= x0 + 4; x++){
			edge := y == y0 - 1 || y == y0 + 3 || x == x0 - 1 || x == x0 + 4;
			if(edge != (rows[y][x] == '#'))
				return 0;
		}
	return 1;
}

# A plain cell in a room the party can walk to, clear of the gallery and
# of the way in, for a wheel; (-1, -1) with none.
wheelcell(rows: array of string, w, h, gx, gy: int, r: ref Rng->State): (int, int)
{
	ex := ey := -1;
	for(y := 0; y < h; y++)
		for(x := 0; x < w; x++)
			if(rows[y][x] == 'E' || (ex < 0 && rows[y][x] == ')')){
				ex = x;
				ey = y;
			}
	if(ex < 0)
		return (-1, -1);
	dist := walkdist(rows, w, h, ex, ey);
	n := 0;
	k := -1;
	for(pass := 0; pass < 2; pass++){
		if(pass == 1){
			if(n == 0)
				return (-1, -1);
			k = rngmod->range(r, n);
		}
		for(y = 1; y < h - 1; y++)
			for(x := 1; x < w - 1; x++){
				if(rows[y][x] != '.' || dist[y*w+x] < 4 || !roomy(rows, x, y))
					continue;
				# never before the stair up
				if(rows[y-1][x] == '<' || rows[y+1][x] == '<' || rows[y][x-1] == '<' || rows[y][x+1] == '<')
					continue;
				if(x >= gx - 1 && x <= gx + 2 && y >= gy - 1 && y <= gy + 1)
					continue;
				if(pass == 0)
					n++;
				else if(k-- == 0)
					return (x, y);
			}
	}
	return (-1, -1);
}

pensdoorcell(rows: array of string, x, y: int): int
{
	return rows[y][x] == '.' && rows[y-1][x] == '#' &&
		rows[y][x-1] == '.' && rows[y][x+1] == '.' &&
		rows[y+1][x] == '.';
}

splitmap(m: string): array of string
{
	n := 1;
	for(i := 0; i < len m; i++)
		if(m[i] == '\n')
			n++;
	rows := array[n] of string;
	k := 0;
	start := 0;
	for(i = 0; i <= len m; i++)
		if(i == len m || m[i] == '\n'){
			rows[k++] = m[start:i];
			start = i + 1;
		}
	return rows;
}

joinmap(rows: array of string): string
{
	out := "";
	for(y := 0; y < len rows; y++){
		if(y > 0)
			out += "\n";
		out += rows[y];
	}
	return out;
}

# The lower pens behind a floor's sealed door: halls of their own,
# made from that floor's seed, as deep as it, breeding the Pale
# Brood, with the First Litter in its fixed fight.  The stair, the
# portals, the camp, the levers and the notices are taken out: the
# pens are a lost place, and the one way out is the door (X) beside
# the way in.
PENSPREFIX: con "pens/";

pensfloor(cat: ref Data->Catalog, outer: ref Explore->Floor): ref Explore->Floor
{
	if(cat == nil || outer == nil)
		return nil;
	pf := datamod->findfloor(cat, "lower-pens");
	if(pf == nil)
		return nil;
	id := PENSPREFIX + outer.id;
	if(outer.roomseed == 0 || outer.depth <= 0){
		f := tofloor(pf);
		f.id = id;
		return f;
	}
	w := outer.width - 4;
	h := outer.height - 2;
	if(w < 15) w = 15;
	if(h < 11) h = 11;
	pseed := outer.roomseed ^ 16r50E115;
	if(pseed == 0)
		pseed = 16r50E115;
	rows := splitmap(nethackmap(w, h, outer.depth, 1, 0, 0, pseed));
	ex := -1; ey := -1;
	for(y := 0; y < len rows; y++)
		for(x := 0; x < len rows[y]; x++)
			case rows[y][x] {
			'>' or 'P' or 'S' or 'X' or 'N' or 'L' or 'Y' =>
				rows[y][x] = '.';
			'E' =>
				ex = x; ey = y;
			}
	if(ex >= 0){
		placed := 0;
		for(d := 0; d < 4 && !placed; d++){
			(dx, dy) := (0, 0);
			case d {
			0 => dx = 1;
			1 => dx = -1;
			2 => dy = 1;
			3 => dy = -1;
			}
			if(rows[ey+dy][ex+dx] == '.'){
				rows[ey+dy][ex+dx] = 'X';
				placed = 1;
			}
		}
	}
	# The First Litter waits in every pens: where the generator left
	# no fixed fight, it waits at the floor cell farthest in.
	haslitter := 0;
	for(y = 0; y < len rows; y++)
		for(lx := 0; lx < len rows[y]; lx++)
			if(rows[y][lx] == '!')
				haslitter = 1;
	if(!haslitter && ex >= 0){
		(fx, fy) := farthest(rows, w, h, ex, ey);
		if(fx >= 0)
			rows[fy][fx] = '!';
	}
	m := joinmap(rows);
	pchests: list of (int, string);
	for(y = 0; y < len rows; y++)
		for(cx := 0; cx < len rows[y]; cx++)
			if(rows[y][cx] == 'T' || rows[y][cx] == 'C')
				pchests = (y * w + cx, "loot") :: pchests;
	return ref Explore->Floor(id, pf.name + " (B" + string outer.depth + ")",
		outer.depth, w, h, pf.rate, pf.calm, pf.encounters,
		pf.fixedgroup, pchests, "", m, pf.material, pf.lightcolor,
		pf.lightpower, pf.lightrange, pf.ambient, pf.fog, pseed, 0, nil);
}

# The plain floor cell farthest from (sx, sy) by steps, going only
# where the party can walk without searching (no hidden doors).
farthest(rows: array of string, w, h, sx, sy: int): (int, int)
{
	dist := walkdist(rows, w, h, sx, sy);
	bx := -1; by := -1; bd := -1;
	for(d := 0; d < w * h; d++)
		if(dist[d] > bd && d / w < len rows && d % w < len rows[d / w] &&
			rows[d / w][d % w] == '.'){
			bd = dist[d];
			bx = d % w;
			by = d / w;
		}
	return (bx, by);
}

# Steps from (sx, sy) to every cell, -1 where the party cannot walk
# without searching or climbing.
walkdist(rows: array of string, w, h, sx, sy: int): array of int
{
	return walk(nil, rows, w, h, sx, sy);
}

# The same over all of a floor's levels, up and down its ladders.
walkall(f: ref Explore->Floor, rows: array of string, sx, sy: int): array of int
{
	return walk(f, rows, f.width, f.height, sx, sy);
}

walk(f: ref Explore->Floor, rows: array of string, w, h, sx, sy: int): array of int
{
	dist := array[w * h] of { * => -1 };
	q := array[w * h] of int;
	qh := 0;
	qt := 0;
	dist[sy * w + sx] = 0;
	q[qt++] = sy * w + sx;
	while(qh < qt){
		c := q[qh++];
		cx := c % w;
		cy := c / w;
		# a ladder to another level is not walked over
		if(dist[c] > 0 && (rows[cy][cx] == '(' || rows[cy][cx] == ')')){
			(lx, ly) := (-1, -1);
			if(f != nil)
				(lx, ly) = exploremod->ladder(f, cx, cy);
			if(lx < 0)
				continue;
			(cx, cy) = (lx, ly);
			if(dist[cy * w + cx] < 0)
				dist[cy * w + cx] = dist[c];
		}
		for(d := 0; d < 4; d++){
			nx := cx; ny := cy;
			case d {
			0 => nx++;
			1 => nx--;
			2 => ny++;
			3 => ny--;
			}
			if(nx < 0 || ny < 0 || nx >= w || ny >= h || ny >= len rows ||
				nx >= len rows[ny])
				continue;
			ch := rows[ny][nx];
			if(ch == '#' || ch == '~' || ch == 'D' || ch == 'O' || ch == 'K' || ch == '<' ||
				exploremod->oneway(ch) >= 0 || exploremod->ledge(rows[cy][cx], ch, ny - cy))
				continue;
			if(dist[ny * w + nx] < 0){
				dist[ny * w + nx] = dist[c] + 1;
				q[qt++] = ny * w + nx;
			}
		}
	}
	return dist;
}

# Through a sealed door into the lower pens: the floor it opens from
# is kept to come back to, as a shop's street is, and the pens keep
# their own state (a beaten First Litter stays beaten).
enterpens(g: ref State): string
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil || g.walk == nil)
		return "game: no run";
	if(g.returnwalk != nil)
		return "game: already inside";
	wk := g.walk;
	if(wk.y < 0 || wk.y >= len wk.rows || wk.x < 0 ||
		wk.x >= len wk.rows[wk.y] || wk.rows[wk.y][wk.x] != 'Y')
		return "game: no door to the pens here";
	pf := pensfloor(g.cat, wk.f);
	if(pf == nil)
		return "game: no pens";
	pw := exploremod->new(pf);
	if(pw == nil)
		return "game: cannot enter the pens";
	for(l := g.run.floors; l != nil; l = tl l)
		if((hd l).id == pf.id){
			pw = exploremod->newstate(pf, hd l, pw.x, pw.y,
				pw.facing, 0, 0);
			break;
		}
	if(pw == nil)
		return "game: bad pens state";
	sync(g);
	g.returnwalk = wk;
	g.walk = pw;
	sync(g);
	return nil;
}

ispens(id: string): int
{
	return len id > len PENSPREFIX && id[0:len PENSPREFIX] == PENSPREFIX;
}

tofloor(f: ref Data->Floor): ref Explore->Floor
{
	if(f == nil)
		return nil;
	return ref Explore->Floor(f.id, f.name, f.depth, f.width, f.height,
		f.rate, f.calm, f.encounters, f.fixedgroup, f.chests,
		f.boss, f.map, f.material, f.lightcolor, f.lightpower,
		f.lightrange, f.ambient, f.fog, f.roomseed, f.outdoor, nil);
}

replacefloor(l: list of ref Explore->FloorState,
	st: ref Explore->FloorState): list of ref Explore->FloorState
{
	if(l == nil)
		return st :: nil;
	f := hd l;
	if(f.id == st.id)
		return st :: tl l;
	return f :: replacefloor(tl l, st);
}

# A beaten boss's room on a floor with another below it is the
# way down: its cell becomes a stair.  Done again whenever the
# floor is made anew, as a saved run is, from its bossdone.
# Reports whether there was a floor below.
openbossdoor(g: ref State): int
{
	w := g.walk;
	if(w == nil || w.f == nil || w.state == nil || !w.state.bossdone || g.cat == nil)
		return 0;
	tseed := 0;
	if(g.run != nil)
		tseed = g.run.trailseed;
	if(nextfloorid(g.cat, tseed, w.f.id) == "")
		return 0;
	for(y := 0; y < len w.rows; y++)
		for(x := 0; x < len w.rows[y]; x++)
			if(w.rows[y][x] == 'B'){
				row := w.rows[y];
				row[x] = '>';
				w.rows[y] = row;
			}
	return 1;
}

sync(g: ref State)
{
	if(g == nil || g.walk == nil)
		return;
	openbossdoor(g);
	g.run.floor = g.walk.f.id;
	g.run.x = g.walk.x;
	g.run.y = g.walk.y;
	g.run.facing = g.walk.facing;
	g.run.steps = g.walk.steps;
	g.run.calmsteps = g.walk.calm;
	g.run.rng = rngmod->save(g.rng);
	g.run.floors = replacefloor(g.run.floors, g.walk.state);
}

# The board has work for three depths, about as deep as the party's level
# is good for.  It changes when the party has been down again.
BOARDWORK: con 3;
DEEPEST: con 8;	# every dungeon has this many floors at the least

offers(g: ref State): list of ref Save->Quest
{
	inits();
	if(g == nil || g.run == nil)
		return nil;
	r := rngmod->new(g.run.seed * big 31 + big g.run.trailseed * big 7 + big 90210);
	first := 1 + (partylevel(g.run.party) - 1) / 2;
	if(first > DEEPEST - BOARDWORK + 1)
		first = DEEPEST - BOARDWORK + 1;
	kind := rngmod->range(r, 3);
	out: list of ref Save->Quest;
	for(i := BOARDWORK - 1; i >= 0; i--){
		seed := 1 + rngmod->range(r, 1 << 30);
		depth := first + i;
		k := (kind + i) % 3;
		gold := 15 + 10 * depth;
		if(k == Save->QHUNT)
			gold += gold / 2;
		had := 0;
		for(l := g.run.quests; l != nil; l = tl l)
			if((hd l).seed == seed)
				had = 1;
		if(!had)
			out = ref Save->Quest(k, seed, depth, gold, Save->QTAKEN, 0, "") :: out;
	}
	return out;
}

takequest(g: ref State, q: ref Save->Quest)
{
	if(g == nil || g.run == nil || q == nil || q.name == "")
		return;
	q.state = Save->QTAKEN;
	g.run.quests = appendquest(g.run.quests, q);
}

appendquest(l: list of ref Save->Quest, q: ref Save->Quest): list of ref Save->Quest
{
	if(l == nil)
		return q :: nil;
	return hd l :: appendquest(tl l, q);
}

# Whether a floor of this run's dungeon has the quest on it: one still to
# do, or one done in this same dungeon, whose place must stay where it was.
questison(run: ref Save->Run, f: ref Explore->Floor, q: ref Save->Quest): int
{
	return f != nil && f.depth == q.depth && f.id != "town" && !f.outdoor &&
		(q.state == Save->QTAKEN || q.trail == run.trailseed);
}

# The cells of a floor's quests, by the quest: each a plain cell in the far
# half of what is reached on foot, off by itself where there is such a place.
questplaces(run: ref Save->Run, f: ref Explore->Floor): list of (int, ref Save->Quest)
{
	if(run == nil || f == nil || run.trailseed == 0 || run.quests == nil)
		return nil;
	out: list of (int, ref Save->Quest);
	rows: array of string;
	dist: array of int;
	w := f.width;
	for(l := run.quests; l != nil; l = tl l){
		q := hd l;
		if(!questison(run, f, q))
			continue;
		if(rows == nil){
			rows = splitmap(f.map);
			for(y := 0; y < len rows && dist == nil; y++)
				for(x := 0; x < len rows[y]; x++)
					if(rows[y][x] == 'E'){
						dist = walkall(f, rows, x, y);
						break;
					}
			if(dist == nil)
				return nil;
		}
		at := farcell(rows, dist, w, f.height, q.seed);
		if(at < 0)
			continue;
		rows[at / w][at % w] = '*';	# taken
		out = (at, q) :: out;
	}
	return out;
}

# A plain cell in the far half of what is reached on foot, off by itself
# where there is such a place; -1 with none.
farcell(rows: array of string, dist: array of int, w, h, seed: int): int
{
	far := 0;
	for(i := 0; i < len dist; i++)
		if(dist[i] > far)
			far = dist[i];
	r := rngmod->new(big seed);
	n := 0;
	at := -1;
	for(ends := 1; ends >= 0 && at < 0; ends--)
		for(i = w; i < w * (h - 1); i++){
			x := i % w;
			y := i / w;
			if(x < 1 || x > w - 2 || rows[y][x] != '.' || dist[i] * 2 < far ||
				(ends && !deadend(rows, x, y)))
				continue;
			n++;
			if(rngmod->range(r, n) == 0)
				at = i;
		}
	return at;
}

# What the public house has told the party lies on a floor: "cache", the
# depth, and the seed of the party that left it.  A true tale's truth is 1
# until it is dug up, then the dungeon it was dug up in, whose floors keep
# the place; a liar's is 0 and then less than nothing.
cacheon(run: ref Save->Run, f: ref Explore->Floor, m: ref Save->Rumor): int
{
	(n, l) := sys->tokenize(m.topic, ":");
	if(n != 3 || hd l != "cache" || int hd tl l != f.depth)
		return 0;
	if(m.truth != 0 && m.truth != 1 && m.truth != run.trailseed && m.truth != -run.trailseed)
		return 0;
	return int hd tl tl l;
}

# The cells of a floor's caches, by the rumour: a map with its quests put in.
cacheplaces(run: ref Save->Run, f: ref Explore->Floor, map: string): list of (int, ref Save->Rumor)
{
	if(run == nil || f == nil || run.trailseed == 0 || f.id == "town" || f.outdoor || f.depth < 1)
		return nil;
	out: list of (int, ref Save->Rumor);
	rows: array of string;
	dist: array of int;
	for(l := run.rumors; l != nil; l = tl l){
		seed := cacheon(run, f, hd l);
		if(seed <= 0)
			continue;
		if(rows == nil){
			rows = splitmap(map);
			for(y := 0; y < len rows && dist == nil; y++)
				for(x := 0; x < len rows[y]; x++)
					if(rows[y][x] == 'E'){
						dist = walkall(f, rows, x, y);
						break;
					}
			if(dist == nil)
				return nil;
		}
		at := farcell(rows, dist, f.width, f.height, seed);
		if(at < 0)
			continue;
		rows[at / f.width][at % f.width] = '*';
		out = (at, hd l) :: out;
	}
	return out;
}

cachefound(g: ref State, index: int): (int, ref Rules->Item)
{
	inits();
	if(g == nil || g.run == nil || g.walk == nil)
		return (-1, nil);
	f := g.walk.f;
	m := f.map;
	for(i := 0; i < len m; i++)
		if(m[i] == 'b')
			m[i] = '.';
	for(l := cacheplaces(g.run, f, m); l != nil; l = tl l){
		(at, tale) := hd l;
		if(at != index)
			continue;
		if(tale.truth == 0){
			tale.truth = -g.run.trailseed;
			return (0, nil);
		}
		if(tale.truth != 1)
			return (-1, nil);
		tale.truth = g.run.trailseed;
		it := pubmod->prize(g.cat, cacheon(g.run, f, tale), f.depth);
		if(it != nil)
			g.run.bag = bagadd(g.run.bag, it.id, 1);
		g.run.gold += 10 * f.depth;
		return (1, it);
	}
	return (-1, nil);
}

questcells(run: ref Save->Run, f: ref Explore->Floor): ref Explore->Floor
{
	nf := questsonly(run, f);
	if(nf == nil)
		return nil;
	cl := cacheplaces(run, nf, nf.map);
	if(cl == nil)
		return nf;
	rows := splitmap(nf.map);
	for(; cl != nil; cl = tl cl){
		(at, nil) := hd cl;
		rows[at / nf.width][at % nf.width] = 'b';
	}
	nf = ref *nf;
	nf.map = joinmap(rows);
	return nf;
}

questsonly(run: ref Save->Run, f: ref Explore->Floor): ref Explore->Floor
{
	pl := questplaces(run, f);
	if(pl == nil)
		return f;
	rows := splitmap(f.map);
	for(; pl != nil; pl = tl pl){
		(at, q) := hd pl;
		c := 'h';
		if(q.kind == Save->QFETCH)
			c = 'g';
		else if(q.kind == Save->QFIND)
			c = 'v';
		rows[at / f.width][at % f.width] = c;
	}
	nf := ref *f;
	nf.map = joinmap(rows);
	return nf;
}

# The quest whose cell this is, on a floor questcells has been over: its
# places are found again as they were, with the quests' own cells plain.
questat(run: ref Save->Run, f: ref Explore->Floor, index: int): ref Save->Quest
{
	if(run == nil || f == nil)
		return nil;
	bare := ref *f;
	m := f.map;
	for(i := 0; i < len m; i++)
		if(m[i] == 'h' || m[i] == 'g' || m[i] == 'v' || m[i] == 'b')
			m[i] = '.';
	bare.map = m;
	for(l := questplaces(run, bare); l != nil; l = tl l){
		(at, q) := hd l;
		if(at == index)
			return q;
	}
	return nil;
}

questhere(g: ref State): list of ref Save->Quest
{
	out: list of ref Save->Quest;
	if(g == nil || g.run == nil || g.walk == nil)
		return nil;
	for(l := g.run.quests; l != nil; l = tl l)
		if((hd l).state == Save->QTAKEN && questison(g.run, g.walk.f, hd l))
			out = hd l :: out;
	return out;
}

questfound(g: ref State, index: int): ref Save->Quest
{
	inits();
	if(g == nil || g.run == nil || g.walk == nil)
		return nil;
	q := questat(g.run, g.walk.f, index);
	if(q == nil || q.state != Save->QTAKEN)
		return nil;
	q.state = Save->QDONE;
	q.trail = g.run.trailseed;
	return q;
}

# Pay what is done: its gold, and a piece of gear as good as the floor it
# was on, rare for a hunt.  What was paid before the last trip is forgotten.
payquests(g: ref State): list of (ref Save->Quest, string)
{
	inits();
	if(g == nil || g.run == nil)
		return nil;
	out: list of (ref Save->Quest, string);
	keep: list of ref Save->Quest;
	for(l := g.run.quests; l != nil; l = tl l){
		q := hd l;
		if(q.state == Save->QPAID && q.trail != g.run.trailseed)
			continue;
		if(q.state == Save->QDONE){
			q.state = Save->QPAID;
			q.trail = g.run.trailseed;	# it is off the board till they go down again
			g.run.gold += q.gold;
			forced := "";
			if(q.kind == Save->QHUNT)
				forced = "rare";
			prize := "";
			li := genloot(g, q.depth + 1, forced);
			if(li != nil){
				g.run.bag = bagadd(g.run.bag, li.id, 1);
				prize = li.name;
			}
			out = (q, prize) :: out;
		}
		keep = appendquest(keep, q);
	}
	g.run.quests = keep;
	return out;
}

# Whether a floor is not the one a save was made on: of another size, or
# rock where the party stood or over much of what it had mapped.  It is
# then begun again from its entry.
remade(fl: ref Explore->Floor, fs: ref Explore->FloorState, x, y: int): int
{
	rows := splitmap(fl.map);
	if(len fs.seen != len rows || y < 0 || y >= len rows || x < 0 || x >= len rows[y])
		return 1;
	if(fl.depth <= 0)
		return 0;
	if(rows[y][x] == '#' || rows[y][x] == 'O')
		return 1;
	n := 0;
	for(j := 0; j < len rows; j++)
		for(i := 0; i < len rows[j] && i < len fs.seen[j]; i++)
			if((rows[j][i] == '#' || rows[j][i] == 'O') && fs.seen[j][i] != rows[j][i] && fs.seen[j][i] != ' ')
				n++;
	return n > 12;
}

loadrun(cat: ref Data->Catalog, dir: string): (ref State, string)
{
	inits();
	if(savemod == nil || datamod == nil || exploremod == nil || rngmod == nil)
		return (nil, "game: cannot load modules");
	(run, err) := savemod->loaddir(dir);
	if(err != nil)
		return (nil, err);
	if(run == nil)
		return (nil, "game: no run");
	for(ll := run.loot; ll != nil; ll = tl ll){
		li := hd ll;
		if(datamod->finditem(cat, li.id) == nil)
			cat.items = li :: cat.items;
	}
	# What is worn counts by what it is now, whatever the save was made with.
	for(pi := 0; pi < len run.party; pi++)
		if(run.party[pi] != nil && run.party[pi].c != nil)
			recomputebonus(run.party[pi].c, cat);
	rng := rngmod->restore(run.rng);
	if(rng == nil)
		return (nil, "game: bad rng");
	fs: ref Explore->FloorState;
	for(l := run.floors; l != nil; l = tl l)
		if((hd l).id == run.floor)
			fs = hd l;
	fl: ref Explore->Floor;
	owalk: ref Explore->Walk;
	if(run.floor == "town"){
		fl = townfloor(cat, run.seed);
	}else if(run.floor == "trail" || run.floor == "trail-return"){
		(tfl, dsx, dsy, dex, dey) := trailfloor(run.trailseed,
			run.trailmode);
		fl = tfl;
	}else if(ispens(run.floor)){
		# Saved in the pens: build the floor their door is on, to
		# come back to, standing at the door.
		oid := run.floor[len PENSPREFIX:];
		ofs: ref Explore->FloorState;
		for(ol := run.floors; ol != nil; ol = tl ol)
			if((hd ol).id == oid)
				ofs = hd ol;
		ow := 0; oh := 0;
		if(ofs != nil && len ofs.seen > 0){
			oh = len ofs.seen;
			ow = len ofs.seen[0];
		}
		ofl := questcells(run, dungeonfloor(cat, oid, run.trailseed, ow, oh));
		if(ofl == nil)
			return (nil, "game: unknown floor "+oid);
		orows := splitmap(ofl.map);
		dx := -1; dy := -1;
		for(yy := 0; yy < len orows; yy++)
			for(xx := 0; xx < len orows[yy]; xx++)
				if(orows[yy][xx] == 'Y'){
					dx = xx; dy = yy;
				}
		if(ofs != nil && len ofs.seen != len orows)
			ofs = nil;
		if(ofs == nil)
			ofs = exploremod->new(ofl).state;
		if(dx < 0){
			# The floor was made anew without that door: the
			# party stands at its entry instead.
			fl = ofl;
			fs = nil;
		}else{
			owalk = exploremod->newstate(ofl, ofs, dx, dy, Explore->NORTH, 0, 0);
			if(owalk == nil)
				return (nil, "game: bad floor state");
			fl = pensfloor(cat, ofl);
		}
	}else{
		ow := 0; oh := 0;
		if(fs != nil && len fs.seen > 0){
			oh = len fs.seen;
			ow = len fs.seen[0];
		}
		fl = questcells(run, dungeonfloor(cat, run.floor, run.trailseed, ow, oh));
	}
	if(fl == nil)
		return (nil, "game: unknown floor "+run.floor);
	walk: ref Explore->Walk;
	if(fs == nil || remade(fl, fs, run.x, run.y))
		walk = exploremod->new(fl);
	else
		walk = exploremod->newstate(fl, fs, run.x, run.y, run.facing,
			run.steps, run.calmsteps);
	if(walk == nil)
		return (nil, "game: bad floor state");
	g := ref State(cat, run, walk, owalk, rng, nil, nil, nil, nil);
	openbossdoor(g);
	return (g, nil);
}

appendstr(l: list of string, s: string): list of string
{
	if(l == nil)
		return s :: nil;
	return hd l :: appendstr(tl l, s);
}

listcountstr(l: list of string): int
{
	n := 0;
	for(; l != nil; l = tl l)
		n++;
	return n;
}

newrun(cat: ref Data->Catalog, seed: big): (ref State, string)
{
	inits();
	if(cat == nil)
		return (nil, "game: no catalog");
	callings := "warden" :: "wayfarer" :: "arcwright" :: "mender" :: nil;
	names: list of string;
	if(datamod->namecount(cat) < 4)
		return (nil, "game: need four names");
	for(i := 0; i < 4; i++)
		names = appendstr(names, datamod->nameat(cat, i));
	return newrunwith(cat, seed, callings, names);
}

equipkit(c: ref Rules->Character, it: ref Rules->Item): int
{
	case it.slot {
	"weapon" =>
		if(c.weapon == ""){
			c.weapon = it.id;
			return 1;
		}
	"armor" =>
		if(c.armor == ""){
			c.armor = it.id;
			return 1;
		}
	"charm" =>
		if(c.charm == ""){
			c.charm = it.id;
			return 1;
		}
	"helm" =>
		if(c.helm == ""){
			c.helm = it.id;
			return 1;
		}
	"gloves" =>
		if(c.gloves == ""){
			c.gloves = it.id;
			return 1;
		}
	"boots" =>
		if(c.boots == ""){
			c.boots = it.id;
			return 1;
		}
	}
	return 0;
}

newrunwith(cat: ref Data->Catalog, seed: big,
	callings, names: list of string): (ref State, string)
{
	inits();
	if(cat == nil || rulesmod == nil || exploremod == nil || rngmod == nil)
		return (nil, "game: cannot load modules");
	np := listcountstr(callings);
	if(np != listcountstr(names))
		return (nil, "game: party names do not match callings");
	if(np < 3 || np > 4)
		return (nil, "game: party must have three or four members");
	fl := tofloor(datamod->findfloor(cat, "upper-stair"));
	if(fl == nil)
		return (nil, "game: missing upper-stair");
	walk := exploremod->new(fl);
	rng := rngmod->new(seed);
	if(walk == nil || rng == nil)
		return (nil, "game: cannot start run");
	party := array[np] of ref Save->Member;
	bag: list of (string, int);
	cl := callings;
	nl := names;
	for(i := 0; i < np; i++){
		cid := hd cl;
		nm := hd nl;
		c := datamod->findcalling(cat, cid);
		if(c == nil)
			return (nil, "game: unknown calling "+cid);
		if(nm == "")
			return (nil, "game: empty name");
		abils: list of string;
		if(c.ability != "")
			abils = c.ability :: nil;
		party[i] = ref Save->Member(
			rulesmod->newcharacter(nm, c.name, c.stats, c.ability),
			abils);
		for(kl := c.kit; kl != nil; kl = tl kl){
			id := hd kl;
			it := datamod->finditem(cat, id);
			if(it == nil)
				return (nil, "game: unknown kit item "+id);
			if(!equipkit(party[i].c, it))
				bag = bagadd(bag, id, 1);
		}
		recomputebonus(party[i].c, cat);
		c0 := party[i].c;
		c0.hp = rulesmod->charmaxhp(c0);
		c0.magic = rulesmod->charmaxmagic(c0);
		c0.psycho = rulesmod->charmaxpsycho(c0);
		cl = tl cl;
		nl = tl nl;
	}
	bag = bagadd(bag, "waystone", 1);
	run := ref Save->Run(seed, rngmod->save(rng), 0, fl.id,
		walk.x, walk.y, walk.facing, walk.steps, walk.calm, 0, 0, 0,
		big 0, party, bag, walk.state :: nil, nil, nil, nil, nil, nil);
	return (ref State(cat, run, walk, nil, rng, nil, nil, nil, nil), nil);
}

bagid(bag: list of (string, int), index: int): string
{
	for(; bag != nil && index > 0; bag = tl bag)
		index--;
	if(bag == nil)
		return "";
	return (hd bag).t0;
}

bagAction(g: ref State, kind, index, member: int): string
{
	inits();
	if(g == nil || g.run == nil)
		return "no run";
	id := bagid(g.run.bag, index);
	if(id == "")
		return "no such item";
	if(kind == BAG_USE)
		return use(g, member, id);
	if(kind == BAG_EQUIP)
		return equip(g, member, id);
	return "unknown bag action";
}

save(g: ref State, dir: string): string
{
	inits();
	if(g == nil || g.run == nil || g.walk == nil || g.rng == nil)
		return "game: no run";
	sync(g);
	return savemod->store(dir, g.run);
}

max(a, b: int): int
{
	if(a > b)
		return a;
	return b;
}

bagcount(bag: list of (string, int), id: string): int
{
	for(; bag != nil; bag = tl bag){
		(sid, n) := hd bag;
		if(sid == id)
			return n;
	}
	return 0;
}

appendstack(l: list of (string, int), kv: (string, int)): list of (string, int)
{
	if(l == nil)
		return kv :: nil;
	return hd l :: appendstack(tl l, kv);
}

bagadd(bag: list of (string, int), id: string, n: int): list of (string, int)
{
	out: list of (string, int);
	found := 0;
	for(l := bag; l != nil; l = tl l){
		(sid, cnt) := hd l;
		if(sid == id){
			out = appendstack(out, (sid, cnt+n));
			found = 1;
		}else
			out = appendstack(out, hd l);
	}
	if(!found)
		out = appendstack(out, (id, n));
	return out;
}

bagtake(bag: list of (string, int), id: string, n: int): list of (string, int)
{
	out: list of (string, int);
	for(l := bag; l != nil; l = tl l){
		(sid, cnt) := hd l;
		if(sid == id){
			cnt -= n;
			if(cnt <= 0)
				continue;
		}
		out = appendstack(out, (sid, cnt));
	}
	return out;
}

recomputebonus(c: ref Rules->Character, cat: ref Data->Catalog)
{
	b := Rules->Stats(0, 0, 0, 0, 0);
	shield := 0;
	ids := c.weapon :: c.armor :: c.charm :: c.helm :: c.boots ::
		c.gloves :: c.ring :: c.amulet :: nil;
	for(; ids != nil; ids = tl ids){
		it := datamod->finditem(cat, hd ids);
		if(it != nil){
			shield += it.defense;
			b.physical += it.physical;
			b.agility += it.agility;
			b.willpower += it.willpower;
			b.charisma += it.charisma;
			b.intelligence += it.intelligence;
		}
	}
	c.bonus = b;
	c.shield = shield;
	rulesmod->clampcurrent(c);
}

# The least a thing betters another by to be advised in its stead: a point of
# the stat someone lives by.
WORTHIT: con 4;

# What someone has on in a thing's place.
wornin(c: ref Rules->Character, slot: string): string
{
	case slot {
	"weapon" =>	return c.weapon;
	"armor" =>	return c.armor;
	"charm" =>	return c.charm;
	"helm" =>	return c.helm;
	"boots" =>	return c.boots;
	"gloves" =>	return c.gloves;
	"ring" =>	return c.ring;
	"amulet" =>	return c.amulet;
	}
	return "";
}

puton(c: ref Rules->Character, slot, item: string)
{
	case slot {
	"weapon" =>	c.weapon = item;
	"armor" =>	c.armor = item;
	"charm" =>	c.charm = item;
	"helm" =>	c.helm = item;
	"boots" =>	c.boots = item;
	"gloves" =>	c.gloves = item;
	"ring" =>	c.ring = item;
	"amulet" =>	c.amulet = item;
	}
}

# The kind of weapon someone's own strikes are struck with, when it is in
# their hand and they have such a strike; or "".
struckwith(cat: ref Data->Catalog, c: ref Rules->Character): string
{
	it := datamod->finditem(cat, c.weapon);
	if(it == nil || it.wtype == "")
		return "";
	for(l := cat.abilities; l != nil; l = tl l)
		if((hd l).arm == it.wtype && rulesmod->classmatch((hd l).owner, c.calling) && rulesmod->canuse(c, hd l))
			return it.wtype;
	return "";
}

# What someone's gear is worth to them: the harm of their plain attack, and
# the stats it gives, those they live by before the rest, and its shield.
gearworth(cat: ref Data->Catalog, c: ref Rules->Character): int
{
	ab := battlemod->basic(cat, c);
	blow := rulesmod->attackpower(c, ab) * ab.accuracy / 25;
	first := second := -1;
	if(rulesmod->classmatch("warden", c.calling))
		(first, second) = (Rules->PHY, Rules->WIL);
	else if(rulesmod->classmatch("wayfarer", c.calling)){
		(first, second) = (Rules->AGI, Rules->CHA);
		blow = blow * 3 / 2;	# the other hand strikes too
	}else if(rulesmod->classmatch("arcwright", c.calling))
		(first, second) = (Rules->INT, Rules->CHA);
	else if(rulesmod->classmatch("cantor", c.calling))
		(first, second) = (Rules->CHA, Rules->WIL);
	else if(rulesmod->classmatch("mender", c.calling))
		(first, second) = (Rules->WIL, Rules->INT);
	v := blow + 4 * c.shield;
	arm := struckwith(cat, c);
	for(i := 0; i < Rules->STATS; i++){
		k := 1;
		if(i == first || i == Rules->PHY && arm != "")
			k = 4;
		else if(i == second || i == Rules->PHY || i == Rules->WIL)
			k = 3;
		v += k * rulesmod->getstat(c.bonus, i);
	}
	return v;
}

betters(g: ref State, member: int, it: ref Rules->Item): int
{
	inits();
	if(g == nil || g.run == nil || it == nil || member < 0 || member >= len g.run.party)
		return 0;
	m := g.run.party[member];
	if(m == nil || m.c == nil || it.slot == "" || rulesmod->unfit(m.c, it) != "" ||
		wornin(m.c, it.slot) == it.id)
		return 0;
	# Nobody is told to put down what their own strikes are struck with.
	arm := struckwith(g.cat, m.c);
	if(it.slot == "weapon" && arm != "" && it.wtype != arm)
		return 0;
	now := ref *m.c;
	now.effects = nil;
	recomputebonus(now, g.cat);
	then := ref *now;
	puton(then, it.slot, it.id);
	recomputebonus(then, g.cat);
	return gearworth(g.cat, then) - gearworth(g.cat, now);
}

bestfor(g: ref State, it: ref Rules->Item): (int, string)
{
	inits();
	if(g == nil || g.run == nil || it == nil)
		return (-1, "");
	(who, most) := (-1, 0);
	for(i := 0; i < len g.run.party; i++){
		n := betters(g, i, it);
		# What is hardly better than what they have on is not worth the gold.
		if(n < WORTHIT && g.run.party[i] != nil && g.run.party[i].c != nil &&
			wornin(g.run.party[i].c, it.slot) != "")
			continue;
		if(n > most)
			(who, most) = (i, n);
	}
	if(who < 0)
		return (-1, "");
	old := datamod->finditem(g.cat, wornin(g.run.party[who].c, it.slot));
	if(old == nil)
		return (who, "");
	return (who, old.name);
}

equip(g: ref State, member: int, item: string): string
{
	inits();
	if(g == nil || g.run == nil || member < 0 || member >= len g.run.party)
		return "no such member";
	m := g.run.party[member];
	if(m == nil || m.c == nil)
		return "no such member";
	it := datamod->finditem(g.cat, item);
	if(it == nil)
		return "no such item";
	if(it.slot != "weapon" && it.slot != "armor" && it.slot != "charm" &&
		it.slot != "helm" && it.slot != "boots" && it.slot != "gloves" &&
		it.slot != "ring" && it.slot != "amulet")
		return "item is not equipment";
	short := rulesmod->unfit(m.c, it);
	if(short != "")
		return short;
	if(bagcount(g.run.bag, item) <= 0)
		return "item not carried";
	old := wornin(m.c, it.slot);
	g.run.bag = bagtake(g.run.bag, item, 1);
	if(old != "")
		g.run.bag = bagadd(g.run.bag, old, 1);
	puton(m.c, it.slot, item);
	recomputebonus(m.c, g.cat);
	return nil;
}

use(g: ref State, member: int, item: string): string
{
	inits();
	if(g == nil || g.run == nil || member < 0 || member >= len g.run.party)
		return "no such member";
	m := g.run.party[member];
	if(m == nil || m.c == nil)
		return "no such member";
	if(bagcount(g.run.bag, item) <= 0)
		return "item not carried";
	it := datamod->finditem(g.cat, item);
	if(it == nil || it.use == "")
		return "item cannot be used";
	if(it.use == "recall"){
		g.run.bag = bagtake(g.run.bag, item, 1);
		return "recall";
	}
	c := m.c;
	if(len it.use > 5 && it.use[0:5] == "heal:"){
		if(c.hp <= 0)
			return "cannot heal a downed member";
		n := datamod->parseint(it.use[5:], 0);
		c.hp = rulesmod->clamp(c.hp + n, 0, rulesmod->charmaxhp(c));
	}else if(len it.use > 14 && it.use[0:14] == "restore-magic:"){
		if(c.hp <= 0)
			return "cannot restore a downed member";
		n := datamod->parseint(it.use[14:], 0);
		c.magic = rulesmod->clamp(c.magic + n, 0, rulesmod->charmaxmagic(c));
	}else if(len it.use > 15 && it.use[0:15] == "restore-psycho:"){
		if(c.hp <= 0)
			return "cannot restore a downed member";
		n := datamod->parseint(it.use[15:], 0);
		c.psycho = rulesmod->clamp(c.psycho + n, 0, rulesmod->charmaxpsycho(c));
	}else if(len it.use > 6 && it.use[0:6] == "drink:"){
		if(c.hp <= 0)
			return "cannot pour it into a downed member";
		(mp, pp, after) := rulesmod->pour(it.use);
		c.magic = rulesmod->clamp(c.magic + mp, 0, rulesmod->charmaxmagic(c));
		c.psycho = rulesmod->clamp(c.psycho + pp, 0, rulesmod->charmaxpsycho(c));
		# It is still in them at the next fight, unless they sleep it off.
		for(; after != nil; after = tl after)
			rulesmod->addeffect(c, datamod->findeffect(g.cat, hd after));
	}else if(it.use == "cleanse"){
		if(c.hp <= 0)
			return "cannot cleanse a downed member";
		rulesmod->cleareffects(c);
	}else if((up := rulesmod->raising(it.use)) > 0){
		if(c.hp > 0)
			return "member is not downed";
		c.hp = max(1, rulesmod->charmaxhp(c) * up / 100);
	}else
		return "item cannot be used here";
	g.run.bag = bagtake(g.run.bag, item, 1);
	return nil;
}

menu(g: ref State, action, dir: string): (ref State, string)
{
	inits();
	if(g == nil)
		return (nil, "game: no run");
	if(action == "save"){
		e := save(g, dir);
		if(e != nil)
			return (g, e);
		return (g, nil);
	}
	if(action == "load"){
		(r, e) := loadrun(g.cat, dir);
		if(e != nil)
			return (g, e);
		return (r, nil);
	}
	return (g, "game: unknown menu action");
}

appendenemy(a: array of ref Data->Enemy, e: ref Data->Enemy): array of ref Data->Enemy
{
	n := array[len a + 1] of ref Data->Enemy;
	n[0:] = a;
	n[len a] = e;
	return n;
}


holderclaimed(g: ref State, floorid: string): int
{
	if(g == nil || g.run == nil)
		return 0;
	for(l := g.run.rumors; l != nil; l = tl l){
		r := hd l;
		if(r.npcid == "holder" && r.topic == "holder:"+floorid)
			return 1;
	}
	return 0;
}

startbattle(g: ref State, step: ref Explore->Step): string
{
	inits();
	if(g == nil || step == nil)
		return "no encounter";
	if(step.kind != Explore->ENCOUNTER && step.kind != Explore->FIXED &&
		step.kind != Explore->BOSS)
		return "not an encounter";
	if(battlemod == nil || flowmod == nil)
		return "battle modules missing";
	ids: list of string;
	group := datamod->findencounter(g.cat, step.encounter);
	if(group != nil){
		ids = group.enemies;
	}else{
		for(i := 0; i < step.count; i++)
			ids = step.encounter :: ids;
	}
	depth := 1;
	if(g.walk != nil && g.walk.f != nil)
		depth = g.walk.f.depth;
	(flo, fhi) := battlemod->foelevels(depth);
	enemies: array of ref Data->Enemy;
	for(; ids != nil; ids = tl ids){
		e := datamod->findenemy(g.cat, hd ids);
		if(e == nil)
			return "unknown enemy "+hd ids;
		enemies = appendenemy(enemies, e);
	}
	if(len enemies == 0)
		return "empty encounter";
	# A super monster leads ordinary encounters on its floor
	# until it is killed, in the place of one of the pack
	# (or beside a lone one): named, tougher, carrying the
	# rumored item (paid out in endbattle).
	if(step.kind == Explore->ENCOUNTER && step.item != "passenger" && g.walk != nil &&
			g.walk.f != nil && rumormod != nil &&
			!holderclaimed(g, g.walk.f.id)){
		hold := rumormod->holder(g.cat, g.walk.f);
		base: ref Data->Enemy;
		if(hold != nil)
			base = datamod->findenemy(g.cat, hold.enemyid);
		if(base != nil){
			ns := base.stats;
			ns.physical += 2;
			ns.agility += 1;
			up := ref Data->Enemy(base.id, hold.name, ns,
				base.hmin * 3 / 2, base.hmax * 3 / 2,
				base.hfixed * 3 / 2,
				base.abilities, base.ai, base.target,
				base.loot,
				"It carries the " + hold.itemname + ".",
				base.xp, base.gmin * 2, base.gmax * 2,
				0, base.shape, 0, base.level);
			if(len enemies == 1)
				enemies = appendenemy(enemies, enemies[0]);
			# Leader goes first in the line.
			enemies[0] = up;
		}
	}
	# A gallery's keeper: one of the floor's own, named, and as much
	# tougher as a super monster is, with a plain one at its side.
	if(step.item == "keeper"){
		base := enemies[0];
		ks := base.stats;
		ks.physical += 2;
		ks.agility += 1;
		keeper := ref *base;
		keeper.name = "Gallery Keeper";
		keeper.stats = ks;
		keeper.hmin = base.hmin * 3 / 2;
		keeper.hmax = base.hmax * 3 / 2;
		keeper.hfixed = base.hfixed * 3 / 2;
		keeper.gmin = base.gmin * 2;
		keeper.gmax = base.gmax * 2;
		enemies = array[] of { keeper, base };
	}
	# A hunt's beast has the board's name for it, and is stronger yet.
	if(step.item == "hunt" && (hq := questat(g.run, g.walk.f, step.index)) != nil){
		base := enemies[0];
		hs := base.stats;
		hs.physical += 3;
		hs.agility += 1;
		beast := ref *base;
		beast.name = hq.name;
		beast.stats = hs;
		beast.hmin = base.hmin * 2;
		beast.hmax = base.hmax * 2;
		beast.hfixed = base.hfixed * 2;
		beast.gmin = base.gmin * 2;
		beast.gmax = base.gmax * 2;
		enemies = array[] of { beast, base };
	}
	if(step.item == "passenger" && g.walk != nil)
		enemies[0] = passenger(g, enemies[0]);
	for(k := 0; k < len enemies; k++){
		# Each its own level of the floor's; a boss the middle one.
		flv := (flo + fhi) / 2;
		if(!enemies[k].boss && g.rng != nil)
			flv = flo + rngmod->range(g.rng, fhi - flo + 1);
		enemies[k] = battlemod->grown(enemies[k], flv, len enemies);
	}
	party := array[len g.run.party] of ref Battle->Member;
	for(i := 0; i < len party; i++){
		m := g.run.party[i];
		party[i] = ref Battle->Member(m.c, m.abilities);
	}
	bag := battlemod->newbag();
	for(l := g.run.bag; l != nil; l = tl l){
		(id, n) := hd l;
		battlemod->bagadd(bag, id, n);
	}
	b := battlemod->start(party, enemies, g.cat, bag, g.rng);
	if(b == nil)
		return "battle did not start";
	# It fights from the wall it was on.
	if(step.item == "passenger" && (wall := datamod->findeffect(g.cat, "in-the-wall")) != nil)
		rulesmod->addeffect(b.units[len b.units - 1].c, wall);
	g.battle = b;
	g.flow = flowmod->new(b);
	g.bst = step;
	return nil;
}

hauntid(f: ref Explore->Floor): string
{
	return "passenger:" + f.id + ":" + string f.depth + ":" + string f.roomseed;
}

haunted(g: ref State): big
{
	inits();
	if(g == nil || g.run == nil || g.walk == nil || g.walk.f == nil)
		return big 0;
	f := g.walk.f;
	if(f.id == "town" || f.outdoor || f.depth < 2 || len f.levels > 1)
		return big 0;
	id := hauntid(f);
	for(l := g.run.rumors; l != nil; l = tl l)
		if((hd l).npcid == "passenger" && (hd l).topic == id)
			return big 0;
	seed := g.run.seed * big 31 + big idhash(id);
	n := int ((big rngmod->nextu(rngmod->new(seed)) * big 100) >> 31);
	if(n < 0 || n >= HAUNTS)
		return big 0;
	if(seed == big 0)
		seed = big 1;
	return seed;
}

# The passenger as this floor has it.
passenger(g: ref State, base: ref Data->Enemy): ref Data->Enemy
{
	p := ref *base;
	for(l := g.walk.f.encounters; l != nil; l = tl l){
		ids: list of string;
		group := datamod->findencounter(g.cat, (hd l).t0);
		if(group != nil)
			ids = group.enemies;
		else
			ids = (hd l).t0 :: nil;
		for(; ids != nil; ids = tl ids){
			e := datamod->findenemy(g.cat, hd ids);
			if(e == nil || e.boss)
				continue;
			p.hmin = larger(p.hmin, e.hmin * 3 / 2);
			p.hmax = larger(p.hmax, e.hmax * 3 / 2);
			p.xp = larger(p.xp, e.xp * 2);
			p.stats.physical = larger(p.stats.physical, e.stats.physical + 2);
			p.stats.agility = larger(p.stats.agility, e.stats.agility + 1);
		}
	}
	return p;
}

larger(a, b: int): int
{
	if(a > b)
		return a;
	return b;
}

endbattle(g: ref State): int
{
	inits();
	if(g == nil || g.battle == nil)
		return -1;
	res := battlemod->result(g.battle);
	if(res == Battle->VICTORY || res == Battle->FLED){
		g.run.bag = g.battle.bag.stacks;
		g.run.gold += g.battle.gold;
	}
	if(res == Battle->VICTORY && g.bst != nil){
		if(g.bst.kind == Explore->FIXED)
			exploremod->markbattle(g.walk, g.bst.index, 1);
		if(g.bst.item == "hunt")
			questfound(g, g.bst.index);
		if(g.bst.item == "passenger" && g.walk != nil)
			g.run.rumors = ref Save->Rumor("passenger", hauntid(g.walk.f), "", 2, 1) :: g.run.rumors;
		if(g.bst.kind == Explore->BOSS){
			exploremod->markboss(g.walk, 1);
			# A boss with a floor below it kept the door down,
			# which opens; only the last one ends the run.
			if(!openbossdoor(g))
				g.run.complete = 1;
		}
	}
	g.drops = nil;
	# The holder pays the rumored item when it dies here.
	if(res == Battle->VICTORY && g.walk != nil && g.walk.f != nil &&
			rumormod != nil && !holderclaimed(g, g.walk.f.id)){
		hold2 := rumormod->holder(g.cat, g.walk.f);
		if(hold2 != nil){
			for(i := 0; i < len g.battle.units; i++){
				u := g.battle.units[i];
				if(u != nil && u.side == Battle->ENEMY &&
						u.c.name == hold2.name &&
						u.c.hp <= 0){
					li := rumormod->holderitem(g.cat,
						g.walk.f);
					if(li != nil){
						g.run.loot = li :: g.run.loot;
						g.cat.items = li :: g.cat.items;
						g.run.bag = bagadd(g.run.bag,
							li.id, 1);
						g.drops = li.name :: g.drops;
					}
					g.run.rumors = (ref Save->Rumor(
						"holder", "holder:" + g.walk.f.id,
						"", 2, 1)) :: g.run.rumors;
				}
			}
		}
	}
	if(res == Battle->VICTORY){
		for(i := 0; i < len g.battle.units; i++){
			u := g.battle.units[i];
			if(u == nil || u.side != Battle->ENEMY)
				continue;
			chance := 20;
			lurks := u.ai == "lurker";
			if(u.boss || lurks)
				chance = 100;
			if(rngmod->range(g.rng, 100) >= chance)
				continue;
			level := 1;
			if(g.walk != nil && g.walk.f != nil &&
				g.walk.f.depth > 1)
				level = g.walk.f.depth;
			forced := "";
			if(u.boss)
				forced = "epic";
			else if(lurks)
				forced = "rare";
			li := genloot(g, level, forced);
			if(li != nil){
				g.run.bag = bagadd(g.run.bag, li.id, 1);
				g.drops = appendstr(g.drops, li.name);
			}
		}
	}
	# What a fight put on the party ends with it, won, lost or fled.
	for(pi := 0; pi < len g.run.party; pi++)
		if(g.run.party[pi] != nil && g.run.party[pi].c != nil)
			rulesmod->cleareffects(g.run.party[pi].c);
	# A member still down when the battle ends is carried on, down,
	# until something raises them: a skill, an item or a night's rest.
	# If no one is left standing to carry them, the run is a defeat.
	if(res == Battle->VICTORY || res == Battle->FLED){
		up := 0;
		for(i := 0; i < len g.run.party; i++)
			if(g.run.party[i].c.hp > 0)
				up++;
		if(up == 0)
			res = Battle->DEFEAT;
	}
	g.battle = nil;
	g.flow = nil;
	g.bst = nil;
	return res;
}

move(g: ref State, dx, dy: int): ref Explore->Step
{
	inits();
	if(g == nil || g.walk == nil || g.rng == nil)
		return nil;
	if(personat(g, g.walk.x + dx, g.walk.y + dy))
		return ref Explore->Step(Explore->BLOCKED, 0, 0, "person", "");
	step := exploremod->move(g.walk, dx, dy, rngmod->range(g.rng, 1000000));
	sync(g);
	return step;
}

movefwd(g: ref State): ref Explore->Step
{
	inits();
	if(g == nil || g.walk == nil || g.rng == nil)
		return nil;
	(fx, fy) := exploremod->deltas(g.walk.facing);
	if(personat(g, g.walk.x + fx, g.walk.y + fy))
		return ref Explore->Step(Explore->BLOCKED, 0, 0, "person", "");
	step := exploremod->forward(g.walk,
		rngmod->range(g.rng, 1000000));
	sync(g);
	return step;
}

moveback(g: ref State): ref Explore->Step
{
	inits();
	if(g == nil || g.walk == nil || g.rng == nil)
		return nil;
	(fx, fy) := exploremod->deltas(g.walk.facing);
	if(personat(g, g.walk.x - fx, g.walk.y - fy))
		return ref Explore->Step(Explore->BLOCKED, 0, 0, "person", "");
	step := exploremod->back(g.walk,
		rngmod->range(g.rng, 1000000));
	sync(g);
	return step;
}

# Whether one of the town's people stands on the cell: no one walks through
# them.  Where they stand is worked out once for each run's town.
folkseed := big 0;
folk: list of ref TownPlace;

personat(g: ref State, x, y: int): int
{
	if(g.run == nil || g.walk.f == nil)
		return 0;
	if(g.walk.f.id != "town"){
		p := resident(g);
		return p != nil && p.x == x && p.y == y;
	}
	if(folk == nil || folkseed != g.run.seed){
		folkseed = g.run.seed;
		folk = nil;
		for(l := townplaces(g.run.seed); l != nil; l = tl l)
			if(isperson(hd l))
				folk = hd l :: folk;
	}
	return towntaken(folk, x, y);
}

# Whoever stands on the party's floor, worked out once for it.
residentof: ref Explore->Floor;
residentis: ref TownPlace;

resident(g: ref State): ref TownPlace
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil || g.walk == nil || g.walk.f == nil)
		return nil;
	f := g.walk.f;
	if(residentof == f)
		return residentis;
	residentof = f;
	residentis = nil;
	if(f.id == "town" || f.outdoor || f.depth < 1 || pensid(f.id))
		return nil;
	who := "";
	for(l := g.cat.npcs; l != nil; l = tl l)
		if((hd l).where == f.id)
			who = (hd l).id;
	if(who == ""){
		if(g.run.trailseed == 0 ||
			rngmod->range(rngmod->new(big g.run.trailseed * big 31 + big idhash(f.id)), STRANGE) != 0)
			return nil;
		for(l = g.cat.npcs; l != nil; l = tl l)
			if((hd l).where == "any")
				who = (hd l).id;
	}
	if(who == "")
		return nil;
	(x, y) := standing(f);
	if(x >= 0)
		residentis = ref TownPlace("npc " + who, x, y, x, y);
	return residentis;
}

pensid(id: string): int
{
	return len id >= len PENSPREFIX && id[0:len PENSPREFIX] == PENSPREFIX;
}

idhash(s: string): int
{
	h := 7;
	for(i := 0; i < len s; i++)
		h = (h * 31 + s[i]) & 16rFFFFFF;
	return h;
}

# A cell for somebody to stand on near the way in: where the party looks as it
# comes, by a wall if there is one, and never where they would shut off any
# part of the floor or stand before a door, a stair or a wall that opens.  It is in the near half of the floor, for the quests and
# the caches keep to the far one.
standing(f: ref Explore->Floor): (int, int)
{
	w := exploremod->new(f);
	if(w == nil)
		return (-1, -1);
	rows := splitmap(f.map);
	dist := walkall(f, rows, w.x, w.y);
	far := 0;
	n := 0;
	for(i := 0; i < len dist; i++){
		if(dist[i] > far)
			far = dist[i];
		if(dist[i] >= 0)
			n++;
	}
	(fx, fy) := exploremod->deltas(w.facing);
	tried := array[len dist] of { * => 0 };
	for(;;){
		best := -1;
		bests := 1000;
		for(i = 0; i < len dist; i++){
			x := i % f.width;
			y := i / f.width;
			if(tried[i] || dist[i] < 2 || dist[i] * 2 >= far || rows[y][x] != '.' ||
				!plain(rows[y-1][x]) || !plain(rows[y+1][x]) || !plain(rows[y][x-1]) || !plain(rows[y][x+1]))
				continue;
			s := dist[i];
			dx := x - w.x;
			dy := y - w.y;
			ahead := dx * fx + dy * fy;
			aside := dx * fy - dy * fx;
			if(aside < 0)
				aside = -aside;
			if(!insight(rows, w.x, w.y, x, y))
				s += 30;
			if(ahead <= 0 || aside * 2 > ahead)
				s += 20;
			if(aside == 0)
				s++;
			if(rows[y-1][x] != '#' && rows[y+1][x] != '#' && rows[y][x-1] != '#' && rows[y][x+1] != '#')
				s += 2;
			if(s < bests){
				bests = s;
				best = i;
			}
		}
		if(best < 0)
			return (-1, -1);
		tried[best] = 1;
		(bx, by) := (best % f.width, best / f.width);
		rows[by][bx] = '#';
		round := walkall(f, rows, w.x, w.y);
		rows[by][bx] = '.';
		m := 0;
		for(i = 0; i < len round; i++)
			if(round[i] >= 0)
				m++;
		if(m == n - 1)
			return (bx, by);
	}
}

plain(c: int): int
{
	return c == '#' || c == '.' || c == ',' || c == 'E' || c == '~';
}

# Whether nothing stands between two cells.
insight(rows: array of string, x, y, x2, y2: int): int
{
	(dx, dy) := (x2 - x, y2 - y);
	n := 4 * (abs(dx) + abs(dy));
	for(i := 1; i < n; i++){
		c := rows[(2 * y * n + n + 2 * dy * i) / (2 * n)][(2 * x * n + n + 2 * dx * i) / (2 * n)];
		if(c == '#' || c == '+' || c == '=' || c == 'O' || c == 'D' || c >= '1' && c <= '4')
			return 0;
	}
	return 1;
}

isperson(p: ref TownPlace): int
{
	return len p.name >= 4 && p.name[0:4] == "npc ";
}

strafe(g: ref State, d: int): ref Explore->Step
{
	inits();
	if(g == nil || g.walk == nil)
		return nil;
	(fx, fy) := exploremod->deltas(g.walk.facing);
	# The right of (fx, fy) is (-fy, fx): y grows southward.
	if(d < 0)
		return move(g, fy, -fx);
	return move(g, -fy, fx);
}

turn(g: ref State, d: int): int
{
	inits();
	if(g == nil || g.walk == nil)
		return -1;
	facing: int;
	if(d < 0)
		facing = exploremod->turnleft(g.walk);
	else
		facing = exploremod->turnright(g.walk);
	sync(g);
	return facing;
}

genloot(g: ref State, level: int, forced: string): ref Rules->Item
{
	if(g == nil || g.run == nil || g.rng == nil)
		return nil;
	li := lootmod->gen(g.cat, g.rng, level, forced);
	if(li == nil)
		return nil;
	g.run.loot = li :: g.run.loot;
	g.cat.items = li :: g.cat.items;
	return li;
}

chest(g: ref State, item: string): string
{
	inits();
	if(g == nil || g.run == nil)
		return "game: no run";
	g.drops = nil;
	if(item == "" )
		return "game: empty chest";
	if(item == "loot" || item == "hoard"){
		level := 1;
		if(g.walk != nil && g.walk.f != nil && g.walk.f.depth > 1)
			level = g.walk.f.depth;
		# what is kept higher up is better
		up := exploremod->level(g.walk.f, g.walk.x, g.walk.y) - 1;
		if(up > 3)
			up = 3;
		level += up;
		forced := "";
		if(item == "hoard")
			forced = "epic";
		li := genloot(g, level, forced);
		if(li == nil)
			return "game: no loot available";
		g.run.bag = bagadd(g.run.bag, li.id, 1);
		g.drops = li.name :: nil;
		return nil;
	}
	g.run.bag = bagadd(g.run.bag, item, 1);
	return nil;
}

level(g: ref State, member, stat: int): int
{
	inits();
	if(g == nil || g.run == nil || member < 0 ||
		member >= len g.run.party || g.run.party[member] == nil ||
		g.run.party[member].c == nil)
		return 0;
	return rulesmod->spendpoint(g.run.party[member].c, stat);
}

trailfloor(seed, mode: int): (ref Explore->Floor, int, int, int, int)
{
	w := TRAILW;
	h := TRAILH;
	if(mode == 0){
		w = 9;
		h = 5;
	}
	(map, sx, sy, ex, ey) := trailmod->generate(seed, w, h, mode);
	id := "trail";
	if(mode == 1)
		id = "trail-return";
	rate := 0;
	calm := 0;
	encs: list of (string, int);
	chests: list of (int, string);
	if(mode == 1){
		rate = 10;
		calm = 5;
		encs = ("briar-hound", 50) :: ("carrion-crow", 50) :: nil;
		chests = ((h - 3)*w + 1, "loot") :: nil;
	}
	f := ref Explore->Floor(id, "The outside path", 0,
		w, h,
		rate, calm, encs, "", chests, "", map, "tree",
		int 16rFFF0D0FF, 20, 4, 170, 12, seed, 1, nil);
	return (f, sx, sy, ex, ey);
}

# The town's floor: the catalog's town, its light and its people, on the
# streets the run's seed lays out (towngen).
townfloor(cat: ref Data->Catalog, seed: big): ref Explore->Floor
{
	if(cat == nil || cat.town == nil)
		return nil;
	t := cat.town;
	(m, w, h, nil) := towngen(seed);
	# No one in town walks up to the party: talk is the party's to start.
	return ref Explore->Floor("town", t.name, 0, w, h,
		0, t.calm, nil, "", nil, "",
		m, t.material, t.lightcolor, t.lightpower,
		t.lightrange, t.ambient, t.fog, t.roomseed, 1, nil);
}

entertown(g: ref State): string
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil)
		return "game: no run";
	fl := townfloor(g.cat, g.run.seed);
	if(fl == nil)
		return "game: no town";
	w := exploremod->new(fl);
	if(w == nil)
		return "game: cannot enter town";
	w.facing = Explore->NORTH;
	# Back from below: the shops have restocked while the party was away,
	# and each shelf's count is rolled anew.
	if(g.run.floor != "town" && !(len g.run.floor > 5 && g.run.floor[0:5] == "shop-"))
		g.run.sold = (RESTOCK, restocks(g) + 1) :: nil;
	g.walk = w;
	sync(g);
	return nil;
}

# The sold list's count of restocks so far: each restock rolls the
# shelves anew.
RESTOCK: con "#restock";

restocks(g: ref State): int
{
	for(l := g.run.sold; l != nil; l = tl l)
		if((hd l).t0 == RESTOCK)
			return (hd l).t1;
	return 0;
}

# How deep the shop stands: a camp trader is as deep as the floor its
# door is on; the town's shops are at the top.
shopdepth(g: ref State): int
{
	if(g == nil)
		return 0;
	w := g.walk;
	if(g.returnwalk != nil)
		w = g.returnwalk;
	if(w == nil || w.f == nil || w.f.depth < 0)
		return 0;
	return w.f.depth;
}

# The best tier of gear a shop at this depth sets out: the town's
# shops plain gear, the camps further down better, the deep ones best.
besttier(depth: int): int
{
	t := 1 + depth / 3;
	if(t > 3)
		t = 3;
	return t;
}

itemtier(it: ref Rules->Item): int
{
	if(it.tier < 1)
		return 1;
	return it.tier;
}

# Whether a shop of the trade carries the item where it stands: the
# town's shops their trade's wares up to plain gear; a camp trader its
# cures, and the two best tiers of gear its depth allows.
stocks(g: ref State, trade: string, it: ref Rules->Item): int
{
	inits();
	if(g == nil || g.cat == nil || it == nil || it.price <= 0 || it.generated)
		return 0;
	best := besttier(shopdepth(g));
	if(trade == "camp"){
		t := itemtier(it);
		if(it.use != "")
			return t <= best && shoptrade(g.cat, it.id) != "pub";
		return it.slot != "" && t <= best && t >= best - 1 && best > 1;
	}
	if(shoptrade(g.cat, it.id) != trade)
		return 0;
	return itemtier(it) <= best;
}

# One shelf's name: a trade's in town, a camp trader's by the floor it
# stands on, so each camp keeps its own.
shelfkey(g: ref State, trade, item: string): string
{
	w := g.walk;
	if(g.returnwalk != nil)
		w = g.returnwalk;
	if(trade == "camp" && w != nil && w.f != nil && w.f.id != "town")
		return "camp@" + w.f.id + ":" + item;
	return trade + ":" + item;
}

strhash(s: string): int
{
	h := 5381;
	for(i := 0; i < len s; i++)
		h = (h * 33 + s[i]) & 16r7FFFFFFF;
	return h;
}

# The range a shelf's count is rolled in at each restock: cures in
# plenty in town, fewer at a camp; gear a few, the better the fewer.
shelfrange(trade: string, it: ref Rules->Item): (int, int)
{
	if(it.use != ""){
		if(trade == "camp")
			return (1, 3);
		return (2, 6);
	}
	if(trade == "camp" || itemtier(it) >= 2)
		return (1, 2);
	return (1, 3);
}

# How many of an item the shelf held when it last restocked: rolled in
# its range from the run's seed, the restock and the shelf, so it is
# the same however often the shop is opened until the next restock.
shelfsize(g: ref State, trade, item: string): int
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil)
		return 0;
	it := datamod->finditem(g.cat, item);
	if(it == nil || !stocks(g, trade, it))
		return 0;
	(lo, hi) := shelfrange(trade, it);
	seed := g.run.seed ^ big strhash(shelfkey(g, trade, item) + "#" + string restocks(g));
	# A camp trader has carried down only some of the gear there is.
	if(trade == "camp" && it.slot != "" &&
		rngmod->range(rngmod->new(seed ^ big 16r5CA3), 3) != 0)
		return 0;
	return rngmod->roll(rngmod->new(seed), lo, hi);
}

# How many are left on the shelf now.
shopair(g: ref State, trade: string): string
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil)
		return "fair";
	worth := usual := dearest := 0;	# worth and usual in sixths of a coin
	for(l := g.cat.items; l != nil; l = tl l){
		it := hd l;
		if(!stocks(g, trade, it))
			continue;
		(lo, hi) := shelfrange(trade, it);
		u := 3 * it.price * (lo + hi);
		if(trade == "camp" && it.slot != "")
			u /= 3;	# it carries one in three
		usual += u;
		n := instock(g, trade, it.id);
		worth += 6 * it.price * n;
		if(n > 0 && it.price > dearest)
			dearest = it.price;
	}
	sale := 0;
	for(b := g.run.bag; b != nil; b = tl b){
		(id, n) := hd b;
		it := datamod->finditem(g.cat, id);
		if(it != nil && it.slot != "" && it.price > 0)
			sale += n * (it.price / 2);
	}
	if(sale > 0 && sale >= dearest)
		return "lively";
	# The smith's many shelves even out; the others swing further.
	m := 12;
	if(trade == "smith")
		m = 5;
	if(worth * 100 >= usual * (100 + m))
		return "high";
	if(worth * 100 <= usual * (100 - m))
		return "low";
	return "fair";
}

instock(g: ref State, trade, item: string): int
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil)
		return 0;
	n := shelfsize(g, trade, item);
	key := shelfkey(g, trade, item);
	for(l := g.run.sold; l != nil; l = tl l)
		if((hd l).t0 == key)
			n -= (hd l).t1;
	if(n < 0)
		n = 0;
	return n;
}

# Buy one from a shop of the trade: the shelf must still hold one.
buyfrom(g: ref State, trade, item: string): string
{
	inits();
	if(g == nil || g.run == nil)
		return "game: no run";
	if(instock(g, trade, item) <= 0)
		return "sold out";
	e := buy(g, item);
	if(e != nil)
		return e;
	key := shelfkey(g, trade, item);
	out: list of (string, int);
	found := 0;
	for(l := g.run.sold; l != nil; l = tl l){
		(k, n) := hd l;
		if(k == key){
			n++;
			found = 1;
		}
		out = (k, n) :: out;
	}
	if(!found)
		out = (key, 1) :: out;
	g.run.sold = out;
	return nil;
}

rest(g: ref State): string
{
	inits();
	if(g == nil || g.run == nil)
		return "game: no run";
	cost := 8;
	if(g.run.gold < cost)
		return "game: not enough gold to rest";
	g.run.gold -= cost;
	for(i := 0; i < len g.run.party; i++){
		m := g.run.party[i];
		if(m == nil || m.c == nil)
			continue;
		c := m.c;
		c.hp = rulesmod->charmaxhp(c);
		c.magic = rulesmod->charmaxmagic(c);
		c.psycho = rulesmod->charmaxpsycho(c);
		c.effects = nil;
		c.guarding = 0;
	}
	return nil;
}

expedition(g: ref State): string
{
	inits();
	if(g == nil || g.run == nil || g.rng == nil)
		return "game: no run";
	seed := int rngmod->nextu(g.rng);
	g.run.trailseed = seed;
	g.run.trailmode = 0;
	(fl, sx, sy, ex, ey) := trailfloor(seed, 0);
	w := exploremod->newat(fl, sx, sy);
	if(w == nil)
		return "game: cannot make the trail";
	exploremod->faceopen(w);
	g.walk = w;
	g.run.floors = nil;
	g.run.complete = 0;
	g.run.steps = 0;
	g.run.calmsteps = 0;
	if(bagcount(g.run.bag, "waystone") == 0)
		g.run.bag = bagadd(g.run.bag, "waystone", 1);
	sync(g);
	return nil;
}

returnTrail(g: ref State, complete: int): string
{
	inits();
	if(g == nil || g.run == nil || g.rng == nil)
		return "game: no run";
	seed := int rngmod->nextu(g.rng);
	g.run.trailseed = seed;
	g.run.trailmode = 1;
	(fl, sx, sy, ex, ey) := trailfloor(seed, 1);
	w := exploremod->newat(fl, ex, ey);
	if(w == nil)
		return "game: cannot make the return trail";
	exploremod->faceopen(w);
	g.walk = w;
	g.run.complete = complete;
	sync(g);
	return nil;
}

descend(g: ref State): string
{
	inits();
	if(g == nil || g.walk == nil || g.walk.f == nil || g.cat == nil)
		return "game: no run";
	tseed := 0;
	if(g.run != nil)
		tseed = g.run.trailseed;
	nextid := nextfloorid(g.cat, tseed, g.walk.f.id);
	if(nextid == "")
		return "game: no floor below "+g.walk.f.id;
	w := floorwalk(g, nextid, tseed);
	if(w == nil)
		return "game: cannot descend to "+nextid;
	g.walk = w;
	sync(g);
	return nil;
}

# The party at a floor's entry.  A floor this run has walked before is as it
# was left: as wide, its chests open, its levers turned.
floorwalk(g: ref State, id: string, tseed: int): ref Explore->Walk
{
	fs: ref Explore->FloorState;
	if(g.run != nil)
		for(l := g.run.floors; l != nil; l = tl l)
			if((hd l).id == id)
				fs = hd l;
	ow := oh := 0;
	if(fs != nil && len fs.seen > 0){
		oh = len fs.seen;
		ow = len fs.seen[0];
	}
	w := exploremod->new(questcells(g.run, dungeonfloor(g.cat, id, tseed, ow, oh)));
	if(w == nil || fs == nil || remade(w.f, fs, w.x, w.y))
		return w;
	return exploremod->newstate(w.f, fs, w.x, w.y, w.facing, 0, 0);
}

# Where this floor's stair up comes out: a floor's id and name, or ("", "")
# for the surface.  The first floor's leads out, and any other's either out
# or to some floor above, by the floor's seed.
upto(g: ref State): (string, string)
{
	inits();
	if(g == nil || g.walk == nil || g.walk.f == nil || g.cat == nil || g.run == nil)
		return ("", "");
	f := g.walk.f;
	r := rngmod->new(big (f.roomseed ^ 16r2B7E1516));
	if(f.depth <= 1 || rngmod->range(r, 2) == 0)
		return ("", "");
	id := "trail";
	for(k := 1 + rngmod->range(r, f.depth - 1); k > 0; k--){
		id = nextfloorid(g.cat, g.run.trailseed, id);
		if(id == "" || id == f.id)
			return ("", "");
	}
	fl := dungeonfloor(g.cat, id, g.run.trailseed, 0, 0);
	if(fl == nil)
		return ("", "");
	return (id, fl.name);
}

# Up the stair in the wall: to the surface, or out beside the way down of
# a floor above.
climb(g: ref State): string
{
	(id, nil) := upto(g);
	if(id == "")
		return returnTrail(g, 0);
	sync(g);
	w := floorwalk(g, id, g.run.trailseed);
	if(w == nil)
		return "game: cannot climb to "+id;
	put := 0;
	for(y := 0; y < len w.rows && !put; y++)
		for(x := 0; x < len w.rows[y] && !put; x++)
			if(w.rows[y][x] == '>')
				for(d := 0; d < 4 && !put; d++){
					(dx, dy) := exploremod->deltas(d);
					(nx, ny) := (x + dx, y + dy);
					if(ny < 0 || ny >= len w.rows || nx < 0 || nx >= len w.rows[ny] ||
						w.rows[ny][nx] != '.')
						continue;
					at := exploremod->newstate(w.f, w.state, nx, ny, d, 0, 0);
					if(at != nil){
						w = at;
						put = 1;
					}
				}
	exploremod->faceopen(w);
	g.walk = w;
	sync(g);
	return nil;
}

# A deep portal's drop: two floors down in one step, into a
# floor the party has not scouted.
deepdrop(g: ref State): string
{
	e := descend(g);
	if(e != nil)
		return e;
	return descend(g);
}

# The floor one step below the given one, by id only.
nextfloorid(cat: ref Data->Catalog, tseed: int, curid: string): string
{
	(baseid, sub) := parsefloorid(curid);
	f := datamod->findfloor(cat, baseid);
	if(f == nil){
		# Entering the vault from the trail -> first floor of biome 1
		first := datamod->floorbydepth(cat, 1);
		if(first == nil)
			return "";
		return first.id;
	}
	subcnt := biomecount(tseed, f.depth);
	if(sub < subcnt)
		return makefloorid(baseid, sub + 1);
	next := datamod->floorbydepth(cat, f.depth + 1);
	if(next == nil)
		return "";
	return next.id;
}

# The floor a deep portal on the current floor opens on, built
# but not entered: the far side the portal shows.
droptarget(g: ref State): ref Explore->Floor
{
	inits();
	if(g == nil || g.walk == nil || g.walk.f == nil || g.cat == nil)
		return nil;
	tseed := 0;
	if(g.run != nil)
		tseed = g.run.trailseed;
	id1 := nextfloorid(g.cat, tseed, g.walk.f.id);
	if(id1 == "")
		return nil;
	id2 := nextfloorid(g.cat, tseed, id1);
	if(id2 == "")
		return nil;
	return questcells(g.run, dungeonfloor(g.cat, id2, tseed, 0, 0));
}

search(g: ref State): ref Explore->Step
{
	inits();
	if(g == nil || g.walk == nil)
		return nil;
	st := exploremod->search(g.walk);
	if(st != nil && st.kind == Explore->SECRET)
		sync(g);
	return st;
}

# A Wayfarer on their feet, passing a wall that is a door, may feel the air
# move: who does, and the door's cell, or -1.  Each of them does or does not
# at each door, surer the more they have learnt.
draught(g: ref State): (string, int)
{
	inits();
	if(g == nil || g.run == nil || g.walk == nil || g.walk.f == nil || g.walk.f.depth < 1)
		return ("", -1);
	rows := g.walk.rows;
	w := g.walk.f.width;
	for(d := 0; d < 4; d++)
		for(e := 0; e < 5; e++){
			# from where they stand, or a step on, a wall beside
			(x, y) := (g.walk.x, g.walk.y);
			if(e < 4){
				(sx, sy) := exploremod->deltas(e);
				x += sx;
				y += sy;
			}
			if(y < 1 || x < 1 || y >= len rows - 1 || x >= w - 1 || rows[y][x] == '#' || rows[y][x] == 'D')
				continue;
			(dx, dy) := exploremod->deltas(d);
			at := (y + dy) * w + x + dx;
			if(rows[y + dy][x + dx] != 'D' || exploremod->isopened(g.walk, at))
				continue;
			for(i := 0; i < len g.run.party; i++){
				m := g.run.party[i];
				if(m == nil || m.c == nil || m.c.hp <= 0 || m.c.calling != "Wayfarer")
					continue;
				h := ((g.walk.f.roomseed ^ (at * 16r45D9F3B) ^ (i * 16r119DE1F3)) & 16r7FFFFFFF) >> 8;
				if(h % 100 < 50 + m.c.level)
					return (m.c.name, at);
			}
		}
	return ("", -1);
}

trap(g: ref State, index: int): (string, int)
{
	inits();
	if(g == nil || g.run == nil || g.walk == nil || g.walk.f == nil)
		return ("", 0);
	depth := g.walk.f.depth;
	if(depth < 1)
		depth = 1;
	h := (g.walk.f.roomseed ^ (index * 16r45D9F3B)) & 16r7FFFFFFF;
	# Wayfarer is the dedicated trap specialist (spots & disarms traps!)
	wayfarerName := "";
	wayfarerLv := 0;
	for(i := 0; i < len g.run.party; i++){
		m := g.run.party[i];
		if(m == nil || m.c == nil || m.c.hp <= 0)
			continue;
		if(m.c.calling == "Wayfarer" && m.c.level >= wayfarerLv){
			wayfarerName = m.c.name;
			wayfarerLv = m.c.level;
		}
	}
	disarmChance := 0;
	if(wayfarerName != ""){
		disarmChance = 75 + wayfarerLv * 3;
		if(disarmChance > 92)
			disarmChance = 92;
	}
	if(wayfarerName != "" && (h % 100) < disarmChance){
		xp := 15 + depth * 6;
		salvage := 6 + depth * 3;
		g.run.gold += salvage;
		for(i = 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil && m.c.hp > 0)
				rulesmod->gainxp(m.c, xp);
		}
		sync(g);
		return (wayfarerName + " (Wayfarer) disarmed a trap! (+" + string xp + " XP, +" + string salvage + "g)", 0);
	}
	kind := h % 4;
	case kind {
	0 =>
		# Spike Pit: physical damage to party (clamped >= 1 HP)
		dmg := 4 + depth * 2;
		for(i = 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil && m.c.hp > 1){
				m.c.hp -= dmg;
				if(m.c.hp < 1)
					m.c.hp = 1;
			}
		}
		sync(g);
		return ("TRAP! A spike pit snaps beneath the party (-" + string dmg + " HP)!", 0);
	1 =>
		# Poison Dart: strikes a party member for HP + MP/PP sting
		dmg := 5 + depth * 2;
		victim := "";
		for(i = 0; i < len g.run.party; i++){
			m := g.run.party[(h + i) % len g.run.party];
			if(m != nil && m.c != nil && m.c.hp > 1){
				m.c.hp -= dmg;
				if(m.c.hp < 1)
					m.c.hp = 1;
				if(m.c.magic > 3) m.c.magic -= 3; else m.c.magic = 0;
				if(m.c.psycho > 3) m.c.psycho -= 3; else m.c.psycho = 0;
				victim = m.c.name;
				break;
			}
		}
		sync(g);
		return ("TRAP! A poison dart grazes " + victim + " (-" + string dmg + " HP, energy sapped)!", 0);
	2 =>
		# Teleporter rune: warp the party to another open tile on the floor
		rows := g.walk.rows;
		bestx := g.walk.x;
		besty := g.walk.y;
		for(tries := 0; tries < 40; tries++){
			tx := 1 + ((h + tries * 37) % (g.walk.f.width - 2));
			ty := 1 + ((h / 7 + tries * 23) % (g.walk.f.height - 2));
			if(ty >= 0 && ty < len rows && tx >= 0 && tx < len rows[ty] &&
				rows[ty][tx] == '.' && (tx != g.walk.x || ty != g.walk.y)){
				bestx = tx;
				besty = ty;
				break;
			}
		}
		g.walk.x = bestx;
		g.walk.y = besty;
		exploremod->faceopen(g.walk);
		sync(g);
		return ("TRAP! A teleporter rune warps the party across the floor!", 0);
	* =>
		# Alarm Glyph: summons an ambush!
		sync(g);
		return ("TRAP! An alarm glyph rings out - monsters converge!", 1);
	}
}

shrine(g: ref State, index: int): string
{
	inits();
	if(g == nil || g.run == nil || g.walk == nil || g.walk.f == nil)
		return "";
	depth := g.walk.f.depth;
	if(depth < 1)
		depth = 1;
	h := (g.walk.f.roomseed ^ (index * 16r27D4EB2D)) & 16r7FFFFFFF;
	kind := h % 3;
	case kind {
	0 =>
		# Sanctuary Shrine: restores 35% HP & 50% MP/PP
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m == nil || m.c == nil || m.c.hp <= 0)
				continue;
			mhp := rulesmod->charmaxhp(m.c);
			mmp := rulesmod->charmaxmagic(m.c);
			mpp := rulesmod->charmaxpsycho(m.c);
			m.c.hp += (mhp * 35) / 100 + 4;
			if(m.c.hp > mhp) m.c.hp = mhp;
			m.c.magic += (mmp / 2) + 3;
			if(m.c.magic > mmp) m.c.magic = mmp;
			m.c.psycho += (mpp / 2) + 3;
			if(m.c.psycho > mpp) m.c.psycho = mpp;
		}
		sync(g);
		return "SHRINE OF GRACE: Warm light restores the party's health, MP, and PP!";
	1 =>
		# Shrine of Valor: bonus XP & gold offering
		xp := 25 + depth * 12;
		gold := 18 + depth * 8;
		g.run.gold += gold;
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil && m.c.hp > 0)
				rulesmod->gainxp(m.c, xp);
		}
		sync(g);
		return "SHRINE OF VALOR: Ancient runes bless the party (+" + string xp + " XP, +" + string gold + " gold)!";
	* =>
		# Dark Idol: blood toll for heavy gold & XP
		xp := 35 + depth * 15;
		gold := 45 + depth * 15;
		g.run.gold += gold;
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m == nil || m.c == nil || m.c.hp <= 0)
				continue;
			mhp := rulesmod->charmaxhp(m.c);
			toll := (mhp * 15) / 100;
			if(toll < 2) toll = 2;
			if(m.c.hp > toll) m.c.hp -= toll; else m.c.hp = 1;
			rulesmod->gainxp(m.c, xp);
		}
		sync(g);
		return "DARK SHRINE: It takes a drop of blood, granting +" + string gold + " gold and +" + string xp + " XP!";
	}
}

fountain(g: ref State, index: int): (string, int)
{
	inits();
	if(g == nil || g.run == nil || g.walk == nil || g.walk.f == nil)
		return ("", 0);
	depth := g.walk.f.depth;
	if(depth < 1)
		depth = 1;
	h := (g.walk.f.roomseed ^ (index * 16r165667B1)) & 16r7FFFFFFF;
	kind := h % 5;
	case kind {
	0 =>
		# Blessing: Healing Spring (full HP)
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil && m.c.hp > 0)
				m.c.hp = rulesmod->charmaxhp(m.c);
		}
		sync(g);
		return ("FOUNTAIN BLESSING: Crystal water heals the party to full HP!", 0);
	1 =>
		# Blessing: Fount of Clarity (full MP & PP)
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil && m.c.hp > 0){
				m.c.magic = rulesmod->charmaxmagic(m.c);
				m.c.psycho = rulesmod->charmaxpsycho(m.c);
			}
		}
		sync(g);
		return ("FOUNTAIN BLESSING: Shimmering waters fully restore MP and PP!", 0);
	2 =>
		# Blessing: Golden Wellspring
		gold := 32 + depth * 12;
		g.run.gold += gold;
		sync(g);
		return ("FOUNTAIN BLESSING: You scoop +" + string gold + " gold coins from the clear basin!", 0);
	3 =>
		# Curse: Bitter Venom (-20% HP, leaves >= 1)
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil && m.c.hp > 1){
				mhp := rulesmod->charmaxhp(m.c);
				dmg := (mhp * 20) / 100;
				if(dmg < 3) dmg = 3;
				m.c.hp -= dmg;
				if(m.c.hp < 1) m.c.hp = 1;
			}
		}
		sync(g);
		return ("FOUNTAIN CURSE! Bitter venom burns the party's throat (-20% HP)!", 1);
	* =>
		# Curse: Siphon Waters (-40% MP & PP)
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			if(m != nil && m.c != nil && m.c.hp > 0){
				m.c.magic = (m.c.magic * 60) / 100;
				m.c.psycho = (m.c.psycho * 60) / 100;
			}
		}
		sync(g);
		return ("FOUNTAIN CURSE! Frigid water siphons 40% of the party's MP and PP!", 1);
	}
}

recallskill(g: ref State): string
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil)
		return "game: no run";
	for(i := 0; i < len g.run.party; i++){
		m := g.run.party[i];
		if(m == nil || m.c == nil || m.c.calling != "Cantor" ||
			m.c.hp <= 0)
			continue;
		ab := datamod->findability(g.cat, "recall-chant");
		if(ab == nil)
			return "game: no recall chant";
		if(m.c.psycho < ab.cost)
			return "not enough psycho";
		if(!rulesmod->canuse(m.c, ab))
			return "recall chant is locked";
		m.c.psycho -= ab.cost;
		return "recall";
	}
	return "no cantor to sing the recall";
}

fieldtechs(g: ref State, member: int): list of string
{
	inits();
	out: list of string;
	if(g == nil || g.run == nil || g.cat == nil ||
		member < 0 || member >= len g.run.party)
		return nil;
	m := g.run.party[member];
	if(m == nil || m.c == nil)
		return nil;
	for(al := g.cat.abilities; al != nil; al = tl al){
		ab := hd al;
		if(ab == nil || (ab.scope != "explore" && ab.scope != "both"))
			continue;
		if(ab.owner != "" && !rulesmod->classmatch(ab.owner, m.c.calling))
			continue;
		if(ab.requires == nil && m.c.innate != ab.id)
			continue;
		if(!rulesmod->canuse(m.c, ab) || rulesmod->outgrown(g.cat.abilities, m.c, ab))
			continue;
		out = ab.id :: out;
	}
	rev: list of string;
	for(; out != nil; out = tl out)
		rev = hd out :: rev;
	return rev;
}

fieldtargeted(g: ref State, id: string): int
{
	inits();
	if(g == nil || g.cat == nil)
		return 0;
	ab := datamod->findability(g.cat, id);
	return ab != nil && (ab.target == "ally" || ab.target == "ally-down");
}

fieldtech(g: ref State, caster, target: int, id: string): (string, string)
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil ||
		caster < 0 || caster >= len g.run.party)
		return ("no such member", "");
	cm := g.run.party[caster];
	if(cm == nil || cm.c == nil)
		return ("no such member", "");
	c := cm.c;
	ab := datamod->findability(g.cat, id);
	if(ab == nil)
		return ("no such technique", "");
	found := 0;
	for(fl := fieldtechs(g, caster); fl != nil; fl = tl fl)
		if(hd fl == id)
			found = 1;
	if(!found)
		return (c.name + " cannot use " + ab.name + " here", "");
	if(c.hp <= 0)
		return (c.name + " is down", "");
	pool := c.magic;
	unit := "MP";
	if(ab.class == "psycho"){
		pool = c.psycho;
		unit = "PP";
	}
	if(pool < ab.cost)
		return ("not enough " + unit + " for " + ab.name, "");
	if(id == "recall-chant"){
		spend(c, ab);
		return ("recall", "");
	}
	ge := battlemod->gives(g.cat, ab);
	if(ab.power <= 0 && ge == nil)
		return (ab.name + " does nothing outside a fight", "");
	# Who it reaches, as in battle.
	who: list of int;
	case ab.target {
	"self" =>
		who = caster :: nil;
	"all-allies" =>
		for(i := len g.run.party - 1; i >= 0; i--)
			who = i :: who;
	"ally" or "ally-down" =>
		if(target < 0 || target >= len g.run.party ||
			g.run.party[target] == nil || g.run.party[target].c == nil)
			return ("choose who " + ab.name + " is for", "");
		tc := g.run.party[target].c;
		if(ab.target == "ally" && tc.hp <= 0)
			return (tc.name + " is down; " + ab.name + " cannot reach them", "");
		if(ab.target == "ally-down" && tc.hp > 0)
			return (tc.name + " is still standing", "");
		who = target :: nil;
	* =>
		return (ab.name + " cannot be used here", "");
	}
	if(ge != nil){
		tc := g.run.party[hd who].c;
		n := rulesmod->giveamount(c, tc, ge);
		if(n <= 0)
			return (c.name + " has no health to give", "");
		spend(c, ab);
		c.hp -= n;
		tc.hp = n;
		return (nil, c.name + " uses " + ab.name + ": " + tc.name + " +" +
			string n + " HP (back on their feet), " + c.name + " -" +
			string n + " HP");
	}
	# Nothing is spent when no one would be the better for it.
	gains := array[len g.run.party] of int;
	any := 0;
	for(wl := who; wl != nil; wl = tl wl){
		tm := g.run.party[hd wl];
		if(tm == nil || tm.c == nil)
			continue;
		if(ab.target != "ally-down" && tm.c.hp <= 0)
			continue;
		mhp := rulesmod->charmaxhp(tm.c);
		from := tm.c.hp;
		if(from < 0)
			from = 0;
		upto := from + rulesmod->healamount(c, tm.c, ab);
		if(upto > mhp)
			upto = mhp;
		gains[hd wl] = -1;
		if(upto > tm.c.hp){
			gains[hd wl] = upto;
			any = 1;
		}
	}
	if(!any)
		return ("no one needs " + ab.name, "");
	spend(c, ab);
	report := "";
	for(wl = who; wl != nil; wl = tl wl){
		tm := g.run.party[hd wl];
		upto := gains[hd wl];
		if(tm == nil || tm.c == nil || upto < 0)
			continue;
		raised := tm.c.hp <= 0;
		from := tm.c.hp;
		if(from < 0)
			from = 0;
		tm.c.hp = upto;
		if(report != "")
			report += ", ";
		report += tm.c.name + " +" + string (upto - from) + " HP";
		if(raised)
			report += " (back on their feet)";
	}
	return (nil, c.name + " uses " + ab.name + ": " + report);
}

spend(c: ref Rules->Character, ab: ref Rules->Ability)
{
	if(ab.class == "psycho")
		c.psycho -= ab.cost;
	else
		c.magic -= ab.cost;
}

buy(g: ref State, item: string): string
{
	inits();
	if(g == nil || g.run == nil)
		return "game: no run";
	it := datamod->finditem(g.cat, item);
	if(it == nil || it.price <= 0)
		return "game: item is not for sale";
	if(g.run.gold < it.price)
		return "game: not enough gold";
	g.run.gold -= it.price;
	# No two censers are filled alike.
	if(it.wtype == "censer" && !it.generated && lootmod != nil){
		it = ref *it;
		it.id = lootmod->newid(g.rng);
		it.generated = 1;
		it.ilevel = max(1, it.tier);
		it.tier = 0;
		lootmod->smoke(it, g.rng);
		g.run.loot = it :: g.run.loot;
		g.cat.items = it :: g.cat.items;
	}
	g.run.bag = bagadd(g.run.bag, it.id, 1);
	return nil;
}

# No one shop sells everything: each trade owns its shelf.
# smith: weapons and armor.  relief: cures and charms.
# goods: rings, amulets and everything else.  (A camp trader stocks relief only.)
shoptrade(cat: ref Data->Catalog, item: string): string
{
	if(cat == nil)
		return "";
	it := datamod->finditem(cat, item);
	if(it == nil)
		return "";
	if(it.slot == "weapon" || it.slot == "armor" ||
	   it.slot == "helm" || it.slot == "boots" ||
	   it.slot == "gloves")
		return "smith";
	if(len it.use > 6 && it.use[0:6] == "drink:")
		return "pub";
	if(it.use != "" || it.slot == "charm")
		return "relief";
	return "goods";
}

# A building is a small floor you navigate, not a menu:
# entering swaps the walk for the shop interior and keeps
# the street (or the dungeon) to come back to.
enterinterior(g: ref State, kind: string): string
{
	inits();
	if(g == nil || g.run == nil || g.cat == nil)
		return "game: no run";
	f := datamod->findfloor(g.cat, "shop-" + kind);
	if(f == nil)
		return "game: no such shop";
	w := exploremod->new(tofloor(f));
	if(w == nil)
		return "game: cannot enter shop";
	g.returnwalk = g.walk;
	g.walk = w;
	sync(g);
	return nil;
}

leaveinterior(g: ref State): string
{
	inits();
	if(g == nil || g.returnwalk == nil)
		return "game: not in a shop";
	g.walk = g.returnwalk;
	g.returnwalk = nil;
	sync(g);
	return nil;
}

sell(g: ref State, item: string): string
{
	inits();
	if(g == nil || g.run == nil)
		return "game: no run";
	it := datamod->finditem(g.cat, item);
	if(it == nil || it.price <= 0)
		return "game: item has no value";
	if(bagcount(g.run.bag, item) <= 0)
		return "game: item not carried";
	value := it.price / 2;
	if(value < 1)
		value = 1;
	g.run.gold += value;
	g.run.bag = bagtake(g.run.bag, item, 1);
	return nil;
}
