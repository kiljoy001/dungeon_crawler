implement History;

include "data.m";
include "history.m";
include "spice.m";

rngmod: Rng;
spicemod: Spice;

elementkeys := array[] of {
	"rust", "pale", "drowned", "ash", "hollow", "unlit",
};

inits()
{
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
	if(spicemod == nil)
		spicemod = load Spice Spice->PATH;
}

suffixes := array[] of {
	"Compact", "Ledger", "Court", "Covenant", "Watch", "Guild",
	"Circle", "Pact",
};

traits := array[] of {
	"counts every debt twice",
	"keeps the old roads open",
	"fears the deep water",
	"mints the valley coin",
	"guards the stair roads",
	"feeds the poor in winter",
	"never sleeps two nights in one place",
	"trades in salt and iron",
};

problems := array[] of {
	"the well water tastes of ash",
	"wolves den above the north road",
	"the tithe barn burned and no one rebuilt it",
	"the lower road floods every spring",
	"half the lamps burn a strange blue",
	"a voice calls some nights from the sealed stair",
};

# The town's trouble, as the screen names it: problems[i] is problemslugs[i].
problemslugs := array[] of {
	"ash-well", "wolves", "burned-barn", "flood", "blue-lamps", "sealed-voice",
};

# The faction's word on its own trouble, posted on the town board.
problemorders := array[] of {
	"All water drawn from the well is to be boiled, and tasted by no one under twelve.  The water is safe.",
	"The north road is closed after dark.  A bounty is paid at the gate on wolf ears, by the pair.  Do not bring the rest.",
	"The tithe is due as before.  The barn will not be rebuilt this year.  Do not go into the barn.",
	"Residents of the lower road are reminded that the water rises every spring, as it does.  Do not wade.  Do not let the children wade.",
	"A lamp that burns blue is not to be put out.  Report any lamp that changes back.",
	"The voice at the sealed stair is not to be answered.  It does not know your name.  Do not tell it.",
};

# The suppressed: what the vaults hold back.  Each age seals one,
# and no two ages in one chronicle seal the same burden.
burdens := array[] of {
	"the Rust Choir", "the Pale Brood", "the Drowned Saint",
	"the Ash Parliament", "the Hollow Engine", "the Unlit Flock",
};

burdenaffix := array[] of {
	"Rusted", "Pale", "Drowned", "Ashen", "Hollow", "Unlit",
};

# A person of this chronicle.  A run begun before names were made keeps
# drawing from the catalog's dozen: its save marks relics by their
# sealer's name.
pickname(cat: ref Data->Catalog, rng: ref Rng->State, made: int): string
{
	if(made && spicemod != nil)
		return spicemod->person(rng);
	n := 0;
	for(l := cat.names; l != nil; l = tl l)
		n++;
	if(n == 0)
		return "Nameless";
	k := rngmod->range(rng, n);
	for(l2 := cat.names; l2 != nil; l2 = tl l2){
		if(k == 0)
			return (hd l2).name;
		k--;
	}
	return "Nameless";
}

pickitem(cat: ref Data->Catalog, rng: ref Rng->State): ref Rules->Item
{
	n := 0;
	for(l := cat.items; l != nil; l = tl l)
		n++;
	if(n == 0)
		return nil;
	k := rngmod->range(rng, n);
	for(l2 := cat.items; l2 != nil; l2 = tl l2){
		if(k == 0)
			return hd l2;
		k--;
	}
	return nil;
}

# Seal-tools are always gear (weapon, armor, or charm): a
# consumable from a starter kit must never pass for one.
pickgear(cat: ref Data->Catalog, rng: ref Rng->State): ref Rules->Item
{
	n := 0;
	for(l := cat.items; l != nil; l = tl l){
		it := hd l;
		if(it.slot == "weapon" || it.slot == "armor" ||
			it.slot == "charm")
			n++;
	}
	if(n == 0)
		return nil;
	k := rngmod->range(rng, n);
	for(l2 := cat.items; l2 != nil; l2 = tl l2){
		it := hd l2;
		if(it.slot != "weapon" && it.slot != "armor" &&
			it.slot != "charm")
			continue;
		if(k == 0)
			return it;
		k--;
	}
	return nil;
}

pickfloor(cat: ref Data->Catalog, rng: ref Rng->State): ref Data->Floor
{
	n := 0;
	for(l := cat.floors; l != nil; l = tl l)
		n++;
	if(n == 0)
		return nil;
	k := rngmod->range(rng, n);
	f := nthfloor(cat, k, 0);
	# No seal was ever set in a shop: a floor of the vault, by the same draw.
	if(f != nil && f.depth < 1){
		n = 0;
		for(l = cat.floors; l != nil; l = tl l)
			if((hd l).depth > 0)
				n++;
		if(n > 0)
			f = nthfloor(cat, k % n, 1);
	}
	return f;
}

nthfloor(cat: ref Data->Catalog, k, deep: int): ref Data->Floor
{
	for(l := cat.floors; l != nil; l = tl l){
		if(deep && (hd l).depth < 1)
			continue;
		if(k-- == 0)
			return hd l;
	}
	return nil;
}

# "Aldelus's White staff", but "the Iron elbow".
called(name: string): string
{
	for(i := 0; i + 3 <= len name; i++)
		if(name[i:i + 3] == "'s ")
			return name;
	return "the " + name;
}

# A floor's name as it is said in the middle of a sentence.
midplace(s: string): string
{
	if(len s > 4 && s[0:4] == "The ")
		return "the " + s[4:];
	return s;
}

pickenemyname(cat: ref Data->Catalog, rng: ref Rng->State): string
{
	n := 0;
	# What lurks is nobody's to tell of so.
	for(l := cat.enemies; l != nil; l = tl l)
		if((hd l).ai != "lurker")
			n++;
	if(n == 0)
		return "the dark";
	k := rngmod->range(rng, n);
	for(l2 := cat.enemies; l2 != nil; l2 = tl l2){
		if((hd l2).ai == "lurker")
			continue;
		if(k == 0)
			return (hd l2).name;
		k--;
	}
	return "the dark";
}

