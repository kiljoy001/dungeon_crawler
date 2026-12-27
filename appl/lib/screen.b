implement Screen;

include "draw9.m";

include "flow.m";

include "screen.m";

d9: Draw9;
rulesmod: Rules;
datamod: Data;
flowmod: Flow;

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

drawCorners(b: ref d9->Batch, r: Rect, col: int)
{
	if(b == nil || r.w < 16 || r.h < 16)
		return;
	c := 6;
	d9->rect(b, r.x, r.y, c, 2, col);
	d9->rect(b, r.x, r.y, 2, c, col);
	d9->rect(b, r.x + r.w - c, r.y, c, 2, col);
	d9->rect(b, r.x + r.w - 2, r.y, 2, c, col);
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
	d9->rect(b, 0, hh - 2, w, 1, ACCENT);
	d9->rect(b, 0, hh - 1, w, 1, SHADOW);
	cy := hh / 2;
	d9->rect(b, 14, cy - 3, 6, 6, ACCENT);
	d9->rect(b, 16, cy - 1, 2, 2, GOLD);
	d9->text(b, 28, hh - 23, 2, SHADOW, title);
	d9->text(b, 27, hh - 24, 2, GOLD, title);
}

bagLayout(w, h, items, off: int): ref BagLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	if(items < 1) items = 1;
	if(items > 64) items = 64;
	hh := clamp(h/14, 28, 44);
	g := 10;
	header := rect(0, 0, w, hh);
	body := rect(g, hh + 10, w - 2*g, h - hh - 20);
	lw := body.w * 11 / 20;
	if(lw < 180) lw = body.w;
	vis := body.h / 30;
	if(vis < 3) vis = 3;
	if(vis > items) vis = items;
	if(off < 0) off = 0;
	if(off > items - vis) off = items - vis;
	ex := body.x;
	ew := lw;
	track := rect(0, 0, 0, 0);
	thumb := rect(0, 0, 0, 0);
	if(items > vis){
		# Scrollbar on the left edge of the list.
		track = rect(body.x, body.y, 14, body.h);
		ex = body.x + 20;
		ew = lw - 20;
		th := track.h * vis / items;
		if(th < 24) th = 24;
		if(th > track.h) th = track.h;
		ty := track.y + (track.h - th) * off / (items - vis);
		thumb = rect(track.x, ty, 14, th);
	}
	entries := rect(ex, body.y, ew, body.h);
	detail := rect(body.x + lw + 10, body.y, body.w - lw - 10, body.h);
	rows := array[vis] of Rect;
	rh := clamp(entries.h / vis, 22, 36);
	for(i := 0; i < vis; i++)
		rows[i] = rect(entries.x, entries.y + i*rh, entries.w, rh - 2);
	use := rect(detail.x + 8, detail.y + 68, 96, 30);
	equipbtn := rect(detail.x + 112, detail.y + 68, 108, 30);
	members := array[4] of Rect;
	my := detail.y + 118;
	mw := (detail.w - 34) / 4;
	if(mw < 32) mw = 32;
	for(i = 0; i < 4; i++)
		members[i] = rect(detail.x + 8 + i*(mw + 6), my, mw, 36);
	# Clean 2x4 Equipment Tile Grid in the lower detail panel
	# 0:weapon 1:armor 2:charm 3:helm 4:boots 5:gloves 6:ring 7:amulet
	equip := array[8] of Rect;
	dy := detail.y + 206;
	dh := detail.y + detail.h - dy - 8;
	sh := clamp((dh - 18) / 4, 34, 52);
	gap := 6;
	cw := (detail.w - 22) / 2;
	if(cw < 64) cw = 64;
	c0 := detail.x + 8;
	c1 := c0 + cw + 6;
	equip[0] = rect(c0, dy, cw, sh);			# WEAPON (row 0 left)
	equip[1] = rect(c1, dy, cw, sh);			# ARMOR  (row 0 right)
	equip[3] = rect(c0, dy + sh + gap, cw, sh);		# HELM   (row 1 left)
	equip[4] = rect(c1, dy + sh + gap, cw, sh);		# BOOTS  (row 1 right)
	equip[5] = rect(c0, dy + 2*(sh + gap), cw, sh);		# GLOVES (row 2 left)
	equip[2] = rect(c1, dy + 2*(sh + gap), cw, sh);		# CHARM  (row 2 right)
	equip[6] = rect(c0, dy + 3*(sh + gap), cw, sh);		# RING   (row 3 left)
	equip[7] = rect(c1, dy + 3*(sh + gap), cw, sh);		# AMULET (row 3 right)
	return ref BagLayout(w, h, header, body, entries, detail, rows,
		equip, use, equipbtn, members, off, vis, track, thumb);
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

classRole(calling: string): string
{
	case calling {
	"Warden" or "warden" =>		return "VANGUARD";
	"Wayfarer" or "wayfarer" =>	return "SCOUT";
	"Arcwright" or "arcwright" => return "PYROMANCER";
	"Cantor" or "cantor" =>	return "DREAD CANTOR";
	"Mender" or "mender" =>		return "HEALER";
	}
	return "ADVENTURER";
}

statDesc(i: int): string
{
	case i {
	0 =>	return "HP & melee damage";
	1 =>	return "Speed, dodge & crit";
	2 =>	return "Guard, wards & resist";
	3 =>	return "Psycho, heals & flee";
	4 =>	return "Magic pool & spells";
	}
	return "";
}

px(b: ref d9->Batch, ox, oy, s, x, y, w, h, col: int)
{
	d9->rect(b, ox + x*s, oy + y*s, w*s, h*s, col);
}

