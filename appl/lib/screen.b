implement Screen;

include "draw9.m";

include "flow.m";

include "screen.m";

d9: Draw9;
rulesmod: Rules;
datamod: Data;
flowmod: Flow;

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
		d9 = load Draw9 d9->PATH;
	if(rulesmod == nil)
		rulesmod = load Rules Rules->PATH;
	if(datamod == nil)
		datamod = load Data Data->PATH;
	if(flowmod == nil)
		flowmod = load Flow Flow->PATH;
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
	d9->text(b, 16, hh - 24, 2, GOLD, title);
}

bagLayout(w, h, items: int): ref BagLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	if(items < 1) items = 1;
	if(items > 16) items = 16;
	hh := clamp(h/14, 28, 44);
	g := 10;
	header := rect(0, 0, w, hh);
	body := rect(g, hh + 10, w - 2*g, h - hh - 20);
	lw := body.w * 3 / 5;
	if(lw < 180) lw = body.w;
	entries := rect(body.x, body.y, lw, body.h);
	detail := rect(body.x + lw + 10, body.y, body.w - lw - 10, body.h);
	rows := array[items] of Rect;
	rw := entries.w;
	rh := clamp(entries.h / items, 22, 38);
	for(i := 0; i < items; i++)
		rows[i] = rect(entries.x, entries.y + i*rh, rw, rh - 2);
	equip := array[3] of Rect;
	ey := detail.y + detail.h - 3*34 - 8;
	for(i = 0; i < 3; i++)
		equip[i] = rect(detail.x + 8, ey + i*34, detail.w - 16, 28);
	use := rect(detail.x + 8, detail.y + 76, 80, 28);
	return ref BagLayout(w, h, header, body, entries, detail, rows, equip, use);
}

itemname(cat: ref Data->Catalog, id: string): string
{
	if(id == "")
		return "";
	it := datamod->finditem(cat, id);
	if(it == nil)
		return id;
	return it.name;
}

drawBag(b: ref d9->Batch, l: ref BagLayout, bag: list of (string, int),
	cat: ref Data->Catalog, party: array of ref PartyMember,
	selected, member: int)
{
	inits();
	if(b == nil || l == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, "BAG");
	d9->rect(b, l.entries.x, l.entries.y, l.entries.w, l.entries.h, CARD);
	d9->rect(b, l.detail.x, l.detail.y, l.detail.w, l.detail.h, CARD);

	selitem := "";
	i := 0;
	for(bl := bag; bl != nil && i < len l.rows; bl = tl bl){
		(id, n) := hd bl;
		it := datamod->finditem(cat, id);
		name := id;
		if(it != nil)
			name = it.name;
		if(i == selected){
			d9->rect(b, l.rows[i].x, l.rows[i].y, l.rows[i].w,
				l.rows[i].h, CARD2);
			d9->rect(b, l.rows[i].x, l.rows[i].y, 3,
				l.rows[i].h, ACCENT);
			selitem = id;
		}else
			d9->rect(b, l.rows[i].x, l.rows[i].y, l.rows[i].w,
				l.rows[i].h, CARD);
		icol := FG;
		if(it != nil)
			icol = raritycolor(it.rarity);
		if(it != nil)
			drawItemIcon(b, l.rows[i].x + 4,
				l.rows[i].y + (l.rows[i].h - 14)/2, 14, it);
		d9->text(b, l.rows[i].x + 24,
			l.rows[i].y + (l.rows[i].h - 14)/2, 2, icol, name);
		qty := "x" + string n;
		qw := d9->textwidth(qty, 1);
		d9->text(b, l.rows[i].x + l.rows[i].w - 8 - qw,
			l.rows[i].y + (l.rows[i].h - 7)/2, 1, FG, qty);
		i++;
	}

	if(selitem != ""){
		it := datamod->finditem(cat, selitem);
		if(it != nil){
			drawItemIcon(b, l.detail.x + 8, l.detail.y + 8, 32, it);
			d9->text(b, l.detail.x + 50, l.detail.y + 8, 2,
				raritycolor(it.rarity), it.name);
			d9->text(b, l.detail.x + 50, l.detail.y + 32, 1, DIM,
				"SLOT " + it.slot + "   USE " + it.use);
			d9->text(b, l.detail.x + 8, l.detail.y + 54, 1, FG, it.text);
		}
	}
	if(party != nil && member >= 0 && member < len party &&
		party[member] != nil && party[member].c != nil){
		c := party[member].c;
		labels := array[3] of string;
		labels[0] = "WEAPON " + itemname(cat, c.weapon);
		labels[1] = "ARMOR " + itemname(cat, c.armor);
		labels[2] = "CHARM " + itemname(cat, c.charm);
		for(i = 0; i < 3; i++){
			d9->rect(b, l.equip[i].x, l.equip[i].y, l.equip[i].w,
				l.equip[i].h, CARD);
			d9->rect(b, l.equip[i].x, l.equip[i].y,
				l.equip[i].w, 1, BORDER);
			d9->text(b, l.equip[i].x + 8,
				l.equip[i].y + (l.equip[i].h - 7)/2, 1, FG,
				labels[i]);
		}
	}
	drawButtonHot(b, l.use, "USE");
}

tapBag(l: ref BagLayout, items, selected, x, y: int): ref BagAction
{
	if(l == nil)
		return nil;
	if(inrect(l.use, x, y))
		return ref BagAction(B_USE, selected);
	for(i := 0; i < len l.equip; i++)
		if(inrect(l.equip[i], x, y))
			return ref BagAction(B_EQUIP, selected);
	n := items;
	if(n > len l.rows)
		n = len l.rows;
	for(i = 0; i < n; i++)
		if(inrect(l.rows[i], x, y))
			return ref BagAction(B_SELECT, i);
	return nil;
}

