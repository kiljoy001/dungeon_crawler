implement Vaultfall;

include "sys.m";
	sys: Sys;

include "draw.m";

include "game.m";
	game: Game;

include "draw9.m";
	draw9: Draw9;

include "input.m";
	input: Input;

Vaultfall: module {
	init: fn(ctxt: ref Draw->Context, args: list of string);
	bagTap: fn(g: ref Game->State, kind, index, member: int): string;
	stackTest: fn(): int;
};

stderr: ref Sys->FD;
datadir: string;
savepath: string;
checkonly: int;
mode: int;
screens: list of int;
bagsel: int;
logsel: int;
loglines: list of string;
data: Data;
flowmod: Flow;
battlemod: Battle;

EXPLORE, BAG, LOG, BATTLE: con iota;

BG:	con int 16r101018FF;
CARD:	con int 16r202030FF;
FG:	con int 16rE0D8C8FF;
DIM:	con int 16r807868FF;
ACCENT:	con int 16rC08040FF;
WALL:	con int 16r303040FF;
FLOOR:	con int 16r181820FF;
PLAYER:	con int 16rE0A040FF;

Rect: adt {
	x, y, w, h: int;
};

ELayout: adt {
	header, map, panel: Rect;
	cell, mx, my, cols, rows: int;
	bagb, logb, menub: Rect;
};

BLayout: adt {
	header, entries, detail: Rect;
	rows: array of Rect;
	equip: array of Rect;
	use: Rect;
};

LLayout: adt {
	header, body: Rect;
	rows: array of Rect;
};

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	datadir = "/data";
	savepath = "/n/private/vaultfall";
	checkonly = 0;
	for(l := tl args; l != nil; l = tl l){
		a := hd l;
		if(a == "-check")
			checkonly = 1;
		else if(len a > 6 && a[0:6] == "-data=")
			datadir = a[6:];
		else if(len a > 6 && a[0:6] == "-save=")
			savepath = a[6:];
	}
	data = load Data Data->PATH;
	game = load Game Game->PATH;
	draw9 = load Draw9 Draw9->PATH;
	input = load Input Input->PATH;
	flowmod = load Flow Flow->PATH;
	battlemod = load Battle Battle->PATH;
	if(data == nil || game == nil || draw9 == nil || input == nil ||
		flowmod == nil || battlemod == nil){
		sys->fprint(stderr, "vaultfall: cannot load a module: %r\n");
		return;
	}
	(cat, err) := data->loaddir(datadir);
	if(err != nil){
		sys->fprint(stderr, "vaultfall: data: %s\n", err);
		return;
	}
	if(checkonly){
		sys->fprint(stderr, "vaultfall: data ok\n");
		return;
	}
	(g, err2) := game->loadrun(cat, savepath);
	if(g == nil)
		(g, err2) = game->newrun(cat, big 1);
	if(g == nil){
		sys->fprint(stderr, "vaultfall: cannot start: %s\n", err2);
		return;
	}
	mode = EXPLORE;
	screens = nil;
	bagsel = 0;
	logsel = 0;
	loglines = "A cold stair." :: nil;
	run(g);
}

