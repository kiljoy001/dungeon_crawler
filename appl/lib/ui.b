implement Ui;

include "input.m";
include "view.m";
include "ui.m";

d9: Draw9;
view: View;

BG:	con int 16r0B0E14FF;
CARD:	con int 16r1A2230FF;
PANEL:	con int 16r121824FF;
FG:	con int 16rEAE4D6FF;
DIM:	con int 16r8E8A80FF;
ACCENT:	con int 16rE8A040FF;
BORDER:	con int 16r2E3A4AFF;
CARD2:	con int 16r263040FF;
GOLD:	con int 16rE8C060FF;
HPCOL:	con int 16rD45A4AFF;
MPCOL:	con int 16r4A90D0FF;
PPCOL:	con int 16rA070D0FF;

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

drawPanel(b: ref d9->Batch, r: Rect)
{
	if(b == nil)
		return;
	d9->rect(b, r.x, r.y, r.w, r.h, PANEL);
	d9->rect(b, r.x, r.y, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
}

drawHeader(b: ref d9->Batch, w, hh: int, title: string)
{
	if(b == nil)
		return;
	d9->rect(b, 0, 0, w, hh, BG);
	d9->rect(b, 0, hh - 2, w, 2, ACCENT);
	d9->text(b, 16, (hh - 14)/2, 2, GOLD, title);
}

drawArrow(b: ref d9->Batch, cx, cy, s, dir, col: int)
{
	if(b == nil)
		return;
	case dir {
	0 =>
		d9->line(b, cx - s, cy + s/3, cx, cy - s/3, 2, col);
		d9->line(b, cx, cy - s/3, cx + s, cy + s/3, 2, col);
	1 =>
		d9->line(b, cx - s, cy - s/3, cx + s/3, cy, 2, col);
		d9->line(b, cx + s/3, cy, cx - s, cy + s/3, 2, col);
	2 =>
		d9->line(b, cx - s, cy - s/3, cx, cy + s/3, 2, col);
		d9->line(b, cx, cy + s/3, cx + s, cy - s/3, 2, col);
	3 =>
		d9->line(b, cx + s, cy - s/3, cx - s/3, cy, 2, col);
		d9->line(b, cx - s/3, cy, cx + s, cy + s/3, 2, col);
	}
}

drawPadButton(b: ref d9->Batch, r: Rect, dir: int, label: string)
{
	if(b == nil)
		return;
	d9->rect(b, r.x, r.y, r.w, r.h, CARD);
	d9->rect(b, r.x, r.y, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
	drawArrow(b, r.x + r.w/2, r.y + r.h/2 - 4, 8, dir, GOLD);
	tw := d9->textwidth(label, 1);
	d9->text(b, r.x + (r.w - tw)/2, r.y + r.h - 12, 1, DIM, label);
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
			min(panel.w - 2*g, panel.h / 4),
			min(panel.w - 2*g, panel.h / 4));
	else{
		ms := min(viewr.w / 3, viewr.h / 3);
		minimap = rect(viewr.x + viewr.w - ms - g, viewr.y + g,
			ms, ms);
	}

	bs := min(panel.w / 5, panel.h / 10);
	bs = clamp(bs, 20, 56);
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
	bw := min(w*2/3, 420);
	rw := bw;
	rh := clamp(h/13, 40, 52);
	rx := (w - bw)/2;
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
	drawHeader(b, m.w, m.header.h, "PAUSED");
	labels := array[4] of string;
	labels[0] = "SAVE";
	labels[1] = "LOAD";
	labels[2] = "NEW RUN";
	labels[3] = "QUIT";
	for(i := 0; i < 4; i++)
		drawButton(b, m.rows[i], labels[i], 2);
	if(selected >= 0 && selected < 4)
		d9->rect(b, m.rows[selected].x, m.rows[selected].y, 4,
			m.rows[selected].h, ACCENT);
	hint := "BACK / ESC TO CLOSE";
	hw := d9->textwidth(hint, 1);
	d9->text(b, (m.w - hw)/2, m.h - 28, 1, DIM, hint);
}

drawButton(b: ref d9->Batch, r: Rect, label: string, scale: int)
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	d9->rect(b, r.x, r.y, r.w, r.h, CARD);
	d9->rect(b, r.x, r.y, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + 1, r.y + 1, r.w - 2, 1, CARD2);
	tw := d9->textwidth(label, scale);
	d9->text(b, r.x + (r.w - tw)/2, r.y + (r.h - 7*scale)/2,
		scale, FG, label);
}

drawButtonHot(b: ref d9->Batch, r: Rect, label: string, scale: int)
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	d9->rect(b, r.x, r.y, r.w, r.h, CARD2);
	d9->rect(b, r.x, r.y, r.w, 1, ACCENT);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, ACCENT);
	d9->rect(b, r.x, r.y, 1, r.h, ACCENT);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, ACCENT);
	d9->rect(b, r.x + 1, r.y + 1, 4, r.h - 2, ACCENT);
	tw := d9->textwidth(label, scale);
	d9->text(b, r.x + (r.w - tw)/2, r.y + (r.h - 7*scale)/2,
		scale, GOLD, label);
}

