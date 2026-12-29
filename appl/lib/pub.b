implement Pub;

include "sys.m";
	sys: Sys;

include "save.m";
	rules: Rules;
	vtab: Vtab;

include "history.m";
	history: History;

include "spice.m";
	spice: Spice;

include "pub.m";

rngmod: Rng;

inits()
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
	if(rules == nil)
		rules = load Rules Rules->PATH;
	if(vtab == nil)
		vtab = load Vtab Vtab->PATH;
	if(spice == nil)
		spice = load Spice Spice->PATH;
	if(history == nil)
		history = load History History->PATH;
}

REGULARS := array[] of { "hunter", "delver", "gambler", "singer", "clerk" };

name(id: string): string
{
	case id {
	"" =>	return "Corm of the Low Lantern";
	"hunter" =>	return "Sabra the Hunter";
	"delver" =>	return "Old Garrick";
	"gambler" =>	return "Fenn Lucky";
	"singer" =>	return "Tansy Reed";
	"clerk" =>	return "Osric the Clerk";
	}
	return "a stranger";
}

present(seed: big, day: int): list of string
{
	inits();
	r := rngmod->new(seed * big 131 + big day * big 7349 + big 41);
	out := rngmod->range(r, len REGULARS);	# this one is out
	out2 := out;
	if(coin(r))
		out2 = (out + 1 + rngmod->range(r, len REGULARS - 1)) % len REGULARS;
	l: list of string;
	for(i := len REGULARS - 1; i >= 0; i--)
		if(i != out && i != out2)
			l = REGULARS[i] :: l;
	return l;
}

# Heads or tails, not by the low bit, which goes with the seed's.
coin(r: ref Rng->State): int
{
	return rngmod->range(r, 1 << 20) >> 19;
}

oneof(l: array of string, n: int): string
{
	if(n < 0)
		n = -n;
	return l[n % len l];
}

greet(id: string, party: array of ref Save->Member, n: int): string
{
	down := "";
	lead := "";
	for(i := 0; i < len party; i++)
		if(party[i] != nil && party[i].c != nil){
			if(lead == "")
				lead = party[i].c.name;
			if(down == "" && party[i].c.hp <= 0)
				down = party[i].c.name;
		}
	case id {
	"hunter" =>
		if(down != "")
			return "Something got " + down + ".  Tell me what, and I'll tell you what gets it back.";
		return oneof(array[] of {
			"Sit where I can see the door.",
			"I hunt for the guild.  I drink for myself.",
			"You smell of the stair.  Which floor?" }, n);
	"delver" =>
		if(down != "")
			return "Don't leave " + down + " like that.  I left someone like that, once.";
		return oneof(array[] of {
			"I went down with six.  Sit.  There's room, now.",
			"The lamp stays lit.  I don't sit in the dark any more.",
			"You're the ones going down?  You all look so young." }, n);
	"gambler" =>
		return oneof(array[] of {
			"Pick a card.  No?  Then buy me a drink, and I'll tell you something worth more.",
			"I never lie, friend.  I only round up.",
			"There's gold down there, and I know where.  Would this face mislead you?" }, n);
	"singer" =>
		if(lead != "" && n % 2)
			return lead + "!  I was just making you up.  Come and correct me.";
		return oneof(array[] of {
			"Every song needs a hero, and a drink.  I have the one, nearly.",
			"Sit!  I've a verse about you, but nothing rhymes yet." }, n);
	"clerk" =>
		return oneof(array[] of {
			"Mind the papers.  They are in order.  It is not an order you would see.",
			"Oh!  I thought you were a bill.",
			"This town has written everything down, and read none of it." }, n);
	}
	if(down != "")
		return "Put " + down + " by the fire.  It won't cure them, but it's warm.  What'll the rest of you have?";
	return oneof(array[] of {
		"Evening.  What'll it be?  It's all strong, and it all bites back.",
		"Mind your heads on the lantern.  Everybody does, once.",
		"Drink it here or take it down with you.  The regulars talk, if you wet their tongues." }, n);
}

spent(id: string): string
{
	case id {
	"hunter" =>	return "That's all the guild has.  Go and find me something new.";
	"delver" =>	return "No more tonight.  They're listening, when I talk too long.";
	"gambler" =>	return "You've cleaned me out!  That's my line, usually.";
	"singer" =>	return "I'm dry of songs.  Go and do something, so I have one.";
	"clerk" =>	return "I have told you everything that is filed.  The rest is under the table.";
	}
	return "That's the lot.";
}

