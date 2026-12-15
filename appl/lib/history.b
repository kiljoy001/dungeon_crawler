implement History;

include "data.m";
include "history.m";

rngmod: Rng;

inits()
{
	if(rngmod == nil)
		rngmod = load Rng Rng->PATH;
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
	"the bell tolls some nights with no hand on the rope",
};

domains := array[] of {
	"ash", "salt", "glass", "iron", "stars", "roots",
};

domainaffix := array[] of {
	"Cinder", "Brine", "Bright", "Stout", "Keen", "Vicious",
};

pickname(cat: ref Data->Catalog, rng: ref Rng->State): string
{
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

# Relics and named weapons are always gear (weapon, armor, or
# charm): a consumable from a starter kit must never pass for one.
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
	for(l2 := cat.floors; l2 != nil; l2 = tl l2){
		if(k == 0)
			return hd l2;
		k--;
	}
	return nil;
}

pickenemyname(cat: ref Data->Catalog, rng: ref Rng->State): string
{
	n := 0;
	for(l := cat.enemies; l != nil; l = tl l)
		n++;
	if(n == 0)
		return "the dark";
	k := rngmod->range(rng, n);
	for(l2 := cat.enemies; l2 != nil; l2 = tl l2){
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

# Domain-flavored practices, in the voice of the written game.
practices(domain: string, rng: ref Rng->State): string
{
	opts: array of string;
	case domain {
	"ash" =>
		opts = array[] of {"sifting the ash of the burned",
			"keeping a coal alive all winter",
			"reading omens in smoke"};
	"salt" =>
		opts = array[] of {"salting the roads against spirits",
			"weighing brine in silver pans",
			"curing meat for the deep floors"};
	"glass" =>
		opts = array[] of {"blowing glass eyes for the blind",
			"listening through thin glass walls",
			"polishing mirror shards"};
	"iron" =>
		opts = array[] of {"hammering cold iron at dawn",
			"testing every blade on stone",
			"counting nails before a siege"};
	"stars" =>
		opts = array[] of {"charting stars from the rooftops",
			"naming comets for the dead",
			"sailing by a covered sky"};
	* =>
		opts = array[] of {"tying knots in root fiber",
			"listening to trees at night",
			"marking doors with root signs"};
	}
	return pickfrom(opts, rng);
}

domainindex(domain: string): int
{
	for(i := 0; i < len domains; i++)
		if(domains[i] == domain)
			return i;
	return 0;
}

# A relic's real power: an affix id in the catalog, in keeping
# with the domain of the warden who carried the piece.
domainpower(domain: string): string
{
	case domain {
	"ash" =>	return "ember";
	"salt" =>	return "stout";
	"glass" =>	return "keen";
	"iron" =>	return "vicious";
	"stars" =>	return "dread";
	* =>		return "warding";
	}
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

pickwarden(l: list of ref Warden, rng: ref Rng->State): ref Warden
{
	n := 0;
	for(l2 := l; l2 != nil; l2 = tl l2)
		n++;
	if(n == 0)
		return nil;
	k := rngmod->range(rng, n);
	for(l3 := l; l3 != nil; l3 = tl l3){
		if(k == 0)
			return hd l3;
		k--;
	}
	return nil;
}

deathplace(w: ref Warden): string
{
	place := "";
	if(w == nil)
		return place;
	for(l := w.gospels; l != nil; l = tl l)
		place = (hd l).place;
	return place;
}

wardenrelic(l: list of ref Relic, wname: string): ref Relic
{
	for(l2 := l; l2 != nil; l2 = tl l2)
		if((hd l2).warden == wname)
			return hd l2;
	return nil;
}

# One warden's life.  Events are chosen first; each then finds its
# cause in the warden's state, or invents state to cause itself.
# A warden with predecessors opens by answering one of them: the
# later life grows out of the earlier ones, as in Qud.
makewarden(cat: ref Data->Catalog, rng: ref Rng->State,
	year0: int, prev: list of ref Warden,
	prevr: list of ref Relic): (ref Warden, list of ref Relic)
{
	name := pickname(cat, rng);
	domain := domains[rngmod->range(rng, len domains)];
	w := ref Warden(name, domain, "", "", "", nil);
	place := "the vault";
	fl := pickfloor(cat, rng);
	if(fl != nil)
		place = fl.name;
	year := year0;
	seq := 0;
	relics: list of ref Relic;

	# Origin.
	seq++;
	w.gospels = appendg(w.gospels, ref Gospel(seq, year, place,
		"In " + string year + ", " + name + " came to " + place +
		" with nothing but a gift for " + practices(domain, rng) +
		".  The " + domain + " took to " + name +
		" early, and never let go.", ""));

	# The naming of the weapon.
	year += 2 + rngmod->range(rng, 8);
	it := pickgear(cat, rng);
	wname := "a plain blade";
	iid := "";
	if(it != nil){
		wname = name + "'s " + it.name;
		iid = it.id;
	}
	w.weapon = wname;
	seq++;
	w.gospels = appendg(w.gospels, ref Gospel(seq, year, place,
		"At " + place + ", " + name + " wielded " + wname +
		" with such certainty that the vault itself seemed to" +
		" approve.  It is known by that name still.", ""));

	# The wandering years: events first, causes after.
	n := 4 + rngmod->range(rng, 3);
	for(i := 0; i < n; i++){
		year += 3 + rngmod->range(rng, 9);
		seq++;
		kind := rngmod->range(rng, 6);
		if(i == 0 && prev != nil)
			kind = 9;
		text := "";
		grel := "";
		case kind {
		9 =>	# answering a predecessor
			p := pickwarden(prev, rng);
			if(p == nil){
				text = name + " asked after the old" +
					" wardens, and was told little.";
			}else if(rngmod->range(rng, 3) == 0){
				text = name + " kept a night's watch at" +
					" the grave of " + p.name + " in " +
					deathplace(p) + ", and spoke to no" +
					" one until dawn.";
			}else if(rngmod->range(rng, 2) == 0){
				foe := p.ally;
				if(len foe == 0)
					foe = pickenemyname(cat, rng);
				text = "Taking up the quarrel that had" +
					" wronged " + p.name + ", " + name +
					" made war on the " + foe + " at " +
					place + ", and settled it.";
			}else{
				pr := wardenrelic(prevr, p.name);
				if(pr != nil)
					text = name + " spent a season" +
						" seeking " + pr.name +
						", which " + p.name +
						" had lost in " + pr.place +
						", and came home" +
						" empty-handed.";
				else
					text = name + " kept a night's" +
						" watch at the grave of " +
						p.name + " in " +
						deathplace(p) + ", and" +
						" spoke to no one until" +
						" dawn.";
			}
		0 =>	# war, rationalized from state
			cause: string;
			if(len w.ally > 0)
				cause = "to free the " + w.ally;
			else{
				w.ally = pickenemyname(cat, rng);
				cause = "against the persecution of the " +
					w.ally;
			}
			nfl := pickfloor(cat, rng);
			if(nfl != nil)
				place = nfl.name;
			text = "Acting " + cause + ", " + name +
				" led a company to " + place +
				" and broke the power that held it.";
			if(len w.weapon > 0 && rngmod->range(rng, 2) == 0){
				text += "  There " + w.weapon + " was lost.";
				grel = w.weapon;
				relics = appendr(relics, ref Relic(w.weapon,
					iid, place,
					flid(cat, place), name,
					domainaffix[domainindex(domain)],
					domainpower(domain)));
				w.weapon = "";
			}
		1 =>	# a founding
			nfl := pickfloor(cat, rng);
			if(nfl != nil)
				place = nfl.name;
			text = name + " raised the first lamps in " +
				place + " and set a watch over it, and the" +
				" place has known keepers ever since.";
		2 =>	# a befriending
			w.ally = pickenemyname(cat, rng);
			text = "Deep in " + place + ", " + name +
				" treated with the " + w.ally +
				" and came away their friend, which" +
				" surprised everyone who knew " + name + ".";
		3 =>	# a betrayal and a title
			w.title = "the Twice-Forgiven";
			text = name + " was betrayed at " + place +
				" by a sworn friend, and forgave it twice," +
				" and was called " + w.title +
				" ever after.";
		4 =>	# a renaming
			text = "After the victory at " + place + ", the" +
				" folk renamed it for " + name +
				" for a generation, until the old name" +
				" crept back.";
		* =>	# a domain deed
			if(len w.title == 0)
				w.title = "the " +
					pickfrom(array[] of {"Ashen",
					"Patient", "Untitled", "Low",
					"Quiet", "Last"}, rng);
			text = name + ", deep in " +
				practices(domain, rng) + " at " + place +
				", was sought out by strangers who left" +
				" changed and would not say how.";
		}
		w.gospels = appendg(w.gospels,
			ref Gospel(seq, year, place, text, grel));
	}

	# A held weapon is set down for good: every warden leaves
	# at least one relic in the world.
	if(len w.weapon > 0){
		year += 2 + rngmod->range(rng, 6);
		seq++;
		w.gospels = appendg(w.gospels, ref Gospel(seq, year, place,
			"In " + string year + ", " + name + " laid " +
			w.weapon + " down at " + place +
			" and never took it up again.", w.weapon));
		relics = appendr(relics, ref Relic(w.weapon, iid, place,
			flid(cat, place), name,
			domainaffix[domainindex(domain)],
			domainpower(domain)));
		w.weapon = "";
	}

	# Death closes every life.
	year += 5 + rngmod->range(rng, 20);
	seq++;
	title := w.title;
	if(len title == 0)
		title = "the Untitled";
	w.gospels = appendg(w.gospels, ref Gospel(seq, year, place,
		"In " + string year + ", " + name + ", " + title +
		", died at " + place + ", and the " + domain +
		" kept its own counsel.", ""));
	return (w, relics);
}

flid(cat: ref Data->Catalog, floorname: string): string
{
	for(l := cat.floors; l != nil; l = tl l)
		if((hd l).name == floorname)
			return (hd l).id;
	return "";
}

generate(cat: ref Data->Catalog, seed: big): ref Chronicle
{
	if(cat == nil)
		return nil;
	inits();
	if(rngmod == nil)
		return nil;
	rng := rngmod->new(seed + big 7919);

	town := "Threshold";
	if(cat.town != nil && len cat.town.name > 0)
		town = cat.town.name;

	factions: list of ref Faction;
	base := rngmod->range(rng, len suffixes);
	for(i := 0; i < 3; i++){
		fname := pickname(cat, rng) + " " +
			suffixes[(base + i) % len suffixes];
		factions = ref Faction(fname, pickfrom(traits, rng)) :: factions;
	}
	faction := "";
	if(factions != nil)
		faction = (hd factions).name;

	founder := pickname(cat, rng);
	tit := pickitem(cat, rng);
	tradegood := "salt pork";
	if(tit != nil)
		tradegood = tit.name;
	problem := pickfrom(problems, rng);

	# Three wardens in three ages; their lost weapons seed relics.
	wardens: list of ref Warden;
	relics: list of ref Relic;
	year := 40;
	for(i = 0; i < 3; i++){
		(w, wr) := makewarden(cat, rng, year, wardens, relics);
		wardens = appendw(wardens, w);
		for(l := wr; l != nil; l = tl l)
			relics = appendr(relics, hd l);
		year += 90;
	}

	# The town's own relic, lost before any living memory.
	rfl := pickfloor(cat, rng);
	gear := pickgear(cat, rng);
	if(gear != nil && rfl != nil){
		dix := rngmod->range(rng, len domains);
		relics = appendr(relics, ref Relic(gear.name, gear.id,
			rfl.name, rfl.id, founder,
			domainaffix[dix], domainpower(domains[dix])));
	}
	if(relics == nil)
		relics = ref Relic(tradegood, "", town, "", founder,
			"Keen", "keen") :: nil;

	events: list of string;
	eyear := 180 + rngmod->range(rng, 120);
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
		events = (string eyear + ": the " + r.name + " was lost in " +
			r.place + ", and no party has brought it home.") :: events;
	}
	eyear -= 10 + rngmod->range(rng, 30);
	events = (string eyear + ": word reached " + town + " that " +
		problem + ".  It is true still.") :: events;
	# One town event is a warden's death, straight from the life.
	if(wardens != nil){
		w1 := hd wardens;
		gyear := 0;
		gplace := "";
		for(gl := w1.gospels; gl != nil; gl = tl gl){
			gyear = (hd gl).year;
			gplace = (hd gl).place;
		}
		tit1 := w1.title;
		if(len tit1 == 0)
			tit1 = "the Untitled";
		events = (string gyear + ": " + w1.name + ", " + tit1 +
			", died at " + gplace +
			", and was not replaced.") :: events;
	}

	return ref Chronicle(town, founder, faction, tradegood, problem,
		factions, relics, events, wardens);
}

appendw(l: list of ref Warden, w: ref Warden): list of ref Warden
{
	if(l == nil)
		return w :: nil;
	return (hd l) :: appendw(tl l, w);
}

townline(ch: ref Chronicle): string
{
	if(ch == nil)
		return "";
	return ch.town + " was raised by " + ch.founder + " under the " +
		ch.faction + ".  Its " + ch.tradegood +
		" feeds the valley, but " + ch.problem + ".";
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
	if(rngmod->range(rng, 2) == 0)
		text = "They say the " + r.name + " sleeps in " + r.place +
			".  No one here can say where on that floor it lies.";
	else
		text = "The " + r.name + " was lost in " + r.place +
			" before my time.  Bring it home and " + ch.town +
			" will remember your names.";
	return ("relic:" + r.name, text);
}

gospel(ch: ref Chronicle, rng: ref Rng->State): (string, string)
{
	if(ch == nil || ch.wardens == nil || rng == nil)
		return ("", "");
	inits();
	if(rngmod == nil)
		return ("", "");
	n := len ch.wardens;
	k := rngmod->range(rng, n);
	w: ref Warden;
	for(l := ch.wardens; l != nil; l = tl l){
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
	for(l := ch.wardens; l != nil; l = tl l){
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