pickfrom(a: array of string, rng: ref Rng->State): string
{
	if(len a == 0)
		return "";
	return a[rngmod->range(rng, len a)];
}

# How a burden first shows itself above its seal.
signs(b: int, rng: ref Rng->State): string
{
	opts: array of string;
	case b {
	0 =>	opts = array[] of {
			"a singing in the wall iron that no one struck",
			"tools answering each other in the night",
			"a rust that spelled, if you stared"};
	1 =>	opts = array[] of {
			"pale young in the lower pens, born wrong",
			"tracks that began at no door",
			"a litter of things that knew the stairs"};
	2 =>	opts = array[] of {
			"well water standing an inch too high",
			"a drowned voice under the cistern grate",
			"rain that fell upward off the stones"};
	3 =>	opts = array[] of {
			"ash falling indoors, with no fire lit",
			"the burned dead voting in dreams",
			"a smell of councils and old burning"};
	4 =>	opts = array[] of {
			"a dead machine turning once, underground",
			"gears meshing in sealed rooms",
			"a warmth in floors that had been cold for years"};
	* =>	opts = array[] of {
			"lamps going out in order, down the stair",
			"a dark that behaved like a flock settling",
			"shadows arriving before their casters"};
	}
	return pickfrom(opts, rng);
}

# The craft a sealer works against that burden.
works(b: int, rng: ref Rng->State): string
{
	opts: array of string;
	case b {
	0 =>	opts = array[] of {"silencing struck iron",
			"damping the struck iron's ring",
			"burying loud machines deep"};
	1 =>	opts = array[] of {"culling the pens by night",
			"sealing the breeding dark",
			"marking litters and burning marks"};
	2 =>	opts = array[] of {"draining the deep cisterns",
			"chaining the grate saints",
			"salting the standing water"};
	3 =>	opts = array[] of {"sweeping ash against the wind",
			"outvoting the burned in dreams",
			"burying councils face down"};
	4 =>	opts = array[] of {"stopping flywheels with timber",
			"unmaking engines bolt by bolt",
			"cooling the warm floors"};
	* =>	opts = array[] of {"keeping lamps in strict order",
			"counting shadows at dusk",
			"walling the unlit roosts"};
	}
	return pickfrom(opts, rng);
}

# How a seal of that kind fails, when its machine gives out.
leakways(b: int, rng: ref Rng->State): string
{
	opts: array of string;
	case b {
	0 =>	opts = array[] of {
			"the wax wore thin, and the voices carried",
			"the silenced iron remembered its note"};
	1 =>	opts = array[] of {
			"the sealed dark found a crack and bred through it",
			"the culling marks wore off the walls"};
	2 =>	opts = array[] of {
			"the chains sank, and the water rose over them",
			"the cistern works rotted through at the joints"};
	3 =>	opts = array[] of {
			"the buried councils worked their ash upward",
			"the dream-vote turned, and the ash followed"};
	4 =>	opts = array[] of {
			"a stopped flywheel shook its timber loose",
			"the unmade engines were patient, and waited out the bolts"};
	* =>	opts = array[] of {
			"the lamp order was broken one night too many",
			"the roost walls settled, and the dark poured"};
	}
	return pickfrom(opts, rng);
}

# A seal-tool's real power: an affix id in the catalog, drawn
# from the burden its age was bound against.
burdenpower(b: int): string
{
	case b {
	0 =>	return "vicious";
	1 =>	return "warding";
	2 =>	return "stout";
	3 =>	return "ember";	# the catalog's fire prefix (shown as Arc)
	4 =>	return "dread";
	* =>	return "keen";
	}
}

# The ancient elves held the deep before men kept years, and
# vanished out of it in a single season.  One of their names is
# still kept, the way one name stands for a whole people.
elfnames := array[] of {
	"Aelora", "Vaelith", "Thalune", "Ilvaeth",
	"Corhael", "Nimael", "Saelune", "Orelith",
};

elfsigns := array[] of {
	"their written names fading off the treaty stones",
	"a lamp lit in an elven hall sealed for a hundred years",
	"their road markers turned, every one, to face the deep",
	"elven work found finished at dawn that no hand had touched at dusk",
};

deepfloor(cat: ref Data->Catalog): ref Data->Floor
{
	best: ref Data->Floor;
	for(l := cat.floors; l != nil; l = tl l){
		f := hd l;
		if(best == nil || f.depth > best.depth)
			best = f;
	}
	return best;
}

