implement Game;

include "game.m";

include "loot.m";
include "rumor.m";

include "trail.m";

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

TRAILW: con 21;
TRAILH: con 15;

inits()
{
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

towngen(seed: big): (string, int, int, list of ref TownPlace)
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
		g[by][bx] = byte doors[d];
		got = (bx, by) :: got;
		if(who[d] != ""){
			(nx, ny) := townbeside(g, w, h, bx, by, scx, scy, places);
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
			if(g[y][x] != byte '.' || (x == scx && y == scy) || x == gx || towntaken(places, x, y))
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

townopen(c: byte): int
{
	return c != byte '#' && c != byte 'O';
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
			(nx != ax || ny != ay) && !towntaken(pl, nx, ny))
			return (nx, ny);
	}
	return (x, y);
}

# The town's places (towngen) for the run's seed.
townplaces(seed: big): list of ref TownPlace
{
	(nil, nil, nil, pl) := towngen(seed);
	return pl;
}

# Wizardry / NetHack-style procedural dungeon generator:
# rooms + winding corridors + loops + secret room & secret door ('D') +
# traps ('^') + shrine ('A') + fountains ('F') + chests + ambush + waystone + stairs/boss.
nethackmap(w, h, depth, hasFixed, hasBoss, seed: int): string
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

	# Add 1..2 extra loop corridors for tactical Wizardry branching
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

	# Carve a hidden Wizardry Secret Room sealed behind a Secret Door ('D')!
	# Look for a solid 3x3 wall pocket separated by 1 wall tile from an open cell.
	secretPlaced := 0;
	for(stry := 0; stry < 80 && !secretPlaced; stry++){
		sx0 := 1 + rngmod->range(r, w - 4);
		sy0 := 1 + rngmod->range(r, h - 4);
		# Check all 3x3 cells are solid '#'
		solid := 1;
		for(yy := sy0; yy < sy0 + 3 && solid; yy++)
			for(xx := sx0; xx < sx0 + 3; xx++)
				if(grid[yy][xx] != byte '#')
					solid = 0;
		if(!solid)
			continue;
		# Check if any cardinal neighbor 2 steps away from center (sx0+1, sy0+1) is open '.'
		cx := sx0 + 1; cy := sy0 + 1;
		ddx := array[4] of { 0, 1, 0, -1 };
		ddy := array[4] of { -1, 0, 1, 0 };
		for(d := 0; d < 4; d++){
			dx := ddx[d]; dy := ddy[d];
			doorx := cx + dx; doory := cy + dy;
			outx := cx + dx * 2; outy := cy + dy * 2;
			if(outx <= 0 || outx >= w - 1 || outy <= 0 || outy >= h - 1)
				continue;
			if(grid[outy][outx] == byte '.'){
				# Carve inner hidden chamber & place secret door + guaranteed treasure!
				grid[cy][cx] = byte 'C';
				if(dx != 0){
					if(cy - 1 > 0 && grid[cy - 1][cx] == byte '#')
						grid[cy - 1][cx] = byte 'T';
					if(cy + 1 < h - 1 && grid[cy + 1][cx] == byte '#')
						grid[cy + 1][cx] = byte '.';
				}else{
					if(cx - 1 > 0 && grid[cy][cx - 1] == byte '#')
						grid[cy][cx - 1] = byte 'T';
					if(cx + 1 < w - 1 && grid[cy][cx + 1] == byte '#')
						grid[cy][cx + 1] = byte '.';
				}
				grid[doory][doorx] = byte 'D';
				secretPlaced = 1;
				break;
			}
		}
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

	# Place a Wizardry Shrine ('A') in a free room center
	shrinePlaced := 0;
	for(i = 1; i < nrooms - 1 && !shrinePlaced; i++){
		if(i == exi || i == ai)
			continue;
		if(grid[rcy[i]][rcx[i]] == byte '.'){
			grid[rcy[i]][rcx[i]] = byte 'A';
			shrinePlaced = 1;
		}
	}

	# Place 1..2 Wizardry Fountains ('F' — blessings & curses) in distinct rooms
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

	# Vertical room (absolute depth 2 and down): a gallery
	# carved into solid rock, joined to a pit room by a ladder
	# pair ('U') and by nothing else.  The gallery keeps a
	# chest for whoever climbs.
	if(depth >= 2 && nrooms >= 4){
		placed := 0;
		for(gy0 := 1; gy0 + 5 < h - 1 && !placed; gy0++)
			for(gx0 := 1; gx0 + 6 < w - 1 && !placed; gx0++){
				solid := 1;
				for(yy := gy0; yy < gy0 + 5 && solid; yy++)
					for(xx := gx0; xx < gx0 + 6; xx++)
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
				for(ay := gy0 + 1; ay < gy0 + 4; ay++)
					for(ax := gx0 + 1; ax < gx0 + 5; ax++)
						grid[ay][ax] = byte '.';
				grid[gy0 + 2][gx0 + 2] = byte 'U';
				grid[gy0 + 1][gx0 + 4] = byte 'T';
				grid[py][px] = byte 'U';
				placed = 1;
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

	# Place 2..6 hidden Wizardry Traps ('^') in corridors & rooms away from start (E)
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
	# (at the way in) and one or two more.  Placed last and without
	# the rng, so nothing else on the floor moves for them.
	maxNotices := 2;
	if(w >= 27)
		maxNotices = 3;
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

dungeonfloor(cat: ref Data->Catalog, id: string, trailseed, plv, ow, oh: int): ref Explore->Floor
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
		# the one above it, and a stronger party is shown a
		# somewhat wider pit.  Depth leads; level follows.
		if(plv < 1)
			plv = 1;
		w = 15 + (ad - 1) * 4 + (plv - 1);
		h = 11 + (ad - 1) * 3 + (plv - 1);
		if(w > 39) w = 39;
		if(h > 29) h = 29;
	}
	fseed := trailseed ^ (f.depth * 16r45D9F3B) ^ (sub * 16r119DE1F3);
	if(fseed == 0)
		fseed = ad * 997 + 13;
	isBoss := (f.boss != "" && sub == subcnt);
	hasFix := (f.fixedgroup != "" && sub == 1);
	m := nethackmap(w, h, ad, hasFix, isBoss, fseed);
	fname := f.name + " (B" + string ad + ")";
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
			if(c == 'T' || c == 'C')
				gchests = (gy * w + gx, "loot") :: gchests;
			gx++;
		}
	}
	# The descent changes genre with depth: fantasy stone up
	# top, then the old machines, then the deep wrong dark.
	mat := f.material;
	lcol := f.lightcolor;
	amb := f.ambient;
	fogv := f.fog;
	if(ad >= 5){
		mat = "metal";
		lcol = -1882128385;	# 16r8FD0FFFF, cold machine light
		amb = 40;
		fogv = 104;
	}
	if(ad >= 7){
		lcol = -1191206913;	# 16rB8FF9FFF, sick deep glow
		amb = 24;
		fogv = 132;
	}
	return ref Explore->Floor(makefloorid(baseid, sub), fname, ad, w, h,
		f.rate, f.calm, f.encounters, f.fixedgroup, gchests, f.boss, m,
		mat, lcol, f.lightpower, f.lightrange, amb,
		fogv, fseed, f.outdoor);
}

