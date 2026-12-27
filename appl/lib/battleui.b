implement BattleUI;

include "game.m";

include "creature.m";

include "battleui.m";

d9: Draw9;
creaturemod: Creature;
flowmod: Flow;
datamod: Data;
rulesmod: Rules;
battlemod: Battle;

BG:	con int 16r0D0B0AFF;
CARD:	con int 16r201B18FF;
PANEL:	con int 16r161311FF;
FG:	con int 16rF2E8D5FF;
DIM:	con int 16r9C8E7AFF;
ACCENT:	con int 16rD49B4BFF;
BORDER:	con int 16r524436FF;
CARD2:	con int 16r2D251EFF;
GOLD:	con int 16rF5D28BFF;
WARDCOL:	con int 16r7FD0F0FF;
SHADOW:	con int 16r060504FF;
HILITE:	con int 16r6E5B48FF;
HPCOL:	con int 16rC43A3AFF;
BIGROWS:	con 6;
SMALLROW: con 16;
MPCOL:	con int 16r3878C8FF;
PPCOL:	con int 16r8E54C4FF;

inits()
{
	if(d9 == nil)
		d9 = load Draw9 Draw9->PATH;
	if(flowmod == nil)
		flowmod = load Flow Flow->PATH;
	if(datamod == nil)
		datamod = load Data Data->PATH;
	if(rulesmod == nil)
		rulesmod = load Rules Rules->PATH;
	if(battlemod == nil)
		battlemod = load Battle Battle->PATH;
	if(creaturemod == nil)
		creaturemod = load Creature Creature->PATH;
}

rect(x, y, w, h: int): Rect
{
	return Rect(x, y, w, h);
}

max(a, b: int): int
{
	if(a > b)
		return a;
	return b;
}

min(a, b: int): int
{
	if(a < b)
		return a;
	return b;
}

stageRect(l: ref Layout): Rect
{
	sx := l.enemy.x + l.enemy.w + 12;
	sw := l.w - sx - 12;
	sy := l.enemy.y;
	sh := l.command.y - sy - 28;
	if(sw < 40 || sh < 40)
		return rect(0, 0, 0, 0);
	return rect(sx, sy, sw, sh);
}

drawCorners(b: ref Draw9->Batch, r: Rect, col: int)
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

drawPanel(b: ref Draw9->Batch, r: Rect)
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

drawFrame(b: ref Draw9->Batch, r: Rect, col: int)
{
	if(b == nil)
		return;
	d9->rect(b, r.x, r.y, r.w, 2, col);
	d9->rect(b, r.x, r.y + r.h - 2, r.w, 2, col);
	d9->rect(b, r.x, r.y, 2, r.h, col);
	d9->rect(b, r.x + r.w - 2, r.y, 2, r.h, col);
}

drawHeader(b: ref Draw9->Batch, w: int, title: string)
{
	if(b == nil)
		return;
	d9->rect(b, 0, 0, w, 44, PANEL);
	d9->rect(b, 0, 42, w, 1, ACCENT);
	d9->rect(b, 0, 43, w, 1, SHADOW);
	d9->rect(b, 14, 19, 6, 6, ACCENT);
	d9->rect(b, 16, 21, 2, 2, GOLD);
	d9->text(b, 28, 15, 2, SHADOW, title);
	d9->text(b, 27, 14, 2, GOLD, title);
}

drawCommand(b: ref Draw9->Batch, r: Rect, label: string, hot: int)
{
	if(b == nil)
		return;
	d9->rect(b, r.x + 2, r.y + 2, r.w, r.h, SHADOW);
	if(hot){
		d9->rect(b, r.x, r.y, r.w, r.h, CARD2);
		d9->rect(b, r.x + 1, r.y + 1, r.w - 2, r.h/2, int 16r382D24FF);
		drawFrame(b, r, ACCENT);
		drawCorners(b, r, GOLD);
	}else{
		d9->rect(b, r.x, r.y, r.w, r.h, CARD);
		d9->rect(b, r.x + 1, r.y + 1, r.w - 2, r.h/2, CARD2);
		d9->rect(b, r.x, r.y, r.w, 1, HILITE);
		d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, SHADOW);
		d9->rect(b, r.x, r.y, 1, r.h, BORDER);
		d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
	}
	col := FG;
	if(hot)
		col = GOLD;
	tw := d9->textwidth(label, 2);
	tx := r.x + (r.w - tw)/2;
	ty := r.y + (r.h - 14)/2;
	d9->text(b, tx + 1, ty + 1, 2, SHADOW, label);
	d9->text(b, tx, ty, 2, col, label);
}

