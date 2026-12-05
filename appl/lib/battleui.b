implement BattleUI;

include "game.m";

include "creature.m";

include "battleui.m";

d9: Draw9;
creaturemod: Creature;
flowmod: Flow;
datamod: Data;
rulesmod: Rules;

BG:	con int 16r101018FF;
CARD:	con int 16r202030FF;
FG:	con int 16rE0D8C8FF;
DIM:	con int 16r807868FF;
ACCENT:	con int 16rC08040FF;
HPCOL:	con int 16rC05050FF;
MPCOL:	con int 16r5070C0FF;
PPCOL:	con int 16rA060B0FF;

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

layout(w, h: int, st: ref Battle->State): ref Layout
{
	if(w < 1) w = 1;
	if(h < 1) h = 1;
	header := rect(0, 0, w, 40);
	command := rect(0, h-60, w, 60);
	enemy := rect(0, 40, w, h/2-40);
	party := rect(0, h/2, w, h/2-60);
	cmds := array[6] of Rect;
	g := 6;
	bw := (w-7*g)/6;
	for(i := 0; i < 6; i++)
		cmds[i] = rect(g+i*(bw+g), command.y+8, bw, 44);
	units: array of Rect;
	if(st != nil){
		units = array[len st.units] of Rect;
		ey := enemy.y + 8;
		py := party.y + 8;
		for(i = 0; i < len st.units; i++){
			u := st.units[i];
			if(u == nil || u.side == Battle->PARTY){
				units[i] = rect(0, 0, 0, 0);
				continue;
			}
			units[i] = rect(8, ey, w/2-16, 30);
			ey += 34;
		}
		for(i = 0; i < len st.units; i++){
			u := st.units[i];
			if(u == nil || u.side != Battle->PARTY)
				continue;
			units[i] = rect(8, py, w/2-16, 30);
			py += 34;
		}
	}
	overlay := rect(8, party.y+8, w-16, party.h-16);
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

draw(b: ref Draw9->Batch, l: ref Layout, g: ref Game->State, ms: int)
{
	inits();
	if(b == nil || l == nil || g == nil || g.battle == nil || g.flow == nil)
		return;
	st := g.battle;
	f := g.flow;
	d9->rect(b, 0, 0, l.w, l.h, BG);
	d9->rect(b, 0, 0, l.w, 40, ACCENT);
	d9->text(b, 8, 8, 2, FG, "BATTLE  round " + string st.round);
	# Turn order strip in the header's right half.
	ox := l.w / 2;
	for(oi := 0; oi < len st.order && ox < l.w - 8; oi++){
		u := st.units[st.order[oi]];
		if(u == nil || u.c == nil)
			continue;
		label := u.c.name;
		if(len label > 9)
			label = label[0:9];
		col := FG;
		if(oi == st.turn)
			col = int 16rFFE0A0FF;
		d9->text(b, ox, 28, 1, col, label);
		ox += d9->textwidth(label, 1) + 8;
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
		d9->text(b, r.x, r.y, 1, col, u.c.name);
		if(u.side == Battle->PARTY){
			drawBar(b, rect(r.x, r.y+12, r.w, 7), u.c.hp,
				rulesmod->charmaxhp(u.c), HPCOL);
			drawBar(b, rect(r.x, r.y+21, r.w, 5), u.c.magic,
				rulesmod->charmaxmagic(u.c), MPCOL);
			drawBar(b, rect(r.x, r.y+28, r.w, 5), u.c.psycho,
				rulesmod->charmaxpsycho(u.c), PPCOL);
		}else
			drawBar(b, rect(r.x, r.y+12, r.w, 7), u.c.hp,
				rulesmod->charmaxhp(u.c), HPCOL);
	}

	# Procedural enemy silhouettes on the right of the enemy area.
	ne := 0;
	for(i = 0; i < len st.units; i++){
		u := st.units[i];
		if(u != nil && u.side == Battle->ENEMY && u.c != nil &&
			u.c.hp > 0)
			ne++;
	}
	if(ne > 0){
		ax := l.enemy.x + l.enemy.w * 45 / 100;
		aw := l.enemy.w - (ax - l.enemy.x) - 8;
		sw := aw / ne;
		ey := l.enemy.y + 6;
		eh := l.enemy.h - 12;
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
	labels := array[6] of string;
	labels[0] = "ATTACK"; labels[1] = "MAGIC"; labels[2] = "PSYCHO";
	labels[3] = "ITEM"; labels[4] = "GUARD"; labels[5] = "FLEE";
	for(i = 0; i < 6; i++){
		col := DIM;
		if(flowmod->modeof(f) == Flow->COMMAND && i == f.cmd)
			col = ACCENT;
		d9->rect(b, l.commands[i].x, l.commands[i].y,
			l.commands[i].w, l.commands[i].h, col);
		tw := d9->textwidth(labels[i], 1);
		d9->text(b, l.commands[i].x+(l.commands[i].w-tw)/2,
			l.commands[i].y+18, 1, FG, labels[i]);
	}
	mode := flowmod->modeof(f);
	if(mode == Flow->ABILITY || mode == Flow->ITEM){
		d9->rect(b, l.overlay.x, l.overlay.y, l.overlay.w,
			l.overlay.h, CARD);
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
			d9->text(b, l.overlayrows[i].x+6,
				l.overlayrows[i].y+7, 1, FG, label);
			i++;
		}
	}
	if(f.message != "")
		d9->text(b, 8, l.command.y-16, 1, DIM, f.message);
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