logLayout(w, h, lines: int): ref LogLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	if(lines < 1) lines = 1;
	if(lines > 14) lines = 14;
	hh := clamp(h/14, 28, 44);
	body := rect(10, hh + 10, w - 20, h - hh - 20);
	rows := array[lines] of Rect;
	rh := clamp(body.h / lines, 18, 34);
	for(i := 0; i < lines; i++)
		rows[i] = rect(body.x, body.y + i*rh, body.w, rh - 2);
	return ref LogLayout(w, h, rect(0, 0, w, hh), body, rows);
}

drawLog(b: ref d9->Batch, l: ref LogLayout, lines: list of string, selected: int)
{
	inits();
	if(b == nil || l == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, "LOG");
	d9->rect(b, l.body.x, l.body.y, l.body.w, l.body.h, CARD);
	i := 0;
	maxc := (l.body.w - 24) / 6;
	for(; lines != nil && i < len l.rows; lines = tl lines){
		col := FG;
		if(i == selected)
			col = ACCENT;
		txt := hd lines;
		if(len txt > maxc)
			txt = txt[0:maxc - 3] + "...";
		d9->text(b, l.rows[i].x + 12, l.rows[i].y + 5, 1, col,
			txt);
		i++;
	}
}

tapLog(l: ref LogLayout, x, y: int): int
{
	if(l == nil)
		return -1;
	for(i := 0; i < len l.rows; i++)
		if(inrect(l.rows[i], x, y))
			return i;
	return -1;
}

partyLayout(w, h, members: int): ref PartyLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	if(members < 1) members = 1;
	if(members > 4) members = 4;
	hh := clamp(h/14, 28, 44);
	g := 10;
	th := 36;
	tabs := rect(g, hh + 8, w - 2*g, th);
	tab := array[members] of Rect;
	tw := (tabs.w - (members-1)*6) / members;
	for(i := 0; i < members; i++)
		tab[i] = rect(tabs.x + i*(tw+6), tabs.y, tw, th);
	body := rect(g, tabs.y + th + 10, w - 2*g, h - (tabs.y + th + 10) - g);
	sw := body.w * 3 / 5;
	if(sw < 180)
		sw = body.w;
	stats := array[5] of Rect;
	for(i = 0; i < 5; i++)
		stats[i] = rect(body.x, body.y + 64 + i*30, sw, 28);
	bh := 20;
	hpbar := rect(body.x, body.y + body.h - 74, sw, bh);
	mpbar := rect(body.x, body.y + body.h - 50, sw, bh);
	ppbar := rect(body.x, body.y + body.h - 26, sw, bh);
	abilities := rect(body.x + sw + 10, body.y, body.w - sw - 10, body.h);
	return ref PartyLayout(w, h, rect(0, 0, w, hh), body, tabs, tab,
		stats, hpbar, mpbar, ppbar, abilities);
}

drawBar(b: ref d9->Batch, r: Rect, cur, max: int, col: int, label: string)
{
	d9->rect(b, r.x, r.y, r.w, r.h, DIM);
	fill := 0;
	if(max > 0)
		fill = (r.w * clamp(cur, 0, max)) / max;
	if(fill > 0)
		d9->rect(b, r.x, r.y, fill, r.h, col);
	d9->text(b, r.x + 4, r.y - 15, 1, FG, label);
}

drawParty(b: ref d9->Batch, l: ref PartyLayout,
	party: array of ref PartyMember, selected: int, cat: ref Data->Catalog)
{
	inits();
	if(b == nil || l == nil || party == nil || selected < 0 ||
		selected >= len party || party[selected] == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, "PARTY");

	for(i := 0; i < len l.tab && i < len party; i++){
		if(i == selected){
			d9->rect(b, l.tab[i].x, l.tab[i].y, l.tab[i].w,
				l.tab[i].h, CARD2);
			d9->rect(b, l.tab[i].x, l.tab[i].y, l.tab[i].w,
				2, ACCENT);
		}else
			d9->rect(b, l.tab[i].x, l.tab[i].y, l.tab[i].w,
				l.tab[i].h, CARD);
		if(party[i] != nil && party[i].c != nil){
			tcol := FG;
			if(i == selected)
				tcol = GOLD;
			d9->text(b, l.tab[i].x + 8, l.tab[i].y + 10, 2,
				tcol, party[i].c.name);
		}
	}

	m := party[selected];
	c := m.c;
	if(c == nil)
		return;
	drawPanel(b, l.body);
	d9->rect(b, l.abilities.x - 8, l.body.y + 8, 1,
		l.body.h - 16, BORDER);
	d9->text(b, l.body.x + 16, l.body.y + 10, 2, GOLD, c.name);
	d9->text(b, l.body.x + 16, l.body.y + 34, 2, DIM,
		c.calling + "  LEVEL " + string c.level);

	labels := array[5] of string;
	labels[0] = "PHY";
	labels[1] = "AGI";
	labels[2] = "WIL";
	labels[3] = "CHA";
	labels[4] = "INT";
	for(i = 0; i < 5; i++){
		d9->text(b, l.stats[i].x + 16, l.stats[i].y + 6, 2, FG,
			labels[i] + " " + string rulesmod->getstat(c.stats, i) +
			"  (" + string rulesmod->effective_stat(c, i) + ")");
	}

	d9->text(b, l.body.x + 16, l.body.y + 224, 2, FG,
		"SPD " + string rulesmod->speed(effstats(c)) +
		"   GUILE " + string rulesmod->guile(effstats(c)));
	d9->text(b, l.body.x + 16, l.body.y + 252, 2, FG,
		"WEAPON  " + itemname(cat, c.weapon));
	d9->text(b, l.body.x + 16, l.body.y + 276, 2, FG,
		"ARMOR   " + itemname(cat, c.armor));
	d9->text(b, l.body.x + 16, l.body.y + 300, 2, FG,
		"CHARM   " + itemname(cat, c.charm));

	drawBar(b, l.hpbar, c.hp, rulesmod->charmaxhp(c), HPCOL,
		"HP " + string c.hp + "/" + string rulesmod->charmaxhp(c));
	drawBar(b, l.mpbar, c.magic, rulesmod->charmaxmagic(c), MPCOL,
		"MP " + string c.magic + "/" + string rulesmod->charmaxmagic(c));
	drawBar(b, l.ppbar, c.psycho, rulesmod->charmaxpsycho(c), PPCOL,
		"PP " + string c.psycho + "/" + string rulesmod->charmaxpsycho(c));

	d9->text(b, l.abilities.x, l.abilities.y + 8, 2, GOLD, "ABILITIES");
	y := l.abilities.y + 32;
	for(al := cat.abilities; al != nil &&
		y < l.abilities.y + l.abilities.h - 10; al = tl al){
		ab := hd al;
		if(ab.requires == nil && c.innate != ab.id)
			continue;
		s := ab.name + "  " + ab.class + " " + string ab.cost;
		col := FG;
		locked := !rulesmod->canuse(c, ab);
		if(ab.owner != "" && ab.owner != c.calling){
			s += "  (" + ab.owner + " only)";
			locked = 1;
		}
		if(locked){
			if(!rulesmod->canuse(c, ab))
				s += "  needs " + reqtext(ab);
			col = DIM;
		}
		d9->text(b, l.abilities.x, y, 1, col, s);
		y += 18;
	}
}

