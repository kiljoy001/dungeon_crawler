implement DungeonTest;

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
	CLIMB, DEEPPORTAL, ENCOUNTER, MOVED, BLOCKED, UPSTAIR: import explore;

DungeonTest: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
};

stderr: ref Sys->FD;
cat: ref Data->Catalog;

init(nil: ref Draw->Context, nil: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	testing = load Testing Testing->PATH;
	data = load Data Data->PATH;
	explore = load Explore Explore->PATH;
	game = load Game Game->PATH;
	if(testing == nil || data == nil || explore == nil || game == nil){
		sys->fprint(stderr, "dungeon_test: cannot load a module: %r\n");
		raise "fail:load";
	}
	testing->init();
	t := testing->newT("dungeon");
	(cat, err) := data->loaddir("/data");
	if(err != nil){
		t.assert(0, "load /data: "+err);
		finish(t);
		return;
	}

	(g, ge) := game->newrun(cat, big 31);
	t.assert(ge == nil, "new run");
	if(ge != nil || g == nil){
		finish(t);
		return;
	}
	t.assert(game->expedition(g) == nil, "expedition starts");
	t.assert(game->descend(g) == nil, "enter the first floor");

	# Walk down eight floors.  Every generated floor must be
	# whole: right shape, entry and exit present, and the way
	# out reachable from the way in.
	firstw := 0;
	sawladder := 0;
	sawportal := 0;
	sawgrade := 0;
	deepw := 0;
	for(d := 0; d < 8; d++){
		f := g.walk.f;
		t.assert(f != nil, "floor present");
		if(f == nil)
			break;
		rows := splitrows(f.map);
		t.asserteq(len rows, f.height, "map height matches");
		badrow := 0;
		for(y := 0; y < len rows; y++)
			if(len rows[y] != f.width)
				badrow = 1;
		t.assert(!badrow, "map width matches");
		t.assert(countc(f.map, 'E') >= 1, "floor has an entry");
		t.asserteq(countc(f.map, '<'), 1, "floor has one stair up");
		t.asserteq(countc(f.map, 'X'), 0, "and no waystone on its floor");
		t.assert(countc(f.map, '>') + countc(f.map, 'B') >= 1,
			"floor has a way down");
		vis := flood(f, rows, f.width, f.height, 0);
		t.assert(reaches(rows, vis, '>') || reaches(rows, vis, 'B'),
			"the way down is reachable");
		{
			ui := findcell(rows, '<');
			(ux, uy) := (ui % f.width, ui / f.width);
			rock := before := 0;
			for(ud := 0; ud < 4; ud++){
				(dx, dy) := explore->deltas(ud);
				(nx, ny) := (ux + dx, uy + dy);
				if(nx < 0 || ny < 0 || nx >= f.width || ny >= len rows || rows[ny][nx] == '#')
					rock++;
				else if(rows[ny][nx] == '.' && vis[ny * f.width + nx])
					before++;
			}
			t.assert(rock == 3 && before == 1, "the stair up is cut into rock, and can be walked up to");
		}
		# Deep floors sprawl like the old towers: two stairs
		# down, both reachable, so the descent loops.
		# A maze has the one.
		if(f.depth >= 7 && countc(f.map, 'B') == 0 && !explore->ismaze(f)){
			t.assert(countc(f.map, '>') >= 2,
				"deep floors have two stairs down");
			allreach := 1;
			for(y := 0; y < len rows; y++)
				for(x := 0; x < len rows[y]; x++)
					if(rows[y][x] == '>' && !vis[y * f.width + x])
						allreach = 0;
			t.assert(allreach, "both deep stairs reachable");
		}
		if(d == 0)
			firstw = f.width;
		deepw = f.width;
		# The look changes genre with depth: deep floors are
		# machine metal under bad light.
		if(f.depth >= 5 && f.material != "alloy"){
			sawgrade = 1;
			t.assertseq(f.material, "metal",
				"deep floors are machine metal");
			t.assert(f.ambient <= 40,
				"deep floors are darker");
		}

		# Vertical room: a ladder pair, and the far end is a
		# gallery no corridor reaches.
		if(countc(f.map, 'U') == 2){
			sawladder = 1;
			(u1, u2) := upair(rows, f.width, f.height);
			t.assert(vis[u1] != vis[u2],
				"gallery is ladder-only");
			vis2 := flood(f, rows, f.width, f.height, 1);
			t.assert(vis2[u2], "ladder joins the gallery");
			if(u1 >= 0){
				w := explore->new(f);
				(ax, ay) := beside(rows, f.width, f.height, u1);
				w.x = ax;
				w.y = ay;
				st := explore->move(w,
					u1 % f.width - ax,
					u1 / f.width - ay, 0);
				t.assert(st != nil && st.kind == CLIMB,
					"stepping on a ladder climbs");
				t.asserteq(w.y * f.width + w.x, u2,
					"the climb lands at the other ladder");
			}
		}
		# A camp trader sets up in the deep floors: a shop
		# room inside the dungeon itself.
		if(f.depth >= 6 && countc(f.map, 'B') == 0){
			t.assert(countc(f.map, 'S') == 1,
				"deep floors have a camp trader");
			t.assert(reaches(rows, vis, 'S'),
				"the camp trader is reachable");
		}
		if(countc(f.map, 'P') >= 1){
			sawportal = 1;
			t.assert(reaches(rows, vis, 'P'),
				"the deep portal is reachable");
			# Stepping into the vortex is not entering it:
			# the party stands in the frame and chooses.
			pw := explore->new(f);
			pidx := findcell(rows, 'P');
			(ax2, ay2) := beside(rows, f.width, f.height, pidx);
			pw.x = ax2;
			pw.y = ay2;
			st := explore->move(pw, pidx % f.width - ax2,
				pidx / f.width - ay2, 0);
			t.assert(st != nil && st.kind == MOVED,
				"stepping into a portal does not fire it");
			t.asserteq(pw.y * f.width + pw.x, pidx,
				"the party stands in the portal");
			st = explore->activate(pw);
			t.assert(st != nil && st.kind == DEEPPORTAL,
				"activating a deep portal offers the drop");
		}
		# Notices hang on a room's back wall, four or five to a
		# floor with the rooms for them, each where the party can reach and read it.
		nn := countc(f.map, 'N');
		t.assert(nn >= 1 && nn <= 5, "a floor has its notices: " + string nn);
		for(y = 1; y < len rows; y++)
			for(x := 0; x < len rows[y]; x++)
				if(rows[y][x] == 'N'){
					t.assert(rows[y - 1][x] == '#', "a notice hangs on a wall");
					t.assert(vis[y * f.width + x] != 0, "a notice can be reached");
				}
		{
			ui := findcell(rows, '<');
			for(ud := 0; ud < 4; ud++){
				(dx, dy) := explore->deltas(ud);
				(nx, ny) := (ui % f.width - dx, ui / f.width - dy);
				if(nx < 0 || ny < 0 || nx >= f.width || ny >= len rows || rows[ny][nx] != '.')
					continue;
				uw := explore->newat(f, nx, ny);
				uw.facing = (ud + 2) % 4;
				st := explore->move(uw, dx, dy, 0);
				t.assert(st != nil && st.kind == BLOCKED, "backing into the stair up does not climb it");
				uw.facing = ud;
				st = explore->move(uw, dx, dy, 0);
				t.assert(st != nil && st.kind == UPSTAIR && uw.x == nx && uw.y == ny,
					"walking at the stair up asks to climb it");
			}
			t.assert(explore->activate(explore->new(f)) == nil,
				"plain floor activates nothing");
		}
		e := game->descend(g);
		if(e != nil)
			break;	# the bottom of the pit, for this seed
	}
	t.assert(deepw > firstw, "deeper floors sprawl wider");
	upstairs(t, g);
	doorfloors(t, g);
	residents(t, g);
	walledup(t, g.cat);
	pillars(t, g.cat);
	halls(t, g.cat);
	levels(t, g.cat);
	climbing(t, g.cat);
	mazes(t, g);
	quests(t, cat);
	t.assert(sawladder, "some floor has a vertical room");
	t.assert(sawportal, "some floor has a deep portal");
	t.assert(sawgrade, "the walk reaches the graded depths");

	# Wandering leaks: none shallow, at least one deep, and
	# the drift moves as steps pass.  When its cell and the
	# party's cell meet, it is a fight, not a message.
	t.assert(explore->leakcount(g.walk) >= 1,
		"a deep floor has a wandering leak");
	{
		w := explore->new(g.walk.f);
		(x1, y1) := explore->leakpos(w, 0);
		t.assert(x1 >= 0 && y1 >= 0, "leak has a position");
		distinct := 0;
		px := x1;
		py := y1;
		for(s := 2; s <= 7; s++){
			w.steps = s;
			(x2, y2) := explore->leakpos(w, 0);
			if(x2 != px || y2 != py)
				distinct = 1;
			px = x2;
			py = y2;
		}
		t.assert(distinct, "the leak drifts as steps pass");
		# Stand next to where it will be, then step in.
		w.steps = 4;
		(tx, ty) := explore->leakpos(w, 0);
		rows := splitrows(g.walk.f.map);
		(ax, ay) := beside(rows, g.walk.f.width,
			g.walk.f.height, ty * g.walk.f.width + tx);
		w.x = ax;
		w.y = ay;
		w.steps = 3;
		st := explore->move(w, tx - ax, ty - ay, 0);
		t.assert(st != nil && st.kind == ENCOUNTER &&
			st.item == "leak", "the leak catches you");
	}

	# A deep drop skips a floor: two levels deeper, in one step.
	(g2, ge2) := game->newrun(cat, big 37);
	t.assert(ge2 == nil, "second run");
	if(ge2 == nil && g2 != nil){
		game->expedition(g2);
		game->descend(g2);
		d0 := g2.walk.f.depth;
		e := game->deepdrop(g2);
		t.assert(e == nil, "deep drop works");
		t.asserteq(g2.walk.f.depth, d0 + 2,
			"deep drop goes two floors down");
	}

	# Below the ash vault: the buried works, older than the dark
	# that took the floors above, keep their own alloy and their
	# own cold light, however deep they lie.
	(g3, ge3) := game->newrun(cat, big 31);
	t.assert(ge3 == nil && g3 != nil, "new run for the works");
	if(g3 != nil){
		t.assert(game->expedition(g3) == nil, "the works run sets out");
		reached := 0;
		for(n := 0; n < 24 && !reached; n++){
			if(game->descend(g3) != nil)
				break;
			id := g3.walk.f.id;
			if(len id >= 12 && id[0:12] == "buried-works")
				reached = 1;
		}
		t.assert(reached, "the descent reaches the buried works");
		if(reached){
			f := g3.walk.f;
			t.assert(f.depth >= 7, "the works lie at the deep floors' depth");
			t.assertseq(f.material, "alloy", "the works keep their alloy");
			t.asserteq(f.lightcolor, int 16rB8F0E0FF, "the works keep their own light");
			t.asserteq(f.ambient, 30, "the works keep their own dark");
		}
	}

	# The lower pens: below the first layer the run's seed puts a
	# sealed door ('Y') on some floors, on a room's back wall.
	withdoor := 0;
	below := 0;
	firstdoor := 0;
	sanctumdoor := 0;
	twodoors := 0;
	offwall := 0;
	moved := 0;
	differs := 0;
	badpens := 0;
	for(ps := 1; ps <= 30; ps++){
		(ga, nil) := game->newrun(cat, big ps);
		(gb, nil) := game->newrun(cat, big ps);
		if(ga == nil || gb == nil || game->expedition(ga) != nil ||
			game->expedition(gb) != nil)
			continue;
		for(n := 0; n < 20; n++){
			if(game->descend(ga) != nil || game->descend(gb) != nil)
				break;
			f := ga.walk.f;
			if(f.map != gb.walk.f.map)
				differs++;
			base := f.id;
			for(i := 0; i < len base; i++)
				if(base[i] == ':'){
					base = base[0:i];
					break;
				}
			df := data->findfloor(cat, base);
			doors := countc(f.map, 'Y');
			if(doors > 1)
				twodoors++;
			if(df != nil && df.depth == 1){
				if(doors > 0)
					firstdoor++;
				continue;
			}
			below++;
			if(countc(f.map, 'B') > 0 && doors > 0)
				sanctumdoor++;
			if(doors == 0)
				continue;
			withdoor++;
			pf := game->pensfloor(cat, f);
			if(pf == nil || countc(pf.map, '!') != 1 || countc(pf.map, 'X') != 1 ||
				countc(pf.map, 'E') != 1 || countc(pf.map, '>') + countc(pf.map, 'P') +
				countc(pf.map, 'S') + countc(pf.map, 'Y') != 0)
				badpens++;
			else{
				prow := splitrows(pf.map);
				pv := flood(pf, prow, pf.width, pf.height, 0);
				if(!reaches(prow, pv, '!') || !reaches(prow, pv, 'X'))
					badpens++;
			}
			rows := splitrows(f.map);
			for(y := 1; y < len rows - 1; y++)
				for(x := 1; x < len rows[y] - 1; x++)
					if(rows[y][x] == 'Y' && (rows[y-1][x] != '#' ||
						rows[y+1][x] != '.'))
						offwall++;
			# Take the door out and put it back: it is the one
			# cell its own draw changes, so nothing else moved.
			# The doors, the wheel and the pillars come after it, on plain floor, and
			# the room walled up, in the rock.
			before := "";
			plain := "";
			(gw, gh) := (f.width, f.height);
			if(len f.levels > 0)	# the ground alone
				(gw, gh) = (f.levels[0].w, f.levels[0].h);
			gm := "";
			for(i = 0; i < gh; i++){
				if(i > 0)
					gm += "\n";
				gm += rows[i][0:gw];
			}
			for(i = 0; i < len gm; i++){
				c := gm[i:i+1];
				if(c == "+" || c == "J" || c == "O")
					c = ".";
				if(c == "D")
					c = "#";
				before += c;
				if(c == "Y")
					c = ".";
				plain += c;
			}
			again := game->addpensdoor(plain, gw, gh,
				f.roomseed, df.depth, 0);
			if(again != before)
				moved++;
		}
	}
	t.assert(withdoor > 0, "some floors below the first layer keep a door to the pens");
	t.assert(withdoor * 2 < below, "most floors keep no door to the pens");
	t.asserteq(offwall, 0, "the pens door is on a back wall");
	t.asserteq(twodoors, 0, "a floor keeps at most one door to the pens");
	t.asserteq(differs, 0, "the pens door is the same for the same seed");
	t.asserteq(firstdoor, 0, "the first layer keeps no door to the pens");
	t.asserteq(sanctumdoor, 0, "no sanctum keeps a door to the pens");
	t.asserteq(moved, 0, "the pens door moves nothing else");
	t.asserteq(badpens, 0, "every pens keeps the first litter and one way out, both reached from the way in");
	sys->fprint(sys->fildes(2), "pens doors: %d of %d floors below the first layer\n", withdoor, below);

	finish(t);
}