# The elf age: five gospels, from the height of the ancient
# elves to the empty halls men inherited.  Their sealer stands
# as the predecessor every first human age answers, and their
# tool is a relic like any other: elven make, left in the deep.
makeelves(cat: ref Data->Catalog, rng: ref Rng->State,
	b, made: int): (ref Sealer, ref Relic)
{
	name: string;
	if(made && spicemod != nil)
		name = spicemod->elf(rng);
	else
		name = pickfrom(elfnames, rng);
	burden := burdens[b];
	s := ref Sealer(name, burden, "", nil);
	place := "the elven halls";
	df := deepfloor(cat);
	if(df != nil)
		place = df.name;
	year := 40;
	seq := 0;

	seq++;
	{
		text0: string;
		case rngmod->range(rng, 3) {
		0 =>
			text0 = name + " was keeper of " + place +
				" when the ancient elves held the deep: " +
				"they cut the stairs, raised the halls, " +
				"and set the first seals over the " +
				"burdens sleeping under the world.";
		1 =>
			text0 = "The ancient elves were in the deep " +
				"before any human name was written, and " +
				name + " kept their high hall at " +
				place + ", and the seals under it.";
		* =>
			text0 = "In the first age, " + name + " of " +
				"the ancient elves raised " + place +
				" over the sealed dark, and kept it " +
				"while their people held the whole deep.";
		}
		s.gospels = appendg(s.gospels, ref Gospel(seq, year,
			place, text0, ""));
	}

	year += 160;
	seq++;
	it := pickgear(cat, rng);
	tname := "an elven ward-iron";
	iid := "";
	if(it != nil){
		tname = name + "'s " + it.name;
		iid = it.id;
	}
	s.tool = tname;
	s.gospels = appendg(s.gospels, ref Gospel(seq, year, place,
		"The tools men now dig up and call relics are " +
		"elven make.  " + name + " of the ancient elves " +
		"worked " + tname + " for the sealing of " +
		burden + ", and it is known by that name still.", ""));

	year += 190;
	seq++;
	s.gospels = appendg(s.gospels, ref Gospel(seq, year, place,
		"Near the end there were signs, and " + name +
		" read them aloud to the ancient elves: " +
		pickfrom(elfsigns, rng) + ".  " + name +
		" set a mark by each one, and they went on " +
		"with their work.", ""));

	year = 460;
	seq++;
	{
		text3: string;
		case rngmod->range(rng, 3) {
		0 =>
			text3 = "In the year men now count as the " +
				"Vanishing, the ancient elves vanished " +
				"out of the world in a single season: " +
				"halls stood open, meals stood laid, " +
				"and no body was ever found.  " + name +
				" was sought first, being keeper of " +
				place + ", and " + name + " was not " +
				"found either.";
		1 =>
			text3 = "In the year of the Vanishing, the " +
				"ancient elves left no graves and no " +
				"road-dust: they were at their work in " +
				place + " at dusk, and by dawn they " +
				"had vanished, " + name + " who kept " +
				"the night watch gone with all their " +
				"kin.";
		* =>
			text3 = "The ancient elves vanished between " +
				"one watch and the next, all of them, " +
				"everywhere under the hill at once.  " +
				"Their lamps were still burning in " +
				place + " a year later, " + name +
				"'s lamp among them, in halls no one " +
				"had entered.";
		}
		s.gospels = appendg(s.gospels, ref Gospel(seq, year,
			place, text3, ""));
	}

	year += 12;
	seq++;
	s.gospels = appendg(s.gospels, ref Gospel(seq, year, place,
		"Years after, men came down into halls still " +
		"swept and lamps still trimmed, and found no " +
		"one to ask leave of.  They took up the watch " +
		"of the ancient elves as best they could.  " +
		"Within a year the seal " + name + " had set " +
		"on " + burden + " broke behind them, and " +
		"the keeping of the deep fell to men.", ""));

	relic := ref Relic(tname, iid, place, flid(cat, place), name,
		burdenaffix[b], burdenpower(b));
	return (s, relic);
}

appendg(l: list of ref Gospel, g: ref Gospel): list of ref Gospel
{
	if(l == nil)
		return g :: nil;
	return (hd l) :: appendg(tl l, g);
}

appendr(l: list of ref Relic, r: ref Relic): list of ref Relic
{
	if(l == nil)
		return r :: nil;
	return (hd l) :: appendr(tl l, r);
}

flid(cat: ref Data->Catalog, floorname: string): string
{
	for(l := cat.floors; l != nil; l = tl l)
		if((hd l).name == floorname)
			return (hd l).id;
	return "";
}