reqtext(a: ref Rules->Ability): string
{
	out := "";
	for(rl := a.requires; rl != nil; rl = tl rl){
		(s, v) := hd rl;
		if(out != "")
			out += " ";
		out += s + " " + string v;
	}
	return out;
}

tapParty(l: ref PartyLayout, x, y: int): int
{
	if(l == nil)
		return -1;
	for(i := 0; i < len l.tab; i++)
		if(inrect(l.tab[i], x, y))
			return i;
	return -1;
}

createLayout(w, h, rows: int): ref CreateLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	if(rows < 1) rows = 1;
	if(rows > 4) rows = 4;
	hh := clamp(h/14, 28, 44);
	header := rect(0, 0, w, hh);
	bot := 64;
	body := rect(10, hh+10, w-20, h-(hh+10)-bot);
	rh := body.h / rows;
	rs := array[rows] of Rect;
	cr := array[rows] of Rect;
	nr := array[rows] of Rect;
	for(i := 0; i < rows; i++){
		rs[i] = rect(body.x, body.y+i*rh, body.w, rh-6);
		half := rs[i].w/2;
		cr[i] = rect(rs[i].x+6, rs[i].y+6, half-12, rs[i].h-12);
		nr[i] = rect(rs[i].x+half+6, rs[i].y+6, half-12, rs[i].h-12);
	}
	sy := h-bot+8;
	size := rect(10, sy, w/3, 44);
	start := rect(w-10-w/3, sy, w/3, 44);
	return ref CreateLayout(w, h, header, rs, cr, nr, size, start);
}

drawButton(b: ref d9->Batch, r: Rect, label: string)
{
	if(b == nil)
		return;
	d9->rect(b, r.x, r.y, r.w, r.h, CARD);
	d9->rect(b, r.x, r.y, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + 1, r.y + 1, r.w - 2, 1, CARD2);
	tw := d9->textwidth(label, 2);
	d9->text(b, r.x+(r.w-tw)/2, r.y+(r.h-14)/2, 2, FG, label);
}

drawButtonHot(b: ref d9->Batch, r: Rect, label: string)
{
	if(b == nil)
		return;
	d9->rect(b, r.x, r.y, r.w, r.h, CARD2);
	d9->rect(b, r.x, r.y, r.w, 1, ACCENT);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, ACCENT);
	d9->rect(b, r.x, r.y, 1, r.h, ACCENT);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, ACCENT);
	tw := d9->textwidth(label, 2);
	d9->text(b, r.x+(r.w-tw)/2, r.y+(r.h-14)/2, 2, GOLD, label);
}

drawCreate(b: ref d9->Batch, l: ref CreateLayout, cat: ref Data->Catalog,
	picks, pnames: array of int, rows: int)
{
	inits();
	if(b == nil || l == nil || cat == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, "NEW PARTY");
	for(i := 0; i < rows && i < len l.rows; i++){
		r := l.rows[i];
		d9->rect(b, r.x, r.y, r.w, r.h, CARD);
		c: ref Data->Calling;
		if(picks != nil && i < len picks)
			c = datamod->callingat(cat, picks[i]);
		nm := "";
		if(pnames != nil && i < len pnames)
			nm = datamod->nameat(cat, pnames[i]);
		if(c != nil){
			d9->rect(b, l.callrect[i].x, l.callrect[i].y,
				l.callrect[i].w, l.callrect[i].h, CARD2);
			d9->rect(b, l.callrect[i].x, l.callrect[i].y,
				l.callrect[i].w, 1, BORDER);
			d9->text(b, l.callrect[i].x+10,
				l.callrect[i].y+10, 2, GOLD, c.name);
			d9->text(b, l.callrect[i].x+10,
				l.callrect[i].y+34, 2, FG,
				"PHY "+string c.stats.physical+
				"  AGI "+string c.stats.agility+
				"  WIL "+string c.stats.willpower);
			d9->text(b, l.callrect[i].x+10,
				l.callrect[i].y+54, 2, FG,
				"CHA "+string c.stats.charisma+
				"  INT "+string c.stats.intelligence);
			if(l.callrect[i].h >= 80)
				d9->text(b, l.callrect[i].x+10,
					l.callrect[i].y+78, 1, DIM,
					"ABILITY  "+c.ability+
					"     KIT  "+callingkit(c));
		}
		d9->rect(b, l.namerect[i].x, l.namerect[i].y,
			l.namerect[i].w, l.namerect[i].h, CARD);
		d9->rect(b, l.namerect[i].x, l.namerect[i].y,
			l.namerect[i].w, 1, BORDER);
		d9->text(b, l.namerect[i].x+10,
			l.namerect[i].y+8, 1, DIM, "NAME");
		d9->text(b, l.namerect[i].x+10,
			l.namerect[i].y+22, 2, GOLD, nm);
		d9->text(b, l.namerect[i].x+10,
			l.namerect[i].y+48, 1, DIM, "TAP TO CYCLE");
	}
	drawButton(b, l.size, "PARTY "+string rows);
	drawButtonHot(b, l.start, "BEGIN");
}

