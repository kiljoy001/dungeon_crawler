implement Ui;

include "input.m";
include "view.m";
include "ui.m";

d9: Draw9;
view: View;

BG:	con int 16r101018FF;
CARD:	con int 16r202030FF;
PANEL:	con int 16r191924FF;
FG:	con int 16rE0D8C8FF;
DIM:	con int 16r807868FF;
ACCENT:	con int 16rC08040FF;

inits()
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	if(view == nil)
		view = load View View->PATH;
}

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

max(a, b: int): int
{
	if(a > b)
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
	g := 10;
	land := 0;
	viewr: Rect;
	panel: Rect;
	minimap: Rect;
	if(w >= h){
		land = 1;
		vw := w * 2 / 3;
		viewr = rect(0, hh, vw, h - hh);
		panel = rect(vw, hh, w - vw, h - hh);
	}else{
		vh := (h - hh) * 2 / 3;
		viewr = rect(0, hh, w, vh);
		panel = rect(0, hh + vh, w, h - hh - vh);
	}

	if(land)
		minimap = rect(panel.x + g, panel.y + g,
			min(panel.w - 2*g, panel.h / 3),
			min(panel.w - 2*g, panel.h / 3));
	else{
		ms := min(viewr.w / 3, viewr.h / 3);
		minimap = rect(viewr.x + viewr.w - ms - g, viewr.y + g,
			ms, ms);
	}

	bs := min(panel.w / 5, panel.h / 8);
	bs = clamp(bs, 20, 48);
	dx := panel.x + 12;
	dy := panel.y + g + 8;
	if(land)
		dy = panel.y + g + minimap.h + 10;
	dpad := array[4] of Rect;
	dpad[UP] = rect(dx + bs, dy, bs, bs);
	dpad[RIGHT] = rect(dx + 2*bs, dy + bs, bs, bs);
	dpad[DOWN] = rect(dx + bs, dy + 2*bs, bs, bs);
	dpad[LEFT] = rect(dx, dy + bs, bs, bs);

	bh := 34;
	by := panel.y + panel.h - 12 - bh;
	bw := (panel.w - 2*g - 4*8) / 5;
	if(bw < 12)
		bw = 12;
	party := rect(panel.x + g, by, bw, bh);
	bag := rect(party.x + bw + 8, by, bw, bh);
	log := rect(bag.x + bw + 8, by, bw, bh);
	recall := rect(log.x + bw + 8, by, bw, bh);
	menu := rect(recall.x + bw + 8, by, bw, bh);

	return ref Layout(w, h, land, rect(0, 0, w, hh), viewr, panel,
		minimap, dpad, party, bag, log, recall, menu);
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
	inits();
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
	inits();
	if(b == nil || t == nil)
		return;
	d9->rect(b, 0, 0, t.w, t.h, BG);
	d9->rect(b, t.title.x, t.title.y, t.title.w, t.title.h, ACCENT);
	tw := d9->textwidth("VAULTFALL", 3);
	d9->text(b, t.title.x + (t.title.w - tw)/2,
		t.title.y + (t.title.h - 21)/2, 3, FG, "VAULTFALL");
	tw = d9->textwidth("a first-person party crawler", 1);
	d9->text(b, t.subtitle.x + (t.subtitle.w - tw)/2,
		t.subtitle.y + 4, 1, DIM, "a first-person party crawler");
	drawButton(b, t.rows[0], "NEW RUN", 2);
	drawButton(b, t.rows[1], "CONTINUE", 2);
	drawButton(b, t.rows[2], "ABOUT", 2);
}

facingname(f: int): string
{
	case f {
	Explore->NORTH =>	return "N";
	Explore->EAST =>	return "E";
	Explore->SOUTH =>	return "S";
	Explore->WEST =>	return "W";
	}
	return "?";
}

