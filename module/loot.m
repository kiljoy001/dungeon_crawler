Loot: module
{
	PATH: con "/dis/lib/vault/loot.dis";

	gen:	fn(cat: ref Data->Catalog, rng: ref Rng->State,
			level: int, forced: string): ref Rules->Item;
};