drawTitle(b: ref d9->Batch, t: ref Title)
{
	inits();
	if(b == nil || t == nil)
		return;
	d9->rect(b, 0, 0, t.w, t.h, BG);
	# A quiet vertical wash, darker at the edges.
	bands := array[8] of int;
	bands[0] = int 16r0B0E14FF;
	bands[1] = int 16r0C111AFF;
	bands[2] = int 16r0E141FFF;
	bands[3] = int 16r101827FF;
	bands[4] = int 16r121A2AFF;
	bands[5] = int 16r101827FF;
	bands[6] = int 16r0E141FFF;
	bands[7] = int 16r0B0E14FF;
	for(i := 0; i < 8; i++)
		d9->rect(b, 0, t.h*i/8, t.w, t.h/8 + 1, bands[i]);
	d9->rect(b, 0, 0, t.w/8, t.h, int 16r080A10FF);
	d9->rect(b, t.w - t.w/8, 0, t.w/8, t.h, int 16r080A10FF);

	# A vault-door frame behind the title.
	cx := t.w/2;
	top := t.title.y + t.title.h/2 - 80;
	fw := 380;
	d9->rect(b, cx - fw/2, top, fw, 160, CARD);
	d9->rect(b, cx - fw/2, top, fw, 2, BORDER);
	d9->rect(b, cx - fw/2, top + 158, fw, 2, BORDER);
	d9->rect(b, cx - fw/2, top, 2, 160, BORDER);
	d9->rect(b, cx + fw/2 - 2, top, 2, 160, BORDER);
	d9->rect(b, cx - fw/2 + 10, top + 16, fw - 20, 128, PANEL);
	d9->rect(b, cx - fw/2 + 10, top + 16, fw - 20, 1, BORDER);
	d9->rect(b, cx - fw/2 + 10, top + 143, fw - 20, 1, BORDER);
	d9->rect(b, cx - 1, top + 22, 2, 112, BORDER);

	# Title with a dark drop shadow and gold face.
	tw := d9->textwidth("VAULTFALL", 3);
	ty := top + 24;
	d9->text(b, cx - tw/2 + 2, ty + 2, 3, int 16r05070BFF,
		"VAULTFALL");
	d9->text(b, cx - tw/2, ty, 3, GOLD, "VAULTFALL");
	d9->rect(b, cx - 120, ty + 25, 240, 2, ACCENT);
	tag := "DESCEND.  LOOT.  RETURN.";
	tw = d9->textwidth(tag, 1);
	d9->text(b, cx - tw/2, ty + 34, 1, GOLD, tag);
	sub := "A FIRST-PERSON PARTY CRAWLER";
	sw := d9->textwidth(sub, 1);
	d9->text(b, cx - sw/2, ty + 48, 1, DIM, sub);

	# Torch lights at the frame edges.
	for(side := 0; side < 2; side++){
		fx := cx - fw/2 + 8 + side*(fw - 16);
		d9->rect(b, fx - 2, top + 64, 4, 24, int 16r3A2A18FF);
		d9->rect(b, fx - 6, top + 58, 12, 10, int 16rF0A040FF);
		d9->rect(b, fx - 3, top + 60, 6, 6, int 16rF8E090FF);
	}

	drawButtonHot(b, t.rows[0], "NEW RUN", 2);
	drawButton(b, t.rows[1], "CONTINUE", 2);
	drawButton(b, t.rows[2], "ABOUT", 2);
	foot := "ARROWS / WASD  -  CLICK TO CHOOSE";
	fww := d9->textwidth(foot, 1);
	d9->text(b, cx - fww/2, t.h - 24, 1, DIM, foot);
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
	drawExploreMode(b, l, w, cat, ms, party, 0);
}

drawExplore3d(b: ref d9->Batch, l: ref Layout, w: ref Explore->Walk,
	cat: ref Data->Catalog, ms: int, party: array of ref Member)
{
	drawExploreMode(b, l, w, cat, ms, party, 1);
}

# Repaint only the minimap well.  A step changes the player dot and the
# facing label and nothing else, so the rest of the HUD can stay on screen.
drawExploreMap(b: ref d9->Batch, l: ref Layout, w: ref Explore->Walk)
{
	inits();
	if(b == nil || l == nil || w == nil || w.f == nil)
		return;
	d9->rect(b, l.minimap.x - 1, l.minimap.y - 1, l.minimap.w + 2,
		l.minimap.h + 2, PANEL);
	view->automap(b, l.minimap.x, l.minimap.y, l.minimap.w,
		l.minimap.h, w);
	d9->rect(b, l.minimap.x - 1, l.minimap.y - 1, l.minimap.w + 2,
		1, BORDER);
	d9->rect(b, l.minimap.x - 1, l.minimap.y + l.minimap.h,
		l.minimap.w + 2, 1, BORDER);
	d9->rect(b, l.minimap.x - 1, l.minimap.y - 1, 1,
		l.minimap.h + 2, BORDER);
	d9->rect(b, l.minimap.x + l.minimap.w, l.minimap.y - 1, 1,
		l.minimap.h + 2, BORDER);
	d9->text(b, l.minimap.x + l.minimap.w - 18, l.minimap.y + 2,
		2, GOLD, facingname(w.facing));
}

