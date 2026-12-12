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

pickitemname(cat: ref Data->Catalog, rng: ref Rng->State): string
{
	n := 0;
	for(l := cat.items; l != nil; l = tl l)
		n++;
	if(n == 0)
		return "relic";
	k := rngmod->range(rng, n);
	for(l2 := cat.items; l2 != nil; l2 = tl l2){
		if(k == 0)
			return (hd l2).name;
		k--;
	}
	return "relic";
}

pickfloorname(cat: ref Data->Catalog, rng: ref Rng->State): string
{
	n := 0;
	for(l := cat.floors; l != nil; l = tl l)
		n++;
	if(n == 0)
		return "the vault";
	k := rngmod->range(rng, n);
	for(l2 := cat.floors; l2 != nil; l2 = tl l2){
		if(k == 0)
			return (hd l2).name;
		k--;
	}
	return "the vault";
}

pickfrom(a: array of string, rng: ref Rng->State): string
{
	if(len a == 0)
		return "";
	return a[rngmod->range(rng, len a)];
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
	tradegood := pickitemname(cat, rng);
	problem := pickfrom(problems, rng);

	relics: list of ref Relic;
	for(i = 0; i < 3; i++){
		rname := pickitemname(cat, rng);
		place := pickfloorname(cat, rng);
		dup := 0;
		for(l := relics; l != nil; l = tl l)
			if((hd l).name == rname && (hd l).place == place)
				dup = 1;
		if(!dup)
			relics = ref Relic(rname, place) :: relics;
	}
	if(relics == nil)
		relics = ref Relic(tradegood, pickfloorname(cat, rng)) :: nil;

	year := 180 + rngmod->range(rng, 120);
	events: list of string;
	events = (string year + ": " + founder + " raised " + town +
		" under the " + faction + ".") :: events;
	year -= 20 + rngmod->range(rng, 40);
	if(factions != nil && tl factions != nil){
		events = (string year + ": the " + faction + " made war on the " +
			(hd tl factions).name + " over the " + tradegood +
			" trade.") :: events;
	}
	year -= 20 + rngmod->range(rng, 40);
	if(relics != nil){
		r := hd relics;
		events = (string year + ": the " + r.name + " was lost in " +
			r.place + ", and no party has brought it home.") :: events;
	}
	year -= 10 + rngmod->range(rng, 30);
	events = (string year + ": word reached " + town + " that " +
		problem + ".  It is true still.") :: events;

	return ref Chronicle(town, founder, faction, tradegood, problem,
		factions, relics, events);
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
