implement BattleUI;

include "game.m";

include "creature.m";

include "battleui.m";

d9: Draw9;
creaturemod: Creature;
flowmod: Flow;
datamod: Data;
rulesmod: Rules;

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
	if(flowmod == nil)
		flowmod = load Flow Flow->PATH;
	if(datamod == nil)
		datamod = load Data Data->PATH;
	if(rulesmod == nil)
		rulesmod = load Rules Rules->PATH;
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

drawPanel(b: ref Draw9->Batch, r: Rect)
{
	if(b == nil)
		return;
	d9->rect(b, r.x, r.y, r.w, r.h, PANEL);
	d9->rect(b, r.x, r.y, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
}

drawHeader(b: ref Draw9->Batch, w: int, title: string)
{
	if(b == nil)
		return;
	d9->rect(b, 0, 0, w, 44, BG);
	d9->rect(b, 0, 42, w, 2, ACCENT);
	d9->text(b, 16, 14, 2, GOLD, title);
}

drawCommand(b: ref Draw9->Batch, r: Rect, label: string, hot: int)
{
	if(b == nil)
		return;
	d9->rect(b, r.x, r.y, r.w, r.h, CARD);
	d9->rect(b, r.x, r.y, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y + r.h - 1, r.w, 1, BORDER);
	d9->rect(b, r.x, r.y, 1, r.h, BORDER);
	d9->rect(b, r.x + r.w - 1, r.y, 1, r.h, BORDER);
	if(hot)
		d9->rect(b, r.x, r.y, 3, r.h, ACCENT);
	col := FG;
	if(hot)
		col = GOLD;
	tw := d9->textwidth(label, 2);
	d9->text(b, r.x + (r.w - tw)/2, r.y + (r.h - 14)/2,
		2, col, label);
}

layout(w, h: int, st: ref Battle->State): ref Layout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	header := rect(0, 0, w, 44);
	command := rect(0, h-70, w, 70);
	enemy := rect(10, 52, w*45/100, h/2-62);
	party := rect(10, h/2+4, w*45/100, h/2-80);
	cmds := array[6] of Rect;
	g := 8;
	bw := (w-7*g)/6;
	for(i := 0; i < 6; i++)
		cmds[i] = rect(g+i*(bw+g), command.y+10, bw, 50);
	units: array of Rect;
	if(st != nil){
		units = array[len st.units] of Rect;
		ey := enemy.y + 24;
		py := party.y + 24;
		for(i = 0; i < len st.units; i++){
			u := st.units[i];
			if(u == nil || u.side == Battle->PARTY){
				units[i] = rect(0, 0, 0, 0);
				continue;
			}
			units[i] = rect(enemy.x + 10, ey,
				enemy.w*42/100, 36);
			ey += 42;
		}
		for(i = 0; i < len st.units; i++){
			u := st.units[i];
			if(u == nil || u.side != Battle->PARTY)
				continue;
			units[i] = rect(party.x + 10, py, party.w - 20, 38);
			py += 42;
		}
	}
	overlay := rect(party.x, party.y+4, party.w, party.h-8);
	orows := array[10] of Rect;
	oh := (overlay.h-20)/10;
	if(oh < 12) oh = 12;
	for(i = 0; i < 10; i++)
		orows[i] = rect(overlay.x, overlay.y+i*(oh+2), overlay.w, oh);
	return ref Layout(w, h, header, enemy, party, command, overlay,
		cmds, units, orows);
}

drawBar(b: ref Draw9->Batch, r: Rect, cur, maxv: int, col: int)
{
	d9->rect(b, r.x, r.y, r.w, r.h, DIM);
	if(maxv > 0 && cur > 0)
		d9->rect(b, r.x, r.y, r.w*max(0,cur)/maxv, r.h, col);
}