tapCreate(l: ref CreateLayout, x, y: int): ref CreateAction
{
	if(l == nil)
		return nil;
	if(inrect(l.start, x, y))
		return ref CreateAction(C_START, 0);
	if(inrect(l.size, x, y))
		return ref CreateAction(C_SIZE, 0);
	for(i := 0; i < len l.rows; i++){
		if(inrect(l.callrect[i], x, y))
			return ref CreateAction(C_CALLING, i);
		if(inrect(l.namerect[i], x, y))
			return ref CreateAction(C_NAME, i);
	}
	return nil;
}

confirmLayout(w, h: int): ref ConfirmLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	hh := clamp(h/14, 28, 44);
	header := rect(0, 0, w, hh);
	bw := w*2/3;
	if(bw < 220)
		bw = w-20;
	if(bw < 1)
		bw = 1;
	bh := clamp(h/3, 120, 220);
	bx := (w-bw)/2;
	by := (h-bh)/2;
	body := rect(bx, by, bw, bh);
	g := 10;
	bwid := (bw - 3*g)/2;
	if(bwid < 1)
		bwid = 1;
	yes := rect(bx+g, by+bh-54, bwid, 40);
	no := rect(yes.x+bwid+g, yes.y, bwid, 40);
	return ref ConfirmLayout(w, h, header, body, yes, no);
}

drawConfirm(b: ref d9->Batch, l: ref ConfirmLayout, prompt: string)
{
	inits();
	if(b == nil || l == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, "CONFIRM");
	drawPanel(b, l.body);
	d9->text(b, l.body.x+16, l.body.y+20, 2, FG, prompt);
	drawButton(b, l.yes, "YES");
	drawButton(b, l.no, "NO");
}

tapConfirm(l: ref ConfirmLayout, x, y: int): int
{
	if(l == nil)
		return -1;
	if(inrect(l.yes, x, y))
		return 1;
	if(inrect(l.no, x, y))
		return 0;
	return -1;
}

levelLayout(w, h: int): ref LevelLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	hh := clamp(h/14, 28, 44);
	g := 10;
	header := rect(0, 0, w, hh);
	body := rect(g, hh + 8, w - 2*g, h - hh - 16);
	rows := array[5] of Rect;
	plus := array[5] of Rect;
	minus := array[5] of Rect;
	rh := 42;
	y := body.y + 54;
	bw := 34;
	for(i := 0; i < 5; i++){
		rows[i] = rect(body.x, y + i*rh, body.w, rh - 4);
		plus[i] = rect(body.x + body.w - bw - 6, rows[i].y + 2,
			bw, rh - 8);
		minus[i] = rect(plus[i].x - bw - 6, rows[i].y + 2,
			bw, rh - 8);
	}
	done := rect(body.x + body.w/2 - 60,
		body.y + body.h - 44, 120, 36);
	return ref LevelLayout(w, h, header, body, rows, plus, minus,
		done);
}

drawLevel(b: ref d9->Batch, l: ref LevelLayout, c: ref Rules->Character)
{
	inits();
	if(b == nil || l == nil || c == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, "LEVEL UP");
	d9->text(b, l.body.x + 6, l.body.y + 6, 2, FG, c.name);
	d9->text(b, l.body.x + 6, l.body.y + 30, 2, DIM,
		c.calling + "  LEVEL " + string c.level +
		"   POINTS " + string c.points);
	labels := array[5] of string;
	labels[0] = "PHY";
	labels[1] = "AGI";
	labels[2] = "WIL";
	labels[3] = "CHA";
	labels[4] = "INT";
	for(i := 0; i < 5; i++){
		d9->rect(b, l.rows[i].x, l.rows[i].y, l.rows[i].w,
			l.rows[i].h, CARD);
		d9->text(b, l.rows[i].x + 8, l.rows[i].y + 10, 2, FG,
			labels[i] + " " + string rulesmod->getstat(c.stats, i));
		drawButton(b, l.plus[i], "+");
	}
	drawButton(b, l.done, "DONE");
}

tapLevel(l: ref LevelLayout, x, y: int): ref LevelAction
{
	if(l == nil)
		return nil;
	if(inrect(l.done, x, y))
		return ref LevelAction(L_DONE, 0);
	for(i := 0; i < 5; i++){
		if(inrect(l.plus[i], x, y))
			return ref LevelAction(L_PLUS, i);
	}
	return nil;
}

raritycolor(r: string): int
{
	case r {
	"uncommon" =>	return int 16r60C060FF;
	"rare" =>	return int 16r5090E0FF;
	"epic" =>	return int 16rB070D0FF;
	"legendary" =>	return int 16rE09040FF;
	}
	return FG;
}