drawPortrait(b: ref d9->Batch, x, y, s: int, calling: string)
{
	sz := 16 * s;
	ac := classColor(calling);
	bg := int 16r141114FF;
	case calling {
	"Warden" or "warden" =>		bg = int 16r19202AFF;
	"Wayfarer" or "wayfarer" =>	bg = int 16r112218FF;
	"Arcwright" or "arcwright" => bg = int 16r28130CFF;
	"Cantor" or "cantor" =>	bg = int 16r1E122AFF;
	"Mender" or "mender" =>		bg = int 16r0C201AFF;
	}
	d9->rect(b, x + 2, y + 2, sz, sz, SHADOW);
	d9->rect(b, x, y, sz, sz, bg);
	case calling {
	"Warden" or "warden" =>
		px(b, x, y, s, 6, 1, 4, 2, int 16rC83832FF);
		px(b, x, y, s, 7, 0, 2, 1, int 16rE85848FF);
		px(b, x, y, s, 4, 3, 8, 6, int 16r707E8EFF);
		px(b, x, y, s, 5, 3, 2, 5, int 16rA8B8C8FF);
		px(b, x, y, s, 4, 5, 8, 2, int 16r141820FF);
		px(b, x, y, s, 7, 5, 2, 4, int 16r141820FF);
		px(b, x, y, s, 5, 5, 2, 1, int 16rF5C850FF);
		px(b, x, y, s, 9, 5, 2, 1, int 16rF5C850FF);
		px(b, x, y, s, 2, 9, 12, 6, int 16r485260FF);
		px(b, x, y, s, 2, 9, 3, 3, int 16r8A9AAAFF);
		px(b, x, y, s, 11, 9, 3, 3, int 16r8A9AAAFF);
		px(b, x, y, s, 3, 10, 10, 1, int 16rD49B4BFF);
		px(b, x, y, s, 11, 8, 4, 6, int 16r9AA8B8FF);
		px(b, x, y, s, 12, 9, 2, 4, int 16r384658FF);
		px(b, x, y, s, 12, 10, 2, 1, int 16rE8C060FF);
	"Wayfarer" or "wayfarer" =>
		px(b, x, y, s, 6, 1, 4, 2, int 16r225838FF);
		px(b, x, y, s, 4, 2, 8, 7, int 16r2C6E46FF);
		px(b, x, y, s, 5, 2, 2, 4, int 16r48A068FF);
		px(b, x, y, s, 5, 4, 6, 4, int 16r141816FF);
		px(b, x, y, s, 6, 5, 1, 1, int 16r88F098FF);
		px(b, x, y, s, 9, 5, 1, 1, int 16r88F098FF);
		px(b, x, y, s, 4, 8, 8, 2, int 16r8C5A34FF);
		px(b, x, y, s, 2, 10, 12, 5, int 16r224E34FF);
		px(b, x, y, s, 5, 10, 2, 5, int 16r6E4428FF);
		px(b, x, y, s, 10, 8, 2, 4, int 16rA67042FF);
		px(b, x, y, s, 13, 3, 1, 7, int 16rDCE6F0FF);
		px(b, x, y, s, 12, 9, 3, 1, int 16rE8C060FF);
		px(b, x, y, s, 13, 10, 1, 3, int 16r5C3820FF);
	"Arcwright" or "arcwright" =>
		px(b, x, y, s, 7, 0, 2, 2, int 16r5C1E18FF);
		px(b, x, y, s, 5, 2, 6, 2, int 16r7A261CFF);
		px(b, x, y, s, 4, 4, 8, 5, int 16r3A1816FF);
		px(b, x, y, s, 7, 3, 2, 2, int 16rFFAE30FF);
		px(b, x, y, s, 5, 5, 6, 3, int 16r1A0E0CFF);
		px(b, x, y, s, 6, 6, 1, 1, int 16rFF9020FF);
		px(b, x, y, s, 9, 6, 1, 1, int 16rFF9020FF);
		px(b, x, y, s, 2, 9, 12, 6, int 16r6E2018FF);
		px(b, x, y, s, 4, 9, 8, 1, int 16rF09030FF);
		px(b, x, y, s, 7, 10, 2, 5, int 16rE8A038FF);
		px(b, x, y, s, 1, 6, 2, 3, int 16rF05818FF);
		px(b, x, y, s, 1, 5, 1, 2, int 16rFFD850FF);
		px(b, x, y, s, 13, 5, 2, 4, int 16rF05818FF);
		px(b, x, y, s, 14, 4, 1, 2, int 16rFFE060FF);
	"Cantor" or "cantor" =>
		px(b, x, y, s, 6, 0, 4, 2, int 16r542A78FF);
		px(b, x, y, s, 5, 2, 6, 2, int 16r6C3898FF);
		px(b, x, y, s, 5, 3, 6, 1, int 16rE8C060FF);
		px(b, x, y, s, 4, 4, 8, 5, int 16r3C1E58FF);
		px(b, x, y, s, 5, 5, 6, 3, int 16rE6DECFFF);
		px(b, x, y, s, 6, 6, 1, 1, int 16rB860FFFF);
		px(b, x, y, s, 9, 6, 1, 1, int 16rB860FFFF);
		px(b, x, y, s, 2, 9, 11, 6, int 16r462266FF);
		px(b, x, y, s, 5, 9, 1, 6, int 16rE8C060FF);
		px(b, x, y, s, 9, 9, 1, 6, int 16rE8C060FF);
		px(b, x, y, s, 12, 6, 3, 4, int 16rE8B848FF);
		px(b, x, y, s, 13, 5, 1, 1, int 16rF8D878FF);
		px(b, x, y, s, 11, 9, 4, 1, int 16rC89030FF);
		px(b, x, y, s, 13, 7, 1, 2, int 16r2A123CFF);
		px(b, x, y, s, 12, 4, 3, 1, int 16rB072F0FF);
	"Mender" or "mender" =>
		# Ivory hood + gold brow band + warm face + emerald eyes
		px(b, x, y, s, 7, 0, 2, 1, int 16rE6DFC8FF);
		px(b, x, y, s, 5, 1, 6, 2, int 16rE6DFC8FF);
		px(b, x, y, s, 4, 3, 8, 6, int 16rE6DFC8FF);
		px(b, x, y, s, 4, 3, 2, 6, int 16rA9B894FF);
		px(b, x, y, s, 5, 3, 6, 1, int 16rE8C060FF);
		px(b, x, y, s, 5, 4, 6, 4, int 16rC98F66FF);
		px(b, x, y, s, 6, 6, 1, 1, int 16r35D2A0FF);
		px(b, x, y, s, 9, 6, 1, 1, int 16r35D2A0FF);
		# Pale robe & emerald stole, satchel strap across
		px(b, x, y, s, 2, 9, 12, 6, int 16rD9DCD0FF);
		px(b, x, y, s, 3, 10, 2, 1, int 16r8C5A34FF);
		px(b, x, y, s, 5, 12, 2, 1, int 16r8C5A34FF);
		px(b, x, y, s, 7, 9, 2, 6, int 16r17754CFF);
		px(b, x, y, s, 7, 10, 2, 1, int 16rE8C060FF);
		# Salve jar at right, green glow inside
		px(b, x, y, s, 12, 8, 3, 1, int 16r6E4428FF);
		px(b, x, y, s, 12, 9, 3, 4, int 16r9FD0BEFF);
		px(b, x, y, s, 13, 10, 1, 2, int 16r35D2A0FF);
		# Gold spark of grace at left
		px(b, x, y, s, 2, 4, 1, 3, int 16rE8C060FF);
		px(b, x, y, s, 1, 5, 3, 1, int 16rE8C060FF);
	* =>
		px(b, x, y, s, 5, 3, 6, 5, int 16rC0A080FF);
		px(b, x, y, s, 3, 9, 10, 6, int 16r5A4A3AFF);
	}
	d9->rect(b, x, y, sz, 1, ac);
	d9->rect(b, x, y + sz - 1, sz, 1, ac);
	d9->rect(b, x, y, 1, sz, ac);
	d9->rect(b, x + sz - 1, y, 1, sz, ac);
}

