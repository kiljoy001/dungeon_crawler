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
	f := ref State(st, COMMAND, Battle->ATTACK, -1, "", "", "", nil);
	if(st != nil && battlemod != nil)
		turnmode(f);
	return f;
}

# Whose turn it is decides what can be done: a hero's waits for a command
# and a foe's for foe().
turnmode(f: ref State)
{
	f.mode = COMMAND;
	if(battlemod->result(f.st) != Battle->ONGOING){
		f.mode = OVER;
		return;
	}
	i := battlemod->current(f.st);
	if(i >= 0 && battlemod->side(f.st, i) == Battle->ENEMY)
		f.mode = FOES;
}

# The turn of the one foe who is next.
foe(f: ref State): list of ref Battle->Event
{
	inits();
	if(f == nil || f.st == nil || f.mode != FOES)
		return nil;
	evs := battlemod->enemyact(f.st);
	f.message = "";
	turnmode(f);
	if(f.mode == OVER)
		f.message = "battle over";
	return evs;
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

# What the hero whose turn it is lacks to use a move: "MP", "PP" or "" for
# nothing.  A move they know but cannot pay for is listed all the same.
lacks(f: ref State, id: string): string
{
	inits();
	if(f == nil || f.st == nil)
		return "";
	i := current(f);
	ab := datamod->findability(f.st.cat, id);
	if(i < 0 || ab == nil)
		return "";
	c := f.st.units[i].c;
	if(ab.class == "magic" && c.magic < ab.cost)
		return "MP";
	if((ab.class == "psycho" || battlemod->bothpools(f.st.cat, ab)) &&
		c.psycho < ab.cost)
		return "PP";
	if(battlemod->gives(f.st.cat, ab) != nil && c.hp < 2)
		return "HP";
	return "";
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
		if(!battlemod->armed(f.st, u.c, ab))
			continue;
		if(!rulesmod->canuse(u.c, ab) || rulesmod->outgrown(f.st.cat.abilities, u.c, ab))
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
		if(!battlemod->armed(f.st, u.c, ab))
			continue;
		if(!rulesmod->canuse(u.c, ab) || rulesmod->outgrown(f.st.cat.abilities, u.c, ab))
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
	standok := 1;	# those who stand may be aimed at
	if(f.cmd == Battle->ITEM){
		it := datamod->finditem(st.cat, f.item);
		if(it != nil && rulesmod->raising(it.use) > 0){
			downok = 1;
			standok = 0;
		}
	}else if(f.cmd == Battle->MAGIC || f.cmd == Battle->PSYCHO){
		ab := datamod->findability(st.cat, f.ability);
		if(ab != nil && ab.target == "ally-down")
			downok = 1;
		if(battlemod->gives(st.cat, ab) != nil)
			standok = 0;
	}
	for(j := 0; j < len st.units; j++){
		v := st.units[j];
		if(v == nil)
			continue;
		if(want == "enemy" && v.side != u.side && v.c.hp > 0 &&
			(f.cmd == Battle->ITEM || battlemod->reaches(st, i, f.ability, j)))
			out = appendint(out, j);
		if(want == "ally" && v.side == u.side &&
			((v.c.hp > 0 && standok) || (v.c.hp <= 0 && downok)))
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
	f.did = a;
	evs = battlemod->act(f.st, a);
	turnmode(f);
	if(f.mode == OVER)
		f.message = "battle over";
	else{
		f.ability = "";
		f.item = "";
		f.target = -1;
		f.message = "";
		for(cl := f.st.cat.combos; cl != nil; cl = tl cl)
			if((hd cl).id == f.st.combo)
				f.message = whomet(f.st) + (hd cl).name + "!";
	}
	return evs;
}

# The names of those whose skills have just met: "Lamard + Marela: ".
whomet(st: ref Battle->State): string
{
	s := "";
	for(l := st.met; l != nil; l = tl l){
		if(!inrange(st, hd l))
			continue;
		if(s != "")
			s += " + ";
		s += st.units[hd l].c.name;
	}
	if(s != "")
		s += ": ";
	return s;
}

command(f: ref State, cmd: int): list of ref Battle->Event
{
	inits();
	evs: list of ref Battle->Event;
	if(f == nil || f.st == nil)
		return evs;
	if(f.mode == OVER || f.mode == FOES)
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
	short := lacks(f, id);
	if(short != ""){
		f.message = "not enough " + short + " for " + ab.name;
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
	else if(battlemod->gives(f.st.cat, ab) != nil){
		f.mode = ABILITY;
		f.ability = "";
		f.message = "no one is down";
	}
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
	else if(rulesmod->raising(it.use) > 0){
		f.mode = ITEM;
		f.item = "";
		f.message = "no one is down";
	}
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
		if(i >= 0 && i < len f.st.units && f.st.units[i] != nil &&
			f.st.units[i].c.hp > 0 && battlemod->covered(f.st, i))
			f.message = "the front row is in the way";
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