splitrows(m: string): array of string
{
	n := 1;
	for(i := 0; i < len m; i++)
		if(m[i] == '\n')
			n++;
	rows := array[n] of string;
	k := 0;
	start := 0;
	for(i = 0; i <= len m; i++){
		if(i == len m || m[i] == '\n'){
			rows[k] = m[start:i];
			k++;
			start = i + 1;
		}
	}
	return rows;
}

countc(m: string, c: int): int
{
	n := 0;
	for(i := 0; i < len m; i++)
		if(m[i] == c)
			n++;
	return n;
}

# Work taken at the board is on its floor, in reach, and paid once.
quests(t: ref T, cat: ref Data->Catalog)
{
	missing := unreached := placed := 0;
	for(s := 1; s <= 25; s++){
		(g, nil) := game->newrun(cat, big (s * 7717));
		if(g == nil)
			continue;
		first := game->offers(g);
		if(len first != 3)
			missing++;
		for(l := first; l != nil; l = tl l){
			(hd l).name = "Q" + string (hd l).kind;
			game->takequest(g, hd l);
		}
		if(game->offers(g) != nil)
			t.assert(0, "work taken is off the board");
		game->expedition(g);
		for(d := 1; d <= 3 && game->descend(g) == nil; d++){
			f := g.walk.f;
			rows := splitrows(f.map);
			vis := flood(f, rows, f.width, f.height, 1);
			here := game->questhere(g);
			if(len here != 1){
				missing++;
				continue;
			}
			q := hd here;
			c := "hgv"[q.kind];
			at := -1;
			for(y := 0; y < len rows; y++)
				for(x := 0; x < len rows[y]; x++)
					if(rows[y][x] == c)
						at = y * f.width + x;
			if(at < 0){
				missing++;
				continue;
			}
			placed++;
			if(!vis[at])
				unreached++;
			w := g.walk;
			(ax, ay) := beside(rows, f.width, f.height, at);
			if(s == 1){
				(ox, oy) := (w.x, w.y);
				w.x = ax;
				w.y = ay;
				st := explore->move(w, at % f.width - ax, at / f.width - ay, 0);
				if(q.kind == Save->QHUNT){
					t.assert(st.kind == Explore->FIXED && st.item == "hunt", "a hunt's lair is a fight");
					t.assert(game->startbattle(g, st) == nil, "the hunt begins");
					named := 0;
					for(u := 0; g.battle != nil && u < len g.battle.units; u++)
						if(g.battle.units[u].c.name == q.name)
							named++;
					t.asserteq(named, 1, "the beast has the board's name for it");
					g.battle = nil;
					game->questfound(g, at);
				}else{
					t.asserteq(st.kind, Explore->QUEST, "a lost thing or person is found by walking to it");
					t.assert(game->questfound(g, st.index) == q, "and is the one the board asked for");
				}
				t.asserteq(q.state, Save->QDONE, "the quest is done");
				t.assert(game->questfound(g, at) == nil, "it is not found twice");
				dir := "/tmp/questsave";
				sys->create(dir, Sys->OREAD, Sys->DMDIR | 8r755);
				t.assert(game->save(g, dir) == nil, "saves with a quest done");
				(g2, e2) := game->loadrun(cat, dir);
				t.assert(e2 == nil && g2 != nil && g2.walk.f.map == f.map,
					"the floor of a done quest is made again the same: " + e2);
				(w.x, w.y) = (ox, oy);
			}
		}
		if(s == 1){
			gold := g.run.gold;
			owed := 0;
			for(l = g.run.quests; l != nil; l = tl l)
				owed += (hd l).gold;
			t.asserteq(len game->payquests(g), 3, "the board pays for each");
			t.asserteq(g.run.gold, gold + owed, "what it said it would");
			t.assert(game->payquests(g) == nil && g.run.gold == gold + owed, "and pays once");
			game->expedition(g);
			t.asserteq(len game->offers(g), 3, "after another trip the board has new work");
			game->payquests(g);
			t.assert(g.run.quests == nil, "and what was paid is forgotten");
			while(game->descend(g) == nil)
				t.assert(countc(g.walk.f.map, 'h') + countc(g.walk.f.map, 'g') +
					countc(g.walk.f.map, 'v') == 0, "paid work is not put out again");
		}
	}
	t.asserteq(missing, 0, "a quest taken is on its floor");
	t.assert(placed > 60 && unreached == 0, "in reach of the way in: " + string unreached + " of " + string placed);
}