drawBackButton(b: ref d9->Batch, w, hh: int)
{
	if(b == nil)
		return;
	bw := 84;
	bh := 24;
	bx := w - bw - 10;
	by := (hh - bh) / 2;
	if(by < 2) by = 2;
	d9->rect(b, bx + 1, by + 1, bw, bh, SHADOW);
	d9->rect(b, bx, by, bw, bh, CARD2);
	d9->rect(b, bx, by, bw, 1, ACCENT);
	d9->rect(b, bx, by + bh - 1, bw, 1, ACCENT);
	d9->rect(b, bx, by, 1, bh, ACCENT);
	d9->rect(b, bx + bw - 1, by, 1, bh, ACCENT);
	lbl := "< BACK";
	tw := d9->textwidth(lbl, 1);
	d9->text(b, bx + (bw - tw)/2, by + (bh - 7)/2, 1, GOLD, lbl);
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
	drawBackButton(b, l.w, l.header.h);
	d9->rect(b, l.entries.x, l.entries.y, l.entries.w, l.entries.h, CARD);
	d9->rect(b, l.detail.x, l.detail.y, l.detail.w, l.detail.h, CARD);
	if(l.track.w > 0){
		d9->rect(b, l.track.x, l.track.y, l.track.w, l.track.h, DIM);
		d9->rect(b, l.thumb.x, l.thumb.y, l.thumb.w, l.thumb.h, GOLD);
	}

	selitem := "";
	i := 0;
	seen := 0;
	for(bl := bag; bl != nil && i < len l.rows; bl = tl bl){
		if(seen < l.off){
			seen++;
			continue;
		}
		(id, n) := hd bl;
		it := datamod->finditem(cat, id);
		name := id;
		if(it != nil)
			name = it.name;
		if(l.off + i == selected){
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

	selslot := "";
	seluse := "";
	if(selitem != ""){
		it := datamod->finditem(cat, selitem);
		if(it != nil){
			selslot = it.slot;
			seluse = it.use;
			drawItemIcon(b, l.detail.x + 8, l.detail.y + 8, 32, it);
			d9->text(b, l.detail.x + 48, l.detail.y + 8, 2,
				raritycolor(it.rarity), it.name);
			sub := "CONSUMABLE";
			if(it.slot != "")
				sub = "EQUIP SLOT: " + it.slot;
			else if((up := rulesmod->raising(it.use)) > 0)
				sub = "USE: raises the fallen, " + string up + "% HP";
			else if(it.use != "")
				sub = "USE: " + it.use;
			d9->text(b, l.detail.x + 48, l.detail.y + 30, 1, ACCENT, sub);
			cmp := "";
			cmpcol := GOLD;
			if(it.slot != ""){
				curid := "";
				if(party != nil && member >= 0 && member < len party &&
					party[member] != nil && party[member].c != nil){
					mc := party[member].c;
					case it.slot {
					"weapon" => curid = mc.weapon;
					"armor"  => curid = mc.armor;
					"charm"  => curid = mc.charm;
					"helm"   => curid = mc.helm;
					"boots"  => curid = mc.boots;
					"gloves" => curid = mc.gloves;
					"ring"   => curid = mc.ring;
					"amulet" => curid = mc.amulet;
					}
				}
				cur := datamod->finditem(cat, curid);
				if(it.slot == "weapon"){
					dp := it.power;
					ds := it.scale;
					if(cur != nil){
						dp -= cur.power;
						ds -= cur.scale;
					}
					dps := "";
					if(dp > 0) dps = " (+" + string dp + ")";
					else if(dp < 0) dps = " (" + string dp + ")";
					dss := "";
					if(ds > 0) dss = " (+" + string ds + ")";
					else if(ds < 0) dss = " (" + string ds + ")";
					cmp = "PWR " + string it.power + dps +
						"  SCL " + string it.scale + "%" + dss;
					if(it.stat != "")
						cmp += "  " + it.stat;
					if(it.wtype != "")
						cmp += "/" + it.wtype;
					if(dp < 0) cmpcol = HPCOL;
					else if(dp > 0) cmpcol = GOLD;
					else cmpcol = ACCENT;
				}else{
					dd := it.defense;
					if(cur != nil) dd -= cur.defense;
					dds := "";
					if(dd > 0) dds = " (+" + string dd + ")";
					else if(dd < 0) dds = " (" + string dd + ")";
					if(it.defense != 0 || (cur != nil && cur.defense != 0))
						cmp = "DEF " + string it.defense + dds;
					if(it.physical != 0) cmp += " PHY+" + string it.physical;
					if(it.agility != 0) cmp += " AGI+" + string it.agility;
					if(it.willpower != 0) cmp += " WIL+" + string it.willpower;
					if(it.charisma != 0) cmp += " CHA+" + string it.charisma;
					if(it.intelligence != 0) cmp += " INT+" + string it.intelligence;
					if(dd < 0) cmpcol = HPCOL;
					else if(dd > 0) cmpcol = GOLD;
					else cmpcol = ACCENT;
				}
				if(party != nil && member >= 0 && member < len party &&
					party[member] != nil){
					short := rulesmod->unfit(party[member].c, it);
					if(short != ""){
						cmp = short + "  " + cmp;
						cmpcol = HPCOL;
					}
				}
			}
			if(cmp != "")
				d9->text(b, l.detail.x + 8, l.detail.y + 42, 1, cmpcol, cmp);
			tx := it.text;
			maxc := (l.detail.w - 16) / 6;
			if(maxc > 3 && len tx > maxc)
				tx = tx[0:maxc - 2] + "..";
			d9->text(b, l.detail.x + 8, l.detail.y + 54, 1, FG, tx);
		}
	}
	if(seluse != "")
		drawButtonHot(b, l.use, "USE");
	else
		drawButton(b, l.use, "USE");
	if(selslot != "")
		drawButtonHot(b, l.equipbtn, "EQUIP");
	else
		drawButton(b, l.equipbtn, "EQUIP");

	d9->text(b, l.detail.x + 8, l.detail.y + 105, 1, DIM, "TARGET MEMBER:");
	if(party != nil){
		for(i = 0; i < len party && i < len l.members; i++){
			pm := party[i];
			if(pm == nil || pm.c == nil)
				continue;
			mr := l.members[i];
			bg := CARD;
			bd := BORDER;
			nc := FG;
			cc := classColor(pm.c.calling);
			if(i == member){
				bg = CARD2;
				bd = ACCENT;
				nc = GOLD;
			}
			d9->rect(b, mr.x, mr.y, mr.w, mr.h, bg);
			d9->rect(b, mr.x, mr.y, mr.w, 1, bd);
			d9->rect(b, mr.x, mr.y + mr.h - 1, mr.w, 1, bd);
			d9->rect(b, mr.x, mr.y, 1, mr.h, bd);
			d9->rect(b, mr.x + mr.w - 1, mr.y, 1, mr.h, bd);
			d9->rect(b, mr.x, mr.y, 3, mr.h, cc);
			nm := pm.c.name;
			if(len nm > 8)
				nm = nm[0:8];
			d9->text(b, mr.x + 7, mr.y + 5, 1, nc, nm);
			hp := string pm.c.hp + "/" + string rulesmod->charmaxhp(pm.c);
			d9->text(b, mr.x + 7, mr.y + 20, 1, DIM, hp);
		}
	}
	# Clean 2x4 Equipment Tile Grid for the selected party member (no background doll)
	if(party != nil && member >= 0 && member < len party &&
		party[member] != nil && party[member].c != nil &&
		len l.equip >= 8){
		c := party[member].c;
		dtop := l.equip[0].y - 16;
		d9->rect(b, l.detail.x + 4, dtop, l.detail.w - 8,
			l.detail.y + l.detail.h - dtop - 4, PANEL);
		d9->rect(b, l.detail.x + 4, dtop, l.detail.w - 8, 1, BORDER);
		d9->text(b, l.detail.x + 10, dtop + 4, 1, DIM,
			"EQUIPMENT - " + c.name + " (" + classRole(c.calling) + ")");

		snames := array[8] of string;
		snames[0] = "WEAPON";
		snames[1] = "ARMOR";
		snames[2] = "CHARM";
		snames[3] = "HELM";
		snames[4] = "BOOTS";
		snames[5] = "GLOVES";
		snames[6] = "RING";
		snames[7] = "AMULET";
		skeys := array[8] of string;
		skeys[0] = "weapon";
		skeys[1] = "armor";
		skeys[2] = "charm";
		skeys[3] = "helm";
		skeys[4] = "boots";
		skeys[5] = "gloves";
		skeys[6] = "ring";
		skeys[7] = "amulet";
		svals := array[8] of string;
		svals[0] = itemname(cat, c.weapon);
		svals[1] = itemname(cat, c.armor);
		svals[2] = itemname(cat, c.charm);
		svals[3] = itemname(cat, c.helm);
		svals[4] = itemname(cat, c.boots);
		svals[5] = itemname(cat, c.gloves);
		svals[6] = itemname(cat, c.ring);
		svals[7] = itemname(cat, c.amulet);
		for(i = 0; i < 8; i++){
			er := l.equip[i];
			match := selslot != "" && selslot == skeys[i];
			sbg := BG;
			sbd := BORDER;
			lcol := DIM;
			if(match){
				sbg = CARD2;
				sbd = GOLD;
				lcol = GOLD;
			}else if(svals[i] != ""){
				sbg = CARD;
				sbd = HILITE;
				lcol = ACCENT;
			}
			d9->rect(b, er.x, er.y, er.w, er.h, sbg);
			d9->rect(b, er.x, er.y, er.w, 1, sbd);
			d9->rect(b, er.x, er.y + er.h - 1, er.w, 1, sbd);
			d9->rect(b, er.x, er.y, 1, er.h, sbd);
			d9->rect(b, er.x + er.w - 1, er.y, 1, er.h, sbd);
			# Crisp left accent stripe for tile identity
			if(match)
				d9->rect(b, er.x, er.y, 3, er.h, GOLD);
			else if(svals[i] != "")
				d9->rect(b, er.x, er.y, 3, er.h, ACCENT);
			if(match)
				drawCorners(b, er, GOLD);
			d9->text(b, er.x + 7, er.y + 4, 1, lcol, snames[i]);
			v := svals[i];
			vcol := FG;
			if(v == ""){
				v = "(empty)";
				vcol = DIM;
			}
			maxc := (er.w - 12) / 6;
			if(maxc > 3 && len v > maxc)
				v = v[0:maxc - 1] + ".";
			d9->text(b, er.x + 7, er.y + 18, 1, vcol, v);
		}
	}
}

drawBagGold(b: ref d9->Batch, l: ref BagLayout, gold: int)
{
	inits();
	if(b == nil || l == nil)
		return;
	lbl := "GOLD: " + string gold + "G";
	tw := d9->textwidth(lbl, 1);
	bw := tw + 18;
	bh := 22;
	bx := l.w - 86 - 10 - bw - 12;
	by := (l.header.h - bh) / 2;
	if(by < 2) by = 2;
	d9->rect(b, bx, by, bw, bh, CARD2);
	d9->rect(b, bx, by, bw, 1, GOLD);
	d9->rect(b, bx, by + bh - 1, bw, 1, GOLD);
	d9->rect(b, bx, by, 1, bh, GOLD);
	d9->rect(b, bx + bw - 1, by, 1, bh, GOLD);
	d9->text(b, bx + 9, by + (bh - 7)/2, 1, GOLD, lbl);
}

drawBagMsg(b: ref d9->Batch, l: ref BagLayout, msg: string)
{
	inits();
	if(b == nil || l == nil)
		return;
	my := l.detail.y + 160;
	r := rect(l.detail.x + 8, my, l.detail.w - 16, 24);
	d9->rect(b, r.x, r.y, r.w, r.h, BG);
	if(msg != ""){
		d9->rect(b, r.x, r.y, r.w, 1, ACCENT);
		d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, ACCENT);
		d9->rect(b, r.x, r.y, 3, r.h, GOLD);
		d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, ACCENT);
		maxc := (r.w - 16) / 6;
		txt := msg;
		if(maxc > 3 && len txt > maxc)
			txt = txt[0:maxc - 2] + "..";
		d9->text(b, r.x + 10, r.y + 8, 1, GOLD, txt);
	}else{
		d9->rect(b, r.x, r.y, r.w, 1, BORDER);
		d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, BORDER);
		d9->text(b, r.x + 8, r.y + 8, 1, DIM,
			"PICK MEMBER, THEN CLICK USE, EQUIP OR SLOT");
	}
}