townLayout(w, h, items: int): ref TownLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	if(items < 1) items = 1;
	if(items > 16) items = 16;
	hh := clamp(h/14, 28, 44);
	g := 12;
	header := rect(0, 0, w, hh);
	artH := clamp(h*15/100, 76, 100);
	art := rect(g, hh + 8, w - 2*g, artH);
	body := rect(g, art.y + art.h + 10, w - 2*g,
		h - (art.y + art.h + 10) - 58);
	lw := body.w * 58 / 100;
	if(lw < 260)
		lw = body.w;
	stock := rect(body.x, body.y, lw, body.h);
	detail := rect(body.x + lw + 12, body.y, body.w - lw - 12,
		body.h);
	rows := array[items] of Rect;
	rh := stock.h / items;
	if(rh < 20)
		rh = 20;
	if(rh > 32)
		rh = 32;
	for(i := 0; i < items; i++)
		rows[i] = rect(stock.x, stock.y + i*rh, stock.w, rh - 2);
	by := h - 50;
	bw := (w - 2*g - 4*8) / 5;
	if(bw < 12)
		bw = 12;
	buy := rect(g, by, bw, 42);
	sell := rect(buy.x + bw + 8, by, bw, 42);
	rest := rect(sell.x + bw + 8, by, bw, 42);
	launch := rect(rest.x + bw + 8, by, bw, 42);
	retire := rect(launch.x + bw + 8, by, bw, 42);
	return ref TownLayout(w, h, header, art, stock, detail, buy, sell,
		rest, launch, retire, rows);
}

pricedat(cat: ref Data->Catalog, n: int): ref Rules->Item
{
	if(cat == nil || n < 0)
		return nil;
	for(l := cat.items; l != nil; l = tl l)
		if((hd l).price > 0 && (hd l).generated == 0){
			if(n == 0)
				return hd l;
			n--;
		}
	return nil;
}

owned(bag: list of (string, int), id: string): int
{
	for(; bag != nil; bag = tl bag)
		if((hd bag).t0 == id)
			return (hd bag).t1;
	return 0;
}

drawItemIcon(b: ref d9->Batch, x, y, s: int, it: ref Rules->Item)
{
	if(it == nil)
		return;
	col := raritycolor(it.rarity);
	if(it.slot == "weapon"){
		d9->line(b, x + s/2, y + 2, x + s/2, y + s - 4, 2, col);
		d9->rect(b, x + s/4, y + s - 5, s/2, 2, FG);
		d9->rect(b, x + s/2 - 1, y + s - 3, 2, 3, FG);
	}else if(it.slot == "armor"){
		d9->rect(b, x + s/4, y + 3, s/2, s - 6, col);
		d9->rect(b, x + s/4 - 2, y + s/3, s/4, s/3, col);
		d9->rect(b, x + s - s/4, y + s/3, s/4, s/3, col);
	}else if(it.slot == "charm"){
		d9->rect(b, x + s/3, y + 3, s/3, s/2, col);
		d9->rect(b, x + s/4, y + s/2, s/2, s/3, col);
	}else{
		# Flask: neck, body and a bright liquid line.
		d9->rect(b, x + s/2 - 2, y + 2, 4, s/4, FG);
		d9->rect(b, x + s/4, y + s/3, s/2, s/2, col);
		d9->rect(b, x + s/4 + 1, y + s/2, s/2 - 2, s/3,
			int 16rF0C060FF);
		d9->rect(b, x + s/4 + 2, y + s/3 + 2, 2, 3, FG);
	}
}

drawTownArt(b: ref d9->Batch, r: Rect)
{
	if(b == nil)
		return;
	d9->rect(b, r.x, r.y, r.w, r.h, int 16r0B0E14FF);
	# Sky.
	for(si := 0; si < 6; si++)
		d9->rect(b, r.x, r.y + r.h*si/6, r.w, r.h/6 + 1,
			int 16r1A2A44FF + si*16r081018FF);
	# Distant roof line.
	y := r.y + r.h*58/100;
	for(ri := 0; ri < 10; ri++){
		x := r.x + r.w*ri/10;
		bh := r.h*20/100 + (ri*7 % 13);
		d9->rect(b, x, y - bh, r.w/10 - 2, bh,
			int 16r3A3440FF);
		d9->rect(b, x - 2, y - bh - 4, r.w/10 + 2, 4,
			int 16r6A3A30FF);
	}
	# Street.
	d9->rect(b, r.x, y, r.w, r.h - (y - r.y),
		int 16r2A2620FF);
	for(ci := 1; ci < 14; ci++)
		d9->rect(b, r.x + r.w*ci/14, r.y + r.h - 10, 1, 10,
			int 16r3E3A32FF);
	# Left shop.
	sx := r.x + 10;
	sw := r.w/2 - 20;
	sy := r.y + r.h*36/100;
	d9->rect(b, sx, sy, sw, r.y + r.h - sy,
		int 16r4A3826FF);
	d9->rect(b, sx - 3, sy - 5, sw + 6, 6, int 16r9A4030FF);
	d9->rect(b, sx, sy + 2, sw, 7, int 16r2A1A10FF);
	for(ai := 0; ai < 6; ai++)
		d9->rect(b, sx + ai*sw/6, sy + 2, sw/12, 7,
			int 16rE0C8A0FF);
	d9->rect(b, sx + sw/8, sy + 16, sw/5, r.h/3,
		int 16rE8C070FF);
	d9->rect(b, sx + sw/2, sy + 16, sw/5, r.h/3,
		int 16rE8C070FF);
	d9->rect(b, sx + sw/2 - 6, sy + r.h/3, 12, r.h/4,
		int 16r1A120CFF);
	d9->text(b, sx + 6, sy + 12, 1, int 16rF0D080FF, "SHOP");
	# Right inn.
	ix := r.x + r.w/2 + 10;
	iw := r.w/2 - 20;
	d9->rect(b, ix, sy, iw, r.y + r.h - sy,
		int 16r3A3A4AFF);
	d9->rect(b, ix - 3, sy - 5, iw + 6, 6, int 16r305080FF);
	d9->rect(b, ix + iw/8, sy + 16, iw/5, r.h/3,
		int 16r8AB0D0FF);
	d9->rect(b, ix + iw/2, sy + 16, iw/5, r.h/3,
		int 16r8AB0D0FF);
	d9->text(b, ix + 6, sy + 12, 1, int 16rF0D080FF, "INN");
	# Lantern and barrels.
	d9->line(b, r.x + r.w/2, r.y + r.h, r.x + r.w/2,
		sy - 2, 2, int 16r1A120CFF);
	d9->rect(b, r.x + r.w/2 - 4, sy - 10, 8, 9,
		int 16rF0C060FF);
	d9->rect(b, r.x + r.w/2 - 2, sy - 8, 4, 5,
		int 16rF8E090FF);
	d9->rect(b, r.x + r.w - 52, r.y + r.h - 22, 18, 20,
		int 16r4A3826FF);
	d9->rect(b, r.x + r.w - 52, r.y + r.h - 22, 18, 2,
		int 16r6A5038FF);
	d9->rect(b, r.x + r.w - 30, r.y + r.h - 16, 14, 14,
		int 16r3A2A18FF);
}


