implement Ui;

include "input.m";
include "view.m";
include "icons.m";

include "ui.m";

d9: Draw9;
icons: Icons;
view: View;
exploremod: Explore;
prevPrompt: string;
prevBanner: string;
prevNotice: string;
prevVerb: string;
prevMapFloor: string;
prevMapX: int;
prevMapY: int;
prevLevel: int;	# the level the header names

BG:	con int 16r0D0B0AFF;
CARD:	con int 16r201B18FF;
PANEL:	con int 16r161311FF;
FG:	con int 16rF2E8D5FF;
DIM:	con int 16r9C8E7AFF;
ACCENT:	con int 16rD49B4BFF;
BORDER:	con int 16r524436FF;
CARD2:	con int 16r2D251EFF;
GOLD:	con int 16rF5D28BFF;
SHADOW:	con int 16r060504FF;
HILITE:	con int 16r6E5B48FF;
HPCOL:	con int 16rC43A3AFF;
MPCOL:	con int 16r3878C8FF;
PPCOL:	con int 16r8E54C4FF;

inits()
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	if(exploremod == nil)
		exploremod = load Explore Explore->PATH;
	if(icons == nil)
		icons = load Icons Icons->PATH;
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

drawCorners(b: ref d9->Batch, r: Rect, col: int)
{
	if(b == nil || r.w < 16 || r.h < 16)
		return;
	c := 6;
	# Top-left & top-right brass filigree corners
	d9->rect(b, r.x, r.y, c, 2, col);
	d9->rect(b, r.x, r.y, 2, c, col);
	d9->rect(b, r.x + r.w - c, r.y, c, 2, col);
	d9->rect(b, r.x + r.w - 2, r.y, 2, c, col);
	# Bottom-left & bottom-right
	d9->rect(b, r.x, r.y + r.h - 2, c, 2, col);
	d9->rect(b, r.x, r.y + r.h - c, 2, c, col);
	d9->rect(b, r.x + r.w - c, r.y + r.h - 2, c, 2, col);
	d9->rect(b, r.x + r.w - 2, r.y + r.h - c, 2, c, col);
}

drawPanel(b: ref d9->Batch, r: Rect)
{
	if(b == nil)
		return;
	d9->rect(b, r.x + 2, r.y + 2, r.w, r.h, SHADOW);
	d9->rect(b, r.x, r.y, r.w, r.h, PANEL);
	d9->rect(b, r.x, r.y, r.w, 1, HILITE);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, SHADOW);
	d9->rect(b, r.x, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
	drawCorners(b, r, ACCENT);
}

drawHeader(b: ref d9->Batch, w, hh: int, title: string)
{
	if(b == nil)
		return;
	d9->rect(b, 0, 0, w, hh, PANEL);
	d9->rect(b, 0, 0, w, 1, BORDER);
	d9->rect(b, 0, hh - 2, w, 1, ACCENT);
	d9->rect(b, 0, hh - 1, w, 1, SHADOW);
	# Small brass diamond accent before title
	cy := hh / 2;
	d9->rect(b, 14, cy - 3, 6, 6, ACCENT);
	d9->rect(b, 16, cy - 1, 2, 2, GOLD);
	d9->text(b, 28, (hh - 14)/2 + 1, 2, SHADOW, title);
	d9->text(b, 27, (hh - 14)/2, 2, GOLD, title);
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
	d9->rect(b, r.x + 2, r.y + 2, r.w, r.h, SHADOW);
	d9->rect(b, r.x, r.y, r.w, r.h, CARD);
	d9->rect(b, r.x, r.y, r.w, 1, HILITE);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, SHADOW);
	d9->rect(b, r.x, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
	# The label is read on a phone's screen: twice the size where it fits.
	s := fitscale(label, r.w - 8);
	drawArrow(b, r.x + r.w/2, r.y + (r.h - 7*s - 6)/2, 4 + 4*s, dir, GOLD);
	tw := d9->textwidth(label, s);
	d9->text(b, r.x + (r.w - tw)/2, r.y + r.h - 7*s - 5, s, FG, label);
}

# The larger of the two text sizes a label fits w at.
fitscale(label: string, w: int): int
{
	if(d9->textwidth(label, 2) <= w)
		return 2;
	return 1;
}

# Someone's name and trade, or the name alone where there is no room for both.
calledin(name: string, w: int): string
{
	if(d9->textwidth(name, 1) > w)
		for(i := 1; i + 5 <= len name; i++)
			if(name[i:i + 5] == " THE ")
				return name[0:i];
	return name;
}

# As narrow as the panel can be with its words at twice the size; what a
# wider screen has beyond it is the view's.
PANELW: con 322;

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
		vw := max(w * 2 / 3, w - PANELW);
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
	pw := bs;
	if(land && cardbeside(panel, minimap)){
		# The action card stands beside the map, so the pad has the
		# panel's whole width for a thumb and a label it can read.
		pw = max(bs, (panel.w - 24) / 3);
	}
	dpad := array[4] of Rect;
	dpad[UP] = rect(dx + pw, dy, pw, bs);
	dpad[RIGHT] = rect(dx + 2*pw, dy + bs, pw, bs);
	dpad[DOWN] = rect(dx + pw, dy + 2*bs, pw, bs);
	dpad[LEFT] = rect(dx, dy + bs, pw, bs);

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
	# Each as wide as its word at twice the size, where the panel has room.
	spare := panel.w - 2*g - 4*5 - 12*(5 + 3 + 3 + 6 + 4);
	if(spare >= 5*6){
		pad := spare / 5;
		party = rect(panel.x + g, by, 12*5 + pad, bh);
		bag = rect(party.x + party.w + 5, by, 12*3 + pad, bh);
		log = rect(bag.x + bag.w + 5, by, 12*3 + pad, bh);
		recall = rect(log.x + log.w + 5, by, 12*6 + pad, bh);
		menu = rect(recall.x + recall.w + 5, by, 12*4 + pad, bh);
	}

	return ref Layout(w, h, land, rect(0, 0, w, hh), viewr, panel,
		minimap, dpad, party, bag, log, recall, menu);
}

# Whether the panel has room for the action card at the map's right.
cardbeside(panel, minimap: Rect): int
{
	return panel.x + panel.w - 10 - (minimap.x + minimap.w + 10) >= 120 &&
		minimap.h >= 100;
}