# One age, one sealer.  Events are chosen first; each then finds
# its cause in the state the earlier events left, or in the age
# before.  A sealer with a predecessor opens by answering that
# predecessor's leak, because a leak is what calls a sealer down.
makesealer(cat: ref Data->Catalog, rng: ref Rng->State,
	year0: int, b: int, prev: ref Sealer, lastage: int,
	used: list of string, made: int): (ref Sealer, ref Relic)
{
	name := pickname(cat, rng, made);
	for(tries := 0; tries < 20; tries++){
		dup := 0;
		for(l := used; l != nil; l = tl l)
			if(hd l == name)
				dup = 1;
		if(!dup)
			break;
		name = pickname(cat, rng, made);
	}
	burden := burdens[b];
	s := ref Sealer(name, burden, "", nil);
	place := "the vault";
	fl := pickfloor(cat, rng);
	if(fl != nil)
		place = fl.name;
	year := year0;
	seq := 0;

	# The calling down.
	seq++;
	if(prev == nil){
		text0: string;
		case rngmod->range(rng, 3) {
		0 =>
			text0 = "In " + string year + ", " + name +
				" came to " + place + " when the deep " +
				"stood open and no seal held, and the " +
				"folk above were already dreaming of " +
				burden + ".";
		1 =>
			prof := "";
			if(spicemod != nil)
				prof = spicemod->draw(cat,
					"professions", rng);
			text0 = "In " + string year + ", the word came " +
				"up from " + place + " that the deep stood " +
				"open, and " + name + ", a " + prof +
				" by trade, answered it, for " +
				burden + " was already stirring in the " +
				"dreams of the folk above.";
		* =>
			text0 = "In " + string year + ", no seal held " +
				"at " + place + ", and the folk above " +
				"dreamed of " + burden + "; so " + name +
				" went down, and the age turned on " +
				"that going.";
		}
		s.gospels = appendg(s.gospels, ref Gospel(seq, year, place,
			text0, ""));
	}else{
		text0: string;
		case rngmod->range(rng, 3) {
		0 =>
			text0 = "In " + string year + ", " + name +
				" came down to " + place + " because the " +
				"seal " + prev.name + " had set on " +
				prev.burden + " had begun to fail, and " +
				name + " meant to answer it.";
		1 =>
			text0 = "In " + string year + ", the seal of " +
				prev.name + " on " + prev.burden +
				" began to fail at " + place + ", and " +
				name + " came down to answer it before " +
				"the folk above learned the word fail.";
		* =>
			text0 = "In " + string year + ", " + name +
				" took up the watch at " + place +
				" where " + prev.name + " had left it, " +
				"for the old seal on " + prev.burden +
				" was going the way of all seals.";
		}
		s.gospels = appendg(s.gospels, ref Gospel(seq, year, place,
			text0, ""));
	}

	# The stirring.
	year += 2 + rngmod->range(rng, 8);
	seq++;
	{
		sign := signs(b, rng);
		text1: string;
		case rngmod->range(rng, 3) {
		0 =>
			text1 = "At " + place + ", " + name +
				" found " + sign + ", and knew " +
				burden + " was awake under the floor.";
		1 =>
			text1 = "First there was " + sign + " at " +
				place + ", and " + name + ", who " +
				"found it, did not need telling what " +
				"woke under the floor: " + burden + ".";
		* =>
			text1 = "At " + place + " the signs came " +
				"in order: " + sign + ".  " + name +
				" set a mark by each one, and the " +
				"marks spelled " + burden + ".";
		}
		s.gospels = appendg(s.gospels, ref Gospel(seq, year, place,
			text1, ""));
	}

	# The tool, taken up and named.
	year += 1 + rngmod->range(rng, 5);
	it := pickgear(cat, rng);
	tname := "a plain ward-iron";
	iid := "";
	if(it != nil){
		tname = name + "'s " + it.name;
		iid = it.id;
	}
	s.tool = tname;
	seq++;
	s.gospels = appendg(s.gospels, ref Gospel(seq, year, place,
		"At " + place + ", " + name + " took up " + tname +
		" for the work of " + works(b, rng) +
		", and the tool is known by that name still.", ""));

	# The working years: the seal is built out of people
	# and prices, not just iron.
	n := 2 + rngmod->range(rng, 2);
	for(i := 0; i < n; i++){
		year += 3 + rngmod->range(rng, 9);
		seq++;
		text := "";
		case rngmod->range(rng, 8) {
		0 =>	# a crew raised
			crew := pickname(cat, rng, made) + " " +
				pickfrom(suffixes, rng);
			text = name + " raised the " + crew +
				" to work the seal at " + place +
				", and paid them in " +
				pickfrom(array[] of {"coin", "salt",
				"forgiveness of debts", "lamp oil"},
				rng) + ".";
		1 =>	# a price paid
			friend := pickname(cat, rng, made);
			text = "To learn how the seal at " + place +
				" was worked, " + name + " went down " +
				"with " + friend + ", and came back " +
				"with the knowledge and without " +
				friend + ".";
		2 =>	# a bargain below
			foe := pickenemyname(cat, rng);
			text = name + " treated with the " + foe +
				" at " + place + ", for even " + burden +
				" has enemies, and bought a quiet " +
				"season with what the deep counts dear.";
		3 =>	# the folk above
			text = "While " + name + " worked at " +
				place + ", the folk above renamed the " +
				"stair road for " + name + ", and kept " +
				"the name one generation, until the " +
				"old name crept back.";
		4 =>	# a worse sign
			text = "Deep in the work at " + place +
				", " + name + " met " + signs(b, rng) +
				" a second time, and worked the faster " +
				"for it, " + works(b, rng) + " by night.";
		5 =>	# a debt owed upward
			crew2 := pickname(cat, rng, made) + " " +
				pickfrom(suffixes, rng);
			text = "The " + crew2 + " carried stone " +
				"for " + name + " at " + place +
				" and were never paid in full; the " +
				"debt is still read out in town on " +
				"quiet nights, to no one who can pay it.";
		6 =>	# an omen, drawn from the spice
			col := "";
			adj := "";
			if(spicemod != nil){
				col = spicemod->draw(cat, "colors", rng);
				adj = spicemod->draw(cat,
					"adjectives", rng);
			}
			text = "Once, at " + place + ", the lamps " +
				"of " + name + "'s crew burned " +
				col + " for a night, and the " + adj +
				" dark below kept its own counsel.  " +
				name + " wrote it in the margin: " +
				"watched, and watching.";
		* =>	# a sign misread
			text = "Once, at " + place + ", " + name +
				" read the signs wrong and lost a " +
				"season to sealing an empty room.  " +
				"The room is on the maps still, " +
				"marked with a careful hand: nothing.";
		}
		s.gospels = appendg(s.gospels,
			ref Gospel(seq, year, place, text, ""));
	}

	# The sealing.  The tool goes into the seal and stays
	# there: that is the relic the world keeps.
	year += 2 + rngmod->range(rng, 6);
	seq++;
	{
		text2: string;
		case rngmod->range(rng, 3) {
		0 =>
			text2 = "At " + place + ", " + name +
				" bound " + burden + " under the " +
				"floor, and set " + tname + " in the " +
				"seal to hold it, where it lies still.";
		1 =>
			text2 = "The work ended the way such works " +
				"end: " + burden + " bound under " +
				place + ", and " + tname + " set in " +
				"the seal by " + name + "'s own hand.";
		* =>
			text2 = "At " + place + ", " + name +
				" made the seal and put " + tname +
				" in it, and spoke the price aloud " +
				"so the stone would know it: " +
				burden + ", held.";
		}
		s.gospels = appendg(s.gospels, ref Gospel(seq, year, place,
			text2, tname));
	}
	relic := ref Relic(tname, iid, place, flid(cat, place), name,
		burdenaffix[b], burdenpower(b));

	# The end of the age.
	year += 20 + rngmod->range(rng, 40);
	seq++;
	leak := leakways(b, rng);
	if(spicemod != nil && b >= 0 && b < len elementkeys &&
			rngmod->range(rng, 2) == 0){
		ew := spicemod->draw(cat,
			"elements." + elementkeys[b] + ".endways", rng);
		if(len ew > 0)
			leak = ew;
	}
	if(!lastage){
		text3: string;
		case rngmod->range(rng, 3) {
		0 =>
			text3 = "In " + string year + ", the seal at " +
				place + " broke: " + leak + ".  " +
				burden + " got out into the dark, " +
				"the folk above knew a dark age, and " +
				name + " died holding the stair.";
		1 =>
			text3 = "In " + string year + " it ended " +
				"the way it began, with a sign no one " +
				"heeded: " + leak + ".  The seal " +
				"broke anyway; by the time the folk " +
				"above named it a dark age, " +
				burden + " was already out, and " +
				name + " was dead at the stair foot.";
		* =>
			text3 = "In " + string year + ", " + name +
				" died holding the stair at " + place +
				", and behind that holding the seal " +
				"broke: " + leak + ", and " +
				burden + " went free into the dark.";
		}
		s.gospels = appendg(s.gospels, ref Gospel(seq, year, place,
			text3, ""));
	}else{
		s.gospels = appendg(s.gospels, ref Gospel(seq, year, place,
			"In " + string year + ", " + name +
			" died at " + place + ", and the watch " +
			"passed to hands the town has not kept " +
			"the names of.  The seal under " + place +
			" holds to this day, but poorly.", ""));
	}
	return (s, relic);
}