tapBag(l: ref BagLayout, items, selected, x, y: int): ref BagAction
{
	if(l == nil)
		return nil;
	if(l.track.w > 0 && inrect(l.track, x, y)){
		noff := l.off;
		if(y < l.thumb.y)
			noff = l.off - l.vis;
		else if(y >= l.thumb.y + l.thumb.h)
			noff = l.off + l.vis;
		if(noff < 0) noff = 0;
		if(noff > items - l.vis) noff = items - l.vis;
		if(noff < 0) noff = 0;
		return ref BagAction(B_SCROLL, noff);
	}
	if(inrect(l.use, x, y))
		return ref BagAction(B_USE, selected);
	if(inrect(l.equipbtn, x, y))
		return ref BagAction(B_EQUIP, selected);
	for(i := 0; i < len l.members; i++)
		if(inrect(l.members[i], x, y))
			return ref BagAction(B_MEMBER, i);
	for(i = 0; i < len l.equip; i++)
		if(inrect(l.equip[i], x, y))
			return ref BagAction(B_EQUIP, selected);
	n := items - l.off;
	if(n > len l.rows)
		n = len l.rows;
	if(n < 0)
		n = 0;
	for(i = 0; i < n; i++)
		if(inrect(l.rows[i], x, y))
			return ref BagAction(B_SELECT, l.off + i);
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
	drawBackButton(b, l.w, l.header.h);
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
	hpbar := rect(body.x, body.y + 322, sw, bh);
	mpbar := rect(body.x, body.y + 346, sw, bh);
	ppbar := rect(body.x, body.y + 370, sw, bh);
	abilities := rect(body.x + sw + 10, body.y, body.w - sw - 10, body.h);
	return ref PartyLayout(w, h, rect(0, 0, w, hh), body, tabs, tab,
		stats, hpbar, mpbar, ppbar, abilities);
}

