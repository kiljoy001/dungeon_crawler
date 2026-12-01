implement Ui;

include "ui.m";

d9: Draw9;
exploremod: Explore;

BG:	con int 16r101018FF;
CARD:	con int 16r202030FF;
FG:	con int 16rE0D8C8FF;
DIM:	con int 16r807868FF;
ACCENT:	con int 16rC08040FF;
WALL:	con int 16r303040FF;
FLOOR:	con int 16r181820FF;
PLAYER:	con int 16rE0A040FF;

rect(x, y, w, h: int): Rect
{
	return Rect(x, y, w, h);
}

clamp(v, lo, hi: int): int
{
	if(v < lo)
		return lo;
	if(v > hi)
		return hi;
	return v;
}

min(a, b: int): int
{
	if(a < b)
		return a;
	return b;
}

exploreLayout(w, h, cols, rows: int): ref Layout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	if(cols < 1) cols = 1;
	if(rows < 1) rows = 1;
	hh := clamp(h / 14, 28, 44);
	land := 0;
	mapr: Rect;
	panel: Rect;
	if(w >= h){
		land = 1;
		mw := w * 3 / 5;
		mapr = rect(0, hh, mw, h - hh);
		panel = rect(mw, hh, w - mw, h - hh);
	}else{
		mh := (h - hh) * 2 / 3;
		mapr = rect(0, hh, w, mh);
		panel = rect(0, hh + mh, w, h - hh - mh);
	}
	cw := mapr.w / cols;
	ch := mapr.h / rows;
	cell := min(cw, ch);
	if(cell < 1)
		cell = 1;
	mx := mapr.x + (mapr.w - cell*cols)/2;
	my := mapr.y + (mapr.h - cell*rows)/2;

	bs := min(panel.w/5, panel.h/7);
	bs = clamp(bs, 24, 56);
	dx := panel.x + 16;
	dy := panel.y + 44;
	dpad := array[4] of Rect;
	dpad[UP] = rect(dx + bs, dy, bs, bs);
	dpad[RIGHT] = rect(dx + 2*bs, dy + bs, bs, bs);
	dpad[DOWN] = rect(dx + bs, dy + 2*bs, bs, bs);
	dpad[LEFT] = rect(dx, dy + bs, bs, bs);

	g := 10;
	bh := 34;
	by := panel.y + panel.h - 12 - bh;
	bw := (panel.w - 2*g - 16) / 3;
	if(bw < 12)
		bw = 12;
	party := rect(panel.x + g, by, bw, bh);
	bag := rect(party.x + bw + 8, by, bw, bh);
	menu := rect(bag.x + bw + 8, by, bw, bh);

	return ref Layout(w, h, land, rect(0, 0, w, hh), mapr, panel,
		cell, mx, my, dpad, party, bag, menu);
}

titleLayout(w, h: int): ref Title
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	title := rect(w/6, h/5, w*2/3, clamp(h/10, 32, 64));
	subtitle := rect(w/6, title.y + title.h + 8, w*2/3, 24);
	rw := w*2/3;
	rh := clamp(h/12, 32, 52);
	rx := w/6;
	ry := h*3/5;
	gap := 10;
	rows := array[3] of Rect;
	rows[0] = rect(rx, ry, rw, rh);
	rows[1] = rect(rx, ry + rh + gap, rw, rh);
	rows[2] = rect(rx, ry + 2*(rh + gap), rw, rh);
	return ref Title(w, h, title, subtitle, rows);
}

menuLayout(w, h: int): ref Menu
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	hh := clamp(h/14, 28, 44);
	rw := w * 2 / 3;
	rh := clamp(h/12, 34, 52);
	gap := 10;
	ry := h / 3;
	rows := array[4] of Rect;
	for(i := 0; i < 4; i++)
		rows[i] = rect(w/6, ry + i*(rh+gap), rw, rh);
	return ref Menu(w, h, rect(0, 0, w, hh), rows);
}

menuAction(m: ref Menu, x, y: int): int
{
	if(m == nil)
		return -1;
	for(i := 0; i < len m.rows; i++)
		if(inrect(m.rows[i], x, y))
			return i;
	return -1;
}

menuName(i: int): string
{
	case i {
	M_SAVE =>	return "save";
	M_LOAD =>	return "load";
	M_NEW =>	return "new";
	M_QUIT =>	return "quit";
	}
	return "";
}

drawMenu(b: ref d9->Batch, m: ref Menu, selected: int)
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	if(b == nil || m == nil)
		return;
	d9->rect(b, 0, 0, m.w, m.h, BG);
	d9->rect(b, 0, 0, m.w, m.header.h, ACCENT);
	d9->text(b, 10, 8, 2, FG, "MENU");
	labels := array[4] of string;
	labels[0] = "SAVE";
	labels[1] = "LOAD";
	labels[2] = "NEW RUN";
	labels[3] = "QUIT";
	for(i := 0; i < 4; i++)
		drawButton(b, m.rows[i], labels[i], 2);
	if(selected >= 0 && selected < 4)
		d9->rect(b, m.rows[selected].x, m.rows[selected].y, 4,
			m.rows[selected].h, FG);
}