generate(cat: ref Data->Catalog, seed: big): ref Chronicle
{
	if(cat == nil)
		return nil;
	inits();
	if(rngmod == nil)
		return nil;
	rng := rngmod->new(seed + big 7919);
	made := seed >= MADENAMES;

	town := "Threshold";
	if(cat.town != nil && len cat.town.name > 0)
		town = cat.town.name;

	factions: list of ref Faction;
	base := rngmod->range(rng, len suffixes);
	for(i := 0; i < 3; i++){
		fname := pickname(cat, rng, made) + " " +
			suffixes[(base + i) % len suffixes];
		factions = ref Faction(fname, pickfrom(traits, rng)) :: factions;
	}
	faction := "";
	if(factions != nil)
		faction = (hd factions).name;

	founder := pickname(cat, rng, made);
	tit := pickitem(cat, rng);
	tradegood := "salt pork";
	if(tit != nil)
		tradegood = tit.name;
	problem := pickfrom(problems, rng);

	# The elf age opens the record, then four human ages in a
	# chain; each human age seals a different burden, and the
	# first of them re-seals the one the elves left failing.
	sealers: list of ref Sealer;
	relics: list of ref Relic;
	b0 := rngmod->range(rng, len burdens);
	year := 520;
	prev: ref Sealer;
	used: list of string;
	{
		(es, er) := makeelves(cat, rng,
			(b0 + 4) % len burdens, made);
		sealers = appends(sealers, es);
		relics = appendr(relics, er);
		prev = es;
		used = es.name :: used;
	}
	for(i = 0; i < 4; i++){
		(s, r) := makesealer(cat, rng, year,
			(b0 + i) % len burdens, prev, i == 3, used, made);
		sealers = appends(sealers, s);
		relics = appendr(relics, r);
		prev = s;
		used = s.name :: used;
		year += 90 + rngmod->range(rng, 60);
	}

	events: list of string;
	eyear := 580 + rngmod->range(rng, 120);
	events = (string eyear + ": " + founder + " raised " + town +
		" under the " + faction + ".") :: events;
	eyear -= 20 + rngmod->range(rng, 40);
	if(factions != nil && tl factions != nil){
		events = (string eyear + ": the " + faction + " made war on the " +
			(hd tl factions).name + " over the " + tradegood +
			" trade.") :: events;
	}
	eyear -= 20 + rngmod->range(rng, 40);
	if(relics != nil){
		r := hd relics;
		events = (string eyear + ": " + called(r.name) + " lies in the " +
			"seal in " + r.place + ", and no party has brought " +
			"it home.") :: events;
	}
	eyear -= 10 + rngmod->range(rng, 30);
	events = (string eyear + ": word reached " + town + " that " +
		problem + ".  It is true still.") :: events;
	# One town event is the first human seal breaking, straight
	# from the first human age's record (the second in the list:
	# the elf age stands before it).
	if(sealers != nil && tl sealers != nil){
		s1 := hd tl sealers;
		gyear := 0;
		gplace := "";
		for(gl := s1.gospels; gl != nil; gl = tl gl){
			gyear = (hd gl).year;
			gplace = (hd gl).place;
		}
		events = (string gyear + ": the seal " + s1.name +
			" set at " + gplace + " broke, and the dark " +
			"age of " + s1.burden + " began.") :: events;
	}
	# The oldest town event is the Vanishing itself.
	events = ("460: the ancient elves vanished from the deep, " +
		"and no one has learned where they went.") :: events;

	return ref Chronicle(town, founder, faction, tradegood, problem,
		factions, relics, events, sealers, nounsof(cat, rng), made);
}

# Of the few facts each person, thing and place can have, the one it has when the run
# begins.  Rolled last, so that the rest of the history stands, and
# by the dice's high bits: the low ones take turns.
nounsof(cat: ref Data->Catalog, rng: ref Rng->State): list of (string, string)
{
	out: list of (string, string);
	for(l := cat.nouns; l != nil; l = tl l){
		n := 0;
		is := "";
		for(f := (hd l).facts; f != nil; f = tl f)
			if((hd f).start && int ((big rngmod->nextu(rng) * big ++n) >> 31) == 0)
				is = (hd f).id;
		out = ((hd l).id, is) :: out;
	}
	back: list of (string, string);
	for(; out != nil; out = tl out)
		back = hd out :: back;
	return back;
}

appends(l: list of ref Sealer, s: ref Sealer): list of ref Sealer
{
	if(l == nil)
		return s :: nil;
	return (hd l) :: appends(tl l, s);
}

townline(ch: ref Chronicle): string
{
	if(ch == nil)
		return "";
	return ch.town + " was raised by " + ch.founder + " under the " +
		ch.faction + ".  Its " + ch.tradegood +
		" feeds the valley, but " + ch.problem +
		".  It stands where the ancient elves kept their " +
		"upper gate, before they vanished and left the " +
		"deep to men.";
}

lead(ch: ref Chronicle, rng: ref Rng->State): (string, string)
{
	if(ch == nil || ch.relics == nil || rng == nil)
		return ("", "");
	inits();
	if(rngmod == nil)
		return ("", "");
	n := len ch.relics;
	k := rngmod->range(rng, n);
	r: ref Relic;
	for(l := ch.relics; l != nil; l = tl l){
		if(k == 0){
			r = hd l;
			break;
		}
		k--;
	}
	if(r == nil)
		r = hd ch.relics;
	text: string;
	case rngmod->range(rng, 4) {
	0 =>
		text = "They say " + called(r.name) + " sleeps in " + midplace(r.place) +
			".  No one here can say where on that floor it lies.";
	1 =>
		text = capital(called(r.name)) + " was set in a seal in " +
			midplace(r.place) + " before my time.  Bring it home and " +
			ch.town + " will remember your names.";
	2 =>
		text = "Every seal in " + midplace(r.place) + " had a keeper, " +
			"and every keeper a tool.  " + capital(called(r.name)) +
			" is one of them, and it is still down there.";
	* =>
		text = "Ask the old maps about " + midplace(r.place) +
			".  They go quiet in one spot, and that spot " +
			"is where " + called(r.name) + " waits.";
	}
	return ("relic:" + r.name, text);
}