skilllisted(c: ref Rules->Character, ab: ref Rules->Ability): int
{
	if(ab.requires == nil && c.innate != ab.id)
		return 0;
	if(ab.owner != "" && !rulesmod->classmatch(ab.owner, c.calling))
		return 0;
	return 1;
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
	drawBackButton(b, l.w, l.header.h);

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
	drawPortrait(b, l.body.x + 14, l.body.y + 8, 3, c.calling);
	d9->text(b, l.body.x + 72, l.body.y + 10, 2, GOLD, c.name);
	d9->text(b, l.body.x + 72, l.body.y + 32, 1, classColor(c.calling),
		c.calling + "  -  " + classRole(c.calling));
	d9->text(b, l.body.x + 72, l.body.y + 46, 1, DIM,
		"LEVEL " + string c.level + "   XP " + string c.xp);

	labels := array[5] of string;
	labels[0] = "PHY";
	labels[1] = "AGI";
	labels[2] = "WIL";
	labels[3] = "CHA";
	labels[4] = "INT";
	for(i = 0; i < 5; i++){
		d9->text(b, l.stats[i].x + 14, l.stats[i].y + 6, 2, FG,
			labels[i] + " " + string rulesmod->getstat(c.stats, i) +
			" (" + string rulesmod->effective_stat(c, i) + ")");
		d9->text(b, l.stats[i].x + 168, l.stats[i].y + 10, 1, DIM,
			statDesc(i));
	}

	d9->text(b, l.body.x + 14, l.body.y + 220, 1, ACCENT,
		"SPD " + string rulesmod->speed(effstats(c)) +
		" (turn order)   GUILE " + string rulesmod->guile(effstats(c)) +
		" (evade/flee)");
	gx0 := l.body.x + 14;
	gx1 := l.body.x + (l.abilities.x - l.body.x) / 2;
	d9->text(b, gx0, l.body.y + 240, 1, FG, "WPN  " + itemname(cat, c.weapon));
	d9->text(b, gx1, l.body.y + 240, 1, FG, "HLM  " + itemname(cat, c.helm));
	d9->text(b, gx0, l.body.y + 256, 1, FG, "ARM  " + itemname(cat, c.armor));
	d9->text(b, gx1, l.body.y + 256, 1, FG, "GLV  " + itemname(cat, c.gloves));
	d9->text(b, gx0, l.body.y + 272, 1, FG, "BTS  " + itemname(cat, c.boots));
	d9->text(b, gx1, l.body.y + 272, 1, FG, "RNG  " + itemname(cat, c.ring));
	d9->text(b, gx0, l.body.y + 288, 1, FG, "AML  " + itemname(cat, c.amulet));
	d9->text(b, gx1, l.body.y + 288, 1, FG, "CHM  " + itemname(cat, c.charm));

	drawBar(b, l.hpbar, c.hp, rulesmod->charmaxhp(c), HPCOL,
		"HP " + string c.hp + "/" + string rulesmod->charmaxhp(c));
	drawBar(b, l.mpbar, c.magic, rulesmod->charmaxmagic(c), MPCOL,
		"MP " + string c.magic + "/" + string rulesmod->charmaxmagic(c));
	drawBar(b, l.ppbar, c.psycho, rulesmod->charmaxpsycho(c), PPCOL,
		"PP " + string c.psycho + "/" + string rulesmod->charmaxpsycho(c));

	d9->text(b, l.abilities.x, l.abilities.y + 8, 2, GOLD, "SPELLS & SKILLS");
	y := l.abilities.y + 32;
	maxac := (l.abilities.w - 10) / 6;
	for(al := cat.abilities; al != nil &&
		y < l.abilities.y + l.abilities.h - 24; al = tl al){
		ab := hd al;
		# One line for a skill and its stronger forms: the best c has.
		if(!skilllisted(c, ab) || rulesmod->outgrown(cat.abilities, c, ab) ||
			(ab.prior != "" && !rulesmod->canuse(c, ab)))
			continue;
		costtag := ab.class;
		if(ab.cost > 0){
			if(ab.class == "magic")
				costtag = string ab.cost + " MP";
			else if(ab.class == "psycho")
				costtag = string ab.cost + " PP";
			else
				costtag = ab.class + " " + string ab.cost;
			ge := datamod->findeffect(cat, ab.effect);
			if(ge != nil && ge.kind == Rules->GIVE)
				costtag += "+HP";
			if(ab.arm != "")
				costtag += ", " + ab.arm;
		}
		s := ab.name + "  [" + costtag + "]";
		col := GOLD;
		dcol := FG;
		locked := !rulesmod->canuse(c, ab);
		if(ab.owner != "" && !rulesmod->classmatch(ab.owner, c.calling)){
			s += " (" + ab.owner + ")";
			locked = 1;
		}
		if(locked){
			if(!rulesmod->canuse(c, ab))
				s += " needs " + reqtext(ab);
			col = DIM;
			dcol = DIM;
		}
		if(maxac > 3 && len s > maxac)
			s = s[0:maxac - 2] + "..";
		d9->text(b, l.abilities.x, y, 1, col, s);
		desc := ab.text;
		nf := rulesmod->nextform(cat.abilities, ab);
		if(!locked && nf != nil)
			desc = "NEXT: " + nf.name + " at " + reqtext(nf);
		if(desc != ""){
			if(maxac > 3 && len desc > maxac)
				desc = desc[0:maxac - 2] + "..";
			d9->text(b, l.abilities.x + 6, y + 11, 1, dcol, desc);
			y += 26;
		}else
			y += 16;
	}
}

partyTechRects(l: ref PartyLayout, n: int): array of Rect
{
	if(l == nil || n <= 0)
		return array[0] of Rect;
	if(n > 4)
		n = 4;
	y := l.ppbar.y + l.ppbar.h + 24;
	bh := 28;
	if(y + bh + 22 > l.body.y + l.body.h)
		return array[0] of Rect;
	w := l.ppbar.w;
	g := 6;
	bw := (w - (n - 1) * g) / n;
	out := array[n] of Rect;
	for(i := 0; i < n; i++)
		out[i] = rect(l.ppbar.x + i * (bw + g), y, bw, bh);
	return out;
}

drawPartyTechs(b: ref d9->Batch, l: ref PartyLayout,
	labels: array of string, usable: array of int, pending: int, msg: string)
{
	inits();
	if(b == nil || l == nil)
		return;
	r := partyTechRects(l, len labels);
	ly := l.ppbar.y + l.ppbar.h + 10;
	if(len r == 0){
		if(len labels == 0 && ly + 12 < l.body.y + l.body.h)
			d9->text(b, l.ppbar.x + 4, ly, 1, DIM,
				"NO TECHNIQUE TO USE OUTSIDE A FIGHT");
		return;
	}
	d9->text(b, l.ppbar.x + 4, ly, 1, DIM, "USE OUTSIDE A FIGHT");
	for(i := 0; i < len r; i++){
		lab := labels[i];
		if(i == pending)
			drawButtonHot(b, r[i], "");
		else
			drawButton(b, r[i], "");
		sc := 2;
		if(d9->textwidth(lab, 2) > r[i].w - 8)
			sc = 1;
		maxc := (r[i].w - 8) / (6 * sc);
		if(maxc > 2 && len lab > maxc)
			lab = lab[0:maxc - 1] + ".";
		col := FG;
		if(i == pending)
			col = GOLD;
		else if(usable != nil && i < len usable && !usable[i])
			col = DIM;
		tw := d9->textwidth(lab, sc);
		d9->text(b, r[i].x + (r[i].w - tw) / 2, r[i].y + (r[i].h - 7 * sc) / 2,
			sc, col, lab);
	}
	if(msg != ""){
		my := r[0].y + r[0].h + 8;
		maxc := l.ppbar.w / 6;
		txt := msg;
		if(maxc > 2 && len txt > maxc)
			txt = txt[0:maxc - 2] + "..";
		d9->text(b, l.ppbar.x + 4, my, 1, GOLD, txt);
	}
}