drawTown(b: ref d9->Batch, l: ref TownLayout, cat: ref Data->Catalog,
	bag: list of (string, int), gold, selected, complete: int, msg: string)
{
	inits();
	if(b == nil || l == nil || cat == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, "THRESHOLD  -  SUPPLY");
	goldtext := string gold + " GOLD";
	gw := d9->textwidth(goldtext, 1);
	d9->text(b, l.w - 16 - gw, (l.header.h - 7)/2, 1, GOLD, goldtext);
	drawTownArt(b, l.art);
	drawPanel(b, l.stock);
	drawPanel(b, l.detail);
	my := l.detail.y + l.detail.h - 26;
	if(complete){
		d9->text(b, l.detail.x + 12, my, 1, ACCENT,
			"EXPEDITION COMPLETE");
		my += 12;
	}
	if(msg != "")
		d9->text(b, l.detail.x + 12, my, 1, DIM, msg);
	for(i := 0; i < len l.rows; i++){
		it := pricedat(cat, i);
		if(it == nil)
			continue;
		if(i == selected){
			d9->rect(b, l.rows[i].x, l.rows[i].y, l.rows[i].w,
				l.rows[i].h, CARD2);
			d9->rect(b, l.rows[i].x, l.rows[i].y, 3,
				l.rows[i].h, ACCENT);
		}else{
			d9->rect(b, l.rows[i].x, l.rows[i].y, l.rows[i].w,
				l.rows[i].h, CARD);
		}
		is := 16;
		if(l.rows[i].h - 2 < is)
			is = l.rows[i].h - 2;
		if(is < 8)
			is = 8;
		iy := l.rows[i].y + (l.rows[i].h - is)/2;
		ty := l.rows[i].y + (l.rows[i].h - 14)/2;
		drawItemIcon(b, l.rows[i].x + 6, iy, is, it);
		d9->text(b, l.rows[i].x + 28, ty, 2,
			raritycolor(it.rarity), it.name);
		price := string it.price + "G";
		pw := d9->textwidth(price, 1);
		own := "x" + string owned(bag, it.id);
		ow := d9->textwidth(own, 1);
		d9->text(b, l.rows[i].x + l.rows[i].w - 8 - pw,
			l.rows[i].y + 4, 1, GOLD, price);
		d9->text(b, l.rows[i].x + l.rows[i].w - 8 - ow,
			l.rows[i].y + l.rows[i].h - 11, 1, DIM, own);
	}
	it := pricedat(cat, selected);
	if(it != nil){
		drawItemIcon(b, l.detail.x + 12, l.detail.y + 12, 40, it);
		d9->text(b, l.detail.x + 60, l.detail.y + 12, 2,
			raritycolor(it.rarity), it.name);
		d9->text(b, l.detail.x + 60, l.detail.y + 38, 1, DIM,
			"BUY " + string it.price + "G    SELL " +
			string max(1, it.price/2) + "G");
		d9->text(b, l.detail.x + 12, l.detail.y + 62, 1, FG,
			it.text);
		if(it.slot == "weapon")
			d9->text(b, l.detail.x + 12, l.detail.y + 82, 1, DIM,
				"WEAPON   POWER " + string it.power +
				"   SCALE " + string it.scale);
		else if(it.slot == "armor")
			d9->text(b, l.detail.x + 12, l.detail.y + 82, 1, DIM,
				"ARMOR   DEFENCE " + string it.defense);
		else if(it.slot == "charm")
			d9->text(b, l.detail.x + 12, l.detail.y + 82, 1, DIM,
				"CHARM");
	}
	drawButtonHot(b, l.buy, "BUY");
	drawButton(b, l.sell, "SELL");
	drawButton(b, l.rest, "REST");
	drawButton(b, l.launch, "SET OUT");
	drawButton(b, l.retire, "LEAVE");
}