gospel(ch: ref Chronicle, rng: ref Rng->State): (string, string)
{
	if(ch == nil || ch.sealers == nil || rng == nil)
		return ("", "");
	inits();
	if(rngmod == nil)
		return ("", "");
	n := len ch.sealers;
	k := rngmod->range(rng, n);
	w: ref Sealer;
	for(l := ch.sealers; l != nil; l = tl l){
		if(k == 0){
			w = hd l;
			break;
		}
		k--;
	}
	if(w == nil || w.gospels == nil)
		return ("", "");
	m := len w.gospels;
	j := rngmod->range(rng, m);
	for(l2 := w.gospels; l2 != nil; l2 = tl l2){
		if(j == 0){
			g := hd l2;
			return ("gospel:" + w.name + ":" + string g.seq,
				g.text);
		}
		j--;
	}
	return ("", "");
}

gospelat(ch: ref Chronicle, n: int): (string, string)
{
	if(ch == nil || n < 0)
		return ("", "");
	k := n;
	for(l := ch.sealers; l != nil; l = tl l){
		w := hd l;
		for(l2 := w.gospels; l2 != nil; l2 = tl l2){
			if(k == 0){
				g := hd l2;
				return ("gospel:" + w.name + ":" +
					string g.seq, g.text);
			}
			k--;
		}
	}
	return ("", "");
}

floorburden(ch: ref Chronicle, place: string, depth: int): string
{
	s := floorsealer(ch, place, depth);
	if(s == nil)
		return "";
	return slug(s.burden);
}

# The age a floor belongs to: its sealer (see floorburden).
floorsealer(ch: ref Chronicle, place: string, depth: int): ref Sealer
{
	if(ch == nil || ch.sealers == nil)
		return nil;
	place = placename(place);
	n := 0;
	match: ref Sealer;
	for(l := ch.sealers; l != nil; l = tl l){
		n++;
		if((hd l).gospels != nil && (hd (hd l).gospels).place == place)
			match = hd l;	# the list runs old to young: keep the last
	}
	if(match == nil){
		# Oldest first, so B1 takes the last age and the deep the first.
		k := n - depth;
		if(k < 0)
			k = 0;
		if(k > n - 1)
			k = n - 1;
		for(l = ch.sealers; l != nil && k > 0; l = tl l)
			k--;
		match = hd l;
	}
	return match;
}

# The town's trouble as a slug for the screen ("ash-well"); "" for none.
problemslug(ch: ref Chronicle): string
{
	if(ch == nil)
		return "";
	for(i := 0; i < len problems; i++)
		if(problems[i] == ch.problem)
			return problemslugs[i];
	return "";
}

# What each age taught the town to build of, by the burden it sealed.
quarterstyles := array[] of { "timber", "cob", "plank", "brick", "iron", "lamp" };
quarterwords := array[] of {
	"Look at the old timber quarter: pegs, all of it, and not one nail.  After {burden}, nobody would have iron in the house.  {keeper} bound it in the year {year}, and still nobody will.",
	"The cob houses are round at the corners, you'll have noticed.  {burden} nested in corners.  {keeper} saw it sealed in {year}, and the builders took no chances.",
	"The plank houses are tarred, like boats, and there are boats under some of them.  {burden} brought the water up.  {keeper} sent it down again in {year}.  They kept the tar.",
	"The quarter with the red brick burned down first.  {burden} saw to that.  {keeper} sealed it in {year}, and the by-law about brick is from the same week.",
	"Those iron-plated houses were made from {burden}'s own hide, cut up when {keeper} sealed it in {year}.  They hum a little when it thunders.  The rent is low.",
	"Why so many windows on that side of town?  {burden} came for whoever sat in the dark.  {keeper} sealed it in {year}, but they still burn a lamp in every one.",
};

quarter(ch: ref Chronicle, n: int): (string, string)
{
	inits();
	if(ch == nil || n < 0 || n >= QUARTERS)
		return ("", "");
	if(n == QUARTERS - 1)
		return ("stone", "The stone round the square is the " + ch.faction +
			"'s.  It is there to look as if it had always been there.  I have the invoices.");
	# the first age is the elves', who built nothing up here
	l := ch.sealers;
	for(n++; l != nil && n > 0; n--)
		l = tl l;
	if(l == nil)
		return ("", "");
	s := hd l;
	for(i := 0; i < len burdens; i++)
		if(burdens[i] == s.burden){
			year := 0;
			for(gl := s.gospels; gl != nil; gl = tl gl)
				year = (hd gl).year;
			b := s.burden;
			if(quarterwords[i][0:8] == "{burden}" || strin(quarterwords[i], ".  {burden}") || strin(quarterwords[i], "?  {burden}"))
				b[0] = 'T';
			return (quarterstyles[i], spicemod->fill(quarterwords[i], array[] of {
				("{burden}", b), ("{keeper}", s.name), ("{year}", string year) }));
		}
	return ("", "");
}

strin(s, t: string): int
{
	for(i := 0; i + len t <= len s; i++)
		if(s[i:i + len t] == t)
			return 1;
	return 0;
}

beastfirst := array[] of { "Old", "Mother", "Blind", "Long", "Hollow", "Patient", "Grey", "Sour", "Widow", "Quiet" };
beastlast := array[] of { "Marrow", "Gristle", "Tallow", "Lantern-Eater", "Nine-Toes", "Rattlejaw", "Stairwarden", "Bellcrack", "Undertow", "Cinderlip", "Knuckle", "Gall" };
lostthings := array[] of { "wedding bell", "surgeon's roll", "strongbox", "brass astrolabe", "book of debts",
	"grandfather's lamp", "well-key", "burial mask", "bag of seed corn", "tuning fork", "ledger of the drowned", "silver thimble" };