tapPartyTech(l: ref PartyLayout, n, x, y: int): int
{
	r := partyTechRects(l, n);
	for(i := 0; i < len r; i++)
		if(inrect(r[i], x, y))
			return i;
	return -1;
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

createLayout(w, h: int): ref CreateLayout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	NS: con 4;
	NC: con 5;
	hh := clamp(h/14, 28, 44);
	header := rect(0, 0, w, hh);
	sw := (w - 10*(NS+1)) / NS;
	sy := hh + 10;
	sh := clamp(h/8, 60, 76);
	slots := array[NS] of Rect;
	name := array[NS] of Rect;
	for(i := 0; i < NS; i++){
		slots[i] = rect(10 + i*(sw+10), sy, sw, sh);
		name[i] = rect(10 + i*(sw+10), sy + sh + 4, sw, 40);
	}
	bot := 72;
	cy := sy + sh + 4 + 40 + 12;
	cw := (w - 10*(NC+1)) / NC;
	cards := array[NC] of Rect;
	for(i = 0; i < NC; i++)
		cards[i] = rect(10 + i*(cw+10), cy, cw, h - bot - cy);
	start := rect(w/4, h - bot + 8, w/2, 56);
	return ref CreateLayout(w, h, header, slots, name, cards, start);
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

# What taking a calling means, in a player's words.
callingpitch(id: string): (string, string)
{
	case id {
	"warden" =>
		return ("TOUGH", "Hits hard, takes the blows and shields the others.");
	"wayfarer" =>
		return ("QUICK", "Strikes first and lands the most critical hits.");
	"arcwright" =>
		return ("FIRE", "Burns a whole pack at once.  Runs out of magic.");
	"cantor" =>
		return ("MIND", "Frightens foes and drains their life.");
	"mender" =>
		return ("HEALER", "Mends wounds and raises the fallen.");
	}
	return ("", "");
}

drawCreate(b: ref d9->Batch, l: ref CreateLayout, cat: ref Data->Catalog,
	party: array of int, names: array of string, slot: int)
{
	inits();
	if(b == nil || l == nil || cat == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, "NEW PARTY - TAP A PLACE, THEN A CLASS");
	for(i := 0; i < len l.slots && i < len party && i < len names; i++){
		r := l.slots[i];
		c := datamod->callingat(cat, party[i]);
		if(c == nil)
			continue;
		if(i == slot)
			frame(b, r, 3, GOLD, CARD2);
		else
			frame(b, r, 1, BORDER, CARD);
		drawPortrait(b, r.x + 10, r.y + (r.h - 48)/2, 3, c.name);
		d9->text(b, r.x + 68, r.y + 14, 2, GOLD, c.name);
		(head, nil) := callingpitch(c.id);
		d9->text(b, r.x + 68, r.y + 38, 2, classColor(c.name), head);
		drawButton(b, l.name[i], names[i]);
	}
	now := -1;
	if(slot >= 0 && slot < len party)
		now = party[slot];
	for(i = 0; i < len l.cards; i++){
		r := l.cards[i];
		c := datamod->callingat(cat, i);
		if(c == nil)
			continue;
		cc := classColor(c.name);
		if(i == now)
			frame(b, r, 3, GOLD, CARD2);
		else
			frame(b, r, 1, cc, CARD);
		(head, line) := callingpitch(c.id);
		drawPortrait(b, r.x + (r.w - 60)/2, r.y + 14, 4, c.name);
		center(b, r, 88, 2, GOLD, c.name);
		center(b, r, 112, 2, cc, head);
		drawwrapped(b, r.x + 10, r.y + 142, 2, FG, line, r.w - 20,
			r.y + r.h - 6);
	}
	drawButtonHot(b, l.start, "BEGIN");
}

frame(b: ref d9->Batch, r: Rect, t, edge, fill: int)
{
	d9->rect(b, r.x, r.y, r.w, r.h, edge);
	d9->rect(b, r.x + t, r.y + t, r.w - 2*t, r.h - 2*t, fill);
}

center(b: ref d9->Batch, r: Rect, dy, size, col: int, s: string)
{
	d9->text(b, r.x + (r.w - d9->textwidth(s, size))/2, r.y + dy, size, col, s);
}

drawwrapped(b: ref d9->Batch, x, y, size, col: int, s: string, w, bottom: int)
{
	line := "";
	word := "";
	for(i := 0; i <= len s; i++){
		if(i < len s && s[i] != ' '){
			word[len word] = s[i];
			continue;
		}
		if(word == "")
			continue;
		next := word;
		if(line != "")
			next = line + " " + word;
		if(line != "" && d9->textwidth(next, size) > w){
			if(y + 7*size > bottom)
				return;
			d9->text(b, x, y, size, col, line);
			y += 10*size;
			next = word;
		}
		line = next;
		word = "";
	}
	if(line != "" && y + 7*size <= bottom)
		d9->text(b, x, y, size, col, line);
}

tapCreate(l: ref CreateLayout, x, y: int): ref CreateAction
{
	if(l == nil)
		return nil;
	if(inrect(l.start, x, y))
		return ref CreateAction(C_START, 0);
	for(i := 0; i < len l.slots; i++){
		if(inrect(l.slots[i], x, y))
			return ref CreateAction(C_SLOT, i);
		if(inrect(l.name[i], x, y))
			return ref CreateAction(C_NAME, i);
	}
	for(i = 0; i < len l.cards; i++)
		if(inrect(l.cards[i], x, y))
			return ref CreateAction(C_CARD, i);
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
	bannerH := 86;
	avail := body.h - bannerH - 56;
	rh := avail / 5;
	if(rh > 54)
		rh = 54;
	if(rh < 36)
		rh = 36;
	y := body.y + bannerH + 8;
	bw := 44;
	for(i := 0; i < 5; i++){
		rows[i] = rect(body.x, y + i*rh, body.w, rh - 5);
		plus[i] = rect(body.x + body.w - bw - 8, rows[i].y + 4,
			bw, rows[i].h - 8);
		minus[i] = rect(plus[i].x - bw - 6, rows[i].y + 4,
			bw, rows[i].h - 8);
	}
	done := rect(body.x + body.w/2 - 76,
		body.y + body.h - 44, 152, 38);
	return ref LevelLayout(w, h, header, body, rows, plus, minus,
		done);
}

drawLevel(b: ref d9->Batch, l: ref LevelLayout, cat: ref Data->Catalog,
	c: ref Rules->Character)
{
	inits();
	if(b == nil || l == nil || c == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, l.header.h, "LEVEL UP!");

	# Golden celebration hero card with 3x class portrait, corner stars & vitals
	bx := l.body.x;
	by := l.body.y;
	bw := l.body.w;
	bh := 82;
	d9->rect(b, bx, by, bw, bh, CARD2);
	d9->rect(b, bx, by, bw, 2, ACCENT);
	d9->rect(b, bx, by + bh - 2, bw, 2, ACCENT);
	d9->rect(b, bx, by, 2, bh, ACCENT);
	d9->rect(b, bx + bw - 2, by, 2, bh, ACCENT);
	# Golden corner sparkles
	d9->rect(b, bx + 5, by + 5, 4, 4, GOLD);
	d9->rect(b, bx + bw - 9, by + 5, 4, 4, GOLD);
	d9->rect(b, bx + 5, by + bh - 9, 4, 4, GOLD);
	d9->rect(b, bx + bw - 9, by + bh - 9, 4, 4, GOLD);

	# Portrait frame + 3x pixel-art hero portrait
	px := bx + 16;
	py := by + 15;
	d9->rect(b, px - 3, py - 3, 54, 54, BG);
	d9->rect(b, px - 3, py - 3, 54, 1, GOLD);
	d9->rect(b, px - 3, py + 50, 54, 1, GOLD);
	d9->rect(b, px - 3, py - 3, 1, 54, GOLD);
	d9->rect(b, px + 50, py - 3, 1, 54, GOLD);
	drawPortrait(b, px, py, 3, c.calling);

	tx := px + 66;
	d9->text(b, tx, by + 10, 2, GOLD, c.name + "  LV " + string c.level);
	d9->text(b, tx, by + 32, 1, FG,
		c.calling + "  (" + classRole(c.calling) + ")");
	eff := rulesmod->permanentstats(c);
	vitals := "MAX HP " + string rulesmod->charmaxhp(c) +
		"   MAX MP " + string rulesmod->maxmagic(eff) +
		"   MAX PP " + string rulesmod->maxpsycho(eff);
	d9->text(b, tx, by + 52, 1, int 16r9AE0B8FF, vitals);

	# Points remaining badge on right side of hero card
	ptxt := string c.points + " PTS LEFT";
	pbg := int 16r463210FF;
	pfg := GOLD;
	pbr := GOLD;
	if(c.points <= 0){
		ptxt = "READY!";
		pbg = int 16r183A26FF;
		pfg = int 16r80F0A8FF;
		pbr = int 16r50C878FF;
	}
	pw := d9->textwidth(ptxt, 2) + 24;
	if(pw < 120)
		pw = 120;
	ppx := bx + bw - pw - 16;
	ppy := by + (bh - 34) / 2;
	d9->rect(b, ppx, ppy, pw, 34, pbg);
	d9->rect(b, ppx, ppy, pw, 2, pbr);
	d9->rect(b, ppx, ppy + 32, pw, 2, pbr);
	d9->rect(b, ppx, ppy, 2, 34, pbr);
	d9->rect(b, ppx + pw - 2, ppy, 2, 34, pbr);
	ptw := d9->textwidth(ptxt, 2);
	d9->text(b, ppx + (pw - ptw) / 2, ppy + 10, 2, pfg, ptxt);

	labels := array[5] of string;
	labels[0] = "PHY";
	labels[1] = "AGI";
	labels[2] = "WIL";
	labels[3] = "CHA";
	labels[4] = "INT";
	scols := array[5] of int;
	scols[0] = int 16rD85A4AFF;
	scols[1] = int 16r54C87AFF;
	scols[2] = int 16rE0AE4AFF;
	scols[3] = int 16rC06EE8FF;
	scols[4] = int 16r56B8F0FF;

	for(i := 0; i < 5; i++){
		r := l.rows[i];
		val := rulesmod->getstat(c.stats, i);
		d9->rect(b, r.x, r.y, r.w, r.h, CARD);
		d9->rect(b, r.x, r.y, 5, r.h, scols[i]);
		d9->rect(b, r.x, r.y, r.w, 1, BORDER);
		d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, BORDER);
		d9->text(b, r.x + 14, r.y + 8, 2, FG,
			labels[i] + "  " + string val);

		# Visual stat growth meter bar
		barX := r.x + 132;
		barW := l.plus[i].x - barX - 18;
		if(barW > 40){
			barY := r.y + 10;
			barH := 10;
			d9->rect(b, barX, barY, barW, barH, BG);
			fill := (val * barW) / Rules->TRAINMAX;
			if(fill > barW)
				fill = barW;
			if(fill < 4)
				fill = 4;
			d9->rect(b, barX, barY, fill, barH, scols[i]);
			d9->rect(b, barX, barY, barW, 1, BORDER);
			d9->rect(b, barX, barY + barH - 1, barW, 1, BORDER);
			d9->text(b, barX, r.y + 26, 1, DIM, statDesc(i));
			if(cat != nil){
				(sk, at) := rulesmod->nextskill(cat.abilities, c, i);
				if(sk != "")
					d9->text(b, barX + 190, r.y + 25, 2, GOLD,
						"NEXT: " + sk + " AT " + string at);
			}
		}

		# Highlighted golden '+' button when stat points are available
		pr := l.plus[i];
		if(c.points > 0){
			d9->rect(b, pr.x, pr.y, pr.w, pr.h, int 16r423014FF);
			d9->rect(b, pr.x, pr.y, pr.w, 2, GOLD);
			d9->rect(b, pr.x, pr.y + pr.h - 2, pr.w, 2, GOLD);
			d9->rect(b, pr.x, pr.y, 2, pr.h, GOLD);
			d9->rect(b, pr.x + pr.w - 2, pr.y, 2, pr.h, GOLD);
			pw2 := d9->textwidth("+", 2);
			d9->text(b, pr.x + (pr.w - pw2) / 2,
				pr.y + (pr.h - 14) / 2, 2, GOLD, "+");
		}else{
			d9->rect(b, pr.x, pr.y, pr.w, pr.h, PANEL);
			d9->rect(b, pr.x, pr.y, pr.w, 1, BORDER);
			d9->rect(b, pr.x, pr.y + pr.h - 1, pr.w, 1, BORDER);
			pw2 := d9->textwidth("+", 2);
			d9->text(b, pr.x + (pr.w - pw2) / 2,
				pr.y + (pr.h - 14) / 2, 2, DIM, "+");
		}
	}

	# Highlight DONE button once all points are spent
	dr := l.done;
	if(c.points <= 0){
		d9->rect(b, dr.x, dr.y, dr.w, dr.h, int 16r1E462CFF);
		d9->rect(b, dr.x, dr.y, dr.w, 2, int 16r70E098FF);
		d9->rect(b, dr.x, dr.y + dr.h - 2, dr.w, 2, int 16r70E098FF);
		d9->rect(b, dr.x, dr.y, 2, dr.h, int 16r70E098FF);
		d9->rect(b, dr.x + dr.w - 2, dr.y, 2, dr.h, int 16r70E098FF);
		dw := d9->textwidth("CONTINUE", 2);
		d9->text(b, dr.x + (dr.w - dw) / 2, dr.y + (dr.h - 14) / 2,
			2, int 16rA0FFC0FF, "CONTINUE");
	}else
		drawButton(b, dr, "DONE");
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
	if(items > TOWNROWS) items = TOWNROWS;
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
	bw := (w - 2*g - 2*8) / 3;
	if(bw < 12)
		bw = 12;
	buy := rect(g, by, bw, 42);
	sell := rect(buy.x + bw + 8, by, bw, 42);
	retire := rect(sell.x + bw + 8, by, bw, 42);
	return ref TownLayout(w, h, header, art, stock, detail, buy, sell,
		retire, rows);
}