drawBackdrop(b: ref Draw9->Batch, w, h, floorY: int)
{
	if(b == nil)
		return;
	d9->rect(b, 0, 0, w, h, int 16r090C12FF);
	# Rough vault masonry.
	rowh := 58;
	for(ry := 44; ry < floorY; ry += rowh){
		bw := 112;
		off := ((ry/rowh) % 2) * bw/2;
		for(rx := -off; rx < w; rx += bw){
			c := int 16r161C26FF;
			if(((rx/bw) + (ry/rowh)) % 2 == 0)
				c = int 16r1A2230FF;
			d9->rect(b, rx, ry, bw - 2, rowh - 2, c);
			d9->rect(b, rx + 2, ry + 2, bw - 6, 2,
				int 16r263040FF);
		}
	}
	# Torches on the right-hand wall.
	for(ti := 0; ti < 2; ti++){
		tx := w*3/4 + ti*120;
		ty := 130 + ti*150;
		d9->rect(b, tx - 2, ty, 4, 30, int 16r2A1A10FF);
		d9->rect(b, tx - 8, ty - 10, 16, 13,
			int 16r8A4A20FF);
		d9->rect(b, tx - 5, ty - 7, 10, 8,
			int 16rF0A040FF);
		d9->rect(b, tx - 2, ty - 5, 4, 5,
			int 16rF8E090FF);
		d9->rect(b, tx - 14, ty - 16, 28, 3,
			int 16r5A3018FF);
	}
	d9->rect(b, 0, floorY, w, 1, BORDER);
}

draw(b: ref Draw9->Batch, l: ref Layout, g: ref Game->State, ms: int)
{
	inits();
	if(b == nil || l == nil || g == nil || g.battle == nil || g.flow == nil)
		return;
	st := g.battle;
	f := g.flow;
	drawBackdrop(b, l.w, l.h, l.party.y - 4);
	drawHeader(b, l.w, "BATTLE  -  ROUND " + string st.round);
	drawPanel(b, l.enemy);
	drawPanel(b, l.party);
	d9->text(b, l.enemy.x + 10, l.enemy.y + 6, 1, DIM, "ENEMIES");
	d9->text(b, l.party.x + 10, l.party.y + 6, 1, DIM, "PARTY");

	# Turn order strip in the header's right half.
	ox := l.w / 2;
	d9->text(b, ox, 30, 1, DIM, "ORDER");
	ox += 6 * 6 + 8;
	for(oi := 0; oi < len st.order && ox < l.w - 8; oi++){
		u := st.units[st.order[oi]];
		if(u == nil || u.c == nil)
			continue;
		label := u.c.name;
		if(len label > 8)
			label = label[0:8];
		col := FG;
		if(oi == st.turn)
			col = int 16rFFE0A0FF;
		d9->text(b, ox, 30, 1, col, label);
		ox += d9->textwidth(label, 1) + 10;
	}
	for(i := 0; i < len st.units; i++){
		u := st.units[i];
		if(u == nil || u.c == nil)
			continue;
		r := l.units[i];
		if(r.w == 0)
			continue;
		col := FG;
		if(flowmod->modeof(f) == Flow->TARGET && i == f.target)
			col = ACCENT;
		d9->text(b, r.x, r.y, 2, col, u.c.name);
		bw := r.w - 8;
		if(u.side == Battle->PARTY){
			hv := string u.c.hp + "/" + string rulesmod->charmaxhp(u.c);
			vw := d9->textwidth(hv, 1);
			d9->text(b, r.x + r.w - vw, r.y + 1, 1, DIM, hv);
			drawBar(b, rect(r.x, r.y+18, bw, 6), u.c.hp,
				rulesmod->charmaxhp(u.c), HPCOL);
			drawBar(b, rect(r.x, r.y+26, bw, 4), u.c.magic,
				rulesmod->charmaxmagic(u.c), MPCOL);
			drawBar(b, rect(r.x, r.y+32, bw, 4), u.c.psycho,
				rulesmod->charmaxpsycho(u.c), PPCOL);
		}else{
			hv := string u.c.hp + "/" + string rulesmod->charmaxhp(u.c);
			vw := d9->textwidth(hv, 1);
			d9->text(b, r.x + r.w - vw, r.y + 1, 1, DIM, hv);
			drawBar(b, rect(r.x, r.y+18, bw, 6), u.c.hp,
				rulesmod->charmaxhp(u.c), HPCOL);
		}
	}

	# Procedural enemy silhouettes on the right of the enemy panel.
	ne := 0;
	for(i = 0; i < len st.units; i++){
		u := st.units[i];
		if(u != nil && u.side == Battle->ENEMY && u.c != nil &&
			u.c.hp > 0)
			ne++;
	}
	if(ne > 0){
		ax := l.enemy.x + l.enemy.w*48/100;
		aw := l.enemy.w*52/100 - 12;
		sw := aw / ne;
		ey := l.enemy.y + 24;
		eh := l.enemy.h - 34;
		k := 0;
		for(i = 0; i < len st.units; i++){
			u := st.units[i];
			if(u == nil || u.side != Battle->ENEMY || u.c == nil ||
				u.c.hp <= 0)
				continue;
			sx := ax + k*sw;
			seed := i*131 + len u.c.name;
			creaturemod->draw(b, sx, ey, sw, eh, u.shape,
				seed, ms);
			k++;
		}
	}
	d9->rect(b, 0, l.command.y, l.w, l.command.h, PANEL);
	d9->rect(b, 0, l.command.y, l.w, 1, BORDER);
	labels := array[6] of string;
	labels[0] = "ATTACK"; labels[1] = "MAGIC"; labels[2] = "PSYCHO";
	labels[3] = "ITEM"; labels[4] = "GUARD"; labels[5] = "FLEE";
	for(i = 0; i < 6; i++)
		drawCommand(b, l.commands[i], labels[i],
			flowmod->modeof(f) == Flow->COMMAND && i == f.cmd);
	mode := flowmod->modeof(f);
	if(mode == Flow->ABILITY || mode == Flow->ITEM){
		drawPanel(b, l.overlay);
		ids: list of string;
		if(mode == Flow->ABILITY)
			ids = flowmod->abilities(f);
		else
			ids = flowmod->items(f);
		i = 0;
		for(; ids != nil && i < len l.overlayrows; ids = tl ids){
			id := hd ids;
			label := id;
			if(mode == Flow->ABILITY){
				ab := datamod->findability(g.cat, id);
				if(ab != nil)
					label = ab.name + "  " + ab.class + " " +
						string ab.cost;
			}else{
				it := datamod->finditem(g.cat, id);
				if(it != nil)
					label = it.name;
			}
			d9->text(b, l.overlayrows[i].x+10,
				l.overlayrows[i].y+3, 2, FG, label);
			i++;
		}
	}
	if(f.message != "")
		d9->text(b, 12, l.command.y-22, 2, DIM, f.message);
}