workname(cat: ref Data->Catalog, ch: ref Chronicle, kind, seed: int): string
{
	inits();
	made := 0;
	if(ch != nil)
		made = ch.made;
	r := rngmod->new(big seed + big 41);
	case kind {
	0 =>
		return beastfirst[rngmod->range(r, len beastfirst)] + " " +
			beastlast[rngmod->range(r, len beastlast)];
	1 =>
		return pickname(cat, r, made) + "'s " + lostthings[rngmod->range(r, len lostthings)];
	}
	return pickname(cat, r, made);
}

worktext(ch: ref Chronicle, kind, seed, depth, gold: int, name: string): string
{
	inits();
	who := "town";
	if(ch != nil)
		who = ch.faction;
	k := seed % 3;
	t := "";
	case kind {
	0 =>
		case k {
		0 =>	t = "WANTED DEAD: " + name + ".  It followed the last party as far as the stair and sat there until morning.";
		1 =>	t = "WANTED DEAD: " + name + ".  Four went down for it.  It has learned to use their lanterns.";
		* =>	t = "WANTED DEAD: " + name + ".  The " + who + " denies that it is one of theirs.";
		}
	1 =>
		case k {
		0 =>	t = "LOST: " + name + ".  Dropped in some haste.  Do not open it, if it opens.";
		1 =>	t = "LOST: " + name + ".  It was left below on purpose, and that was a mistake.";
		* =>	t = "LOST: " + name + ".  The family asks for it back before the next bell.";
		}
	* =>
		case k {
		0 =>	t = "MISSING: " + name + ".  Went down to look for the last one who was missing.";
		1 =>	t = "MISSING: " + name + ".  Heard singing under the floor two nights since.  Knows all the words.";
		* =>	t = "MISSING: " + name + ".  Owes money to half the square, and the square would like it back.";
		}
	}
	return t + "  Floor B" + string depth + ".  Pays " + string gold + " gold and a piece of gear.";
}

# What is posted on the town board, the n-th notice of five read in turn:
# the faction's circular, its order on the town's trouble, the missing,
# the tally of parties gone down and come up (the party's own chalked
# last once it has walked any floors), and the memorial to the keepers.
board(cat: ref Data->Catalog, ch: ref Chronicle, n: int, lead: string, walked: int): string
{
	if(ch == nil)
		return "";
	inits();
	if(n < 0)
		n = -n;
	rng := rngmod->new(big len ch.town * big 7919 + big len ch.faction * big 131 + big 5);
	case n % BOARDNOTICES {
	0 =>
		return "On the town board, in the " + ch.faction + "'s good hand: \"The " +
			ch.faction + " reminds the people of " + ch.town + " that the stair is " +
			"closed from dusk to the second bell.  The " + ch.faction + " thanks you " +
			"for your patience, as ever.\"";
	1 =>
		i := 0;
		for(; i < len problems; i++)
			if(problems[i] == ch.problem)
				break;
		if(i >= len problems)
			i = 0;
		return "On the town board, by order of the " + ch.faction + ": \"" +
			problemorders[i] + "\"";
	2 =>
		# four of the missing, none named twice, and none a keeper's name
		names := "";
		got: list of string;
		for(k := 0; k < 4 * 8 && len got < 4; k++){
			nm := pickname(cat, rng, ch.made);
			taken := 0;
			for(gl := got; gl != nil; gl = tl gl)
				if(hd gl == nm)
					taken = 1;
			for(sl := ch.sealers; sl != nil; sl = tl sl)
				if((hd sl).name == nm)
					taken = 1;
			if(taken)
				continue;
			if(got != nil)
				names += ", ";
			names += nm;
			got = nm :: got;
		}
		return "On the town board: \"MISSING, last seen at the stair: " + names +
			".  If found, do not bring them back up the stair.  Send word.\"";
	3 =>
		down := 14 + rngmod->range(rng, 20);
		up := down / 3 + rngmod->range(rng, down / 4 + 1);
		t := "On the town board, a tally for the year: " + string down +
			" parties gone down the stair, " + string up + " come back up.";
		if(walked > 0 && lead != "")
			t += "  Last, in fresh chalk: \"" + lead + "'s party: " + string walked +
				" floors walked.  Came back.\"  Someone has added a mark after came back, " +
				"and rubbed it out.";
		return t;
	* =>
		t := "The memorial stone by the board, cut for the keepers of the seals:";
		first := 1;
		for(l := ch.sealers; l != nil; l = tl l){
			sl := hd l;
			if(first){
				t += "  " + sl.name + " of the ancient elves, against " + sl.burden + ".";
				first = 0;
				continue;
			}
			yr := 0;
			if(sl.gospels != nil)
				yr = (hd sl.gospels).year;
			t += "  " + sl.name + ", " + string yr + ", against " + sl.burden + ".";
		}
		return t + "  Below the last name the stone has been left smooth.";
	}
	return "";
}

# "The cistern (B3)" and "The cistern (B3 Sanctum)" are the cistern.
placename(place: string): string
{
	for(i := len place - 1; i > 0; i--)
		if(place[i] == '(' && place[i-1] == ' ')
			return place[0:i-1];
	return place;
}

# Notices: what the keepers of a seal, and the town after them, posted
# on the stair.  They are written the way such orders are written, plainly
# and for the record, and the record is the trouble: each rule is there
# because of a sign the gospels name, and under some of them a later hand
# has written what came of keeping it.
noticerules := array[] of {
	array[] of {
		"Do not strike iron on this stair, with a tool or with a hand.",
		"Any tool that rings untouched is to be wrapped in wax cloth and left where it lies.",
		"Workers will not hum, whistle or sing below the second landing.",
	},
	array[] of {
		"Pale young found on the stair are not to be fed, followed or counted.",
		"Tracks that begin at no door are to be swept before dark.",
		"Report any litter seen.  Do not report the same litter twice.",
	},
	array[] of {
		"Water standing above the painted line is to be reported to the keeper.",
		"Do not answer voices from the grate, even when they use your name.",
		"Count the steps down.  Do not count them aloud.",
	},
	array[] of {
		"Ash falling indoors is to be swept against the wind and not handled.",
		"No council, vote or show of hands is to be held below the gate.",
		"Any worker who dreams a vote is to abstain, and say so at the gate.",
	},
	array[] of {
		"Any machine found warm is to be reported and not touched.",
		"Flywheels stay chocked with timber.  A loose chock is to be replaced, not removed.",
		"Workers who hear gears in a sealed room will stop work and leave by the stair.",
	},
	array[] of {
		"Lamps on this stair are kept in strict order.  A lamp found out of order is to be reported, and not relit by hand.",
		"Count your shadows at dusk.  Report any shadow that arrives before you do.",
		"Do not walk this stair with fewer than two lights.",
	},
};