# A room walled up is come into by its secret door and no other way, and there
# is one in each part of every dungeon, for that is what is said in town.
# A Wayfarer feels some of the doors, and never where there is none.
walledup(t: ref T, cat: ref Data->Catalog)
{
	floors := rooms := open := without := felt := 0;
	for(s := 1; s <= 25; s++){
		(g, nil) := game->newrun(cat, big s * big 7919 + big 13);
		if(g == nil || game->expedition(g) != nil)
			continue;
		has := array[5] of { * => 0 };
		parts := array[5] of { * => 0 };
		while(game->descend(g) == nil){
			f := g.walk.f;
			part := partof(f.name);
			parts[part] = 1;
			floors++;
			rows := splitrows(f.map);
			(w, h) := (f.width, f.height);
			at := -1;
			for(i := 0; i < w * h; i++)
				if(rows[i / w][i % w] == 'D')
					at = i;
			if(at < 0)
				continue;
			rooms++;
			has[part] = 1;
			rows[at / w][at % w] = '#';
			seen := flood(f, rows, w, h, 0);
			inside := 0;
			near := array[] of { at - w, at + 1, at + w, at - 1 };
			for(i = 0; i < 4; i++){
				c := rows[near[i] / w][near[i] % w];
				if(c == '#')
					continue;
				if(!seen[near[i]])
					inside++;
				else{
					g.walk.x = near[i] % w;
					g.walk.y = near[i] / w;
					(who, cell) := game->draught(g);
					if(cell >= 0 && (cell != at || who == ""))
						open++;
					if(cell == at)
						felt++;
				}
			}
			if(inside != 1)
				open++;
		}
		for(i := 0; i < len has; i++)
			if(parts[i] && !has[i])
				without++;
	}
	t.asserteq(open, 0, "a walled-up room has no way in but its secret door");
	t.assert(rooms * 10 > floors * 6, "most floors have one: " + string rooms + " of " + string floors);
	t.asserteq(without, 0, "and there is one in every part of the vault");
	t.assert(felt * 10 > rooms * 3 && felt * 10 < rooms * 9,
		"a Wayfarer feels the draught of some: " + string felt + " of " + string rooms);
}