bagTap(g: ref Game->State, kind, index, member: int): string
{
	if(game == nil)
		game = load Game Game->PATH;
	if(game == nil)
		return "game module missing";
	return game->bagAction(g, kind, index, member);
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
	if(datafd == nil || mouse == nil){
		sys->fprint(stderr, "vaultfall: device: %r\n");
		return;
	}
	p := input->new();
	batch := draw9->new(w, h);
	redraw(datafd, batch, g, w, h);
	line := "";
	mbuf := array[1024] of byte;
	for(;;){
		n = sys->read(mouse, mbuf, len mbuf);
		if(n <= 0)
			break;
		line += string mbuf[0:n];
		for(;;){
			i := indexof(line, '\n');
			if(i < 0)
				break;
			ev := input->feed(p, line[0:i]);
			line = line[i+1:];
			if(ev == nil)
				continue;
			if(ev.kind == Input->SCREEN){
				if(ev.w > 0 && ev.h > 0){
					w = ev.w;
					h = ev.h;
					batch = draw9->new(w, h);
				}
				redraw(datafd, batch, g, w, h);
				continue;
			}
			if(ev.kind == Input->KEY && (ev.key == "back" || ev.key == "menu")){
				if(ev.key == "back" && mode == BATTLE){
					if(g.flow != nil && flowmod->modeof(g.flow) != Flow->OVER)
						flowmod->cancel(g.flow);
					else
						finishbattle(g);
				}else if(ev.key == "back" && mode != EXPLORE)
					popscreen();
				else if(ev.key == "menu")
					game->save(g, savepath);
				redraw(datafd, batch, g, w, h);
				continue;
			}
			if(ev.kind == Input->TAP || ev.kind == Input->HOLD){
				tap(g, ev, w, h);
				redraw(datafd, batch, g, w, h);
			}
		}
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

tap(g: ref Game->State, ev: ref Input->Event, w, h: int)
{
	if(mode == EXPLORE){
		l := exploreLayout(w, h, g.walk.f.width, g.walk.f.height);
		if(inside(l.bagb, ev.x, ev.y)){
			pushscreen(BAG);
			bagsel = 0;
			return;
		}
		if(inside(l.logb, ev.x, ev.y)){
			pushscreen(LOG);
			logsel = 0;
			return;
		}
		if(inside(l.menub, ev.x, ev.y)){
			game->save(g, savepath);
			return;
		}
		if(inside(l.map, ev.x, ev.y)){
			x := (ev.x - l.mx) / l.cell;
			y := (ev.y - l.my) / l.cell;
			dx := x - g.walk.x;
			dy := y - g.walk.y;
			if(abs(dx) + abs(dy) == 1){
				st := game->move(g, dx, dy);
				if(st != nil){
					logmsg("move " + string st.kind);
					if(st.kind == Explore->ENCOUNTER ||
						st.kind == Explore->FIXED ||
						st.kind == Explore->BOSS){
						e := game->startbattle(g, st);
						if(e == nil)
							pushscreen(BATTLE);
						else
							logmsg(e);
					}
				}
			}
		}
		return;
	}
	if(mode == BATTLE){
		battleTap(g, ev.x, ev.y, w, h);
		return;
	}
	if(mode == BAG){
		n := listlen(g.run.bag);
		l := bagLayout(w, h, n);
		if(inside(l.use, ev.x, ev.y)){
			e := bagTap(g, Game->BAG_USE, bagsel, 0);
			if(e != nil) logmsg(e);
			return;
		}
		for(i := 0; i < 3; i++)
			if(inside(l.equip[i], ev.x, ev.y)){
				e := bagTap(g, Game->BAG_EQUIP, bagsel, 0);
				if(e != nil) logmsg(e);
				return;
			}
		for(i = 0; i < n && i < len l.rows; i++)
			if(inside(l.rows[i], ev.x, ev.y)){
				bagsel = i;
				return;
			}
		return;
	}
	if(mode == LOG){
		n := listlenstr(loglines);
		l := logLayout(w, h, n);
		for(i := 0; i < n && i < len l.rows; i++)
			if(inside(l.rows[i], ev.x, ev.y)){
				logsel = i;
				return;
			}
	}
}

battleTap(g: ref Game->State, x, y, w, h: int)
{
	if(g == nil || g.flow == nil || g.battle == nil)
		return;
	m := flowmod->modeof(g.flow);
	if(m == Flow->COMMAND){
		cmds := battleCommands(w, h);
		for(i := 0; i < 6; i++)
			if(inside(cmds[i], x, y)){
				if(i == 0)
					flowmod->command(g.flow, Battle->ATTACK);
				else if(i == 1)
					autocommand(g, Battle->MAGIC);
				else if(i == 2)
					autocommand(g, Battle->PSYCHO);
				else if(i == 3)
					autocommand(g, Battle->ITEM);
				else if(i == 4)
					flowmod->command(g.flow, Battle->GUARD);
				else
					flowmod->command(g.flow, Battle->FLEE);
				break;
			}
	}else if(m == Flow->TARGET){
		want := Battle->ENEMY;
		if(y > h/2)
			want = Battle->PARTY;
		for(l := flowmod->targets(g.flow); l != nil; l = tl l){
			i := hd l;
			if(g.battle.units[i].side == want){
				flowmod->target(g.flow, i);
				break;
			}
		}
	}
	if(flowmod->modeof(g.flow) == Flow->OVER)
		finishbattle(g);
}

autocommand(g: ref Game->State, cmd: int)
{
	flowmod->command(g.flow, cmd);
	ids: list of string;
	if(cmd == Battle->MAGIC)
		ids = flowmod->abilities(g.flow);
	else if(cmd == Battle->PSYCHO)
		ids = flowmod->abilities(g.flow);
	else if(cmd == Battle->ITEM)
		ids = flowmod->items(g.flow);
	if(ids != nil){
		if(cmd == Battle->ITEM)
			flowmod->item(g.flow, hd ids);
		else
			flowmod->ability(g.flow, hd ids);
	}
}

finishbattle(g: ref Game->State)
{
	res := game->endbattle(g);
	if(res == Battle->VICTORY)
		logmsg("battle won");
	else if(res == Battle->FLED)
		logmsg("battle fled");
	else if(res == Battle->DEFEAT)
		logmsg("party defeated");
	popscreen();
}

battleCommands(w, h: int): array of Rect
{
	n := array[6] of Rect;
	g := 6;
	bw := (w - 7*g)/6;
	by := h - 54;
	for(i := 0; i < 6; i++)
		n[i] = rect(g+i*(bw+g), by, bw, 44);
	return n;
}

drawBattle(b: ref Draw9->Batch, g: ref Game->State, w, h: int)
{
	draw9->rect(b, 0, 0, w, h, BG);
	draw9->rect(b, 0, 0, w, 40, ACCENT);
	draw9->text(b, 8, 8, 2, FG, "BATTLE");
	ey := 54;
	py := h/2 + 20;
	for(i := 0; i < len g.battle.units; i++){
		u := g.battle.units[i];
		if(u == nil || u.c == nil)
			continue;
		y := ey;
		if(u.side == Battle->PARTY)
			y = py;
		draw9->text(b, 12, y, 1, FG, u.c.name);
		draw9->rect(b, 12, y+12, w/2, 8, DIM);
		if(u.c.hp > 0){
			fill := (w/2) * u.c.hp / max(1, charmax(u.c));
			draw9->rect(b, 12, y+12, fill, 8, PLAYER);
		}
		if(u.side == Battle->PARTY){
			draw9->text(b, w/2+20, y, 1,
				FG, "MP " + string u.c.magic +
				"  PP " + string u.c.psycho);
			py += 34;
		}else
			ey += 34;
	}
	labels := array[6] of string;
	labels[0] = "ATTACK"; labels[1] = "MAGIC"; labels[2] = "PSYCHO";
	labels[3] = "ITEM"; labels[4] = "GUARD"; labels[5] = "FLEE";
	cmds := battleCommands(w, h);
	for(i = 0; i < 6; i++)
		button(b, cmds[i], labels[i]);
}

charmax(c: ref Rules->Character): int
{
	return rulesmaxhp(c);
}

rulesmaxhp(c: ref Rules->Character): int
{
	# Rules is loaded by Game; this small wrapper is kept local so the
	# app does not need a second Rules include.
	return max(1, (c.stats.physical*c.stats.willpower+5)/10);
}

redraw(fd: ref Sys->FD, b: ref Draw9->Batch, g: ref Game->State, w, h: int)
{
	if(b == nil || b.w != w || b.h != h)
		b = draw9->new(w, h);
	draw9->reset(b);
	if(mode == EXPLORE)
		drawExplore(b, g, w, h);
	else if(mode == BAG)
		drawBag(b, g, w, h);
	else if(mode == BATTLE)
		drawBattle(b, g, w, h);
	else
		drawLog(b, w, h);
	by := draw9->bytes(b);
	if(len by > 0 && sys->write(fd, by, len by) != len by)
		sys->fprint(stderr, "vaultfall: short draw: %r\n");
}

exploreLayout(w, h, cols, rows: int): ref ELayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	hh := 40;
	land := w >= h;
	mapr: Rect;
	panel: Rect;
	if(land){
		mw := w*3/5;
		mapr = rect(0, hh, mw, h-hh);
		panel = rect(mw, hh, w-mw, h-hh);
	}else{
		mh := (h-hh)*2/3;
		mapr = rect(0, hh, w, mh);
		panel = rect(0, hh+mh, w, h-hh-mh);
	}
	cw := mapr.w/cols;
	ch := mapr.h/rows;
	cell := cw;
	if(ch < cell) cell = ch;
	if(cell < 1) cell = 1;
	mx := mapr.x + (mapr.w-cell*cols)/2;
	my := mapr.y + (mapr.h-cell*rows)/2;
	g := 8;
	bw := (panel.w-4*g)/3;
	by := panel.y + panel.h - 40;
	bagb := rect(panel.x+g, by, bw, 30);
	logb := rect(panel.x+2*g+bw, by, bw, 30);
	menub := rect(panel.x+3*g+2*bw, by, bw, 30);
	return ref ELayout(rect(0,0,w,hh), mapr, panel, cell, mx, my,
		cols, rows, bagb, logb, menub);
}

bagLayout(w, h, n: int): ref BLayout
{
	if(n < 1) n = 1;
	if(n > 8) n = 8;
	hh := 40;
	header := rect(0, 0, w, hh);
	body := rect(10, hh+10, w-20, h-hh-20);
	lw := body.w*3/5;
	if(lw < 180) lw = body.w;
	entries := rect(body.x, body.y, lw, body.h);
	detail := rect(body.x+lw+10, body.y, body.w-lw-10, body.h);
	rows := array[n] of Rect;
	rh := entries.h/n;
	if(rh > 38) rh = 38;
	for(i := 0; i < n; i++)
		rows[i] = rect(entries.x, entries.y+i*rh, entries.w, rh-2);
	equip := array[3] of Rect;
	ey := detail.y + detail.h - 3*34 - 8;
	for(i = 0; i < 3; i++)
		equip[i] = rect(detail.x+8, ey+i*34, detail.w-16, 28);
	use := rect(detail.x+8, detail.y+detail.h-48, 80, 28);
	return ref BLayout(header, entries, detail, rows, equip, use);
}

logLayout(w, h, n: int): ref LLayout
{
	if(n < 1) n = 1;
	if(n > 12) n = 12;
	hh := 40;
	body := rect(10, hh+10, w-20, h-hh-20);
	rows := array[n] of Rect;
	rh := body.h/n;
	if(rh > 34) rh = 34;
	for(i := 0; i < n; i++)
		rows[i] = rect(body.x, body.y+i*rh, body.w, rh-2);
	return ref LLayout(rect(0,0,w,hh), body, rows);
}

drawExplore(b: ref Draw9->Batch, g: ref Game->State, w, h: int)
{
	l := exploreLayout(w, h, g.walk.f.width, g.walk.f.height);
	draw9->rect(b, 0, 0, w, h, BG);
	draw9->rect(b, 0, 0, w, 40, ACCENT);
	draw9->text(b, 8, 8, 2, FG, g.walk.f.name);
	draw9->rect(b, l.map.x, l.map.y, l.map.w, l.map.h, FLOOR);
	for(y := 0; y < len g.walk.rows; y++)
		for(x := 0; x < len g.walk.rows[y]; x++){
			c := g.walk.state.seen[y][x];
			if(c == ' ') continue;
			col := FLOOR;
			case c {
			'#' => col = WALL;
			'+' => col = DIM;
			'>' => col = ACCENT;
			'T' => col = DIM;
			'!' => col = ACCENT;
			'B' => col = PLAYER;
			}
			draw9->rect(b, l.mx+x*l.cell, l.my+y*l.cell,
				l.cell, l.cell, col);
		}
	draw9->rect(b, l.mx+g.walk.x*l.cell+2, l.my+g.walk.y*l.cell+2,
		max(1,l.cell-4), max(1,l.cell-4), PLAYER);
	draw9->rect(b, l.panel.x, l.panel.y, l.panel.w, l.panel.h, CARD);
	draw9->text(b, l.panel.x+8, l.panel.y+8, 1, FG, "TAP A CELL TO MOVE");
	draw9->text(b, l.panel.x+8, l.panel.y+28, 1, DIM,
		"HP " + string g.run.party[0].c.hp);
	button(b, l.bagb, "BAG");
	button(b, l.logb, "LOG");
	button(b, l.menub, "SAVE");
}

drawBag(b: ref Draw9->Batch, g: ref Game->State, w, h: int)
{
	n := listlen(g.run.bag);
	l := bagLayout(w, h, n);
	draw9->rect(b, 0, 0, w, h, BG);
	draw9->rect(b, 0, 0, w, 40, ACCENT);
	draw9->text(b, 8, 8, 2, FG, "BAG");
	draw9->rect(b, l.entries.x, l.entries.y, l.entries.w, l.entries.h, CARD);
	draw9->rect(b, l.detail.x, l.detail.y, l.detail.w, l.detail.h, CARD);
	i := 0;
	for(bl := g.run.bag; bl != nil && i < n; bl = tl bl){
		(id, count) := hd bl;
		it := data->finditem(g.cat, id);
		name := id;
		if(it != nil) name = it.name;
		col := DIM;
		if(i == bagsel) col = ACCENT;
		draw9->rect(b, l.rows[i].x, l.rows[i].y, l.rows[i].w,
			l.rows[i].h, col);
		draw9->text(b, l.rows[i].x+6, l.rows[i].y+8, 1, FG,
			name + " x" + string count);
		i++;
	}
	if(bagsel < n){
		(id, cnt) := itemat(g.run.bag, bagsel);
		it := data->finditem(g.cat, id);
		if(it != nil){
			draw9->text(b, l.detail.x+8, l.detail.y+8, 1, FG, it.name);
			draw9->text(b, l.detail.x+8, l.detail.y+28, 1, DIM,
				"slot " + it.slot + " use " + it.use);
		}
	}
	button(b, l.use, "USE");
	labels := array[3] of string;
	c := g.run.party[0].c;
	labels[0] = "WEAPON " + c.weapon;
	labels[1] = "ARMOR " + c.armor;
	labels[2] = "CHARM " + c.charm;
	for(i = 0; i < 3; i++){
		draw9->rect(b, l.equip[i].x, l.equip[i].y, l.equip[i].w,
			l.equip[i].h, DIM);
		draw9->text(b, l.equip[i].x+6, l.equip[i].y+8, 1, FG, labels[i]);
	}
}

drawLog(b: ref Draw9->Batch, w, h: int)
{
	n := listlenstr(loglines);
	l := logLayout(w, h, n);
	draw9->rect(b, 0, 0, w, h, BG);
	draw9->rect(b, 0, 0, w, 40, ACCENT);
	draw9->text(b, 8, 8, 2, FG, "LOG");
	draw9->rect(b, l.body.x, l.body.y, l.body.w, l.body.h, CARD);
	i := 0;
	for(ll := loglines; ll != nil && i < n; ll = tl ll){
		col := FG;
		if(i == logsel) col = ACCENT;
		draw9->text(b, l.rows[i].x+8, l.rows[i].y+7, 1, col, hd ll);
		i++;
	}
}

button(b: ref Draw9->Batch, r: Rect, label: string)
{
	draw9->rect(b, r.x, r.y, r.w, r.h, DIM);
	tw := draw9->textwidth(label, 1);
	draw9->text(b, r.x+(r.w-tw)/2, r.y+(r.h-7)/2, 1, FG, label);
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

itemat(l: list of (string, int), i: int): (string, int)
{
	for(; l != nil && i > 0; l = tl l) i--;
	if(l == nil) return ("", 0);
	return hd l;
}

logmsg(s: string)
{
	loglines = s :: loglines;
}

max(a, b: int): int
{
	if(a > b) return a;
	return b;
}

abs(a: int): int
{
	if(a < 0) return -a;
	return a;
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