layout(w, h: int, st: ref Battle->State): ref Layout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	header := rect(0, 0, w, 44);
	command := rect(0, h-70, w, 70);
	leftw := w*40/100;
	enemy := rect(10, 52, leftw, h/2-64);
	party := rect(10, h/2-4, leftw, h/2-74);
	cmds := array[6] of Rect;
	g := 8;
	bw := (w-7*g)/6;
	for(i := 0; i < 6; i++)
		cmds[i] = rect(g+i*(bw+g), command.y+10, bw, 50);
	units: array of Rect;
	ne := 0;
	if(st != nil){
		units = array[len st.units] of Rect;
		py := party.y + 24;
		for(i = 0; i < len st.units; i++){
			u := st.units[i];
			if(u == nil || u.side == Battle->PARTY){
				units[i] = rect(0, 0, 0, 0);
				continue;
			}
			units[i] = rect(0, 0, 0, 0);
			if(u.c != nil && u.c.hp > 0)
				ne++;
		}
		for(i = 0; i < len st.units; i++){
			u := st.units[i];
			if(u == nil || u.side != Battle->PARTY)
				continue;
			units[i] = rect(party.x + 10, py, party.w - 20, 38);
			py += 42;
		}
	}
	# The moves to choose from take the whole left side, so each is a row a
	# thumb can hit with its name at twice the size.
	overlay := rect(enemy.x, enemy.y, enemy.w, command.y - 30 - enemy.y);
	orows := array[10] of Rect;
	oh := (overlay.h-24)/10;
	if(oh < 16) oh = 16;
	for(i = 0; i < 10; i++)
		orows[i] = rect(overlay.x+4, overlay.y+4+i*(oh+2), overlay.w-8, oh);
	l := ref Layout(w, h, header, enemy, party, command, overlay,
		cmds, units, orows);
	# A standing monster is its own column of the stage.
	sr := stageRect(l);
	if(st != nil && ne > 0 && sr.w > 0){
		sw := (sr.w - 2*20) / ne;
		k := 0;
		for(i = 0; i < len st.units; i++){
			u := st.units[i];
			if(u == nil || u.side != Battle->ENEMY || u.c == nil ||
				u.c.hp <= 0)
				continue;
			units[i] = rect(sr.x + 20 + k*sw, sr.y, sw, sr.h);
			k++;
		}
	}
	return l;
}

# The rows for n choices: six or fewer are tall enough to hold the name and
# two lines about it at twice the size; more keep the layout's own rows, and
# more than it has share its height, none less than a line of small type.
# The last row is always BACK, where the layout put it.
choices(l: ref Layout, n: int): array of Rect
{
	last := len l.overlayrows - 1;
	back := l.overlayrows[last];
	top := l.overlayrows[0];
	if(n > last){
		n = max(last, min(n, (back.y - top.y) / SMALLROW));
		h := (back.y - top.y) / n;
		many := array[n + 1] of Rect;
		for(k := 0; k < n; k++)
			many[k] = rect(top.x, top.y + k*h, top.w, h - 2);
		many[n] = back;
		return many;
	}
	if(n > BIGROWS)
		return l.overlayrows;
	rh := (back.y - top.y) / BIGROWS;
	if(rh < 62)
		return l.overlayrows;
	rows := array[last + 1] of { * => rect(0, 0, 0, 0) };
	for(i := 0; i < BIGROWS; i++)
		rows[i] = rect(top.x, top.y + i*rh, top.w, rh - 4);
	rows[last] = back;
	return rows;
}