# Pillars stand in the open rooms, solid, and close nothing off: what is
# walked to with them taken away is walked to with them there.
pillars(t: ref T, cat: ref Data->Catalog)
{
	floors := with := n := cut := through := beside := below := ladders := 0;
	for(s := 1; s <= 25; s++){
		(g, nil) := game->newrun(cat, big s * big 7919 + big 13);
		if(g == nil || game->expedition(g) != nil)
			continue;
		for(down := 1; game->descend(g) == nil; down++){
			f := g.walk.f;
			floors++;
			rows := splitrows(f.map);
			(w, h) := (f.width, f.height);
			if(down > 1 && !explore->ismaze(f)){
				below++;
				if(countc(f.map, 'U') == 2 || countc(f.map, '(') > 0)
					ladders++;
			}
			if(countc(f.map, 'O') == 0)
				continue;
			with++;
			seen := flood(f, rows, w, h, 1);
			bare := splitrows(f.map);
			for(i := 0; i < w * h; i++)
				if(bare[i / w][i % w] == 'O')
					bare[i / w][i % w] = '.';
			all := flood(f, bare, w, h, 1);
			for(i = 0; i < w * h; i++){
				(x, y) := (i % w, i / w);
				if(rows[y][x] != 'O'){
					if(all[i] != seen[i])
						cut++;
					continue;
				}
				n++;
				for(d := 0; d < 4; d++){
					(dx, dy) := explore->deltas(d);
					c := rows[y + dy][x + dx];
					if(c == '#' || c == 'D' || c == '+' || c == '=' || c == '<')
						beside++;
					walk := explore->newat(f, x + dx, y + dy);
					st := explore->move(walk, -dx, -dy, 0);
					if(st == nil || st.kind != BLOCKED || walk.x != x + dx || walk.y != y + dy)
						through++;
				}
			}
		}
	}
	t.assert(with * 2 > floors, "most floors have pillars: " + string n + " on " + string with + " of " + string floors);
	t.assert(ladders * 10 > below * 7, "most floors below the first have a ladder: " + string ladders + " of " + string below);
	t.asserteq(cut, 0, "pillars cut nothing off");
	t.asserteq(beside, 0, "and stand clear of walls, doors and stairs");
	t.asserteq(through, 0, "and nobody walks through one");
}

# A great hall's gallery: a rail over the drop, a chest at its end, and one
# ladder between the two storeys, up and down.
halls(t: ref T, cat: ref Data->Catalog)
{
	floors := with := first := firstwith := fell := climbs := nochest := low := 0;
	for(s := 1; s <= 40; s++){
		(g, nil) := game->newrun(cat, big s * big 7919 + big 13);
		if(g == nil || game->expedition(g) != nil)
			continue;
		for(down := 1; down < 8 && game->descend(g) == nil; down++){
			f := g.walk.f;
			# a floor with levels has halls between them instead
			if(explore->ismaze(f) || countc(f.map, '(') > 0)
				continue;
			floors++;
			if(down == 2)
				first++;
			if(countc(f.map, 'r') == 0)
				continue;
			with++;
			if(down == 2)
				firstwith++;
			rows := splitrows(f.map);
			chest := deep := 0;
			for(i := 0; i < f.width * f.height; i++){
				(x, y) := (i % f.width, i / f.width);
				if(!explore->raised(rows, x, y))
					continue;
				if(rows[y][x] == 'T')
					chest++;
				if(rows[y][x] != 'r')
					continue;
				deep = 0;
				while(rows[y + deep + 1][x] != '#')
					deep++;
				if(deep < 3)
					low++;
				w := explore->newat(f, x, y);
				st := explore->move(w, 0, 1, 0);
				if(st.kind != BLOCKED || w.y != y)
					fell++;
				w = explore->newat(f, x, y + 1);
				st = explore->move(w, 0, -1, 0);
				if(st.kind != BLOCKED || w.y != y + 1)
					fell++;
			}
			if(chest < 1)
				nochest++;
			(u1, u2) := upair(rows, f.width, f.height);
			w := explore->newat(f, u2 % f.width, u2 / f.width);
			st := explore->move(w, 0, -1, 0);
			if(u2 != u1 + f.width || st.kind != CLIMB || w.y * f.width + w.x != u1 ||
				rows[w.y][w.x + explore->deltas(w.facing).t0] != 'r')
				climbs++;
			st = explore->move(w, 0, 1, 0);
			if(st.kind != CLIMB || w.y * f.width + w.x != u2)
				climbs++;
			# and stepped onto from the hall
			w = explore->newat(f, u2 % f.width, u2 / f.width + 1);
			if(walkable(rows[w.y][w.x])){
				st = explore->move(w, 0, -1, 0);
				if(st.kind != CLIMB || w.y * f.width + w.x != u1 ||
					rows[w.y][w.x + explore->deltas(w.facing).t0] != 'r')
					climbs++;
			}
		}
	}
	t.assert(with * 2 > floors, "most floors of one level have a great hall: " + string with + " of " + string floors);
	t.assert(firstwith * 2 > first, "and half the second floors do: " + string firstwith + " of " + string first);
	t.asserteq(low, 0, "a hall is three cells deep or more under its gallery");
	t.asserteq(fell, 0, "nobody walks off a gallery, or up into it");
	t.asserteq(climbs, 0, "the hall's ladder goes up and down");
	t.asserteq(nochest, 0, "a gallery has its chest");
}