# The action card: beside the map, or beside the pad where the map has no room.
cardRect(l: ref Layout): Rect
{
	if(l.w >= l.h && cardbeside(l.panel, l.minimap)){
		x := l.minimap.x + l.minimap.w + 10;
		return rect(x, l.minimap.y, l.panel.x + l.panel.w - 10 - x, l.minimap.h);
	}
	x := l.dpad[RIGHT].x + l.dpad[RIGHT].w + 10;
	y := l.dpad[UP].y;
	return rect(x, y, l.panel.x + l.panel.w - 10 - x,
		l.dpad[DOWN].y + l.dpad[DOWN].h - y);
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
	# Clickable < BACK button in top-right header
	bw := 84;
	bh := 24;
	bx := m.w - bw - 10;
	by := (m.header.h - bh) / 2;
	if(by < 2) by = 2;
	d9->rect(b, bx + 1, by + 1, bw, bh, SHADOW);
	d9->rect(b, bx, by, bw, bh, CARD2);
	d9->rect(b, bx, by, bw, 1, ACCENT);
	d9->rect(b, bx, by + bh - 1, bw, 1, ACCENT);
	d9->rect(b, bx, by, 1, bh, ACCENT);
	d9->rect(b, bx + bw - 1, by, 1, bh, ACCENT);
	blbl := "< BACK";
	btw := d9->textwidth(blbl, 1);
	d9->text(b, bx + (bw - btw)/2, by + (bh - 7)/2, 1, GOLD, blbl);
	# Centered riveted-iron modal frame around the menu buttons
	if(len m.rows >= 4){
		pad := 24;
		mx := m.rows[0].x - pad;
		my := m.rows[0].y - 44;
		mw := m.rows[0].w + 2*pad;
		mh := (m.rows[3].y + m.rows[3].h) - my + 24;
		drawPanel(b, rect(mx, my, mw, mh));
		ct := "CAMP MENU";
		cw := d9->textwidth(ct, 1);
		d9->text(b, mx + (mw - cw)/2, my + 16, 1, ACCENT, ct);
		d9->rect(b, mx + 24, my + 30, mw - 48, 1, BORDER);
	}
	labels := array[4] of string;
	labels[0] = "SAVE";
	labels[1] = "LOAD";
	labels[2] = "NEW RUN";
	labels[3] = "QUIT";
	for(i := 0; i < 4; i++){
		if(i == selected)
			drawButtonHot(b, m.rows[i], labels[i], 2);
		else
			drawButton(b, m.rows[i], labels[i], 2);
	}
	hint := "ESC TO RESUME";
	hw := d9->textwidth(hint, 1);
	d9->text(b, (m.w - hw)/2, m.h - 28, 1, DIM, hint);
}

drawButton(b: ref d9->Batch, r: Rect, label: string, scale: int)
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	d9->rect(b, r.x + 2, r.y + 2, r.w, r.h, SHADOW);
	d9->rect(b, r.x, r.y, r.w, r.h, CARD);
	d9->rect(b, r.x + 1, r.y + 1, r.w - 2, r.h/2, CARD2);
	d9->rect(b, r.x, r.y, r.w, 1, HILITE);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, SHADOW);
	d9->rect(b, r.x, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
	tw := d9->textwidth(label, scale);
	tx := r.x + (r.w - tw)/2;
	ty := r.y + (r.h - 7*scale)/2;
	d9->text(b, tx + 1, ty + 1, scale, SHADOW, label);
	d9->text(b, tx, ty, scale, FG, label);
}

drawButtonHot(b: ref d9->Batch, r: Rect, label: string, scale: int)
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	d9->rect(b, r.x + 2, r.y + 2, r.w, r.h, SHADOW);
	d9->rect(b, r.x, r.y, r.w, r.h, CARD2);
	d9->rect(b, r.x + 1, r.y + 1, r.w - 2, r.h/2, int 16r382D24FF);
	d9->rect(b, r.x, r.y, r.w, 2, ACCENT);
	d9->rect(b, r.x, r.y + r.h - 2, r.w, 2, ACCENT);
	d9->rect(b, r.x, r.y, 2, r.h, ACCENT);
	d9->rect(b, r.x + r.w - 2, r.y, 2, r.h, ACCENT);
	drawCorners(b, r, GOLD);
	tw := d9->textwidth(label, scale);
	tx := r.x + (r.w - tw)/2;
	ty := r.y + (r.h - 7*scale)/2;
	d9->text(b, tx + 1, ty + 1, scale, SHADOW, label);
	d9->text(b, tx, ty, scale, GOLD, label);
}

drawStar(b: ref d9->Batch, cx, cy, r, col: int)
{
	d9->rect(b, cx - r, cy, 2*r + 1, 1, col);
	d9->rect(b, cx, cy - r, 1, 2*r + 1, col);
	if(r >= 4){
		d9->rect(b, cx - 1, cy - 1, 3, 3, int 16rFFF8E8FF);
		d9->rect(b, cx - r/2, cy - 1, r + 1, 3, col);
		d9->rect(b, cx - 1, cy - r/2, 3, r + 1, col);
	}
}

drawDisc(b: ref d9->Batch, cx, cy, r, col: int)
{
	r2 := r * r;
	for(dy := -r; dy <= r; dy += 2){
		# Find horizontal half-span for this scanline
		dx := r;
		while(dx > 0 && dx*dx + dy*dy > r2)
			dx--;
		if(dx > 0)
			d9->rect(b, cx - dx, cy + dy, 2*dx, 2, col);
	}
}

drawPeak(b: ref d9->Batch, cx, basey, halfw, h, col: int)
{
	if(h < 2 || halfw < 2)
		return;
	for(dy := 0; dy < h; dy += 3){
		w := halfw * dy / h;
		if(w < 2) w = 2;
		d9->rect(b, cx - w, basey - h + dy, 2*w, 3, col);
	}
}

