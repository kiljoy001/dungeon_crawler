implement Flow;

include "flow.m";

battlemod: Battle;
rulesmod: Rules;
datamod: Data;

inits()
{
	if(battlemod == nil)
		battlemod = load Battle Battle->PATH;
	if(rulesmod == nil)
		rulesmod = load Rules Rules->PATH;
	if(datamod == nil)
		datamod = load Data Data->PATH;
}

appendstr(l: list of string, s: string): list of string
{
	if(l == nil)
		return s :: nil;
	return hd l :: appendstr(tl l, s);
}

hasstr(l: list of string, s: string): int
{
	for(; l != nil; l = tl l)
		if(hd l == s)
			return 1;
	return 0;
}

appendint(l: list of int, n: int): list of int
{
	if(l == nil)
		return n :: nil;
	return hd l :: appendint(tl l, n);
}

appendel(a, b: list of ref Battle->Event): list of ref Battle->Event
{
	if(a == nil)
		return b;
	return hd a :: appendel(tl a, b);
}

new(st: ref Battle->State): ref State
{
	inits();
	f := ref State(st, COMMAND, Battle->ATTACK, -1, "", "", "");
	if(st != nil && battlemod != nil){
		# Let any enemy that is already first take its turn.  The
		# bound is an invariant guard: a normal settle sees at most
		# one turn per combatant.  A broken Battle module must not be
		# able to hang the UI.
		limit := len(st.units) + 2;
		for(n := 0; n < limit; n++){
			i := battlemod->current(st);
			if(i < 0 || battlemod->side(st, i) != Battle->ENEMY)
				break;
			battlemod->enemyact(st);
		}
		if(st.result != Battle->ONGOING)
			f.mode = OVER;
	}
	return f;
}

modeof(f: ref State): int
{
	if(f == nil)
		return OVER;
	return f.mode;
}

current(f: ref State): int
{
	inits();
	if(f == nil || f.st == nil)
		return -1;
	return battlemod->current(f.st);
}

actor(f: ref State): int
{
	return current(f);
}

inrange(st: ref Battle->State, i: int): int
{
	return st != nil && i >= 0 && i < len st.units && st.units[i] != nil;
}

bagids(f: ref State): list of string
{
	out: list of string;
	if(f == nil || f.st == nil || f.st.bag == nil)
		return out;
	for(l := f.st.bag.stacks; l != nil; l = tl l){
		(id, n) := hd l;
		if(n > 0)
			out = appendstr(out, id);
	}
	return out;
}

abilities(f: ref State): list of string
{
	inits();
	out: list of string;
	if(f == nil || f.st == nil || f.mode != ABILITY)
		return out;
	i := current(f);
	if(i < 0)
		return out;
	u := f.st.units[i];
	seen: list of string;
	# Starting abilities first, then anything the stats have unlocked.
	for(l := u.abilities; l != nil; l = tl l){
		ab := datamod->findability(f.st.cat, hd l);
		if(ab == nil)
			continue;
		if(ab.scope == "explore")
			continue;
		if(ab.owner != "" && !rulesmod->classmatch(ab.owner, u.c.calling))
			continue;
		if(f.cmd == Battle->MAGIC && ab.class != "magic")
			continue;
		if(f.cmd == Battle->PSYCHO && ab.class != "psycho" && ab.class != "physical")
			continue;
		if(f.cmd == Battle->MAGIC && u.c.magic < ab.cost)
			continue;
		if(f.cmd == Battle->MAGIC && ab.id == "soulfire-ruin" && u.c.psycho < ab.cost)
			continue;
		if(f.cmd == Battle->PSYCHO && ab.class == "psycho" && u.c.psycho < ab.cost)
			continue;
		if(!rulesmod->canuse(u.c, ab))
			continue;
		out = appendstr(out, ab.id);
		seen = ab.id :: seen;
	}
	for(al := f.st.cat.abilities; al != nil; al = tl al){
		ab := hd al;
		if(ab == nil || hasstr(seen, ab.id))
			continue;
		if(ab.scope == "explore")
			continue;
		if(ab.owner != "" && !rulesmod->classmatch(ab.owner, u.c.calling))
			continue;
		# No requirement and no innate link means enemy-only (bite).
		if(ab.requires == nil && u.c.innate != ab.id)
			continue;
		if(f.cmd == Battle->MAGIC && ab.class != "magic")
			continue;
		if(f.cmd == Battle->PSYCHO && ab.class != "psycho" && ab.class != "physical")
			continue;
		if(f.cmd == Battle->MAGIC && u.c.magic < ab.cost)
			continue;
		if(f.cmd == Battle->MAGIC && ab.id == "soulfire-ruin" && u.c.psycho < ab.cost)
			continue;
		if(f.cmd == Battle->PSYCHO && ab.class == "psycho" && u.c.psycho < ab.cost)
			continue;
		if(!rulesmod->canuse(u.c, ab))
			continue;
		out = appendstr(out, ab.id);
	}
	return out;
}

items(f: ref State): list of string
{
	inits();
	out: list of string;
	if(f == nil || f.st == nil || f.mode != ITEM)
		return out;
	for(l := bagids(f); l != nil; l = tl l){
		it := datamod->finditem(f.st.cat, hd l);
		if(it != nil && it.use != "" && it.use != "recall")
			out = appendstr(out, it.id);
	}
	return out;
}