# s in lines of at most n letters, broken at spaces; at most max of them, the
# last ending ".." when there was more.
wrap(s: string, n, max: int): list of string
{
	out: list of string;
	while(s != "" && max > 0){
		if(len s <= n)
			return rev(s :: out);
		end := n;
		if(max == 1)
			end = n - 2;
		for(i := end; i > 0 && s[i] != ' '; i--)
			;
		if(i == 0)
			i = end;
		line := s[0:i];
		if(max == 1)
			line += "..";
		out = line :: out;
		while(i < len s && s[i] == ' ')
			i++;
		s = s[i:];
		max--;
	}
	return rev(out);
}

rev(l: list of string): list of string
{
	r: list of string;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

drawBar(b: ref Draw9->Batch, r: Rect, cur, maxv: int, col: int)
{
	d9->rect(b, r.x, r.y, r.w, r.h, SHADOW);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, BORDER);
	if(maxv > 0 && cur > 0){
		fill := r.w * min(cur, maxv) / maxv;
		if(fill > r.w)
			fill = r.w;
		if(fill > 0){
			d9->rect(b, r.x, r.y, fill, r.h, col);
			# Subtle specular top sheen for jewel-toned bar depth
			if(r.h >= 4)
				d9->rect(b, r.x, r.y, fill, 1, GOLD);
		}
	}
}

# Classic Phantasy Star framed battle viewport: vaulted arches,
# animated flickering wall torches, and perspective floor grid.
# A name too wide for its plate is written at half the size, and then
# without its last words or letters, so it never runs into its neighbour's.
plate(name: string, w: int): (string, int)
{
	inits();
	for(scale := 2; scale > 0; scale--)
		if(d9->textwidth(name, scale) <= w)
			return (name, scale);
	n := len name;
	for(i := n - 1; i > 0; i--)
		if(name[i] == ' ' && d9->textwidth(name[0:i], 1) <= w)
			return (name[0:i], 1);
	while(n > 1 && d9->textwidth(name[0:n], 1) > w)
		n--;
	return (name[0:n], 1);
}

# The window over the party: what has just happened, and what is asked now.
drawMessage(b: ref Draw9->Batch, r: Rect, f: ref Flow->State, mode: int,
	who: string)
{
	y := r.y + 16;
	n := (r.w - 24) / 12;
	for(ml := wrap(f.message, n, 5); ml != nil; ml = tl ml){
		d9->text(b, r.x + 12, y, 2, GOLD, hd ml);
		y += 20;
	}
	if(f.message != "")
		y += 10;
	ask := "";
	if(mode == Flow->COMMAND && who != "")
		ask = "WHAT WILL " + who + " DO?";
	else if(mode == Flow->TARGET && f.target >= 0 && f.target < len f.st.units &&
		f.st.units[f.target].side == Battle->ENEMY)
		ask = "TAP IT AGAIN TO CHOOSE IT";
	else if(mode == Flow->TARGET)
		ask = "TAP A HERO'S NAME BELOW";
	for(al := wrap(ask, n, 2); al != nil; al = tl al){
		d9->text(b, r.x + 12, y, 2, FG, hd al);
		y += 20;
	}
}