round(level: int): int
{
	n := 4 + 2 * level;
	if(n > 60)
		n = 60;
	return n;
}

# ---- what other parties did ----------------------------------------

DEEP: con 8;

newdeed(cat: ref Data->Catalog, r: ref Rng->State, day: int): ref Deed
{
	d := ref Deed;
	d.kind = FELL;
	case rngmod->range(r, 10) {
	0 to 2 =>	d.kind = SLEW;
	3 or 4 =>	d.kind = FLED;
	5 or 6 =>	d.kind = HOARD;
	}
	d.seed = 1 + rngmod->range(r, 1 << 30);
	d.who = spice->person(r);
	d.size = 3 + rngmod->range(r, 2);
	d.left = d.size;
	case d.kind {
	FELL =>	d.left = 0;
	FLED =>	d.left = 1 + rngmod->range(r, d.size - 1);
	SLEW =>	d.left = d.size - rngmod->range(r, 2);
	}
	# the upper floors have the most feet on them
	a := rngmod->range(r, DEEP);
	b := rngmod->range(r, DEEP);
	if(b < a)
		a = b;
	d.depth = 1 + a;
	d.foe = foeof(cat, r);
	d.ours = 0;
	d.day = day;
	return d;
}

# Any beast but the vault's own masters, who are still down there.
foeof(cat: ref Data->Catalog, r: ref Rng->State): string
{
	n := 0;
	who := "something large";
	for(l := cat.enemies; l != nil; l = tl l){
		e := hd l;
		if(e.boss)
			continue;
		n++;
		if(rngmod->range(r, n) == 0)
			who = e.name;
	}
	return who;
}

world(cat: ref Data->Catalog, seed: big, day: int): list of ref Deed
{
	inits();
	if(cat == nil)
		return nil;
	out: list of ref Deed;
	for(d := day - DAYS + 1; d <= day; d++)
		for(i := 0; i < 4; i++){
			r := rngmod->new(seed * big 1009 + big (d + 100) * big 9176 + big i * big 31 + big 5);
			out = newdeed(cat, r, d) :: out;
		}
	return out;
}

prize(cat: ref Data->Catalog, seed, depth: int): ref Rules->Item
{
	inits();
	if(cat == nil)
		return nil;
	best := 1 + depth / 3;
	if(best > 3)
		best = 3;
	r := rngmod->new(big seed * big 17 + big 3);
	found: ref Rules->Item;
	n := 0;
	for(l := cat.items; l != nil; l = tl l){
		it := hd l;
		t := it.tier;
		if(t < 1)
			t = 1;
		if(it.generated || it.slot == "" || it.price <= 0 || t != best)
			continue;
		n++;
		if(rngmod->range(r, n) == 0)
			found = it;
	}
	return found;
}

# ---- how it is told --------------------------------------------------

nth(n: int): string
{
	w := array[] of { "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth" };
	if(n < 1 || n > len w)
		return "deepest";
	return w[n - 1];
}

number(n: int): string
{
	w := array[] of { "none", "one", "two", "three", "four" };
	if(n < 0 || n >= len w)
		return string n;
	return w[n];
}

capital(s: string): string
{
	if(s != "" && s[0] >= 'a' && s[0] <= 'z')
		s[0] += 'A' - 'a';
	return s;
}

lower(s: string): string
{
	for(i := 0; i < len s; i++)
		if(s[i] >= 'A' && s[i] <= 'Z')
			s[i] += 'a' - 'A';
	return s;
}

# A thing with the article it wants: "a rust hound", "the Ash Warden",
# "pilgrim sandals".
some(s: string): string
{
	if(s == "")
		return "something";
	l := lower(s);
	if(len l > 4 && l[0:4] == "the ")
		return "the " + l[4:];
	if(len l > 10 && l[0:10] == "something ")
		return l;
	if(len l > 2 && l[len l - 1] == 's' && l[len l - 2] != 's' && l[len l - 2] != '\'')
		return l;
	case l[0] {
	'a' or 'e' or 'i' or 'o' or 'u' =>	return "an " + l;
	}
	return "a " + l;
}

topicof(d: ref Deed): string
{
	if(!d.ours && (d.kind == FELL || d.kind == HOARD))
		return "cache:" + string d.depth + ":" + string d.seed;
	return "deed:" + string d.seed;
}