targets(f: ref State): list of int
{
	inits();
	out: list of int;
	if(f == nil || f.st == nil || f.mode != TARGET)
		return out;
	i := current(f);
	if(i < 0)
		return out;
	st := f.st;
	u := st.units[i];
	want := "enemy";
	if(f.cmd == Battle->ITEM){
		it := datamod->finditem(st.cat, f.item);
		if(it != nil && !hasprefix(it.use, "bomb:"))
			want = "ally";
	}else if(f.cmd == Battle->MAGIC || f.cmd == Battle->PSYCHO){
		ab := datamod->findability(st.cat, f.ability);
		if(ab != nil && (ab.target == "ally" ||
			ab.target == "ally-down"))
			want = "ally";
	}
	downok := 0;
	if(f.cmd == Battle->ITEM){
		it := datamod->finditem(st.cat, f.item);
		if(it != nil && it.use == "revive")
			downok = 1;
	}else if(f.cmd == Battle->MAGIC || f.cmd == Battle->PSYCHO){
		ab := datamod->findability(st.cat, f.ability);
		if(ab != nil && ab.target == "ally-down")
			downok = 1;
	}
	for(j := 0; j < len st.units; j++){
		v := st.units[j];
		if(v == nil)
			continue;
		if(want == "enemy" && v.side != u.side && v.c.hp > 0)
			out = appendint(out, j);
		if(want == "ally" && v.side == u.side &&
			(v.c.hp > 0 || downok))
			out = appendint(out, j);
	}
	return out;
}

hasprefix(s, p: string): int
{
	return len s >= len p && s[0:len p] == p;
}

runaction(f: ref State, a: ref Battle->Action): list of ref Battle->Event
{
	evs: list of ref Battle->Event;
	if(f == nil || f.st == nil)
		return evs;
	err := battlemod->valid(f.st, a);
	if(err != nil){
		f.message = err;
		return evs;
	}
	evs = battlemod->act(f.st, a);
	limit := len(f.st.units) + 2;
	for(n := 0; n < limit; n++){
		i := battlemod->current(f.st);
		if(i < 0 || battlemod->side(f.st, i) != Battle->ENEMY)
			break;
		evs = appendel(evs, battlemod->enemyact(f.st));
		if(n == limit - 1)
			f.message = "enemy turn limit";
	}
	if(battlemod->result(f.st) != Battle->ONGOING){
		f.mode = OVER;
		f.message = "battle over";
	}else{
		f.mode = COMMAND;
		f.ability = "";
		f.item = "";
		f.target = -1;
		f.message = "";
	}
	return evs;
}

command(f: ref State, cmd: int): list of ref Battle->Event
{
	inits();
	evs: list of ref Battle->Event;
	if(f == nil || f.st == nil)
		return evs;
	if(f.mode == OVER)
		return evs;
	i := current(f);
	if(i < 0 || battlemod->side(f.st, i) != Battle->PARTY){
		f.message = "not the party's turn";
		return evs;
	}
	f.cmd = cmd;
	f.ability = "";
	f.item = "";
	f.target = -1;
	case cmd {
	Battle->ATTACK =>
		f.mode = TARGET;
		f.message = "choose target";
		ts := targets(f);
		if(ts != nil)
			f.target = hd ts;
	Battle->MAGIC or Battle->PSYCHO =>
		f.mode = ABILITY;
		f.message = "choose ability";
	Battle->ITEM =>
		f.mode = ITEM;
		f.message = "choose item";
	Battle->GUARD or Battle->FLEE =>
		return runaction(f, ref Battle->Action(cmd, "", "", i));
	* =>
		f.message = "unknown command";
	}
	return evs;
}

ability(f: ref State, id: string): list of ref Battle->Event
{
	inits();
	evs: list of ref Battle->Event;
	if(f == nil || f.st == nil || f.mode != ABILITY)
		return evs;
	ab := datamod->findability(f.st.cat, id);
	if(ab == nil){
		f.message = "no such ability";
		return evs;
	}
	f.ability = id;
	if(ab.target == "self" || ab.target == "all-enemies" ||
		ab.target == "all-allies"){
		i := current(f);
		akind := f.cmd;
		if(ab.class == "physical")
			akind = Battle->ATTACK;
		return runaction(f, ref Battle->Action(akind, id, "", i));
	}
	f.mode = TARGET;
	f.message = "choose target";
	ts := targets(f);
	if(ts != nil)
		f.target = hd ts;
	return evs;
}

item(f: ref State, id: string): list of ref Battle->Event
{
	inits();
	evs: list of ref Battle->Event;
	if(f == nil || f.st == nil || f.mode != ITEM)
		return evs;
	it := datamod->finditem(f.st.cat, id);
	if(it == nil || it.use == ""){
		f.message = "cannot use that item";
		return evs;
	}
	f.item = id;
	f.mode = TARGET;
	f.message = "choose target";
	ts := targets(f);
	if(ts != nil)
		f.target = hd ts;
	return evs;
}

target(f: ref State, i: int): list of ref Battle->Event
{
	inits();
	evs: list of ref Battle->Event;
	if(f == nil || f.st == nil || f.mode != TARGET)
		return evs;
	ok := 0;
	for(l := targets(f); l != nil; l = tl l)
		if(hd l == i)
			ok = 1;
	if(!ok){
		f.message = "bad target";
		return evs;
	}
	akind := f.cmd;
	if(f.ability != ""){
		ab := datamod->findability(f.st.cat, f.ability);
		if(ab != nil && ab.class == "physical")
			akind = Battle->ATTACK;
	}
	return runaction(f, ref Battle->Action(akind, f.ability, f.item, i));
}

cancel(f: ref State): int
{
	inits();
	if(f == nil)
		return OVER;
	if(f.mode == TARGET || f.mode == ABILITY || f.mode == ITEM){
		f.mode = COMMAND;
		f.ability = "";
		f.item = "";
		f.target = -1;
		f.message = "";
	}
	return f.mode;
}
