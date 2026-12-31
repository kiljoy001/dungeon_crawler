# The small things that happen: data/events.tab, hundreds of them, each
# at odds of its own, one in so many steps.  Nothing here is tied to a floor
# or a monster.  An event may want something to be so (of the party, the
# place, or the facts: see Lore), takes its names from the fact that made it
# possible, and may leave a fact behind for the town to tell and for another
# event to follow on.
# Include Game, History, Pub and Lore before this file.
Event: module
{
	PATH: con "/dis/lib/vault/event.dis";

	GAP: con 60;		# after one, none while walking for so many steps

	# The moments, as the table's "at" has them: step (below ground), trail,
	# street (a step in town); and the first step after coming to a floor, to
	# town, after a won fight and after a night's rest: floor, town, win, rest.
	# Those whose dice have come up at this moment.  Cheap: nothing but the
	# dice is looked at.
	rolled:	fn(g: ref Game->State, at: string): list of ref Data->Event;

	Happening: adt
	{
		e: ref Data->Event;
		text: string;		# what is read, or what is asked
		names: array of (string, string);
		hero: int;		# whom it happens to, by place in the party
		dice: ref Rng->State;
	};
	# The first of them that can happen here, set down as having happened; or nil.
	choose:	fn(g: ref Game->State, ch: ref History->Chronicle, facts: list of ref Save->Fact,
			l: list of ref Data->Event): ref Happening;
	asks:	fn(h: ref Happening): int;	# whether it waits for a yes or a no

	# What comes of it: what is read, and whom it leaves the party fighting
	# (enemy or encounter, how many), "" for nobody.
	YES, NO, BAD: con iota;		# BAD is a yes that went wrong
	settle:	fn(g: ref Game->State, h: ref Happening, yes: int): (string, string, int);
	outcome:	fn(g: ref Game->State, h: ref Happening, which: int): (string, string, int);

	# Events made of the nouns (data/nouns.tab), a fact of one to a fact of
	# another: the first asks, the second says what comes of a yes, and either
	# may be changed by it.  Each fact asks once in a run, and answers once.
	# Such an event's id is "noun.fact+noun.fact".
	NOUNODDS: con 110;	# one in so many steps below ground
	paired:	fn(cat: ref Data->Catalog, id: string): ref Data->Event;	# or one of the table's
	pairs:	fn(cat: ref Data->Catalog): list of string;	# every one there is

	# Of the people among the nouns who have a look, one who would have something
	# to ask of a party on this floor, by the floor's own dice; nil for nobody.
	# None of them asks but by being met.
	ASTRAY: con 3;		# one floor in so many
	astray:	fn(g: ref Game->State, facts: list of ref Save->Fact): ref Data->Noun;
	# What comes of meeting them: as choose.  From behind, they jump first.
	met:	fn(g: ref Game->State, ch: ref History->Chronicle, facts: list of ref Save->Fact,
			who: string, behind: int): ref Happening;

	did:	fn(g: ref Game->State, tag: string): int;
	happened:	fn(g: ref Game->State): int;	# how many this run
	# What is wrong with the table: names of nothing, a tag nothing leaves.
	faults:	fn(cat: ref Data->Catalog): list of string;
};