# A floor's levels: walled off from each other on its map, each joined to the
# next by ladders one over the other, its halls' air over floor.
levels(t: ref T, cat: ref Data->Catalog)
{
	count := array[11] of { * => 0 };
	floors := crooked := cut := hollow := propped := twice := lost := astray := nohall := halls := 0;
	keepers := gates := wheels := kept := leaky := wide := levers := 0;
	for(s := 1; s <= 60; s++){
		(g, nil) := game->newrun(cat, big s * big 7919 + big 13);
		if(g == nil || game->expedition(g) != nil)
			continue;
		for(down := 0; down < 9 && game->descend(g) == nil; down++){
			floors++;
			f := g.walk.f;
			n := len f.levels;
			if(n == 0)
				n = 1;
			count[n]++;
			rows := splitrows(f.map);
			w := f.width;
			if(w > 60 || f.height > 90 || len rows != f.height)
				wide++;
			if(n == 1){
				if(findcell(rows, '(') >= 0 || findcell(rows, ')') >= 0 || findcell(rows, 'o') >= 0)
					astray++;
				continue;
			}
			vis := wholefloor(f, rows);
			air := array[n + 1] of { * => 0 };
			gated := array[n + 1] of { * => 0 };
			for(y := 0; y < len rows; y++)
				for(x := 0; x < len rows[y]; x++){
					c := rows[y][x];
					if(c == '#' || c == '<')
						continue;
					lv := explore->level(f, x, y);
					(gx, gy) := explore->ground(f, x, y);
					(ax, ay) := explore->onlevel(f, lv, gx, gy);
					if(ax != x || ay != y)
						astray++;
					for(d := 0; d < 4; d++){
						(dx, dy) := explore->deltas(d);
						if(rows[y + dy][x + dx] != '#' && explore->level(f, x + dx, y + dy) != lv)
							leaky++;
					}
					if(c != 'D' && c != 'o' && c != '<' && !vis[y * w + x] && !shutin(rows, x, y))
						cut++;
					if(c == '(' || c == ')'){
						(lx, ly) := explore->ladder(f, x, y);
						if(lx < 0){
							lost++;
							continue;
						}
						if(int rows[ly][lx] != '(' + ')' - c || explore->ladder(f, lx, ly).t0 != x)
							crooked++;
					}
					if(c == 'L' && lv > 1)
						levers++;
					if(lv == 1){
						if(c == 'o' || c == ')')
							astray++;
						continue;
					}
					case c {
					'M' =>	keepers++;
					'=' =>
						gates++;
						gated[lv]++;
					'J' =>
						wheels++;
						gated[lv]--;
					'o' =>
						air[lv]++;
						(ux, uy) := explore->onlevel(f, lv - 1, gx, gy);
						if(ux < 0 || rows[uy][ux] == '#' || rows[uy][ux] == 'D')
							hollow++;
						else if(rows[uy][ux] == 'O')
							propped++;
					'E' or '>' or '<' or 'B' or 'P' or 'S' or 'X' or 'Y' or 'N' =>
						twice++;
					}
				}
			for(k := 2; k <= n; k++){
				halls++;
				if(air[k] == 0)
					nohall++;
				if(gated[k] != 0)
					kept++;
			}
		}
	}
	line := "";
	for(i := 1; i < len count; i++)
		line += " " + string count[i];
	sys->print("levels, one to ten:%s\n", line);
	t.assert(count[1] < floors * 2 / 3 && count[2] > 0 && count[3] > 0, "floors with levels are common:" + line);
	t.assert(count[4] + count[5] > 0 && (count[4] + count[5]) * 5 < floors, "tall ones are not:" + line);
	t.assert(count[10] > 0 && count[10] * 25 < floors, "and a tower of ten is rare:" + line);
	t.asserteq(wide, 0, "the map is of a size to send");
	t.asserteq(leaky, 0, "no level is walked into from another");
	t.asserteq(crooked, 0, "a ladder comes out over the cell it went up from");
	t.asserteq(cut, 0, "every cell of a floor is come to, up and down its ladders");
	t.asserteq(hollow, 0, "a hall's air is over its floor");
	t.asserteq(propped, 0, "no pillar stands in a hall open above");
	t.asserteq(twice, 0, "the way in and the way down are on the ground");
	t.asserteq(lost, 0, "no ladder goes to nothing");
	t.asserteq(astray, 0, "the first level is the ground");
	t.assert(nohall * 4 < halls, "nearly every level looks down on a hall: " + string nohall + " of " + string halls + " do not");
	t.assert(keepers > 5 && gates > 5 && wheels == gates, "rooms upstairs are kept or gated: " + string keepers + " " +
		string gates + " " + string wheels);
	t.asserteq(kept, 0, "a gate's wheel is on its own level");
	t.assert(levers > 5, "some levers are upstairs: " + string levers);
}

# What is come to on foot and by the ladders, which are not walked over.
wholefloor(f: ref Explore->Floor, rows: array of string): array of int
{
	(w, h) := (f.width, f.height);
	vis := array[w * h] of { * => 0 };
	at := findcell(rows, 'E');
	if(at < 0)
		return vis;
	stack := at :: nil;
	vis[at] = 1;
	while(stack != nil){
		c := hd stack;
		stack = tl stack;
		(x, y) := (c % w, c / w);
		(lx, ly) := explore->ladder(f, x, y);
		if(lx >= 0){
			(x, y) = (lx, ly);
			vis[y * w + x] = 1;
		}
		for(d := 0; d < 4; d++){
			(dx, dy) := explore->deltas(d);
			(i, j) := (x + dx, y + dy);
			if(i < 0 || j < 0 || i >= w || j >= h || vis[j * w + i] || !walkable(rows[j][i]) ||
				rows[j][i] == '<' || rows[j][i] == 'D' || explore->ledge(rows[y][x], rows[j][i], dy))
				continue;
			vis[j * w + i] = 1;
			stack = j * w + i :: stack;
		}
	}
	return vis;
}