drawStage(b: ref Draw9->Batch, sr: Rect, ms: int)
{
	if(b == nil || sr.w <= 0 || sr.h <= 0)
		return;
	# Outer dark metallic frame + inner gold Phantasy Star border
	d9->rect(b, sr.x, sr.y, sr.w, sr.h, int 16r080B12FF);
	horizon := sr.y + sr.h * 58 / 100;

	# Layered atmospheric twilight/dungeon wall gradient
	skyH := horizon - sr.y;
	d9->rect(b, sr.x + 4, sr.y + 4, sr.w - 8, skyH/3, int 16r0D1220FF);
	d9->rect(b, sr.x + 4, sr.y + 4 + skyH/3, sr.w - 8, skyH/3, int 16r131A2CFF);
	d9->rect(b, sr.x + 4, sr.y + 4 + 2*skyH/3, sr.w - 8, skyH - 2*skyH/3, int 16r1A2236FF);

	# Recessed stone archway pillars framing the battle stage
	pw := sr.w / 10;
	if(pw < 20) pw = 20;
	d9->rect(b, sr.x + 4, sr.y + 4, pw, skyH, int 16r1C2434FF);
	d9->rect(b, sr.x + 4 + pw - 3, sr.y + 4, 3, skyH, int 16r2C384EFF);
	d9->rect(b, sr.x + sr.w - 4 - pw, sr.y + 4, pw, skyH, int 16r1C2434FF);
	d9->rect(b, sr.x + sr.w - 4 - pw, sr.y + 4, 3, skyH, int 16r2C384EFF);
	# Arch lintel
	d9->rect(b, sr.x + 4, sr.y + 4, sr.w - 8, 18, int 16r1C2434FF);
	d9->rect(b, sr.x + 4, sr.y + 22, sr.w - 8, 2, int 16r324058FF);

	# Subtle stone ashlar courses on the back wall
	for(ry := sr.y + 32; ry < horizon - 8; ry += 34)
		d9->rect(b, sr.x + 4 + pw, ry, sr.w - 8 - 2*pw, 1, int 16r0C101AFF);

	# Animated flickering torches flanking the archway
	flick := (ms / 90) % 4;
	fh := 10 + (flick % 2) * 3;
	for(ti := 0; ti < 2; ti++){
		tx := sr.x + pw + 26;
		if(ti == 1)
			tx = sr.x + sr.w - pw - 26;
		ty := sr.y + skyH * 46 / 100;
		# Warm wall halo
		d9->rect(b, tx - 18, ty - 24, 36, 32, int 16r2A1C14FF);
		d9->rect(b, tx - 10, ty - 18, 20, 20, int 16r482A16FF);
		# Iron sconce & handle
		d9->rect(b, tx - 2, ty, 5, 22, int 16r3A2618FF);
		d9->rect(b, tx - 5, ty - 2, 11, 4, int 16r4C5260FF);
		# Flickering flame core
		d9->rect(b, tx - 5, ty - 2 - fh, 10, fh, int 16rF07824FF);
		d9->rect(b, tx - 3, ty - 2 - fh*2/3, 6, fh*2/3, int 16rFFD860FF);
		d9->rect(b, tx - 1, ty - 2 - fh/2, 2, fh/2, int 16rFFF8D0FF);
	}

	# Perspective floor with classic Phantasy Star receding grid lines
	floorH := sr.y + sr.h - 4 - horizon;
	d9->rect(b, sr.x + 4, horizon, sr.w - 8, floorH, int 16r181C26FF);
	d9->rect(b, sr.x + 4, horizon, sr.w - 8, floorH/3, int 16r131722FF);
	d9->rect(b, sr.x + 4, horizon, sr.w - 8, 2, int 16r3A465EFF);
	# Horizontal perspective floor bands
	d9->rect(b, sr.x + 4, horizon + floorH/6, sr.w - 8, 1, int 16r242C3CFF);
	d9->rect(b, sr.x + 4, horizon + floorH*2/5, sr.w - 8, 1, int 16r2A3446FF);
	d9->rect(b, sr.x + 4, horizon + floorH*7/10, sr.w - 8, 1, int 16r303C50FF);
	# Radial perspective lines from vanishing point
	vx := sr.x + sr.w / 2;
	for(li := -3; li <= 3; li++){
		bx := vx + li * (sr.w / 5);
		if(bx < sr.x + 4) bx = sr.x + 4;
		if(bx > sr.x + sr.w - 4) bx = sr.x + sr.w - 4;
		hx := vx + li * (sr.w / 14);
		d9->line(b, hx, horizon, bx, sr.y + sr.h - 4, 1, int 16r263042FF);
	}

	# Double Phantasy Star border
	drawFrame(b, sr, BORDER);
	drawFrame(b, rect(sr.x + 3, sr.y + 3, sr.w - 6, sr.h - 6), GOLD);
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
	d9->rect(b, x + 1, y + 1, sz, sz, SHADOW);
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

# What is on a hero and for how many turns more, from x0 to as near x1 as
# there is room for: a ward first, in a colour of its own.
drawAilments(b: ref Draw9->Batch, cat: ref Data->Catalog, c: ref Rules->Character,
	x0, x1, y: int)
{
	for(help := 1; help >= 0; help--)
		for(l := c.effects; l != nil; l = tl l){
			a := hd l;
			if((a.kind == Rules->WARD) != help)
				continue;
			name := a.id;
			e := datamod->findeffect(cat, a.id);
			if(e != nil)
				name = e.name;
			tag := name + " " + string a.turns;
			size := 2;
			if(x0 + d9->textwidth(tag, 2) > x1)
				size = 1;
			w := d9->textwidth(tag, size);
			if(x0 + w > x1)
				return;
			col := WARDCOL;
			if(!help)
				col = ACCENT;
			d9->text(b, x0, y - (size - 1), size, col, tag);
			x0 += w + 8;
		}
}

drawcommon(b: ref Draw9->Batch, l: ref Layout, g: ref Game->State, ms, use3d: int)
{
	inits();
	if(b == nil || l == nil || g == nil || g.battle == nil || g.flow == nil)
		return;
	st := g.battle;
	f := g.flow;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	drawHeader(b, l.w, "BATTLE  -  ROUND " + string st.round);
	drawPanel(b, l.enemy);
	drawPanel(b, l.party);
	d9->text(b, l.party.x + 10, l.party.y + 6, 1, DIM, "PARTY");

	# Phantasy Star battle stage on the right half: in -3d mode clear the
	# interior so the live WebGPU 3D arena + Blender monsters show through.
	sr := stageRect(l);
	if(use3d && sr.w > 8 && sr.h > 8){
		d9->op(b, 0);
		d9->rect(b, sr.x + 4, sr.y + 4, sr.w - 8, sr.h - 8,
			int 16r00000000);
		drawFrame(b, sr, BORDER);
		drawFrame(b, rect(sr.x + 3, sr.y + 3, sr.w - 6, sr.h - 6), GOLD);
	}else
		drawStage(b, sr, ms);

	# Prominent active-turn badge in the battle header
	actIdx := -1;
	if(st.turn >= 0 && st.turn < len st.order)
		actIdx = st.order[st.turn];
	if(actIdx >= 0 && actIdx < len st.units && st.units[actIdx] != nil && st.units[actIdx].c != nil){
		au := st.units[actIdx];
		tlabel := "TURN: " + au.c.name;
		if(au.side == Battle->PARTY)
			tlabel += " (" + au.c.calling + ")";
		else
			tlabel = "TURN: ENEMY";
		tw := d9->textwidth(tlabel, 1) + 18;
		tx0 := 112;
		if(tx0 + tw < l.w / 2 - 8){
			d9->rect(b, tx0, 8, tw, 22, int 16r423012FF);
			d9->rect(b, tx0, 8, tw, 1, GOLD);
			d9->rect(b, tx0, 29, tw, 1, GOLD);
			d9->rect(b, tx0, 8, 3, 22, GOLD);
			d9->rect(b, tx0 + tw - 1, 8, 1, 22, GOLD);
			d9->text(b, tx0 + 9, 15, 1, GOLD, tlabel);
		}
	}

	# Turn order strip in the header's right half.
	ox := l.w / 2;
	d9->text(b, ox, 16, 1, DIM, "ORDER");
	ox += 6 * 6 + 8;
	for(oi := 0; oi < len st.order && ox < l.w - 8; oi++){
		u := st.units[st.order[oi]];
		if(u == nil || u.c == nil)
			continue;
		label := u.c.name;
		if(u.side == Battle->ENEMY)
			label = "ENEMY";
		if(len label > 8)
			label = label[0:8];
		lw := d9->textwidth(label, 1);
		if(oi == st.turn){
			d9->rect(b, ox - 4, 11, lw + 8, 16, int 16r423012FF);
			d9->rect(b, ox - 4, 11, lw + 8, 1, GOLD);
			d9->rect(b, ox - 4, 26, lw + 8, 1, GOLD);
			d9->text(b, ox, 16, 1, GOLD, label);
		}else{
			d9->text(b, ox, 16, 1, DIM, label);
		}
		ox += lw + 12;
	}
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u == nil || u.c == nil)
			continue;
		r := l.units[i];
		if(r.w == 0 || u.side != Battle->PARTY)
			continue;
		col := FG;
		if(flowmod->modeof(f) == Flow->TARGET && i == f.target)
			col = ACCENT;
		isTurn := (i == actIdx);
		if(u.side == Battle->PARTY){
			if(isTurn){
				# Unmistakable golden highlight frame + left bar on active hero
				d9->rect(b, r.x - 5, r.y - 3, r.w + 10, r.h + 4, int 16r2E2312FF);
				d9->rect(b, r.x - 5, r.y - 3, r.w + 10, 1, GOLD);
				d9->rect(b, r.x - 5, r.y + r.h, r.w + 10, 1, GOLD);
				d9->rect(b, r.x - 5, r.y - 3, 4, r.h + 4, GOLD);
				d9->rect(b, r.x + r.w + 4, r.y - 3, 1, r.h + 4, GOLD);
				col = GOLD;
			}
			drawPortrait(b, r.x + 2, r.y + 2, 2, u.c.calling);
			tx := r.x + 40;
			bw := r.w - 48;
			if(bw < 24) bw = 24;
			nm := u.c.name;
			if(isTurn)
				nm = "> " + nm;
			d9->text(b, tx, r.y, 2, col, nm);
			mhp := rulesmod->charmaxhp(u.c);
			hv := string u.c.hp + "/" + string mhp;
			vw := d9->textwidth(hv, 1);
			d9->text(b, r.x + r.w - vw, r.y + 1, 1, DIM, hv);
			drawAilments(b, g.cat, u.c, tx + d9->textwidth(nm, 2) + 8,
				r.x + r.w - vw - 8, r.y + 1);
			drawBar(b, rect(tx, r.y+18, bw, 6), u.c.hp,
				mhp, HPCOL);
			drawBar(b, rect(tx, r.y+26, bw, 4), u.c.magic,
				rulesmod->charmaxmagic(u.c), MPCOL);
			drawBar(b, rect(tx, r.y+32, bw, 4), u.c.psycho,
				rulesmod->charmaxpsycho(u.c), PPCOL);
		}
	}

	# What the old games keep to themselves: a monster's health is never
	# told, and its name only while it is the one selected.
	mode := flowmod->modeof(f);
	who := "";
	if(actIdx >= 0 && actIdx < len st.units && st.units[actIdx] != nil &&
		st.units[actIdx].side == Battle->PARTY)
		who = st.units[actIdx].c.name;
	drawMessage(b, l.enemy, f, mode, who);

	# Large Phantasy Star-style enemies centered on the right-hand battle stage.
	for(i = 0; i < len st.units; i++){
		u := st.units[i];
		r := l.units[i];
		if(u == nil || u.side != Battle->ENEMY || r.w == 0)
			continue;
		eh := sr.h * 72 / 100;
		ey := sr.y + sr.h - eh - 26;
		if(!use3d)
			creaturemod->draw(b, r.x, ey, r.w, eh, u.shape,
				i*131 + len u.c.name, ms);
		if(mode == Flow->TARGET && i == f.target){
			d9->rect(b, r.x + 10, ey + 6, 16, 3, GOLD);
			d9->rect(b, r.x + 10, ey + 6, 3, 16, GOLD);
			d9->rect(b, r.x + r.w - 26, ey + 6, 16, 3, GOLD);
			d9->rect(b, r.x + r.w - 13, ey + 6, 3, 16, GOLD);
			(pname, ps) := plate(u.c.name, sr.w - 60);
			nw := d9->textwidth(pname, ps);
			box := rect(sr.x + (sr.w - nw - 32)/2, sr.y + 14, nw + 32, 34);
			drawPanel(b, box);
			d9->text(b, box.x + 16, box.y + (box.h - 7*ps)/2, ps, GOLD, pname);
		}
	}

	d9->rect(b, 0, l.command.y, l.w, l.command.h, PANEL);
	d9->rect(b, 0, l.command.y, l.w, 1, BORDER);
	labels := array[6] of string;
	labels[0] = "ATTACK"; labels[1] = "MAGIC"; labels[2] = "PSYCHO";
	labels[3] = "ITEM"; labels[4] = "GUARD"; labels[5] = "FLEE";
	for(i = 0; i < 6; i++){
		hot := (mode == Flow->COMMAND && i == f.cmd) ||
			((mode == Flow->ABILITY || mode == Flow->ITEM || mode == Flow->TARGET) && i == f.cmd);
		drawCommand(b, l.commands[i], labels[i], hot);
	}
	if(mode == Flow->ABILITY || mode == Flow->ITEM){
		drawPanel(b, l.overlay);
		ids: list of string;
		if(mode == Flow->ABILITY)
			ids = flowmod->abilities(f);
		else
			ids = flowmod->items(f);
		rows := choices(l, len ids);
		maxrows := len rows - 1;
		i = 0;
		for(; ids != nil && i < maxrows; ids = tl ids){
			id := hd ids;
			label := id;
			desc := "";
			dcol := FG;
			ncol := GOLD;
			if(mode == Flow->ABILITY){
				ab := datamod->findability(g.cat, id);
				if(ab != nil){
					ct := ab.class;
					if(ab.cost > 0){
						if(battlemod->bothpools(g.cat, ab))
							ct = string ab.cost + " MP+" + string ab.cost + " PP";
						else if(ab.class == "magic")
							ct = string ab.cost + " MP";
						else if(ab.class == "psycho")
							ct = string ab.cost + " PP";
						else
							ct = ab.class + " " + string ab.cost;
						if(battlemod->gives(g.cat, ab) != nil)
							ct += "+HP";
					}
					label = ab.name + " [" + ct + "]";
					desc = ab.text;
					ef := datamod->findeffect(g.cat, ab.effect);
					if(ef != nil && ef.kind == Rules->WARD)
						desc = "Wards for " + string ef.turns + " turns.  " + desc;
					cb := battlemod->comboof(g.battle, battlemod->current(g.battle), id);
					if(cb != nil){
						desc = "+ " + cb.name + "!  " + cb.text;
						dcol = GOLD;
					}
					short := flowmod->lacks(f, id);
					if(short != ""){
						ncol = dcol = DIM;
						desc = "NOT ENOUGH " + short;
					}
				}
			}else{
				it := datamod->finditem(g.cat, id);
				if(it != nil){
					label = it.name;
					desc = it.text;
				}
			}
			orr := rows[i];
			d9->rect(b, orr.x, orr.y, orr.w, orr.h, CARD);
			if(orr.h >= 34){
				(name, ns) := plate(label, orr.w - 20);
				d9->text(b, orr.x + 10, orr.y + 5, ns, ncol, name);
				ds := 1;
				lines := 1;
				if(orr.h >= 58)
					ds = lines = 2;
				dy := orr.y + 24;
				for(dl := wrap(desc, (orr.w - 20) / (6*ds), lines); dl != nil; dl = tl dl){
					d9->text(b, orr.x + 10, dy, ds, dcol, hd dl);
					dy += 17;
				}
				i++;
				continue;
			}
			d9->text(b, orr.x + 10, orr.y + 2, 1, ncol, label);
			if(desc != ""){
				lw := d9->textwidth(label, 1);
				dx := orr.x + 18 + lw;
				avail := (orr.x + orr.w - 8 - dx) / 6;
				if(avail > 8){
					if(len desc > avail)
						desc = desc[0:avail - 2] + "..";
					d9->text(b, dx, orr.y + 2, 1, DIM, desc);
				}
			}
			i++;
		}
		if(i == 0){
			d9->text(b, l.overlayrows[0].x+10,
				l.overlayrows[0].y+4, 2, DIM, "(none available)");
		}
		# Always draw a clear clickable BACK row at the bottom of the overlay
		br := rows[maxrows];
		d9->rect(b, br.x, br.y, br.w, br.h, CARD2);
		d9->rect(b, br.x, br.y, 3, br.h, ACCENT);
		d9->text(b, br.x + 12, br.y + (br.h - 14)/2, 2, GOLD, "< BACK");
	}
	if(f.message != "" && (mode == Flow->ABILITY || mode == Flow->ITEM))
		d9->text(b, 12, l.command.y-22, 2, GOLD, f.message);
}