heard(told: list of string, topic: string): int
{
	for(; told != nil; told = tl told)
		if(hd told == topic)
			return 1;
	return 0;
}

wants(id: string, d: ref Deed): int
{
	case id {
	"hunter" =>	return d.kind == SLEW || d.kind == FLED;
	"delver" =>	return d.kind == FELL && !d.ours;
	"gambler" =>	return (d.kind == HOARD || d.kind == FELL) && !d.ours;
	"singer" =>	return d.kind == SLEW || d.ours;
	}
	return 0;
}

tale(cat: ref Data->Catalog, ch: ref History->Chronicle, id: string,
	deeds: list of ref Deed, told: list of string, seed: big, day, n: int): ref Tale
{
	inits();
	if(cat == nil)
		return nil;
	h := 7;
	for(i := 0; i < len id; i++)
		h = h * 31 + id[i];
	r := rngmod->new(seed * big 271 + big day * big 6151 + big n * big 97 + big h);
	if(id == "clerk")
		return clerk(ch, told, r);
	# One of the deeds they care for that the party has not heard: its own
	# first, as anyone would.
	found: ref Deed;
	k := 0;
	for(l := deeds; l != nil; l = tl l){
		d := hd l;
		if(!wants(id, d) || heard(told, topicof(d)))
			continue;
		if(d.ours && found != nil && !found.ours)
			k = 0;
		else if(!d.ours && found != nil && found.ours)
			continue;
		k++;
		if(rngmod->range(r, k) == 0)
			found = d;
	}
	if(found == nil){
		if(id == "hunter")
			return advice(cat, told, r);
		return nil;
	}
	t := ref Tale(topicof(found), "", found, 1);
	case id {
	"hunter" =>	t.text = hunter(found, r);
	"delver" =>	t.text = delver(cat, found, r);
	"gambler" =>
		t.truth = coin(r);
		t.text = gambler(cat, found, r);
	"singer" =>	t.text = singer(found, r);
	}
	return t;
}

# ---- at a table ------------------------------------------------------

count(run: ref Save->Run, key: string): int
{
	for(l := run.sold; l != nil; l = tl l)
		if((hd l).t0 == key)
			return (hd l).t1;
	return 0;
}

note(run: ref Save->Run, key: string)
{
	n := count(run, key);
	out: list of (string, int);
	for(l := run.sold; l != nil; l = tl l)
		if((hd l).t0 != key)
			out = hd l :: out;
	run.sold = (key, n + 1) :: out;
}

levelof(run: ref Save->Run): int
{
	n := 1;
	for(i := 0; i < len run.party; i++)
		if(run.party[i] != nil && run.party[i].c != nil && run.party[i].c.level > n)
			n = run.party[i].c.level;
	return n;
}

hear(cat: ref Data->Catalog, ch: ref History->Chronicle, run: ref Save->Run, id: string,
	mine: list of ref Deed, day, n: int): ref Tale
{
	deeds := world(cat, run.seed, day);
	for(; mine != nil; mine = tl mine)
		deeds = hd mine :: deeds;
	told: list of string;
	for(l := run.rumors; l != nil; l = tl l)
		told = (hd l).topic :: told;
	t := tale(cat, ch, id, deeds, told, run.seed, day, n);
	if(t != nil)
		run.rumors = ref Save->Rumor("pub-" + id, t.topic, t.text, 0, t.truth) :: run.rumors;
	return t;
}

sit(cat: ref Data->Catalog, ch: ref History->Chronicle, run: ref Save->Run, id: string,
	mine: list of ref Deed, day: int): ref Tale
{
	inits();
	if(cat == nil || run == nil || count(run, "#sat:" + id) > 0)
		return nil;
	note(run, "#sat:" + id);
	h := 3;
	for(i := 0; i < len id; i++)
		h = h * 37 + id[i];
	r := rngmod->new(run.seed * big 613 + big day * big 2801 + big h);
	if(rngmod->range(r, 100) >= OVERHEAR)
		return nil;
	return hear(cat, ch, run, id, mine, day, 0);
}