tapTown(l: ref TownLayout, items, x, y: int): ref TownAction
{
	if(l == nil)
		return nil;
	if(inrect(l.buy, x, y))
		return ref TownAction(T_BUY, 0);
	if(inrect(l.sell, x, y))
		return ref TownAction(T_SELL, 0);
	if(inrect(l.rest, x, y))
		return ref TownAction(T_REST, 0);
	if(inrect(l.launch, x, y))
		return ref TownAction(T_SETOUT, 0);
	if(inrect(l.retire, x, y))
		return ref TownAction(T_LEAVE, 0);
	n := items;
	if(n > len l.rows)
		n = len l.rows;
	for(i := 0; i < n; i++)
		if(inrect(l.rows[i], x, y))
			return ref TownAction(T_SELECT, i);
	return nil;
}

endLayout(w, h, lines: int): ref EndLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	if(lines < 1) lines = 1;
	if(lines > 8) lines = 8;
	hh := clamp(h/14, 28, 44);
	header := rect(0, 0, w, hh);
	title := rect(w/8, h/5, w*3/4, clamp(h/8, 30, 56));
	body := rect(w/8, title.y + title.h + 16, w*3/4,
		clamp(lines*26 + 16, 60, h/2));
	rows := array[lines] of Rect;
	for(i := 0; i < lines; i++)
		rows[i] = rect(body.x + 8, body.y + 8 + i*26,
			body.w - 16, 24);
	prompt := rect(w/3, h - 80, w/3, 44);
	return ref EndLayout(w, h, header, title, body, prompt, rows);
}

drawEnd(b: ref Draw9->Batch, l: ref EndLayout, title: string,
	lines: list of string)
{
	inits();
	if(b == nil || l == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, "VAULTFALL");
	tw := d9->textwidth(title, 3);
	scale := 3;
	if(tw > l.title.w){
		tw = d9->textwidth(title, 2);
		scale = 2;
	}
	if(tw > l.title.w){
		tw = d9->textwidth(title, 1);
		scale = 1;
	}
	d9->text(b, l.title.x + (l.title.w - tw)/2,
		l.title.y + (l.title.h - 7*scale)/2, scale, GOLD, title);
	drawPanel(b, l.body);
	i := 0;
	maxc := (l.body.w - 24) / 12;
	for(; lines != nil && i < len l.rows; lines = tl lines){
		txt := hd lines;
		if(len txt > maxc)
			txt = txt[0:maxc - 3] + "...";
		d9->text(b, l.rows[i].x + 8, l.rows[i].y + 4, 2, FG, txt);
		i++;
	}
	drawButton(b, l.prompt, "TITLE");
}

tapEnd(l: ref EndLayout, x, y: int): int
{
	if(l == nil)
		return 0;
	return inrect(l.prompt, x, y) || inrect(l.body, x, y);
}

callingkit(c: ref Data->Calling): string
{
	if(c == nil)
		return "";
	out := "";
	for(kl := c.kit; kl != nil; kl = tl kl){
		if(out != "")
			out += " ";
		out += hd kl;
	}
	return out;
}

battleLayout(w, h: int): ref BattleLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	hh := clamp(h/14, 28, 44);
	land := w >= h;
	ch := 64;
	if(!land)
		ch = 150;
	avail := h - hh - ch;
	if(avail < 80)
		avail = 80;
	enemy := rect(0, hh, w, avail*42/100);
	logr := rect(0, enemy.y + enemy.h, w, 26);
	party := rect(0, logr.y + logr.h, w, h - ch - (logr.y + logr.h));
	command := rect(0, h - ch, w, ch);
	cmds := array[6] of Rect;
	g := 6;
	if(land){
		bw := (w - 7*g) / 6;
		for(i := 0; i < 6; i++)
			cmds[i] = rect(g + i*(bw+g), command.y + 10, bw, ch - 20);
	}else{
		bw := (w - 3*g) / 2;
		bh := (ch - 4*g) / 3;
		for(i := 0; i < 6; i++){
			col := i % 2;
			row := i / 2;
			cmds[i] = rect(g + col*(bw+g), command.y + g + row*(bh+g),
				bw, bh);
		}
	}
	overlay := rect(party.x + 8, party.y + 8, party.w - 16, party.h - 16);
	lrows := array[8] of Rect;
	lh := (overlay.h - 28) / 8;
	if(lh < 12)
		lh = 12;
	for(i := 0; i < 8; i++)
		lrows[i] = rect(overlay.x, overlay.y + i*(lh+2), overlay.w, lh);
	return ref BattleLayout(w, h, rect(0, 0, w, hh), enemy, logr,
		party, command, cmds, overlay, lrows);
}

drawCommand(b: ref Draw9->Batch, r: Rect, label: string, selected: int)
{
	col := DIM;
	if(selected)
		col = ACCENT;
	d9->rect(b, r.x, r.y, r.w, r.h, col);
	tw := d9->textwidth(label, 1);
	d9->text(b, r.x + (r.w - tw)/2, r.y + (r.h - 7)/2, 1, FG, label);
}