drawAnimeButton(b: ref d9->Batch, r: Rect, label: string, hot: int)
{
	d9->rect(b, r.x + 3, r.y + 3, r.w, r.h, int 16r060312FF);
	if(hot){
		d9->rect(b, r.x, r.y, r.w, r.h, int 16r24143EFF);
		d9->rect(b, r.x + 2, r.y + 2, r.w - 4, r.h/2 - 1, int 16r3A1D5EFF);
		d9->rect(b, r.x, r.y, r.w, 2, int 16rF8C464FF);
		d9->rect(b, r.x, r.y + r.h - 2, r.w, 2, int 16rE85078FF);
		d9->rect(b, r.x, r.y, 2, r.h, int 16rF8C464FF);
		d9->rect(b, r.x + r.w - 2, r.y, 2, r.h, int 16rE85078FF);
		drawCorners(b, r, int 16rFFF4C8FF);
		# Crisp pixel-art golden right-pointing anime cursor triangle
		cy := r.y + r.h / 2;
		d9->rect(b, r.x + 16, cy - 6, 3, 13, int 16rF8C464FF);
		d9->rect(b, r.x + 19, cy - 4, 3, 9, int 16rFFF4C8FF);
		d9->rect(b, r.x + 22, cy - 2, 3, 5, int 16rFFF4C8FF);
		d9->rect(b, r.x + 25, cy - 1, 2, 3, int 16rF8C464FF);
	}else{
		d9->rect(b, r.x, r.y, r.w, r.h, int 16r140C28FF);
		d9->rect(b, r.x + 1, r.y + 1, r.w - 2, r.h/2, int 16r1E1238FF);
		d9->rect(b, r.x, r.y, r.w, 1, int 16r7A4898FF);
		d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, int 16r381E52FF);
		d9->rect(b, r.x, r.y, 1, r.h, int 16r623882FF);
		d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, int 16r623882FF);
	}
	tw := d9->textwidth(label, 2);
	tx := r.x + (r.w - tw)/2;
	ty := r.y + (r.h - 14)/2;
	tcol := int 16rE6DCF8FF;
	if(hot)
		tcol = int 16rFFF6D6FF;
	d9->text(b, tx + 2, ty + 2, 2, int 16r080414FF, label);
	d9->text(b, tx, ty, 2, tcol, label);
}