treat(cat: ref Data->Catalog, ch: ref History->Chronicle, run: ref Save->Run, id: string,
	mine: list of ref Deed, day: int): (ref Tale, string)
{
	inits();
	if(cat == nil || run == nil)
		return (nil, "no run");
	n := count(run, "#round:" + id);
	if(n >= ASKS)
		return (nil, "");
	cost := round(levelof(run));
	if(run.gold < cost)
		return (nil, "NOT ENOUGH GOLD");
	t := hear(cat, ch, run, id, mine, day, n + 1);
	if(t == nil)
		return (nil, "");
	run.gold -= cost;
	note(run, "#round:" + id);
	return (t, "");
}

hunter(d: ref Deed, r: ref Rng->State): string
{
	where := "on the " + nth(d.depth) + " floor";
	if(d.ours){
		if(d.kind == SLEW)
			return "The guild has struck " + some(d.foe) + " off the book, " + where +
				", and your mark is beside it.  I had money on that one.  Against you.";
		return "I heard you ran from " + some(d.foe) + " " + where + ".  Good.  The ones who don't, I read about.";
	}
	if(d.kind == SLEW){
		s := d.who + "'s party put down " + some(d.foe) + " " + where + ".";
		if(d.left < d.size)
			return s + "  " + capital(number(d.left)) + " of the " + number(d.size) + " came up to be paid.";
		return s + "  All " + number(d.size) + " walked out.  That is how it should be done.";
	}
	return (array[] of {
		d.who + "'s lot met " + some(d.foe) + " " + where + " and ran.  " + capital(number(d.left)) +
			" of them were quick enough.  It will be hungry again by now.",
		"There is " + some(d.foe) + " " + where + " that has learned what a lamp means.  " + d.who +
			" taught it.  Go in dark, or go in ready." })[coin(r)];
}

# With no news, the hunter sells what is known of a beast: truly.
advice(cat: ref Data->Catalog, told: list of string, r: ref Rng->State): ref Tale
{
	found: ref Data->Enemy;
	n := 0;
	for(l := cat.enemies; l != nil; l = tl l){
		e := hd l;
		if(e.boss || heard(told, "beast:" + e.id))
			continue;
		n++;
		if(rngmod->range(r, n) == 0)
			found = e;
	}
	if(found == nil)
		return nil;
	s := found.stats;
	t := capital(some(found.name)) + "?  ";
	if(s.willpower * 4 < s.physical * 3)
		t += "All hide and no wits.  Leave your swords and burn it: magic goes straight through.";
	else if(s.physical * 4 < s.willpower * 3)
		t += "Spells slide off it.  It breaks like a plate if you hit it, so hit it.";
	else
		t += "No soft side.  It wears you down if you let it, so don't let it.";
	if(s.agility >= s.physical && s.agility >= s.willpower)
		t += "  And it is fast.  Slow it first, or it will have had two bites before you've had one.";
	return ref Tale("beast:" + found.id, t, nil, 1);
}

delver(cat: ref Data->Catalog, d: ref Deed, r: ref Rng->State): string
{
	it := prize(cat, d.seed, d.depth);
	s := (array[] of {
		d.who + " went down with " + number(d.size - 1) + " others, to the " + nth(d.depth) + " floor.  " +
			capital(some(d.foe)) + " found them.  Nobody has been to fetch them.",
		"You'll want the " + nth(d.depth) + " floor, the far end of it, where nobody has a reason to go.  " +
			d.who + "'s party is there.  They aren't going anywhere." })[coin(r)];
	if(it != nil)
		s += "  They had " + some(it.name) + " with them.  Take it.  They would sooner it was used.";
	return s;
}

gambler(cat: ref Data->Catalog, d: ref Deed, r: ref Rng->State): string
{
	it := prize(cat, d.seed, d.depth);
	what := "a purse I couldn't lift";
	if(it != nil)
		what = some(it.name) + " that would make a duke cry";
	return (array[] of {
		"Third table from the door, last night, a man swore on his mother: the " + nth(d.depth) +
			" floor, far end, " + what + ".  He said " + d.who + " hid it, and " + d.who + " isn't saying.",
		"I shouldn't tell you.  The " + nth(d.depth) + " floor.  " + d.who + " left " + what +
			", and hadn't the legs to go back.  I'd go myself, but look at this coat." })[coin(r)];
}

