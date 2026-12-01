Vtab: module
{
	PATH: con "/dis/lib/vault/vtab.dis";

	Entry: adt
	{
		fields: list of (string, string);
	};

	Tab: adt
	{
		schema: string;
		cols: list of string;
		entries: list of ref Entry;
	};

	# nil when the text has no schema= line.
	parse:	fn(text: string): ref Tab;
	serialise:	fn(t: ref Tab): string;

	escape:	fn(s: string): string;
	unescape:	fn(s: string): string;

	get:	fn(e: ref Entry, key: string): string;
	set:	fn(e: ref Entry, key: string, val: string);
	find:	fn(t: ref Tab, key: string, val: string): ref Entry;
	has:	fn(e: ref Entry, key: string): int;
};