# The first item of the page the selected one is on.
townpage(items, selected: int): int
{
	if(items <= TOWNROWS || selected < 0)
		return 0;
	return selected / (TOWNROWS-1) * (TOWNROWS-1);
}

itemat(items: array of ref Rules->Item, n: int): ref Rules->Item
{
	if(items == nil || n < 0 || n >= len items)
		return nil;
	return items[n];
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
	}else if(it.slot == "helm"){
		# A dome, its brim and the eye slit.
		d9->rect(b, x + s/4, y + s/5, s/2, s/2, col);
		d9->rect(b, x + s/8, y + s*3/5, s*3/4, s/6 + 1, col);
		d9->rect(b, x + s*3/8, y + s*2/5, s/4, max(1, s/12), BG);
	}else if(it.slot == "boots"){
		# Two legs, each with its toe.
		d9->rect(b, x + s/8, y + s/5, s/5, s*3/5, col);
		d9->rect(b, x + s/8, y + s*13/20, s*3/8 - 1, s/5, col);
		d9->rect(b, x + s*9/16, y + s/5, s/5, s*3/5, col);
		d9->rect(b, x + s*9/16, y + s*13/20, s*3/8 - 1, s/5, col);
	}else if(it.slot == "gloves"){
		# A palm, four fingers and the thumb.
		d9->rect(b, x + s/4, y + s/2, s/2, s*2/5, col);
		fw := max(1, s/12);
		for(f := 0; f < 4; f++)
			d9->rect(b, x + s/4 + f*s/8, y + s/5, fw, s/3, col);
		d9->rect(b, x + s*3/4, y + s/2, s/8, s/5, col);
	}else if(it.slot == "ring"){
		# A band, open in the middle, and its stone.
		w := max(2, s/8);
		d9->rect(b, x + s/4, y + s*2/5, s/2, w, col);
		d9->rect(b, x + s/4, y + s*4/5, s/2, w, col);
		d9->rect(b, x + s/4, y + s*2/5, w, s*2/5, col);
		d9->rect(b, x + s*3/4 - w, y + s*2/5, w, s*2/5, col);
		d9->rect(b, x + s*3/8, y + s/5, s/4, s/5, FG);
	}else if(it.slot == "amulet"){
		# A chain down to its pendant.
		d9->line(b, x + s/5, y + s/8, x + s/2, y + s/2, 1, FG);
		d9->line(b, x + s*4/5, y + s/8, x + s/2, y + s/2, 1, FG);
		d9->rect(b, x + s*3/8, y + s/2, s/4 + 1, s*2/5, col);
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


drawTown(b: ref d9->Batch, l: ref TownLayout, items: array of ref Rules->Item,
	left: array of int, bag: list of (string, int),
	gold, selected, complete, selling: int, msg: string)
{
	inits();
	if(b == nil || l == nil)
		return;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	if(selling)
		drawHeader(b, l.w, l.header.h, "THRESHOLD  -  SELL");
	else
		drawHeader(b, l.w, l.header.h, "THRESHOLD  -  BUY");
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
	if(items == nil || len items == 0){
		empty := "THE SHOP HAS NOTHING ON ITS SHELF";
		if(selling)
			empty = "YOU CARRY NOTHING THIS SHOP WILL BUY";
		d9->text(b, l.stock.x + 12, l.stock.y + 12, 1, DIM, empty);
	}
	first := townpage(len items, selected);
	for(i := 0; i < len l.rows; i++){
		if(len items > TOWNROWS && i == TOWNROWS-1){
			r := l.rows[i];
			d9->rect(b, r.x, r.y, r.w, r.h, CARD);
			d9->text(b, r.x + 28, r.y + (r.h - 14)/2, 2, ACCENT, "MORE");
			pg := "PAGE " + string (first/(TOWNROWS-1) + 1) + " OF " +
				string ((len items + TOWNROWS-2)/(TOWNROWS-1));
			d9->text(b, r.x + r.w - 8 - d9->textwidth(pg, 1),
				r.y + (r.h - 7)/2, 1, DIM, pg);
			break;
		}
		n := first + i;
		it := itemat(items, n);
		if(it == nil)
			continue;
		if(n == selected){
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
		gone := !selling && left != nil && n < len left && left[n] <= 0;
		ncol := raritycolor(it.rarity);
		if(gone)
			ncol = DIM;
		d9->text(b, l.rows[i].x + 28, ty, 2, ncol, it.name);
		price := string it.price + "G";
		if(selling)
			price = string max(1, it.price/2) + "G";
		pw := d9->textwidth(price, 1);
		own := "x" + string owned(bag, it.id);
		if(!selling && left != nil && n < len left){
			if(left[n] <= 0)
				own = "SOLD OUT  " + own;
			else
				own = string left[n] + " LEFT  " + own;
		}
		ow := d9->textwidth(own, 1);
		d9->text(b, l.rows[i].x + l.rows[i].w - 8 - pw,
			l.rows[i].y + 4, 1, GOLD, price);
		d9->text(b, l.rows[i].x + l.rows[i].w - 8 - ow,
			l.rows[i].y + l.rows[i].h - 11, 1, DIM, own);
	}
	it := itemat(items, selected);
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
		else if(it.slot != "")
			d9->text(b, l.detail.x + 12, l.detail.y + 82, 1, DIM,
				worth(it));
		if(it.requires != nil){
			need := "NEEDS";
			for(ql := it.requires; ql != nil; ql = tl ql){
				(qs, qn) := hd ql;
				need += "  " + qs + " " + string qn;
			}
			d9->text(b, l.detail.x + 12, l.detail.y + 98, 1, GOLD, need);
		}
	}
	# The list in use is the lit button; the other switches lists.
	if(selling){
		drawButton(b, l.buy, "BUY");
		drawButtonHot(b, l.sell, "SELL");
	}else{
		drawButtonHot(b, l.buy, "BUY");
		drawButton(b, l.sell, "SELL");
	}
	drawButton(b, l.retire, "LEAVE");
}

# What a thing worn is worn as, and what it gives.
worth(it: ref Rules->Item): string
{
	s := it.slot;
	if(it.defense != 0)
		s += "   DEFENCE " + string it.defense;
	s += plus("PHYSICAL", it.physical) + plus("AGILITY", it.agility) +
		plus("WILLPOWER", it.willpower) + plus("CHARISMA", it.charisma) +
		plus("INTELLIGENCE", it.intelligence);
	return s;
}

plus(name: string, n: int): string
{
	if(n == 0)
		return "";
	if(n < 0)
		return "   " + name + " " + string n;
	return "   " + name + " +" + string n;
}

tapTown(l: ref TownLayout, items, selected, x, y: int): ref TownAction
{
	if(l == nil)
		return nil;
	if(inrect(l.buy, x, y))
		return ref TownAction(T_BUY, 0);
	if(inrect(l.sell, x, y))
		return ref TownAction(T_SELL, 0);
	if(inrect(l.retire, x, y))
		return ref TownAction(T_LEAVE, 0);
	first := townpage(items, selected);
	for(i := 0; i < len l.rows; i++)
		if(inrect(l.rows[i], x, y)){
			n := first + i;
			if(items > TOWNROWS && i == TOWNROWS-1 && n >= items)
				n = 0;
			if(n >= items)
				return nil;
			return ref TownAction(T_SELECT, n);
		}
	return nil;
}

endLayout(w, h, lines, buttons: int): ref EndLayout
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
	other := rect(0, 0, 0, 0);
	if(buttons > 1){
		prompt.x = w/2 - prompt.w - 8;
		other = rect(w/2 + 8, prompt.y, prompt.w, prompt.h);
	}
	return ref EndLayout(w, h, header, title, body, prompt, other, rows);
}

drawEnd(b: ref Draw9->Batch, l: ref EndLayout, title: string,
	lines, buttons: list of string)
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
	if(buttons != nil){
		drawButton(b, l.prompt, hd buttons);
		if(tl buttons != nil && l.other.w > 0)
			drawButton(b, l.other, hd tl buttons);
	}
}

tapEnd(l: ref EndLayout, x, y: int): int
{
	if(l == nil)
		return 0;
	if(inrect(l.prompt, x, y))
		return 1;
	if(l.other.w > 0 && inrect(l.other, x, y))
		return 2;
	if(inrect(l.body, x, y))
		return 3;
	return 0;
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