drawExploreMode(b: ref d9->Batch, l: ref Layout, w: ref Explore->Walk,
	cat: ref Data->Catalog, ms: int, party: array of ref Member,
	view3d: int)
{	inits();
	if(b == nil || l == nil || w == nil || w.f == nil)
		return;
	if(view3d){
		d9->rect(b, 0, 0, l.w, l.header.h, BG);
		# Clear the viewport to transparent so the 3D canvas shows.
		d9->op(b, 0);
		d9->rect(b, l.view.x, l.view.y, l.view.w, l.view.h,
			int 16r00000000);
	}else
		d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, w.f.name);

	if(!view3d)
		view->draw(b, l.view.x, l.view.y, l.view.w, l.view.h,
			w, cat, ms);
	d9->rect(b, l.view.x, l.view.y, l.view.w, 1, BORDER);
	d9->rect(b, l.view.x, l.view.y + l.view.h - 1, l.view.w, 1, BORDER);
	d9->rect(b, l.view.x, l.view.y, 1, l.view.h, BORDER);
	d9->rect(b, l.view.x + l.view.w - 1, l.view.y, 1, l.view.h, BORDER);

	drawPanel(b, l.panel);
	view->automap(b, l.minimap.x, l.minimap.y, l.minimap.w,
		l.minimap.h, w);
	d9->rect(b, l.minimap.x - 1, l.minimap.y - 1, l.minimap.w + 2,
		1, BORDER);
	d9->rect(b, l.minimap.x - 1, l.minimap.y + l.minimap.h,
		l.minimap.w + 2, 1, BORDER);
	d9->rect(b, l.minimap.x - 1, l.minimap.y - 1, 1,
		l.minimap.h + 2, BORDER);
	d9->rect(b, l.minimap.x + l.minimap.w, l.minimap.y - 1, 1,
		l.minimap.h + 2, BORDER);
	d9->text(b, l.minimap.x + l.minimap.w - 18, l.minimap.y + 2,
		2, GOLD, facingname(w.facing));

	drawPadButton(b, l.dpad[UP], 0, "FWD");
	drawPadButton(b, l.dpad[DOWN], 2, "BACK");
	drawPadButton(b, l.dpad[LEFT], 3, "TURN L");
	drawPadButton(b, l.dpad[RIGHT], 1, "TURN R");
	drawButton(b, l.party, "PARTY", 1);
	drawButton(b, l.bag, "BAG", 1);
	drawButton(b, l.log, "LOG", 1);
	drawButton(b, l.recall, "RECALL", 1);
	drawButton(b, l.menu, "MENU", 1);

	# Party status in the side panel.
	if(party != nil && len party > 0){
		n := len party;
		if(n > 4)
			n = 4;
		y0 := l.dpad[DOWN].y + l.dpad[DOWN].h + 8;
		for(i := 0; i < n; i++){
			m := party[i];
			if(m == nil)
				continue;
			y := y0 + i*40;
			if(y + 38 > l.panel.y + l.panel.h - 54)
				break;
			portrait(b, l.panel.x + 12, y + 4, m.calling);
			tx := l.panel.x + 44;
			d9->text(b, tx, y + 1, 2, FG, m.name);
			lv := "L" + string m.level;
			lw := d9->textwidth(lv, 1);
			d9->text(b, l.panel.x + l.panel.w - 12 - lw, y + 4,
				1, DIM, lv);
			bw := (l.panel.w - 56) / 3;
			if(bw < 10)
				bw = 10;
			d9->text(b, tx, y + 18, 1, DIM, "HP");
			d9->text(b, tx + bw + 4, y + 18, 1, DIM, "MP");
			d9->text(b, tx + 2*(bw + 4), y + 18, 1, DIM, "PP");
			drawStripBar(b, rect(tx, y+27, bw, 7), m.hp,
				m.maxhp, HPCOL);
			drawStripBar(b, rect(tx+bw+4, y+27, bw, 7),
				m.magic, m.maxmagic, MPCOL);
			drawStripBar(b, rect(tx+2*(bw+4), y+27, bw, 7),
				m.psycho, m.maxpsycho, PPCOL);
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
	d9->rect(b, r.x, r.y, r.w, r.h, BORDER);
	if(maxv > 0 && cur > 0){
		fill := r.w * clamp(cur, 0, maxv) / maxv;
		d9->rect(b, r.x, r.y, fill, r.h, col);
		d9->rect(b, r.x, r.y, fill, 1, CARD2);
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