tofloor(f: ref Data->Floor): ref Explore->Floor
{
	if(f == nil)
		return nil;
	return ref Explore->Floor(f.id, f.name, f.depth, f.width, f.height,
		f.rate, f.calm, f.encounters, f.fixedgroup, f.chests,
		f.boss, f.map, f.material, f.lightcolor, f.lightpower,
		f.lightrange, f.ambient, f.fog, f.roomseed, f.outdoor);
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

sync(g: ref State)
{
	if(g == nil || g.walk == nil)
		return;
	g.run.floor = g.walk.f.id;
	g.run.x = g.walk.x;
	g.run.y = g.walk.y;
	g.run.facing = g.walk.facing;
	g.run.steps = g.walk.steps;
	g.run.calmsteps = g.walk.calm;
	g.run.rng = rngmod->save(g.rng);
	g.run.floors = replacefloor(g.run.floors, g.walk.state);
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
	rng := rngmod->restore(run.rng);
	if(rng == nil)
		return (nil, "game: bad rng");
	fs: ref Explore->FloorState;
	for(l := run.floors; l != nil; l = tl l)
		if((hd l).id == run.floor)
			fs = hd l;
	fl: ref Explore->Floor;
	if(run.floor == "town"){
		fl = townfloor(cat, run.seed);
	}else if(run.floor == "trail" || run.floor == "trail-return"){
		(tfl, dsx, dsy, dex, dey) := trailfloor(run.trailseed,
			run.trailmode);
		fl = tfl;
	}else{
		ow := 0; oh := 0;
		if(fs != nil && len fs.seen > 0){
			oh = len fs.seen;
			ow = len fs.seen[0];
		}
		fl = dungeonfloor(cat, run.floor, run.trailseed, partylevel(run.party), ow, oh);
	}
	if(fl == nil)
		return (nil, "game: unknown floor "+run.floor);
	walk: ref Explore->Walk;
	if(fs == nil)
		walk = exploremod->new(fl);
	else
		walk = exploremod->newstate(fl, fs, run.x, run.y, run.facing,
			run.steps, run.calmsteps);
	if(walk == nil)
		return (nil, "game: bad floor state");
	return (ref State(cat, run, walk, nil, rng, nil, nil, nil, nil), nil);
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
	callings: list of string;
	names: list of string;
	n := datamod->callingcount(cat);
	if(n < 3)
		return (nil, "game: need three callings");
	for(i := 0; i < 3; i++)
		callings = appendstr(callings, datamod->callingat(cat, i).id);
	if(datamod->namecount(cat) < 3)
		return (nil, "game: need three names");
	for(i = 0; i < 3; i++)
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
	used: list of string;
	cl := callings;
	nl := names;
	for(i := 0; i < np; i++){
		cid := hd cl;
		nm := hd nl;
		c := datamod->findcalling(cat, cid);
		if(c == nil)
			return (nil, "game: unknown calling "+cid);
		for(ul := used; ul != nil; ul = tl ul)
			if(hd ul == cid)
				return (nil, "game: duplicate calling "+cid);
		used = cid :: used;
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
		cl = tl cl;
		nl = tl nl;
	}
	bag = bagadd(bag, "waystone", 1);
	run := ref Save->Run(seed, rngmod->save(rng), 0, fl.id,
		walk.x, walk.y, walk.facing, walk.steps, walk.calm, 0, 0, 0,
		big 0, party, bag, walk.state :: nil, nil, nil);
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
	ids := c.weapon :: c.armor :: c.charm :: c.helm :: c.boots ::
		c.gloves :: c.ring :: c.amulet :: nil;
	for(; ids != nil; ids = tl ids){
		it := datamod->finditem(cat, hd ids);
		if(it != nil){
			b.physical += it.physical;
			b.agility += it.agility;
			b.willpower += it.willpower;
			b.charisma += it.charisma;
			b.intelligence += it.intelligence;
		}
	}
	c.bonus = b;
	rulesmod->clampcurrent(c);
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
	if(bagcount(g.run.bag, item) <= 0)
		return "item not carried";
	old := "";
	case it.slot {
	"weapon" =>	old = m.c.weapon;
	"armor" =>	old = m.c.armor;
	"charm" =>	old = m.c.charm;
	"helm" =>	old = m.c.helm;
	"boots" =>	old = m.c.boots;
	"gloves" =>	old = m.c.gloves;
	"ring" =>	old = m.c.ring;
	"amulet" =>	old = m.c.amulet;
	}
	g.run.bag = bagtake(g.run.bag, item, 1);
	if(old != "")
		g.run.bag = bagadd(g.run.bag, old, 1);
	case it.slot {
	"weapon" =>	m.c.weapon = item;
	"armor" =>	m.c.armor = item;
	"charm" =>	m.c.charm = item;
	"helm" =>	m.c.helm = item;
	"boots" =>	m.c.boots = item;
	"gloves" =>	m.c.gloves = item;
	"ring" =>	m.c.ring = item;
	"amulet" =>	m.c.amulet = item;
	}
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
	}else if(it.use == "cleanse"){
		if(c.hp <= 0)
			return "cannot cleanse a downed member";
		rulesmod->cleareffects(c);
	}else if(it.use == "revive"){
		if(c.hp > 0)
			return "member is not downed";
		c.hp = max(1, rulesmod->charmaxhp(c) / 4);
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
	# until it is killed: named, tougher, carrying the
	# rumored item (paid out in endbattle).
	if(step.kind == Explore->ENCOUNTER && g.walk != nil &&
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
			hfixed := base.hfixed;
			if(hfixed <= 0){
				if(base.hmax > 0)
					hfixed = base.hmax * 5 / 2;
				else
					hfixed = 60;
			}else
				hfixed = hfixed * 5 / 2;
			up := ref Data->Enemy(base.id, hold.name, ns,
				base.hmin * 2, base.hmax * 2, hfixed,
				base.abilities, base.ai, base.target,
				base.loot,
				"It carries the " + hold.itemname + ".",
				base.xp, base.gmin * 2, base.gmax * 2,
				0, base.shape);
			enemies = appendenemy(enemies, up);
			# Leader goes first in the line.
			for(i := len enemies - 1; i > 0; i--)
				enemies[i] = enemies[i-1];
			enemies[0] = up;
		}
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
	g.battle = b;
	g.flow = flowmod->new(b);
	g.bst = step;
	return nil;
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
		if(g.bst.kind == Explore->BOSS){
			exploremod->markboss(g.walk, 1);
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
			if(u.boss)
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
			li := genloot(g, level, forced);
			if(li != nil){
				g.run.bag = bagadd(g.run.bag, li.id, 1);
				g.drops = appendstr(g.drops, li.name);
			}
		}
	}
	# Death: a member still down when the battle ends does
	# not march on.  Down was their chance to be raised;
	# the threshold takes the rest.  If no one is left
	# standing to carry the run, the run is a defeat.
	if(res == Battle->VICTORY || res == Battle->FLED){
		keep: list of ref Save->Member;
		for(i := 0; i < len g.run.party; i++){
			m := g.run.party[i];
			gone := 0;
			for(j := 0; j < len g.battle.units; j++){
				u := g.battle.units[j];
				if(u != nil && u.side == Battle->PARTY &&
					u.c == m.c && u.c.hp <= 0)
					gone = 1;
			}
			if(!gone)
				keep = m :: keep;
		}
		if(keep == nil){
			res = Battle->DEFEAT;
		}else{
			np := array[len keep] of ref Save->Member;
			k := len keep - 1;
			for(kl := keep; kl != nil; kl = tl kl){
				np[k] = hd kl;
				k--;
			}
			g.run.party = np;
		}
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
	step := exploremod->move(g.walk, dx, dy, rngmod->range(g.rng, 1000000));
	sync(g);
	return step;
}

movefwd(g: ref State): ref Explore->Step
{
	inits();
	if(g == nil || g.walk == nil || g.rng == nil)
		return nil;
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
	step := exploremod->back(g.walk,
		rngmod->range(g.rng, 1000000));
	sync(g);
	return step;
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
	if(item == "loot"){
		level := 1;
		if(g.walk != nil && g.walk.f != nil && g.walk.f.depth > 1)
			level = g.walk.f.depth;
		li := genloot(g, level, "");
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
		int 16rFFF0D0FF, 20, 4, 170, 12, seed, 1);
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
	return ref Explore->Floor("town", t.name, 0, w, h,
		t.rate, t.calm, ("townsfolk", 1) :: nil, "", nil, "",
		m, t.material, t.lightcolor, t.lightpower,
		t.lightrange, t.ambient, t.fog, t.roomseed, 1);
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
	g.walk = w;
	sync(g);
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
	plv := 1;
	if(g.run != nil){
		tseed = g.run.trailseed;
		plv = partylevel(g.run.party);
	}
	nextid := nextfloorid(g.cat, tseed, g.walk.f.id);
	if(nextid == "")
		return "game: no floor below "+g.walk.f.id;
	nfl := dungeonfloor(g.cat, nextid, tseed, plv, 0, 0);
	w := exploremod->descend(g.walk, nfl);
	if(w == nil)
		return "game: cannot descend to "+nextid;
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
	plv := 1;
	if(g.run != nil){
		tseed = g.run.trailseed;
		plv = partylevel(g.run.party);
	}
	id1 := nextfloorid(g.cat, tseed, g.walk.f.id);
	if(id1 == "")
		return nil;
	id2 := nextfloorid(g.cat, tseed, id1);
	if(id2 == "")
		return nil;
	return dungeonfloor(g.cat, id2, tseed, plv, 0, 0);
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

trap(g: ref State, index: int): (string, int)
{
	inits();
	if(g == nil || g.run == nil || g.walk == nil || g.walk.f == nil)
		return ("", 0);
	depth := g.walk.f.depth;
	if(depth < 1)
		depth = 1;
	h := (g.walk.f.roomseed ^ (index * 16r45D9F3B)) & 16r7FFFFFFF;
	# Wayfarer is the dedicated Wizardry trap specialist (spots & disarms traps!)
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
		# Classic Wizardry Teleporter Rune! Warp party to another open tile on the floor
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
		return ("TRAP! A Wizardry teleporter rune warps the party across the floor!", 0);
	* =>
		# Alarm Glyph: summons an ambush!
		sync(g);
		return ("TRAP! An alarm glyph rings out — monsters converge!", 1);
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
	g.run.bag = bagadd(g.run.bag, item, 1);
	return nil;
}

# No one shop sells everything: each trade owns its shelf.
# smith: weapons and armor.  relief: cures and holy trinkets.
# goods: everything else.  (A camp trader stocks relief only.)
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
	if(it.use != "" || it.slot == "amulet" ||
	   it.slot == "ring" || it.slot == "charm")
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