singer(d: ref Deed, r: ref Rng->State): string
{
	if(d.ours)
		case d.kind {
		FELL =>
			return "They told me your whole party died on the " + nth(d.depth) + " floor, and " + some(d.foe) +
				" picked its teeth with you.  I wrote eleven verses!  You might have sent word.";
		SLEW =>
			return "\"" + capital(d.who) + " looked " + some(d.foe) + " in the eye, and it was the beast that blinked.\"  " +
				"It had one eye when you met it?  It has three now.  It's a better song.";
		FLED =>
			return "In my version you didn't run from " + some(d.foe) + ".  You were called away.  Urgently.";
		* =>
			return "\"And " + d.who + " came up the stair with gold in both hands.\"  I'll leave out the smell.";
		}
	s := (array[] of {
		"\"" + d.who + " went down with " + number(d.size - 1) + " at their side, and " + some(d.foe) +
			" was waiting there.\"  It goes on.  They win.",
		"Have you heard of " + d.who + "?  You will.  The " + nth(d.depth) + " floor, " + some(d.foe) +
			", and one good blow.  Well, forty.  But one of them was good." })[coin(r)];
	if(d.left < d.size)
		s += "  There is a slow verse at the end, for the one who didn't come up.";
	return s;
}

# The clerk has the town's own papers: why its quarters are built as they
# are, what its keepers did, and what they left below.
clerk(ch: ref History->Chronicle, told: list of string, r: ref Rng->State): ref Tale
{
	if(ch == nil)
		return nil;
	at := rngmod->range(r, History->QUARTERS);
	if(coin(r))
		for(k := 0; k < History->QUARTERS; k++){
			(style, why) := history->quarter(ch, (at + k) % History->QUARTERS);
			if(style != "" && !heard(told, "quarter:" + style))
				return ref Tale("quarter:" + style, why, nil, 1);
		}
	for(i := 0; i < 8; i++){
		topic, text: string;
		if(i & 1)
			(topic, text) = history->gospel(ch, r);
		else
			(topic, text) = history->lead(ch, r);
		if(text != "" && !heard(told, topic))
			return ref Tale(topic, text, nil, 1);
	}
	return nil;
}

# ---- the player's own -------------------------------------------------

deedsfile(dir: string): string
{
	return dir + "/deeds";
}

loaddeeds(dir: string): list of ref Deed
{
	inits();
	fd := sys->open(deedsfile(dir), Sys->OREAD);
	if(fd == nil)
		return nil;
	buf := array[32768] of byte;
	n := sys->readn(fd, buf, len buf);
	if(n <= 0)
		return nil;
	tab := vtab->parse(string buf[0:n]);
	if(tab == nil)
		return nil;
	back: list of ref Deed;
	for(l := tab.entries; l != nil; l = tl l){
		e := hd l;
		d := ref Deed(int vtab->get(e, "kind"), int vtab->get(e, "id"), vtab->get(e, "who"),
			int vtab->get(e, "size"), int vtab->get(e, "left"), int vtab->get(e, "depth"),
			vtab->get(e, "foe"), 1, int vtab->get(e, "day"));
		if(d.kind < SLEW || d.kind > HOARD || d.seed <= 0 || d.depth < 1 || d.who == "")
			continue;
		back = d :: back;
	}
	out: list of ref Deed;
	for(; back != nil; back = tl back)
		out = hd back :: out;
	return out;
}

adddeed(dir: string, d: ref Deed): string
{
	inits();
	if(d == nil || d.who == "")
		return "no deed";
	tab := ref Vtab->Tab("vaultfall-deeds", "id" :: nil, nil);
	l := d :: loaddeeds(dir);
	back: list of ref Vtab->Entry;
	for(n := 0; l != nil && n < KEEP; l = tl l){
		x := hd l;
		if(n > 0 && x.seed == d.seed)
			continue;
		e := ref Vtab->Entry(nil);
		vtab->set(e, "id", string x.seed);
		vtab->set(e, "kind", string x.kind);
		vtab->set(e, "who", x.who);
		vtab->set(e, "size", string x.size);
		vtab->set(e, "left", string x.left);
		vtab->set(e, "depth", string x.depth);
		vtab->set(e, "foe", x.foe);
		vtab->set(e, "day", string x.day);
		back = e :: back;
		n++;
	}
	for(; back != nil; back = tl back)
		tab.entries = hd back :: tab.entries;
	fd := sys->create(deedsfile(dir), Sys->OWRITE, 8r600);
	if(fd == nil)
		return sys->sprint("%s: %r", deedsfile(dir));
	b := array of byte vtab->serialise(tab);
	if(sys->write(fd, b, len b) != len b)
		return deedsfile(dir) + ": short write";
	return nil;
}