noticescrawls := array[] of {
	array[] of {
		"we wrapped them all.  it sings through the wax",
		"someone has been humming on the second landing.  it was not one of us",
		"it is still singing",
	},
	array[] of {
		"we counted them anyway",
		"the tracks come up to the door now",
		"they know the stairs better than we do",
	},
	array[] of {
		"the line has been painted again, higher",
		"she knows my name",
		"the water was at the line this morning.  it is past it now",
	},
	array[] of {
		"I abstained.  they counted me anyway",
		"the vote is tonight",
		"do not sweep the ash on the benches.  they are sitting there",
	},
	array[] of {
		"the chocks are on the floor again",
		"it turned once while we were eating",
		"it is warm.  it has been warm for a week",
	},
	array[] of {
		"the lamps went out in order.  we did not report it",
		"my shadow came back without me",
		"relit by hand.  it went out again, in order",
	},
};

elfwards := array[] of {
	"Here a burden is kept.  Keep it.",
	"We will come back for this.",
	"Do not follow us down.",
};

elfglosses := array[] of {
	"translated by order of the keeper.  no further translation is to be made",
	"we followed the road markers.  they all face down",
	"they did not leave.  look closer",
};

burdenindex(b: string): int
{
	for(i := 0; i < len burdens; i++)
		if(burdens[i] == b)
			return i;
	return 0;
}

# The notice posted at cell k of a floor: plain text, the same every time
# it is read.  "" for a chronicle with no ages.
notice(ch: ref Chronicle, place: string, depth: int, k: int): string
{
	s := floorsealer(ch, place, depth);
	if(s == nil)
		return "";
	inits();
	rng := rngmod->new(big k * big 7919 + big depth * big 104729 + big 17);
	b := burdenindex(s.burden);
	year := 0;
	if(s.gospels != nil)
		year = (hd s.gospels).year;
	rule := noticerules[b][rngmod->range(rng, 3)];
	scrawl := noticescrawls[b][rngmod->range(rng, 3)];
	if(s == hd ch.sealers){
		# the elves' age: ward-script, older than the stair
		w := elfwards[rngmod->range(rng, len elfwards)];
		return "Ward-script cut into the stone in an elven hand, " +
			"older than the stair: \"" + w + "\"  Scratched " +
			"under it in a human hand: \"" + elfglosses[rngmod->range(rng, len elfglosses)] + "\"";
	}
	case rngmod->range(rng, 5) {
	0 =>
		return "A notice, nailed up in " + string year + ": \"By order of " +
			s.name + ", keeper of the seal on " + s.burden + ".  " +
			rule + "\"";
	1 =>
		return "A notice of the " + ch.faction + ", newer than the " +
			"stone it is nailed to: \"" + rule + "  The " +
			ch.faction + " accepts no claim for loss below " +
			"this point.\"";
	2 =>
		down := 9 + rngmod->range(rng, 30);
		up := down / 3 + rngmod->range(rng, down / 3 + 1);
		return "Chalked on the wall, a tally for the crew that " +
			"worked " + s.name + "'s seal: " + string down +
			" marks under WENT DOWN, " + string up + " under " +
			"CAME UP.  The second column has been rubbed out " +
			"and chalked again, smaller.";
	3 =>
		return "A surveyor's plate, " + string year + ": \"" +
			placename(place) + ", surveyed for " + s.name + ".  This room: " +
			"nothing.\"  The word nothing is underlined twice, in " +
			"another ink.";
	* =>
		return "A notice, nailed up in " + string year + ": \"" +
			rule + "\"  Under it, in a later hand: \"" +
			scrawl + "\"";
	}
	return "";
}

sign(cat: ref Data->Catalog, ch: ref Chronicle, place: string, depth, k, n: int): string
{
	s := floorsealer(ch, place, depth);
	if(s == nil)
		return "";
	inits();
	key := elementkeys[burdenindex(s.burden)];
	if(s == hd ch.sealers)
		key = "elves";
	stories := 0;
	while(spicemod->count(cat, "signs." + key + "." + string (stories + 1)) > 0)
		stories++;
	if(n < 0 || n >= STORYSIGNS || stories == 0)
		return notice(ch, place, depth, k);
	# One run starts at another story than the next, and each floor
	# down has the one after.
	run := 0;
	whose := ch.founder + s.name;
	for(i := 0; i < len whose; i++)
		run = (run * 31 + whose[i]) & 16rFFFFFF;
	which := (run + depth) % stories;
	text := spicemod->nth(cat, "signs." + key + "." + string (which + 1), n);
	if(text == "")
		return notice(ch, place, depth, k);

	# The same people through the story: none of them the keeper.
	rng := rngmod->new(big run * big 131 + big which);
	a := s.name;
	for(i = 0; i < 20 && a == s.name; i++)
		a = pickname(cat, rng, ch.made);
	b := a;
	for(i = 0; i < 20 && (b == a || b == s.name); i++)
		b = pickname(cat, rng, ch.made);
	return spicemod->fill(text, array[] of {
		("{a}", a), ("{b}", b), ("{keeper}", s.name),
		("{town}", ch.town), ("{place}", placename(place)),
	});
}

# "the Rust Choir" -> "rust-choir"
slug(s: string): string
{
	if(len s > 4 && (s[0:4] == "the " || s[0:4] == "The "))
		s = s[4:];
	out := "";
	for(i := 0; i < len s; i++){
		c := s[i];
		if(c >= 'A' && c <= 'Z')
			c += 'a' - 'A';
		if(c == ' ')
			c = '-';
		out[len out] = c;
	}
	return out;
}

capital(s: string): string
{
	if(s != "" && s[0] >= 'a' && s[0] <= 'z')
		s[0] += 'A' - 'a';
	return s;
}