tap(l: ref Layout, g: ref Game->State, x, y: int): int
{
	inits();
	if(l == nil || g == nil || g.flow == nil || g.battle == nil)
		return 0;
	f := g.flow;
	mode := flowmod->modeof(f);
	if(mode == Flow->COMMAND){
		for(i := 0; i < 6; i++)
			if(inrect(l.commands[i], x, y)){
				flowmod->command(f, i);
				if(flowmod->modeof(f) == Flow->OVER)
					return 2;
				return 1;
			}
		return 0;
	}
	if(mode == Flow->ABILITY || mode == Flow->ITEM){
		ids: list of string;
		if(mode == Flow->ABILITY)
			ids = flowmod->abilities(f);
		else
			ids = flowmod->items(f);
		for(i := 0; ids != nil && i < len l.overlayrows; ids = tl ids){
			if(inrect(l.overlayrows[i], x, y)){
				if(mode == Flow->ABILITY)
					flowmod->ability(f, hd ids);
				else
					flowmod->item(f, hd ids);
				return 1;
			}
			i++;
		}
		return 0;
	}
	if(mode == Flow->TARGET){
		for(i := 0; i < len l.units; i++)
			if(l.units[i].w > 0 && inrect(l.units[i], x, y)){
				flowmod->target(f, i);
				if(flowmod->modeof(f) == Flow->OVER)
					return 2;
				return 1;
			}
	}
	return 0;
}

inrect(r: Rect, x, y: int): int
{
	return x >= r.x && x < r.x+r.w && y >= r.y && y < r.y+r.h;
}