drawExplore(b: ref d9->Batch, l: ref Layout, w: ref Explore->Walk,
	cat: ref Data->Catalog, ms: int, party: array of ref Member)
{
	inits();
	if(b == nil || l == nil || w == nil || w.f == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	d9->rect(b, 0, 0, l.w, l.header.h, ACCENT);
	d9->text(b, 10, 8, 2, FG, w.f.name);

	view->draw(b, l.view.x, l.view.y, l.view.w, l.view.h, w, cat, ms);
	d9->rect(b, l.panel.x, l.panel.y, l.panel.w, l.panel.h, PANEL);
	view->automap(b, l.minimap.x, l.minimap.y, l.minimap.w,
		l.minimap.h, w);
	d9->text(b, l.panel.x + 12, l.panel.y + 12, 1, FG,
		"FWD  TURN");
	d9->text(b, l.panel.x + 12, l.panel.y + 28, 1, DIM,
		"facing " + facingname(w.facing) + "  " + w.f.material);

	drawButton(b, l.dpad[UP], "FWD", 1);
	drawButton(b, l.dpad[DOWN], "BACK", 1);
	drawButton(b, l.dpad[LEFT], "<", 1);
	drawButton(b, l.dpad[RIGHT], ">", 1);
	drawButton(b, l.party, "PARTY", 1);
	drawButton(b, l.bag, "BAG", 1);
	drawButton(b, l.log, "LOG", 1);
	drawButton(b, l.recall, "RECALL", 1);
	drawButton(b, l.menu, "MENU", 1);

	# Party status.  Landscape uses the panel like Vermilion's travel
	# HUD; portrait keeps the overlay on the viewport floor.
	if(party != nil && len party > 0){
		n := len party;
		if(n > 4)
			n = 4;
		if(l.landscape){
			y0 := l.dpad[DOWN].y + l.dpad[DOWN].h + 10;
			for(i := 0; i < n; i++){
				m := party[i];
				if(m == nil)
					continue;
				y := y0 + i*34;
				if(y + 30 > l.panel.y + l.panel.h - 54)
					break;
				portrait(b, l.panel.x + 12, y, m.calling);
				tx := l.panel.x + 40;
				d9->text(b, tx, y + 1, 1, FG,
					m.name + "  L" + string m.level);
				d9->text(b, tx, y + 11, 1, DIM,
					"EXP " + string m.xp);
				bw := (l.panel.w - 52) / 3;
				if(bw < 10)
					bw = 10;
				drawStripBar(b, rect(tx, y+21, bw, 6), m.hp,
					m.maxhp, int 16rC05050FF);
				drawStripBar(b, rect(tx+bw+4, y+21, bw, 6),
					m.magic, m.maxmagic,
					int 16r5070C0FF);
				drawStripBar(b, rect(tx+2*(bw+4), y+21, bw, 6),
					m.psycho, m.maxpsycho,
					int 16rA060B0FF);
			}
		}else{
			hh := n*14 + 4;
			y0 := l.view.y + l.view.h - hh - 4;
			d9->rect(b, l.view.x + 4, y0, l.view.w - 8, hh,
				int 16r101018FF);
			for(i := 0; i < n; i++){
				m := party[i];
				if(m == nil)
					continue;
				y := y0 + 2 + i*14;
				d9->text(b, l.view.x + 8, y + 3, 1, FG, m.name);
				bx := l.view.x + 8 + 78;
				bw := (l.view.w - 100) / 3;
				if(bw < 18)
					bw = 18;
				drawStripBar(b, rect(bx, y+3, bw, 6), m.hp,
					m.maxhp, int 16rC05050FF);
				drawStripBar(b, rect(bx+bw+4, y+3, bw, 6),
					m.magic, m.maxmagic,
					int 16r5070C0FF);
				drawStripBar(b, rect(bx+2*(bw+4), y+3, bw, 6),
					m.psycho, m.maxpsycho,
					int 16rA060B0FF);
			}
		}
	}
}

portrait(b: ref d9->Batch, x, y: int, calling: string)
{
	d9->rect(b, x, y, 24, 24, int 16r101018FF);
	skin := int 16rC0A080FF;
	coat := int 16r5A4A3AFF;
	case calling {
	"Warden" =>	coat = int 16r6A4A28FF;
	"Wayfarer" =>	coat = int 16r3A5A30FF;
	"Emberwright" =>	coat = int 16r8A4A28FF;
	"Bellringer" =>	coat = int 16r5A3A6AFF;
	}
	d9->rect(b, x + 7, y + 3, 10, 9, skin);
	d9->rect(b, x + 4, y + 12, 16, 9, coat);
	d9->rect(b, x + 8, y + 5, 2, 2, int 16r202020FF);
	d9->rect(b, x + 14, y + 5, 2, 2, int 16r202020FF);
}

drawStripBar(b: ref d9->Batch, r: Rect, cur, maxv, col: int)
{
	d9->rect(b, r.x, r.y, r.w, r.h, DIM);
	if(maxv > 0 && cur > 0){
		fill := r.w * clamp(cur, 0, maxv) / maxv;
		d9->rect(b, r.x, r.y, fill, r.h, col);
	}
}

inrect(r: Rect, x, y: int): int
{
	return x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h;
}

action(kind: int): ref Action
{
	return ref Action(kind);
}

exploreTap(l: ref Layout, w: ref Explore->Walk, ev: ref Input->Event): ref Action
{
	if(l == nil || w == nil || ev == nil)
		return nil;
	if(ev.kind != Input->TAP && ev.kind != Input->HOLD)
		return nil;

	for(d := 0; d < 4; d++)
		if(inrect(l.dpad[d], ev.x, ev.y)){
			case d {
			UP =>	return action(A_FORWARD);
			RIGHT =>	return action(A_TURNRIGHT);
			DOWN =>	return action(A_BACK);
			LEFT =>	return action(A_TURNLEFT);
			}
		}
	if(inrect(l.party, ev.x, ev.y))
		return action(A_PARTY);
	if(inrect(l.bag, ev.x, ev.y))
		return action(A_BAG);
	if(inrect(l.log, ev.x, ev.y))
		return action(A_LOG);
	if(inrect(l.recall, ev.x, ev.y))
		return action(A_RECALL);
	if(inrect(l.menu, ev.x, ev.y))
		return action(A_MENU);

	# A hold on the viewport inspects (or talks at the entrance).
	if(inrect(l.view, ev.x, ev.y) && ev.kind == Input->HOLD)
		return action(A_INSPECT);

	# Tapping the party's own cell on the automap does the same.
	if(inrect(l.minimap, ev.x, ev.y) && ev.kind == Input->TAP){
		cols := w.f.width;
		rows := w.f.height;
		if(cols < 1 || rows < 1)
			return nil;
		cell := l.minimap.w / cols;
		if(cell > l.minimap.h / rows)
			cell = l.minimap.h / rows;
		if(cell < 2)
			cell = 2;
		mw := cell * cols;
		mh := cell * rows;
		mx := l.minimap.x + (l.minimap.w - mw) / 2;
		my := l.minimap.y + (l.minimap.h - mh) / 2;
		x := (ev.x - mx) / cell;
		y := (ev.y - my) / cell;
		if(x == w.x && y == w.y)
			return action(A_INSPECT);
	}
	return nil;
}