# Cells kept from the walk on purpose: behind a secret door, or the one
# ladder of a floor with a single level, or a pillar.
shutin(rows: array of string, x, y: int): int
{
	if(rows[y][x] == 'O' || findcell(rows, 'U') >= 0 || (rows[y][x] >= '1' && rows[y][x] <= '4'))
		return 1;
	for(j := y - 2; j <= y + 2; j++)
		for(i := x - 2; i <= x + 2; i++)
			if(j >= 0 && j < len rows && i >= 0 && i < len rows[j] && rows[j][i] == 'D')
				return 1;
	return 0;
}

# Up a ladder and down again, by walking; and a run saved upstairs.
climbing(t: ref T, cat: ref Data->Catalog)
{
	for(s := 1; s <= 40; s++){
		(g, nil) := game->newrun(cat, big s * big 104729 + big 5);
		if(g == nil || game->expedition(g) != nil)
			continue;
		for(down := 0; down < 5 && game->descend(g) == nil; down++){
			if((at := findcell(g.walk.rows, '(')) < 0)
				continue;
			f := g.walk.f;
			(x, y) := beside(g.walk.rows, f.width, f.height, at);
			g.walk = explore->newstate(f, g.walk.state, x, y, 0, 0, 0);
			(lx, ly) := (at % f.width, at / f.width);
			(gx, gy) := explore->ground(f, lx, ly);
			st := game->move(g, lx - x, ly - y);
			t.assert(st.kind == CLIMB && st.item == "up", "a step onto the ladder climbs it");
			(ux, uy) := (g.walk.x, g.walk.y);
			t.asserteq(explore->level(f, ux, uy), 2, "to the second level");
			(hx, hy) := explore->ground(f, ux, uy);
			t.assert(hx == gx && hy == gy && g.walk.rows[uy][ux] == ')', "right over the ladder's foot");
			(dx, dy) := explore->deltas(g.walk.facing);
			t.assert(walkable(g.walk.rows[uy + dy][ux + dx]) && g.walk.rows[uy + dy][ux + dx] != 'o', "facing a way to go");
			dir := "/tmp/levels_test";
			sys->create(dir, Sys->OREAD, Sys->DMDIR | 8r755);
			t.assertnil(game->save(g, dir), "save upstairs");
			(g2, e) := game->loadrun(cat, dir);
			t.assertnil(e, "load");
			if(g2 != nil)
				t.assert(g2.walk.f.id == f.id && g2.walk.x == ux && g2.walk.y == uy && g2.walk.f.map == f.map,
					"loaded on the same level of the same floor");
			ast := explore->activate(g.walk);
			t.assert(ast != nil && ast.kind == CLIMB && ast.item == "down", "the ladder's head goes down");
			t.assert(g.walk.x == lx && g.walk.y == ly, "to the ladder's foot");
			return;
		}
	}
	t.assert(0, "a floor with a ladder up");
}

partof(name: string): int
{
	parts := array[] of { "The upper stair", "The cistern", "The ash vault", "The buried works" };
	for(i := 0; i < len parts; i++)
		if(len name >= len parts[i] && name[0:len parts[i]] == parts[i])
			return i;
	return len parts;
}

# Every cell of a maze is reached on foot without its one-way doors, but
# for the hoard's keeper, who is on the only way to it.
mazes(t: ref T, g: ref Game->State)
{
	bad := ways := spins := dark := prizes := 0;
	n := 0;
	for(seed := 1; seed <= 60; seed++)
		for(size := 0; size < 3; size++){
			w := 19 + size * 3;
			h := 14 + size * 2;
			m := game->mazemap(w, h, 2 + seed % 9, seed * 104729);
			n++;
			if(m != game->mazemap(w, h, 2 + seed % 9, seed * 104729))
				bad++;
			rows := splitrows(m);
			shut := array[h] of string;
			nokeeper := array[h] of string;
			for(y := 0; y < h; y++){
				a := rows[y];
				for(x := 0; x < w; x++)
					if(explore->oneway(a[x]) >= 0)
						a[x] = '#';
				shut[y] = a;
				for(x = 0; x < w; x++)
					if(a[x] == 'M')
						a[x] = '#';
				nokeeper[y] = a;
			}
			all := flood(nil, shut, w, h, 0);
			some := flood(nil, nokeeper, w, h, 0);
			for(y = 0; y < h; y++)
				for(x := 0; x < w; x++)
					if(shut[y][x] != '#' && !all[y * w + x])
						bad++;
			if(countc(m, 'E') != 1 || countc(m, '>') != 1 || countc(m, 'X') != 1 ||
				countc(m, 'Q') != 1 || countc(m, 'M') != 1 || countc(m, 'N') < 1)
				bad++;
			if(countc(m, 'S') != (2 + seed % 9 >= 5))
				bad++;
			if(reaches(shut, some, 'Q') || !reaches(shut, some, '>') || !reaches(shut, some, 'X'))
				bad++;
			for(c := '1'; c <= '4'; c++)
				ways += countc(m, c);
			spins += countc(m, 'Z');
			dark += countc(m, ',');
			prizes += countc(m, 'T');
		}
	t.asserteq(bad, 0, "every maze is whole, and nobody can be shut in one");
	t.assert(ways >= n && spins >= n && dark >= n * 5 && prizes >= n * 2,
		"mazes have doors, spinners, darkness and treasure: " + string ways + " " +
		string spins + " " + string dark + " " + string prizes + " in " + string n);

	# A save made while a floor had another shape begins that floor again at
	# its entry; one made on the floor as it is goes on where it was.
	was := g.run.trailseed;
	here := g.walk;
	if(game->expedition(g) == nil && game->descend(g) == nil){
		game->turn(g, 1);
		(ex, ey, ef) := (g.walk.x, g.walk.y, g.walk.facing);
		dir := "/tmp/mazesave";
		sys->create(dir, Sys->OREAD, Sys->DMDIR | 8r755);
		t.assert(game->save(g, dir) == nil, "saves on a floor");
		(g2, e2) := game->loadrun(g.cat, dir);
		t.assert(e2 == nil && g2 != nil && g2.walk.facing == ef && g2.walk.x == ex && g2.walk.y == ey,
			"a save of the floor as it is goes on where it was");
		for(sy := 0; sy < len g.walk.state.seen; sy++){
			line := "";
			for(sx := 0; sx < g.walk.f.width; sx++)
				line[sx] = '.';
			g.walk.state.seen[sy] = line;
		}
		rock := g.walk.f.width;	# a cell on the west wall
		(g.walk.x, g.walk.y) = (rock % g.walk.f.width, 1);
		t.assert(game->save(g, dir) == nil, "saves on a floor of another shape");
		(g2, e2) = game->loadrun(g.cat, dir);
		t.assert(e2 == nil && g2 != nil, "a save of a floor since remade still loads: " + e2);
		if(g2 != nil)
			t.assert(g2.walk.rows[g2.walk.y][g2.walk.x] == 'E' && g2.walk.state.seen[0] != g.walk.state.seen[0],
				"and begins the floor again at its entry");
	}
	g.run.trailseed = was;
	g.walk = here;

	# How often a run meets one, on the floors as they are made.
	mz := floors := 0;
	seed0 := g.run.trailseed;
	keep := g.walk;
	for(s := 0; s < 60; s++){
		if(game->expedition(g) != nil)
			continue;
		while(game->descend(g) == nil){
			floors++;
			if(explore->ismaze(g.walk.f))
				mz++;
		}
	}
	g.run.trailseed = seed0;
	g.walk = keep;
	t.assert(mz > 20 && mz * 5 < floors, "mazes are rare: " + string mz + " of " + string floors);
}