drawTitle(b: ref d9->Batch, t: ref Title)
{
	inits();
	if(b == nil || t == nil)
		return;
	cx := t.w / 2;
	hor := t.h * 56 / 100;

	# 1. 1980s OVA Twilight-to-Crimson-Sunset Sky Gradient
	sky := array[12] of int;
	sky[0] = int 16r08051BFF;
	sky[1] = int 16r0E092CFF;
	sky[2] = int 16r180E40FF;
	sky[3] = int 16r281452FF;
	sky[4] = int 16r3E195EFF;
	sky[5] = int 16r5B1E64FF;
	sky[6] = int 16r7E2460FF;
	sky[7] = int 16rA62E56FF;
	sky[8] = int 16rCA424BFF;
	sky[9] = int 16rE26442FF;
	sky[10] = int 16rF09248FF;
	sky[11] = int 16rFAC466FF;
	for(i := 0; i < 12; i++){
		y0 := hor * i / 12;
		y1 := hor * (i + 1) / 12 + 1;
		d9->rect(b, 0, y0, t.w, y1 - y0, sky[i]);
	}
	# Lower foreground valley wash below horizon
	gnd := array[6] of int;
	gnd[0] = int 16r1E0E32FF;
	gnd[1] = int 16r160B28FF;
	gnd[2] = int 16r110820FF;
	gnd[3] = int 16r0D0618FF;
	gnd[4] = int 16r090512FF;
	gnd[5] = int 16r06030CFF;
	for(i = 0; i < 6; i++){
		y0 := hor + (t.h - hor) * i / 6;
		y1 := hor + (t.h - hor) * (i + 1) / 6 + 1;
		d9->rect(b, 0, y0, t.w, y1 - y0, gnd[i]);
	}

	# 2. Classic 80s Anime Starfield & 4-point Sparkles in upper sky
	sx := array[14] of { 64, 142, 228, 310, 412, 540, 625, 718, 840, 920, 965, 118, 488, 790 };
	sy := array[14] of { 36, 78, 44, 96, 32, 56, 28, 88, 46, 72, 118, 128, 86, 132 };
	for(i = 0; i < len sx; i++){
		px0 := sx[i] * t.w / 1024;
		py0 := sy[i] * hor / 336;
		if(i % 3 == 0)
			drawStar(b, px0, py0, 4, int 16rFFE8A8FF);
		else
			d9->rect(b, px0, py0, 2, 2, int 16rE8D8FFFF);
	}

	# 3. Giant Luminous 80s Anime Full Moon + Mystic Cloud Bands
	mx := t.w * 74 / 100;
	my := hor * 38 / 100;
	mr := min(t.w, t.h) / 8;
	drawDisc(b, mx, my, mr + 14, int 16r6E2868FF);
	drawDisc(b, mx, my, mr + 6, int 16rC85A6CFF);
	drawDisc(b, mx, my, mr, int 16rFFE8B0FF);
	drawDisc(b, mx - mr/6, my - mr/6, mr * 7 / 10, int 16rFFF6DCFF);
	# Drifting stylized 80s anime cloud streaks across the moon
	d9->rect(b, mx - mr - 36, my + mr/4, mr*2 + 64, 7, int 16r3A184EFF);
	d9->rect(b, mx - mr - 14, my + mr/4 - 3, mr + 28, 4, int 16r682664FF);
	d9->rect(b, mx - mr + 20, my - mr/3, mr + 52, 5, int 16r2A1244FF);

	# 4. Distant Purple Mountains + Gothic Vault Citadel Silhouette
	drawPeak(b, t.w * 10 / 100, hor, 140, 110, int 16r2A1244FF);
	drawPeak(b, t.w * 28 / 100, hor, 180, 145, int 16r220E38FF);
	drawPeak(b, t.w * 54 / 100, hor, 190, 120, int 16r281140FF);
	drawPeak(b, t.w * 86 / 100, hor, 175, 138, int 16r200D36FF);

	# Gothic Vault Spire on the left-center horizon with mystic rising beam
	spX := t.w * 19 / 100;
	d9->rect(b, spX - 4, 20, 8, hor - 20, int 16r52287CFF);
	d9->rect(b, spX - 1, 20, 2, hor - 20, int 16rB880FFFF);
	d9->rect(b, spX - 36, hor - 78, 72, 78, int 16r120822FF);
	d9->rect(b, spX - 24, hor - 118, 48, 42, int 16r120822FF);
	drawPeak(b, spX, hor - 118, 22, 48, int 16r120822FF);
	drawPeak(b, spX - 32, hor - 78, 12, 34, int 16r120822FF);
	drawPeak(b, spX + 32, hor - 78, 12, 34, int 16r120822FF);
	# Tiny glowing amber castle windows
	d9->rect(b, spX - 4, hor - 102, 8, 12, int 16rFFB848FF);
	d9->rect(b, spX - 20, hor - 58, 6, 10, int 16rFF9038FF);
	d9->rect(b, spX + 14, hor - 58, 6, 10, int 16rFF9038FF);

	# Near jagged silhouette ridge & subtle sunset horizon line
	drawPeak(b, t.w * 6 / 100, hor + 12, 110, 62, int 16r120822FF);
	drawPeak(b, t.w * 42 / 100, hor + 12, 130, 56, int 16r120822FF);
	drawPeak(b, t.w * 72 / 100, hor + 12, 145, 70, int 16r120822FF);
	drawPeak(b, t.w * 94 / 100, hor + 12, 115, 68, int 16r120822FF);
	d9->rect(b, 0, hor, t.w, 2, int 16rF89854FF);

	# 5. Gleaming Diagonal 80s Anime Broadsword behind the Title Logo
	ty := t.title.y - 12;
	d9->line(b, cx - 235, ty + 88, cx + 225, ty - 28, 4, int 16r180C2EFF);
	d9->line(b, cx - 230, ty + 86, cx + 220, ty - 26, 2, int 16rB8D0F0FF);
	d9->line(b, cx - 228, ty + 84, cx + 218, ty - 28, 1, int 16rFFFFFFFF);
	# Crossguard & ruby pommel at lower-left
	d9->line(b, cx - 196, ty + 52, cx - 170, ty + 102, 3, int 16rF8C464FF);
	d9->rect(b, cx - 242, ty + 84, 10, 10, int 16rE83858FF);

	# 6. Iconic 80s Anime Extruded Chrome-Gold Title ("VAULTFALL")
	scale := 7;
	tw := d9->textwidth("VAULTFALL", scale);
	if(tw > t.w - 60){
		scale = 5;
		tw = d9->textwidth("VAULTFALL", scale);
	}
	lx := cx - tw / 2;
	d9->text(b, lx + 5, ty + 5, scale, int 16r120624FF, "VAULTFALL");
	d9->text(b, lx + 3, ty + 3, scale, int 16rB8284CFF, "VAULTFALL");
	d9->text(b, lx + 1, ty + 1, scale, int 16rD47828FF, "VAULTFALL");
	d9->text(b, lx, ty, scale, int 16rF8C858FF, "VAULTFALL");
	d9->text(b, lx - 1, ty - 1, scale, int 16rFFF6D0FF, "VAULTFALL");
	# Twin 80s anime lens-flare glints cleanly off the corners of the metallic logo
	drawStar(b, lx - 10, ty - 4, 9, int 16rFFF8DCFF);
	drawStar(b, lx + tw + 8, ty + 7*scale - 4, 7, int 16rFFA8C8FF);

	# Tapered crimson-to-gold OVA speed-bar & subtitle
	ry := ty + 7*scale + 16;
	d9->rect(b, cx - 220, ry, 440, 2, int 16rE85078FF);
	d9->rect(b, cx - 160, ry + 3, 320, 2, int 16rF8C464FF);
	d9->rect(b, cx - 6, ry - 3, 12, 10, int 16rFFF4C8FF);
	d9->rect(b, cx - 3, ry - 1, 6, 6, int 16rE83860FF);

	tag := "CHRONICLE OF THE ASH STAIR";
	tagw := d9->textwidth(tag, 2);
	d9->text(b, cx - tagw/2 + 2, ry + 14 + 2, 2, int 16r0A0418FF, tag);
	d9->text(b, cx - tagw/2, ry + 14, 2, int 16rFFF2D4FF, tag);

	# 7. Four Heroic Class Portrait Medallions flanking the menu on widescreen
	if(t.w >= 820){
		py := t.rows[0].y + 8;
		icons->portrait(b, t.rows[0].x - 128, py, 48, "Warden");
		icons->portrait(b, t.rows[0].x - 66, py + 58, 48, "Wayfarer");
		rx0 := t.rows[0].x + t.rows[0].w + 18;
		icons->portrait(b, rx0, py, 48, "Arcwright");
		icons->portrait(b, rx0 + 62, py + 58, 48, "Cantor");
	}

	# 8. Sleek 80s OVA Menu Buttons & Outer Cinema Frame
	drawAnimeButton(b, t.rows[0], "NEW RUN", 1);
	drawAnimeButton(b, t.rows[1], "CONTINUE", 0);
	drawAnimeButton(b, t.rows[2], "ABOUT", 0);

	d9->rect(b, 12, 12, t.w - 24, 1, int 16r7A4898FF);
	d9->rect(b, 12, t.h - 13, t.w - 24, 1, int 16r7A4898FF);
	d9->rect(b, 12, 12, 1, t.h - 24, int 16r7A4898FF);
	d9->rect(b, t.w - 13, 12, 1, t.h - 24, int 16r7A4898FF);
	drawCorners(b, rect(12, 12, t.w - 24, t.h - 24), int 16rF8C464FF);

	foot := "WASD / ARROWS TO MOVE   *   CLICK TO BEGIN";
	fww := d9->textwidth(foot, 1);
	d9->text(b, cx - fww/2, t.h - 28, 1, int 16rC4A8E0FF, foot);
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

isopened(w: ref Explore->Walk, idx: int): int
{
	if(w == nil || w.state == nil)
		return 0;
	for(l := w.state.opened; l != nil; l = tl l)
		if(hd l == idx)
			return 1;
	return 0;
}

folkname: string;
folkx, folky: int;

nearby(name: string, x, y: int)
{
	folkname = "";
	for(i := 0; i < len name; i++){
		c := name[i];
		if(c >= 'a' && c <= 'z')
			c += 'A' - 'a';
		folkname[i] = c;
	}
	folkx = x;
	folky = y;
}

talkInfo(): (string, string, string)
{
	return ("TALK", folkname + " - CLICK TALK OR PRESS E", folkname);
}

contextInfo(w: ref Explore->Walk): (string, string, string)
{
	# Someone the party faces comes before anything else there; someone
	# beside it, after all that is ahead.
	if(w != nil && folkname != ""){
		(ax, ay) := (w.x, w.y);
		case w.facing {
		Explore->NORTH => ay--;
		Explore->EAST =>  ax++;
		Explore->SOUTH => ay++;
		Explore->WEST =>  ax--;
		}
		if(ax == folkx && ay == folky)
			return talkInfo();
	}
	(verb, banner, sub) := placeInfo(w);
	if(verb == "" && banner == "" && sub == "" && folkname != "")
		return talkInfo();
	return (verb, banner, sub);
}

placeInfo(w: ref Explore->Walk): (string, string, string)
{
	if(w == nil || w.f == nil || w.rows == nil)
		return ("", "", "");
	dx := 0; dy := 0;
	case w.facing {
	Explore->NORTH => dy = -1;
	Explore->EAST =>  dx = 1;
	Explore->SOUTH => dy = 1;
	Explore->WEST =>  dx = -1;
	}
	nx := w.x + dx;
	ny := w.y + dy;
	aheadwall := ny < 0 || ny >= len w.rows || nx < 0 || nx >= len w.rows[ny] ||
		w.rows[ny][nx] == '#' || w.rows[ny][nx] == '~' || w.rows[ny][nx] == 'O';
	if(w.y >= 0 && w.y < len w.rows && w.x >= 0 && w.x < len w.rows[w.y]){
		cur := w.rows[w.y][w.x];
		# Standing in a deep portal: the drop is a choice made
		# with Look, so no verb (the button stays LOOK and
		# inspects) and the hint names the action.
		if(cur == 'P')
			return ("", "", "DEEP PORTAL - TAP LOOK OR PRESS E TO DROP");
		# The relief stall's door is a shrine's letter: a door only in town.
		if(cur == 'W' || cur == 'A' && w.f.id == "town")
			cur = 'S';
		if(aheadwall){
			case cur {
			'S' => return ("SHOP", "SHOP DOOR - CLICK SHOP OR PRESS W", "ENTER SHOP");
			'I' => return ("PUB", "THE LOW LANTERN - CLICK PUB OR PRESS W", "ENTER PUB");
			'R' => return ("INN", "INN DOOR - CLICK INN OR PRESS W", "ENTER INN");
			'G' => return ("GATE", "TOWN GATE - CLICK GATE OR PRESS W", "EXIT GATE");
			'H' => return ("TOWN", "TOWN GATE - CLICK TOWN OR PRESS W", "ENTER TOWN");
			'X' => return ("EXIT", "THE WAY OUT - CLICK EXIT OR PRESS W", "GO OUT");
			}
		}else{
			case cur {
			'S' => return ("", "AT SHOP - TURN TO FACE DOOR", "FACE SHOP");
			'I' => return ("", "AT THE LOW LANTERN - TURN TO FACE DOOR", "FACE PUB");
			'R' => return ("", "AT INN - TURN TO FACE DOOR", "FACE INN");
			'G' => return ("", "AT GATE - TURN TO FACE GATE", "FACE GATE");
			'H' => return ("", "AT TOWN - TURN TO FACE GATE", "FACE TOWN");
			'X' => return ("", "THE WAY OUT - TURN TO FACE IT", "FACE THE DOOR");
			}
		}
	}
	if(!aheadwall){
		ac := w.rows[ny][nx];
		idx := ny * w.f.width + nx;
		if((ac == '+' || ac == '=') && !isopened(w, idx)){
			if(ac == '+')
				return ("OPEN", "DOOR AHEAD - CLICK OPEN OR PRESS W", "OPEN DOOR");
			return ("", "", "IRON GATE - FIND ITS WHEEL BELOW");
		}
		if(ac == 'K')
			return ("READ", "THE TOWN BOARD - WALK UP TO READ IT", "READ BOARD");
		if(ac >= '1' && ac <= '4'){
			if(ac - '1' == w.facing)
				return ("OPEN", "DOOR AHEAD - CLICK OPEN OR PRESS W", "OPEN DOOR");
			return ("", "", "A DOOR - NO HANDLE ON THIS SIDE");
		}
		if(ac == 'J' && !isopened(w, idx))
			return ("TURN", "CHAIN WHEEL AHEAD - STEP FORWARD", "TURN WHEEL");
		if((ac == 'C' || ac == 'T' || ac == 'Q') && !isopened(w, idx))
			return ("OPEN", "CHEST AHEAD - CLICK OPEN OR PRESS W", "OPEN CHEST");
		if(ac == 'A' && w.f.id != "town" && !isopened(w, idx))
			return ("PRAY", "ANCIENT SHRINE AHEAD - STEP FORWARD", "USE SHRINE");
		if(ac == 'F' && !isopened(w, idx))
			return ("DRINK", "FOUNTAIN AHEAD - BLESSING OR CURSE?", "DRINK");
		if(ac == '>')
			return ("DOWN", "STAIRS DOWN - CLICK DOWN OR PRESS W", "DESCEND");
		if(ac == '(')
			return ("UP", "LADDER UP - PRESS W TO CLIMB", "UP A LEVEL");
		if(ac == ')')
			return ("DOWN", "LADDER DOWN - PRESS W TO CLIMB", "DOWN A LEVEL");
		if(ac == 'o')
			return ("", "", "THE HALL BELOW");
		if(ac == '<')
			return ("UP", "STAIRS UP - CLICK UP OR PRESS W", "CLIMB");
		if(ac == 'P')
			return ("DROP", "DEEP PORTAL AHEAD - CLICK DROP OR PRESS W", "ENTER PORTAL");
	}
	return ("", "", "");
}

centerRect(l: ref Layout): Rect
{
	return rect(l.dpad[UP].x, l.dpad[LEFT].y, l.dpad[UP].w, l.dpad[LEFT].h);
}

calloutRect(l: ref Layout): Rect
{
	pw := min(l.view.w - 32, 356);
	if(pw < 120)
		pw = 120;
	px := l.view.x + (l.view.w - pw) / 2;
	py := l.view.y + l.view.h - 46;
	return rect(px, py, pw, 32);
}

# What the party is after here, and which way it lies from how they face: the
# gate in town, the Vault's stair on the trail, the town coming home, and below, the stair down once seen.
guide(w: ref Explore->Walk): (string, string)
{
	if(w == nil || w.f == nil || w.rows == nil || w.state == nil)
		return ("EXPLORE", "");
	goal := '>';
	what := "THE STAIR DOWN";
	rows := w.state.seen;
	if(w.f.id == "town"){
		goal = 'G';
		what = "THE TOWN GATE";
		rows = w.rows;
	}else if(w.f.id == "trail"){
		what = "THE VAULT STAIR";
		rows = w.rows;
	}else if(w.f.id == "trail-return"){
		goal = 'H';
		what = "THE TOWN";
		rows = w.rows;
	}else if(len w.f.id > 5 && w.f.id[0:5] == "shop-")
		return ("EXPLORE", "");
	else if(exploremod->level(w.f, w.x, w.y) > 1){
		goal = ')';
		what = "THE LADDER DOWN";
	}
	for(y := 0; y < len rows; y++)
		for(x := 0; x < len rows[y]; x++){
			if(rows[y][x] != goal || exploremod->level(w.f, x, y) != exploremod->level(w.f, w.x, w.y))
				continue;
			dx := x - w.x;
			dy := y - w.y;
			ahead, right: int;
			case w.facing {
			Explore->NORTH =>	(ahead, right) = (-dy, dx);
			Explore->EAST =>	(ahead, right) = (dx, dy);
			Explore->SOUTH =>	(ahead, right) = (dy, -dx);
			* =>	(ahead, right) = (-dx, -dy);
			}
			way := "HERE";
			n := ahead;
			if(n < 0)
				n = -n;
			m := right;
			if(m < 0)
				m = -m;
			if(m > n){
				way = "RIGHT";
				if(right < 0)
					way = "LEFT";
			}else if(n > 0){
				way = "AHEAD";
				if(ahead < 0)
					way = "BEHIND";
			}
			return (what, way);
		}
	return ("FIND THE WAY", "DOWN");
}

drawContextHint(b: ref d9->Batch, l: ref Layout, w: ref Explore->Walk)
{
	if(b == nil || l == nil || w == nil)
		return;
	(verb, nil, sub) := contextInfo(w);
	msg := sub;
	if(verb != "")
		msg = verb + ": " + sub;
	if(msg == prevPrompt)
		return;
	prevPrompt = msg;
	# Clear the right half of the header before drawing the fresh prompt
	hx := l.w / 2;
	hh := l.header.h;
	d9->rect(b, hx, 1, l.w - hx, hh - 3, PANEL);
	if(msg == "")
		return;
	mw := d9->textwidth(msg, 1);
	pw := mw + 22;
	px := l.w - pw - 12;
	py := (hh - 20) / 2;
	d9->rect(b, px, py, pw, 20, CARD2);
	d9->rect(b, px, py, pw, 1, ACCENT);
	d9->rect(b, px, py + 19, pw, 1, ACCENT);
	d9->rect(b, px, py, 1, 20, ACCENT);
	d9->rect(b, px + pw - 1, py, 1, 20, ACCENT);
	d9->text(b, px + 11, py + 6, 1, GOLD, msg);
}

drawWrapped(b: ref d9->Batch, x, y, w, maxlines, col: int, s: string)
{
	if(s == "" || w < 18 || maxlines < 1)
		return;
	maxc := w / 6;
	if(maxc < 4)
		maxc = 4;
	line := 0;
	i := 0;
	n := len s;
	while(i < n && line < maxlines){
		while(i < n && s[i] == ' ')
			i++;
		if(i >= n)
			break;
		end := i + maxc;
		if(end >= n){
			end = n;
		}else{
			sp := end;
			while(sp > i && s[sp] != ' ')
				sp--;
			if(sp > i)
				end = sp;
		}
		seg := s[i:end];
		if(line == maxlines - 1 && end < n && len seg > 2)
			seg = seg[0:len seg - 2] + "..";
		d9->text(b, x, y + line * 12, 1, col, seg);
		line++;
		i = end;
	}
}

drawExploreStatus(b: ref d9->Batch, l: ref Layout, w: ref Explore->Walk,
	notice: string, view3d: int)
{
	inits();
	if(b == nil || l == nil || w == nil)
		return;
	drawContextHint(b, l, w);
	(verb, banner, sub) := contextInfo(w);
	if(verb == prevVerb && banner == prevBanner && notice == prevNotice)
		return;
	hadBanner := prevBanner != "";
	prevVerb = verb;
	prevBanner = banner;
	prevNotice = notice;

	# Center D-pad Interact button
	cr := centerRect(l);
	if(verb != ""){
		drawButtonHot(b, cr, verb, fitscale(verb, cr.w - 8));
	}else{
		d9->rect(b, cr.x, cr.y, cr.w, cr.h, BG);
		d9->rect(b, cr.x, cr.y, cr.w, 1, BORDER);
		d9->rect(b, cr.x, cr.y + cr.h - 1, cr.w, 1, BORDER);
		d9->rect(b, cr.x, cr.y, 1, cr.h, BORDER);
		d9->rect(b, cr.x + cr.w - 1, cr.y, 1, cr.h, BORDER);
		ls := fitscale("LOOK", cr.w - 8);
		lw := d9->textwidth("LOOK", ls);
		d9->text(b, cr.x + (cr.w - lw)/2, cr.y + (cr.h - 7*ls)/2, ls, DIM, "LOOK");
	}

	# Action & Status card
	card := cardRect(l);
	(ax, ay, aw, ah) := (card.x, card.y, card.w, card.h);
	if(aw >= 72 && ah >= 64){
		d9->rect(b, ax, ay, aw, ah, BG);
		bcol := BORDER;
		if(verb != "")
			bcol = ACCENT;
		d9->rect(b, ax, ay, aw, 1, bcol);
		d9->rect(b, ax, ay + ah - 1, aw, 1, bcol);
		d9->rect(b, ax, ay, 1, ah, bcol);
		d9->rect(b, ax + aw - 1, ay, 1, ah, bcol);
		d9->text(b, ax + 8, ay + 7, 1, DIM, "ACTION");
		if(verb != ""){
			d9->text(b, ax + 8, ay + 21, 1, GOLD, calledin(sub, aw - 16));
			key := " / W";
			if(verb == "TALK")
				key = " / E";
			d9->text(b, ax + 8, ay + 35, 1, ACCENT, "CLICK " + verb + key);
		}else if(sub != ""){
			drawWrapped(b, ax + 8, ay + 21, aw - 16, 1, GOLD, sub);
			d9->text(b, ax + 8, ay + 35, 1, DIM, "TURN A / D");
		}else{
			(what, way) := guide(w);
			d9->text(b, ax + 8, ay + 21, 1, FG, what);
			d9->text(b, ax + 8, ay + 35, 1, GOLD, way);
		}
		dy := ay + 52;
		d9->rect(b, ax + 6, dy, aw - 12, 1, BORDER);
		d9->text(b, ax + 8, dy + 8, 1, DIM, "RECENT");
		if(notice != ""){
			maxl := (ah - (dy - ay) - 24) / 12;
			if(maxl < 1)
				maxl = 1;
			drawWrapped(b, ax + 8, dy + 22, aw - 16, maxl, GOLD, notice);
		}else{
			d9->text(b, ax + 8, dy + 22, 1, DIM, "-");
		}
	}

	# Bottom-center viewport callout pill for immediate chest/door clarity
	pr := calloutRect(l);
	if(banner != ""){
		d9->rect(b, pr.x + 2, pr.y + 2, pr.w, pr.h, SHADOW);
		d9->rect(b, pr.x, pr.y, pr.w, pr.h, PANEL);
		d9->rect(b, pr.x + 1, pr.y + 1, pr.w - 2, pr.h / 2, CARD2);
		bcol := ACCENT;
		if(verb == "")
			bcol = BORDER;
		d9->rect(b, pr.x, pr.y, pr.w, 2, bcol);
		d9->rect(b, pr.x, pr.y + pr.h - 2, pr.w, 2, bcol);
		d9->rect(b, pr.x, pr.y, 2, pr.h, bcol);
		d9->rect(b, pr.x + pr.w - 2, pr.y, 2, pr.h, bcol);
		if(verb != "")
			drawCorners(b, pr, GOLD);
		bw := d9->textwidth(banner, 1);
		tx := pr.x + (pr.w - bw) / 2;
		ty := pr.y + (pr.h - 7) / 2;
		d9->text(b, tx + 1, ty + 1, 1, SHADOW, banner);
		d9->text(b, tx, ty, 1, GOLD, banner);
	}else if(view3d && hadBanner){
		# Clear previous callout pill back to transparent ONLY when hiding it
		d9->op(b, 0);
		d9->rect(b, pr.x - 2, pr.y - 2, pr.w + 6, pr.h + 6,
			int 16r00000000);
	}
}

# The map in its well.  No map holds a maze: only the way the party faces.
drawMap(b: ref d9->Batch, l: ref Layout, w: ref Explore->Walk)
{
	inits();
	if(!exploremod->ismaze(w.f)){
		view->automap(b, l.minimap.x, l.minimap.y, l.minimap.w, l.minimap.h, w);
		return;
	}
	s := "NO MAP";
	d9->text(b, l.minimap.x + (l.minimap.w - 6 * len s) / 2, l.minimap.y + l.minimap.h / 2 - 4,
		1, DIM, s);
}

# A floor's name, with the level the party is on when it has more than one.
wherename(w: ref Explore->Walk): string
{
	where := w.f.name;
	if(len w.f.levels > 1 && where != "" && where[len where - 1] == ')')
		where = where[0:len where - 1] + " L" + string exploremod->level(w.f, w.x, w.y) + ")";
	return where;
}

# Repaint only the minimap well.  A step changes the player dot and the
# facing label and nothing else, so the rest of the HUD can stay on screen.
# A ladder changes the level as well, which the header names.
drawExploreMap(b: ref d9->Batch, l: ref Layout, w: ref Explore->Walk)
{
	inits();
	if(b == nil || l == nil || w == nil || w.f == nil)
		return;
	if(exploremod->level(w.f, w.x, w.y) != prevLevel){
		prevLevel = exploremod->level(w.f, w.x, w.y);
		drawHeader(b, l.w, l.header.h, wherename(w));
	}
	drawContextHint(b, l, w);
	if(w.f.id == prevMapFloor && w.x == prevMapX && w.y == prevMapY &&
		w.rows != nil && len w.rows > 0){
		# Pure turn in place: repaint only the party's mark + compass letter
		# instead of all 225-576 minimap tiles.
		if(!exploremod->ismaze(w.f))
			view->automapturn(b, l.minimap.x, l.minimap.y, l.minimap.w, l.minimap.h, w);
		d9->rect(b, l.minimap.x + l.minimap.w - 20, l.minimap.y + 1,
			19, 16, PANEL);
		d9->text(b, l.minimap.x + l.minimap.w - 18, l.minimap.y + 2,
			2, GOLD, facingname(w.facing));
		return;
	}
	prevMapFloor = w.f.id;
	prevMapX = w.x;
	prevMapY = w.y;
	d9->rect(b, l.minimap.x - 1, l.minimap.y - 1, l.minimap.w + 2,
		l.minimap.h + 2, PANEL);
	drawMap(b, l, w);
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
	# Reset cached status state on full redraw so status panel always renders
	prevPrompt = "~";
	prevBanner = "~";
	prevNotice = "~";
	prevVerb = "~";
	prevMapFloor = "";
	prevMapX = -1;
	prevMapY = -1;
	prevLevel = exploremod->level(w.f, w.x, w.y);
	drawHeader(b, l.w, l.header.h, wherename(w));
	drawContextHint(b, l, w);

	if(!view3d)
		view->draw(b, l.view.x, l.view.y, l.view.w, l.view.h,
			w, cat, ms);
	d9->rect(b, l.view.x, l.view.y, l.view.w, 1, BORDER);
	d9->rect(b, l.view.x, l.view.y + l.view.h - 1, l.view.w, 1, BORDER);
	d9->rect(b, l.view.x, l.view.y, 1, l.view.h, BORDER);
	d9->rect(b, l.view.x + l.view.w - 1, l.view.y, 1, l.view.h, BORDER);

	drawPanel(b, l.panel);
	drawMap(b, l, w);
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
	drawExploreStatus(b, l, w, "", view3d);
	drawButton(b, l.party, "PARTY", fitscale("PARTY", l.party.w - 4));
	drawButton(b, l.bag, "BAG", fitscale("BAG", l.bag.w - 4));
	drawButton(b, l.log, "LOG", fitscale("LOG", l.log.w - 4));
	drawButton(b, l.recall, "RECALL", fitscale("RECALL", l.recall.w - 4));
	drawButton(b, l.menu, "MENU", fitscale("MENU", l.menu.w - 4));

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
			icons->portrait(b, l.panel.x + 10, y + 3, 32, m.calling);
			tx := l.panel.x + 48;
			d9->text(b, tx, y + 1, 2, FG, m.name);
			nw := d9->textwidth(m.name, 2);
			ccol := classColor(m.calling);
			ctag := classShort(m.calling);
			if(tx + nw + 8 + d9->textwidth(ctag, 1) < l.panel.x + l.panel.w - 34)
				d9->text(b, tx + nw + 8, y + 5, 1, ccol, ctag);
			lv := "L" + string m.level;
			lw := d9->textwidth(lv, 1);
			d9->text(b, l.panel.x + l.panel.w - 12 - lw, y + 4,
				1, DIM, lv);
			bw := (l.panel.w - 60) / 3;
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

classColor(calling: string): int
{
	case calling {
	"Warden" or "warden" =>		return int 16r8AA2BAFF;
	"Wayfarer" or "wayfarer" =>	return int 16r4CC078FF;
	"Arcwright" or "arcwright" => return int 16rF27030FF;
	"Cantor" or "cantor" =>	return int 16rB072F0FF;
	"Mender" or "mender" =>		return int 16r34C98EFF;
	}
	return ACCENT;
}

classShort(calling: string): string
{
	case calling {
	"Warden" or "warden" =>		return "WARDEN";
	"Wayfarer" or "wayfarer" =>	return "SCOUT";
	"Arcwright" or "arcwright" => return "ARC";
	"Cantor" or "cantor" =>	return "CHANT";
	"Mender" or "mender" =>		return "MENDER";
	}
	return "";
}

px(b: ref d9->Batch, ox, oy, s, x, y, w, h, col: int)
{
	d9->rect(b, ox + x*s, oy + y*s, w*s, h*s, col);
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
	inits();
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
	# Center D-pad Interact button: opens chest / enters door / descends
	# when facing one, or inspects otherwise.
	if(inrect(centerRect(l), ev.x, ev.y)){
		(verb, nil, nil) := contextInfo(w);
		if(verb == "TALK")
			return action(A_INSPECT);
		if(verb != "")
			return action(A_FORWARD);
		return action(A_INSPECT);
	}
	# Viewport bottom-center callout pill: clicking it triggers the action.
	if(inrect(calloutRect(l), ev.x, ev.y)){
		(verb, nil, nil) := contextInfo(w);
		if(verb == "TALK")
			return action(A_INSPECT);
		if(verb != "")
			return action(A_FORWARD);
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
	if(inrect(l.minimap, ev.x, ev.y) && ev.kind == Input->TAP && !exploremod->ismaze(w.f)){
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

# The message window: a deep blue pane edged in white.
MSGBG:	con int 16r0E1A4AFF;
MSGEDGE:	con int 16rE8ECF8FF;
MSGSCALE:	con 2;
MSGLINE:	con 18;

messageLines(s: string, w: int): list of string
{
	out: list of string;
	maxc := w / (6 * MSGSCALE);
	if(maxc < 4)
		maxc = 4;
	i := 0;
	n := len s;
	while(i < n){
		while(i < n && s[i] == ' ')
			i++;
		if(i >= n)
			break;
		end := i + maxc;
		if(end >= n)
			end = n;
		else{
			sp := end;
			while(sp > i && s[sp] != ' ')
				sp--;
			if(sp > i)
				end = sp;
		}
		out = s[i:end] :: out;
		i = end;
	}
	rev: list of string;
	for(; out != nil; out = tl out)
		rev = hd out :: rev;
	return rev;
}

drawMessage(b: ref d9->Batch, l: ref Layout, s: string, more: int)
{
	inits();
	if(b == nil || l == nil || s == "")
		return;
	v := l.view;
	m := 14;
	x := v.x + m;
	w := v.w - 2 * m;
	if(w < 60)
		return;
	tw := w - 32;
	lines := messageLines(s, tw);
	nl := 0;
	for(ll := lines; ll != nil; ll = tl ll)
		nl++;
	maxl := (v.h - 2 * m - 28) / MSGLINE;
	if(maxl < 1)
		maxl = 1;
	if(nl > maxl)
		nl = maxl;
	h := nl * MSGLINE + 30;
	y := v.y + v.h - m - h;
	d9->rect(b, x + 3, y + 3, w, h, SHADOW);
	d9->rect(b, x, y, w, h, MSGEDGE);
	d9->rect(b, x + 2, y + 2, w - 4, h - 4, MSGBG);
	d9->rect(b, x + 4, y + 4, w - 8, 1, MSGEDGE);
	d9->rect(b, x + 4, y + h - 5, w - 8, 1, MSGEDGE);
	d9->rect(b, x + 4, y + 4, 1, h - 8, MSGEDGE);
	d9->rect(b, x + w - 5, y + 4, 1, h - 8, MSGEDGE);
	ty := y + 15;
	k := 0;
	for(ll = lines; ll != nil && k < nl; ll = tl ll){
		d9->text(b, x + 16, ty + k * MSGLINE, MSGSCALE, FG, hd ll);
		k++;
	}
	if(more < 0)
		return;		# a question: its answers are below
	# The mark at the foot: more to read, or a tap to close.
	col := MSGEDGE;
	if(more)
		col = GOLD;
	drawArrow(b, x + w - 18, y + h - 14, 6, DOWN, col);
}