draw(b: ref Draw9->Batch, l: ref Layout, g: ref Game->State, ms: int)
{
	drawcommon(b, l, g, ms, 0);
}

draw3d(b: ref Draw9->Batch, l: ref Layout, g: ref Game->State, ms: int)
{
	drawcommon(b, l, g, ms, 1);
}

tap(l: ref Layout, g: ref Game->State, x, y: int): int
{
	inits();
	if(l == nil || g == nil || g.flow == nil || g.battle == nil)
		return 0;
	f := g.flow;
	mode := flowmod->modeof(f);
	if(mode == Flow->OVER)
		return 2;

	# Clicking any bottom command button always works—even from an empty submenu.
	for(i := 0; i < 6; i++){
		if(inrect(l.commands[i], x, y)){
			if(mode != Flow->COMMAND)
				flowmod->cancel(f);
			flowmod->command(f, i);
			if(flowmod->modeof(f) == Flow->OVER)
				return 2;
			return 1;
		}
	}

	if(mode == Flow->ABILITY || mode == Flow->ITEM){
		maxrows := len l.overlayrows - 1;
		# Explicit BACK row or tapping outside the overlay cancels cleanly
		if(inrect(l.overlayrows[maxrows], x, y) || !inrect(l.overlay, x, y)){
			flowmod->cancel(f);
			return 1;
		}
		ids: list of string;
		if(mode == Flow->ABILITY)
			ids = flowmod->abilities(f);
		else
			ids = flowmod->items(f);
		if(ids == nil){
			flowmod->cancel(f);
			return 1;
		}
		rows := choices(l, len ids);
		for(i = 0; ids != nil && i < len rows - 1; ids = tl ids){
			if(inrect(rows[i], x, y)){
				if(mode == Flow->ABILITY)
					flowmod->ability(f, hd ids);
				else
					flowmod->item(f, hd ids);
				if(flowmod->modeof(f) == Flow->OVER)
					return 2;
				return 1;
			}
			i++;
		}
		return 0;
	}
	if(mode == Flow->TARGET){
		for(i = 0; i < len l.units; i++)
			if(l.units[i].w > 0 && inrect(l.units[i], x, y)){
				# Another monster is selected first, and so named;
				# the one selected is chosen.
				if(i != f.target && enemy(g, i) && enemy(g, f.target) &&
					istarget(f, i)){
					f.target = i;
					return 1;
				}
				flowmod->target(f, i);
				if(flowmod->modeof(f) == Flow->OVER)
					return 2;
				return 1;
			}
	}
	return 0;
}

istarget(f: ref Flow->State, i: int): int
{
	for(l := flowmod->targets(f); l != nil; l = tl l)
		if(hd l == i)
			return 1;
	return 0;
}

enemy(g: ref Game->State, i: int): int
{
	return i >= 0 && i < len g.battle.units && g.battle.units[i] != nil &&
		g.battle.units[i].side == Battle->ENEMY;
}

inrect(r: Rect, x, y: int): int
{
	return x >= r.x && x < r.x+r.w && y >= r.y && y < r.y+r.h;
}