# Stairs up over many seeds: where they lead, and what is found there.
upstairs(t: ref T, g: ref Game->State)
{
	seed0 := g.run.trailseed;
	keep := g.walk;
	out := up := bad := blocked := 0;
	for(s := 0; s < 40; s++){
		if(game->expedition(g) != nil)
			continue;
		ids := array[20] of string;
		for(n := 0; n < len ids && game->descend(g) == nil; n++){
			f := g.walk.f;
			ids[n] = f.id;
			rows := splitrows(f.map);
			si := findcell(rows, '<');
			clear := 0;
			for(d := 0; d < 4 && si >= 0; d++){
				(dx, dy) := explore->deltas(d);
				(nx, ny) := (si % f.width + dx, si / f.width + dy);
				if(ny >= 0 && ny < len rows && nx >= 0 && nx < f.width && rows[ny][nx] == '.')
					clear++;
			}
			if(clear != 1)
				blocked++;
			(id, nil) := game->upto(g);
			if(id == ""){
				out++;
				continue;
			}
			up++;
			above := 0;
			for(k := 0; k < n; k++)
				if(ids[k] == id)
					above = 1;
			if(!above || n == 0)
				bad++;
		}
	}
	t.asserteq(blocked, 0, "nothing is put before a stair up");
	t.asserteq(bad, 0, "a stair up leads to the surface or a floor above");
	t.assert(out > up && up * 4 > out, "some of each: " + string out + " out, " + string up + " up");

	# One that leads to a floor above, climbed.
	for(s = 0; s < 40; s++){
		if(game->expedition(g) != nil)
			continue;
		first := "";
		while(game->descend(g) == nil){
			if(first == ""){
				first = g.walk.f.id;
				g.walk.state.opened = 77 :: nil;
			}
			(id, name) := game->upto(g);
			if(id != first)
				continue;
			t.assert(game->climb(g) == nil && g.walk.f.id == first && g.walk.f.name == name,
				"the stair comes out on the floor it names");
			beside := 0;
			for(d := 0; d < 4; d++){
				(dx, dy) := explore->deltas(d);
				if(g.walk.rows[g.walk.y + dy][g.walk.x + dx] == '>')
					beside = 1;
			}
			t.assert(beside, "beside its way down");
			t.assert(g.walk.state.seen[g.walk.y][g.walk.x] != ' ', "and sees what is about it");
			t.assert(g.walk.state.opened != nil && hd g.walk.state.opened == 77,
				"a floor come back to is as it was left");
			t.assert(game->descend(g) == nil, "and the way down can be taken again");
			s = 1000;
			break;
		}
	}
	t.assert(s >= 1000, "a stair up to the first floor was found");

	# And the first floor's own, to the surface.
	if(game->expedition(g) == nil && game->descend(g) == nil)
		t.assert(game->climb(g) == nil && g.walk.f.id == "trail-return", "the first floor's stair comes out on the way home");
	g.run.trailseed = seed0;
	g.walk = keep;
}

# Whoever lives on a floor, over many seeds: on each of the three floors that
# have somebody, in sight of the way in or nearly, on foot from it, and never
# in the way of anything; and now and then a stranger on one of the others.
residents(t: ref T, g: ref Game->State)
{
	homes := others := strangers := far := shut := seen := missing := walked := moved := 0;
	seed0 := g.run.trailseed;
	keep := g.walk;
	for(s := 1; s <= 60; s++){
		g.run.trailseed = s * 7919;
		if(game->expedition(g) != nil)
			continue;
		for(d := 0; d < 16 && game->descend(g) == nil; d++){
			f := g.walk.f;
			p := game->resident(g);
			home := f.id == "upper-stair" || f.id == "cistern" || f.id == "ash-vault";
			if(home){
				homes++;
				if(p == nil || p.name == "npc road-stranger")
					missing++;
			}else{
				others++;
				if(p != nil && p.name == "npc road-stranger")
					strangers++;
				else if(p != nil)
					missing++;
			}
			if(p == nil)
				continue;
			rows := splitrows(f.map);
			vis := flood(f, rows, f.width, f.height, 0);
			if(rows[p.y][p.x] != '.' || !vis[p.y * f.width + p.x])
				far++;
			if(abs(p.x - g.walk.x) + abs(p.y - g.walk.y) <= 6)
				seen++;
			# the floor is as open with them on it
			n := count(vis);
			rows[p.y][p.x] = '#';
			if(count(flood(f, rows, f.width, f.height, 0)) != n - 1)
				shut++;
			# nobody walks through them
			(x, y) := (g.walk.x, g.walk.y);
			for(k := 0; k < 4; k++){
				(dx, dy) := explore->deltas(k);
				if(rows[p.y - dy][p.x - dx] != '.')
					continue;
				(g.walk.x, g.walk.y) = (p.x - dx, p.y - dy);
				st := game->move(g, dx, dy);
				if(st == nil || st.kind != Explore->BLOCKED || st.item != "person")
					walked++;
			}
			(g.walk.x, g.walk.y) = (x, y);
			# and they are in the same place when the party comes back
			g.walk = explore->new(ref *f);
			q := game->resident(g);
			if(q == nil || q.x != p.x || q.y != p.y)
				moved++;
		}
	}
	g.run.trailseed = seed0;
	g.walk = keep;
	t.assert(homes >= 150 && missing == 0, "somebody lives on each of the three floors that have people: " + string homes + ", and is missing from " + string missing);
	t.asserteq(far, 0, "they stand on open floor that can be walked to");
	t.asserteq(shut, 0, "and are in the way of nothing");
	t.asserteq(walked, 0, "nobody walks through them");
	t.asserteq(moved, 0, "and they keep their place");
	t.assert(seen * 10 >= homes * 9, "a few steps from the way in: " + string seen);
	t.assert(strangers > 0 && strangers * 12 < others, "now and then a stranger is met on another floor: " +
		string strangers + " of " + string others);
}

