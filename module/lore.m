# What is so in the world, who in town knows it, and how each of them says
# it.  The chronicle's facts are worked out from it every time; the party's
# own are kept in the run (Save->Fact).  Nothing here is tied to a floor or a
# monster: whatever wants to know what has happened asks for the facts.
# Include Save, Data, Rng, History and Pub before this file.
Lore: module
{
	PATH: con "/dis/lib/vault/lore.dis";

	# The facts' verbs.  From the chronicle:
	#	sealed who what place	a keeper bound a burden there
	#	broke who what place	and that seal has failed since
	#	casts who what place	the keeper whose shadow walks the vault by itself,
	#				what it is called, and where they made their seal
	#	tool who what place	a keeper's seal-tool lies there
	#	raised who what place	a founder built the town for a faction
	#	war who what place	two factions fought over a trade
	#	trouble what		what is wrong in town
	#	hid who what place	a keeper walled up a room there, with what
	# From the party's earlier runs:
	#	fell who what place	who led a party that died there
	# From the chronicle too, until the party changes it (day is then when):
	#	is who what		which of its few facts is so of a noun
	# And from this one, kept with it:
	#	took who what place	they brought up a seal-tool
	#	gave who what		and gave it to the keeper
	#	sold who what		or to the merchant
	#	slew who what place	they beat a boss
	#	lost who place		one of them was carried out of there
	#	found who what place	they opened a room a keeper (who) had walled up
	#	did who what place	one of the small events, by its tag, that
	#				the town hears of (data/spice.tab, news.TAG)
	#	event - what		an event that has happened (its day is in steps)
	# Of the floor somebody stands on, for them to tell:
	#	way - what		which way its stair down is
	#	prize who what place	what carries a prize there
	known:	fn(ch: ref History->Chronicle, run: ref Save->Run,
			mine: list of ref Pub->Deed): list of ref Save->Fact;
	hidden:	fn(ch: ref History->Chronicle): list of ref Save->Fact;	# the "hid" ones
	hiddenat:	fn(ch: ref History->Chronicle, floor: string): ref Save->Fact;
	key:	fn(f: ref Save->Fact): string;
	has:	fn(run: ref Save->Run, verb, what: string): int;
	# Write down what the party has done; once is enough for each thing.
	add:	fn(run: ref Save->Run, day: int, verb, who, what, place: string);

	# The nouns (data/nouns.tab): one of the few facts each can have is so at a
	# time, "is" among the facts known.  The chronicle has what it was when the
	# run began; what the party has changed since is kept with the run.
	noun:	fn(cat: ref Data->Catalog, id: string): ref Data->Noun;
	nounfact:	fn(n: ref Data->Noun, id: string): ref Data->NounFact;
	so:	fn(facts: list of ref Save->Fact, n: ref Data->Noun): ref Data->NounFact;
	become:	fn(run: ref Save->Run, day: int, noun, fact: string);
	# The names their words may use: {keeper} {burden} {town} {faction}, and
	# {folk} (short: {home}), whose {lost} went below.
	nounnames:	fn(cat: ref Data->Catalog, ch: ref History->Chronicle, seed: big): array of (string, string);

	# Those who walk about the town, five of the six trades by the seed, and
	# after them those who have their places in it or below it (Data's NPCs).
	PEOPLE: con 5;
	Person: adt
	{
		trade, name, title: string;	# "lamplighter", "Odric", "Odric the lamplighter"
		look: int;		# which figure the view draws; -1 for one with a place
		kin, kinplace: string;	# who of theirs went down, and where
		friend: int;		# whom they think of first, by number
		stops: list of string;	# the places they go about between
		home: string;		# the part of the vault they live in, for one below
	};
	people:	fn(cat: ref Data->Catalog, ch: ref History->Chronicle, seed: big): array of ref Person;
	id:	fn(p: ref Person): string;	# as rumours name them: "folk:lamplighter", "town-guard"

	# Whether one of them knows a fact, on a day of the town's and so many
	# steps into it: news of the party goes from mouth to mouth, and is all
	# over town the day after.  WRONG is that they have it wrong.
	NO, RIGHT, WRONG: con iota;
	knows:	fn(p: ref Person, f: ref Save->Fact, seed: big, day, steps: int): int;

	# What they say to the party now: (topic, text, truth).  A topic is said
	# once by each of them; the topic is "" when they only pass the time.
	talk:	fn(cat: ref Data->Catalog, ch: ref History->Chronicle, run: ref Save->Run,
			facts: list of ref Save->Fact, who: array of ref Person, n, day: int): (string, string, int);
};
