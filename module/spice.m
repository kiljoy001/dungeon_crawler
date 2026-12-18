# The spice: slot libraries the generators draw from, the
# way Qud draws from its HistorySpice.  Entries live in
# data/spice.tab under dotted categories such as
# "elements.rust.signs" or "gossip.leadins".  Include
# Data and Rng before this file.
Spice: module
{
	PATH: con "/dis/lib/vault/spice.dis";

	# How many entries a category holds (0 when absent).
	count: fn(cat: ref Data->Catalog, category: string): int;

	# One entry from the category, chosen by the RNG.
	draw: fn(cat: ref Data->Catalog, category: string,
		rng: ref Rng->State): string;

	# One entry chosen by a stable hash of the key, so the
	# same topic always draws the same spice.
	drawh: fn(cat: ref Data->Catalog, category: string,
		key: string): string;
};