abs(n: int): int
{
	if(n < 0)
		return -n;
	return n;
}

count(v: array of int): int
{
	n := 0;
	for(i := 0; i < len v; i++)
		if(v[i])
			n++;
	return n;
}

# Doors and galleries over many seeds: every door hangs between rock with
# floor before and behind, a wheel is within reach on foot, and a gallery
# past its gate or door has its chests.
doorfloors(t: ref T, g: ref Game->State)
{
	doors := gates := keepers := bad := wheels := small := 0;
	seed0 := g.run.trailseed;
	keep := g.walk;
	for(s := 1; s <= 40; s++){
		g.run.trailseed = s * 7919;
		if(game->expedition(g) != nil)
			continue;
		for(d := 0; d < 5 && game->descend(g) == nil; d++){
			f := g.walk.f;
			if(explore->ismaze(f))
				continue;
			rows := splitrows(f.map);
			vis := flood(f, rows, f.width, f.height, 0);
			nd := 0;
			for(y := 1; y < len rows - 1; y++)
				for(x := 1; x < len rows[y] - 1; x++)
					case rows[y][x] {
					'+' or '=' =>
						nd++;
						if(rows[y][x] == '=')
							gates++;
						ns := rows[y-1][x] == '#' && rows[y+1][x] == '#';
						ew := rows[y][x-1] == '#' && rows[y][x+1] == '#';
						if(ns == ew)
							bad++;
					'J' =>
						if(vis[y * f.width + x])
							wheels++;
						else
							bad++;
					'M' =>
						keepers++;
						if((vis[y * f.width + x] && explore->level(f, x, y) == 1) || ((rows[y-1][x] != 'T' || (rows[y+1][x] != 'C' && rows[y+1][x] != 'T')) &&
							rows[y][x-1] != 'T' && rows[y][x+1] != 'T'))
							bad++;
					}
			doors += nd;
			if(nd == 0)
				small++;
		}
	}
	g.run.trailseed = seed0;
	g.walk = keep;
	t.asserteq(bad, 0, "every door, wheel and keeper is well placed");
	t.assert(doors > 200, "floors have doors: " + string doors);
	t.assert(small < 10, "few floors have none: " + string small);
	t.assert(gates > 1 && wheels == gates, "each gate has a wheel in reach: " + string gates + " " + string wheels);
	t.assert(keepers > 1, "galleries have keepers: " + string keepers);
}

walkable(c: int): int
{
	return c != '#' && c != '~' && c != 'O';
}

# Flood from 'E', up and down the ladders between levels.  With ladder=1 the
# two 'U' cells are joined.
flood(f: ref Explore->Floor, rows: array of string, w, h, ladder: int): array of int
{
	vis := array[w * h] of int;
	for(i := 0; i < w * h; i++)
		vis[i] = 0;
	(u1, u2) := upair(rows, w, h);
	start := -1;
	for(y := 0; y < h && start < 0; y++)
		for(x := 0; x < w; x++)
			if(rows[y][x] == 'E')
				start = y * w + x;
	if(start < 0)
		return vis;
	stack := start :: nil;
	vis[start] = 1;
	while(stack != nil){
		cur := hd stack;
		stack = tl stack;
		cx := cur % w;
		cy := cur / w;
		(lx, ly) := explore->ladder(f, cx, cy);
		if(lx >= 0 && !vis[ly * w + lx]){
			vis[ly * w + lx] = 1;
			stack = ly * w + lx :: stack;
		}
		if(ladder && cur == u1 && u2 >= 0 && !vis[u2]){
			vis[u2] = 1;
			stack = u2 :: stack;
		}
		if(ladder && cur == u2 && u1 >= 0 && !vis[u1]){
			vis[u1] = 1;
			stack = u1 :: stack;
		}
		dx := array[4] of {0, 1, 0, -1};
		dy := array[4] of {-1, 0, 1, 0};
		for(d := 0; d < 4; d++){
			nx := cx + dx[d];
			ny := cy + dy[d];
			if(nx < 0 || ny < 0 || nx >= w || ny >= h)
				continue;
			ni := ny * w + nx;
			if(!vis[ni] && walkable(rows[ny][nx]) && !explore->ledge(rows[cy][cx], rows[ny][nx], ny - cy)){
				vis[ni] = 1;
				stack = ni :: stack;
			}
		}
	}
	return vis;
}

findcell(rows: array of string, c: int): int
{
	for(y := 0; y < len rows; y++)
		for(x := 0; x < len rows[y]; x++)
			if(rows[y][x] == c)
				return y * len rows[y] + x;
	return -1;
}

upair(rows: array of string, w, h: int): (int, int)
{
	u1 := -1;
	u2 := -1;
	for(y := 0; y < h; y++)
		for(x := 0; x < w; x++)
			if(rows[y][x] == 'U'){
				if(u1 < 0)
					u1 = y * w + x;
				else
					u2 = y * w + x;
			}
	return (u1, u2);
}

beside(rows: array of string, w, h, idx: int): (int, int)
{
	cx := idx % w;
	cy := idx / w;
	dx := array[4] of {0, 1, 0, -1};
	dy := array[4] of {-1, 0, 1, 0};
	for(d := 0; d < 4; d++){
		nx := cx + dx[d];
		ny := cy + dy[d];
		if(nx >= 0 && ny >= 0 && nx < w && ny < h &&
			walkable(rows[ny][nx]) && rows[ny][nx] != 'U')
			return (nx, ny);
	}
	return (cx, cy);
}

reaches(rows: array of string, vis: array of int, c: int): int
{
	for(y := 0; y < len rows; y++)
		for(x := 0; x < len rows[y]; x++)
			if(rows[y][x] == c && y * len rows[y] + x >= 0 &&
				vis[y * len rows[y] + x])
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
	raise "fail:dungeon tests failed";
}