drawButton(b: ref d9->Batch, r: Rect, label: string, scale: int)
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	d9->rect(b, r.x, r.y, r.w, r.h, DIM);
	tw := d9->textwidth(label, scale);
	d9->text(b, r.x + (r.w - tw)/2, r.y + (r.h - 7*scale)/2,
		scale, FG, label);
}

drawTitle(b: ref d9->Batch, t: ref Title)
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	if(b == nil || t == nil)
		return;
	d9->rect(b, 0, 0, t.w, t.h, BG);
	d9->rect(b, t.title.x, t.title.y, t.title.w, t.title.h, ACCENT);
	tw := d9->textwidth("VAULTFALL", 3);
	d9->text(b, t.title.x + (t.title.w - tw)/2,
		t.title.y + (t.title.h - 21)/2, 3, FG, "VAULTFALL");
	tw = d9->textwidth("a party crawler", 1);
	d9->text(b, t.subtitle.x + (t.subtitle.w - tw)/2,
		t.subtitle.y + 4, 1, DIM, "a party crawler");
	drawButton(b, t.rows[0], "NEW RUN", 2);
	drawButton(b, t.rows[1], "CONTINUE", 2);
	drawButton(b, t.rows[2], "ABOUT", 2);
}

drawExplore(b: ref d9->Batch, l: ref Layout, w: ref Explore->Walk)
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	if(b == nil || l == nil || w == nil || w.f == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	d9->rect(b, 0, 0, l.w, l.header.h, ACCENT);
	d9->text(b, 10, 8, 2, FG, w.f.name);

	d9->rect(b, l.map.x, l.map.y, l.map.w, l.map.h, FLOOR);
	for(y := 0; y < len w.rows; y++)
		for(x := 0; x < len w.rows[y]; x++){
			c := w.state.seen[y][x];
			if(c == ' ')
				continue;
			col := FLOOR;
			case c {
			'#' =>	col = WALL;
			'+' =>	col = DIM;
			'>' =>	col = ACCENT;
			'B' =>	col = PLAYER;
			'T' =>	col = DIM;
			'!' =>	col = ACCENT;
			'~' =>	col = WALL;
			}
			d9->rect(b, l.mx + x*l.cell, l.my + y*l.cell,
				l.cell, l.cell, col);
		}
	d9->rect(b, l.mx + w.x*l.cell + 2, l.my + w.y*l.cell + 2,
		max(1, l.cell - 4), max(1, l.cell - 4), PLAYER);

	d9->rect(b, l.panel.x, l.panel.y, l.panel.w, l.panel.h, CARD);
	d9->text(b, l.panel.x + 16, l.panel.y + 12, 1, FG, "MOVE OR TAP A CELL");
	drawButton(b, l.dpad[UP], "UP", 1);
	drawButton(b, l.dpad[RIGHT], "RT", 1);
	drawButton(b, l.dpad[DOWN], "DN", 1);
	drawButton(b, l.dpad[LEFT], "LT", 1);
	drawButton(b, l.party, "PARTY", 1);
	drawButton(b, l.bag, "BAG", 1);
	drawButton(b, l.menu, "MENU", 1);
}

inrect(r: Rect, x, y: int): int
{
	return x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h;
}

action(kind, dx, dy: int): ref Action
{
	return ref Action(kind, dx, dy);
}

exploreTap(l: ref Layout, w: ref Explore->Walk, ev: ref Input->Event,
	rng: ref Rng->State): (ref Action, ref Explore->Step)
{
	if(l == nil || w == nil || ev == nil)
		return (nil, nil);
	if(ev.kind != Input->TAP && ev.kind != Input->HOLD)
		return (nil, nil);

	for(d := 0; d < 4; d++)
		if(inrect(l.dpad[d], ev.x, ev.y)){
			dx := 0;
			dy := 0;
			case d {
			UP =>	dy = -1;
			RIGHT =>	dx = 1;
			DOWN =>	dy = 1;
			LEFT =>	dx = -1;
			}
			if(exploremod == nil)
				exploremod = load Explore Explore->PATH;
			return (action(A_MOVE, dx, dy), exploremod->move(w, dx, dy, rng));
		}
	if(inrect(l.party, ev.x, ev.y))
		return (action(A_PARTY, 0, 0), nil);
	if(inrect(l.bag, ev.x, ev.y))
		return (action(A_BAG, 0, 0), nil);
	if(inrect(l.menu, ev.x, ev.y))
		return (action(A_MENU, 0, 0), nil);

	if(inrect(l.map, ev.x, ev.y)){
		x := (ev.x - l.mx) / l.cell;
		y := (ev.y - l.my) / l.cell;
		if(x < 0 || y < 0 || y >= len w.rows || x >= len w.rows[y])
			return (nil, nil);
		dx := x - w.x;
		dy := y - w.y;
		if(dx == 0 && dy == 0)
			return (action(A_INSPECT, 0, 0), nil);
		if(abs(dx) + abs(dy) != 1)
			return (nil, nil);
		if(exploremod == nil)
			exploremod = load Explore Explore->PATH;
		return (action(A_MOVE, dx, dy), exploremod->move(w, dx, dy, rng));
	}
	return (nil, nil);
}

abs(v: int): int
{
	if(v < 0)
		return -v;
	return v;
}

max(a, b: int): int
{
	if(a > b)
		return a;
	return b;
}