drawBattle(b: ref Draw9->Batch, l: ref BattleLayout, st: ref Battle->State,
	selectedcmd: int)
{
	inits();
	if(b == nil || l == nil || st == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	d9->rect(b, 0, 0, l.w, l.header.h, ACCENT);
	d9->text(b, 10, 8, 2, FG, "BATTLE  round " + string st.round);

	# Enemies: name and HP bar.
	ey := l.enemy.y + 8;
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u == nil || u.side != 1 || u.c == nil)
			continue;
		c := u.c;
		d9->text(b, l.enemy.x + 10, ey, 1, FG, c.name);
		d9->rect(b, l.enemy.x + 10, ey + 12, l.enemy.w/2, 10, DIM);
		hp := c.hp;
		ml := rulesmod->charmaxhp(c);
		if(ml > 0 && hp > 0){
			fill := (l.enemy.w/2) * clamp(hp, 0, ml) / ml;
			d9->rect(b, l.enemy.x + 10, ey + 12, fill, 10, HPCOL);
		}
		ey += 34;
	}

	# Party rows: HP, magic and psycho pools.
	py := l.party.y + 4;
	for(i = 0; i < len st.units && py < l.party.y + l.party.h - 18; i++){
		u := st.units[i];
		if(u == nil || u.side != 0 || u.c == nil)
			continue;
		c := u.c;
		d9->text(b, l.party.x + 8, py, 1, FG, c.name);
		bw := l.party.w/3 - 16;
		if(bw < 30)
			bw = 30;
		drawBar(b, rect(l.party.x + 8, py + 12, bw, 8),
			c.hp, rulesmod->charmaxhp(c), HPCOL, "");
		drawBar(b, rect(l.party.x + 8 + bw + 8, py + 12, bw, 8),
			c.magic, rulesmod->charmaxmagic(c), MPCOL, "");
		drawBar(b, rect(l.party.x + 8 + 2*(bw + 8), py + 12, bw, 8),
			c.psycho, rulesmod->charmaxpsycho(c), PPCOL, "");
		py += 32;
	}

	# Latest log line, if any.
	if(st.log != nil && (hd st.log).text != "")
		d9->text(b, l.log.x + 8, l.log.y + 8, 1, FG, (hd st.log).text);

	labels := array[6] of string;
	labels[0] = "ATTACK";
	labels[1] = "MAGIC";
	labels[2] = "PSYCHO";
	labels[3] = "ITEM";
	labels[4] = "GUARD";
	labels[5] = "FLEE";
	for(i = 0; i < 6; i++)
		drawCommand(b, l.commands[i], labels[i], i == selectedcmd);
}

inrect(r: Rect, x, y: int): int
{
	return x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h;
}

unitrect(l: ref BattleLayout, st: ref Battle->State, idx: int): Rect
{
	ey := l.enemy.y + 8;
	py := l.party.y + 4;
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u == nil)
			continue;
		if(u.side == 1){
			if(i == idx)
				return rect(l.enemy.x + 8, ey - 4, l.enemy.w - 16, 30);
			ey += 34;
		}else{
			if(i == idx)
				return rect(l.party.x + 8, py - 4, l.party.w - 16, 30);
			py += 32;
		}
	}
	return rect(0, 0, 0, 0);
}

unitat(l: ref BattleLayout, st: ref Battle->State, x, y: int): int
{
	for(i := 0; i < len st.units; i++){
		r := unitrect(l, st, i);
		if(inrect(r, x, y))
			return i;
	}
	return -1;
}

drawFlow(b: ref d9->Batch, l: ref BattleLayout, f: ref Flow->State)
{
	inits();
	if(b == nil || l == nil || f == nil)
		return;
	mode := flowmod->modeof(f);
	if(mode != Flow->ABILITY && mode != Flow->ITEM)
		return;
	d9->rect(b, l.overlay.x, l.overlay.y, l.overlay.w, l.overlay.h, CARD);
	ids: list of string;
	if(mode == Flow->ABILITY)
		ids = flowmod->abilities(f);
	else
		ids = flowmod->items(f);
	i := 0;
	for(; ids != nil && i < len l.overlayrows; ids = tl ids){
		id := hd ids;
		label := id;
		if(mode == Flow->ABILITY){
			ab := datamod->findability(f.st.cat, id);
			if(ab != nil)
				label = ab.name + "  " + ab.class + " " + string ab.cost;
		}else{
			it := datamod->finditem(f.st.cat, id);
			if(it != nil)
				label = it.name;
		}
		drawCommand(b, l.overlayrows[i], label, 0);
		i++;
	}
}

taplist(l: ref BattleLayout, ids: list of string, x, y: int): string
{
	for(i := 0; ids != nil && i < len l.overlayrows; ids = tl ids){
		if(inrect(l.overlayrows[i], x, y))
			return hd ids;
		i++;
	}
	return "";
}

tapBattle(l: ref BattleLayout, f: ref Flow->State,
	x, y: int): list of ref Battle->Event
{
	evs: list of ref Battle->Event;
	inits();
	if(l == nil || f == nil || flowmod == nil)
		return evs;
	mode := flowmod->modeof(f);
	if(mode == Flow->COMMAND){
		for(i := 0; i < len l.commands && i < 6; i++)
			if(inrect(l.commands[i], x, y)){
				if(i == 0) return flowmod->command(f, Battle->ATTACK);
				if(i == 1) return flowmod->command(f, Battle->MAGIC);
				if(i == 2) return flowmod->command(f, Battle->PSYCHO);
				if(i == 3) return flowmod->command(f, Battle->ITEM);
				if(i == 4) return flowmod->command(f, Battle->GUARD);
				if(i == 5) return flowmod->command(f, Battle->FLEE);
			}
		return evs;
	}
	if(mode == Flow->ABILITY){
		id := taplist(l, flowmod->abilities(f), x, y);
		if(id != "")
			return flowmod->ability(f, id);
		return evs;
	}
	if(mode == Flow->ITEM){
		id := taplist(l, flowmod->items(f), x, y);
		if(id != "")
			return flowmod->item(f, id);
		return evs;
	}
	if(mode == Flow->TARGET){
		i := unitat(l, f.st, x, y);
		if(i >= 0)
			return flowmod->target(f, i);
	}
	return evs;
}

effstats(c: ref Rules->Character): Rules->Stats
{
	return Rules->Stats(rulesmod->effective_stat(c, Rules->PHY),
		rulesmod->effective_stat(c, Rules->AGI),
		rulesmod->effective_stat(c, Rules->WIL),
		rulesmod->effective_stat(c, Rules->CHA),
		rulesmod->effective_stat(c, Rules->INT));
}
