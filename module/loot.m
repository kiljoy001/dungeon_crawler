Loot: module
{
	PATH: con "/dis/lib/vault/loot.dis";

	gen:	fn(cat: ref Data->Catalog, rng: ref Rng->State,
			level: int, forced: string): ref Rules->Item;
	# Every censer has a smoke of its own: burn, poison and magic back are
	# each in it or not, on an even roll, and it is said in its text.
	smoke:	fn(li: ref Rules->Item, rng: ref Rng->State);
	newid:	fn(rng: ref Rng->State): string;
};
