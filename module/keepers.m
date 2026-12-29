Keepers: module
{
	PATH: con "/dis/lib/vault/keepers.dis";

	# What is happening at the counter.
	GREET, LOOK, BOUGHT, SOLD, POOR, NONELEFT, SELLING, NOTHING, BUYING: con iota;

	# A shop's keeper, by its trade: what they are called.
	name:	fn(trade: string): string;

	# What the keeper says.  It goes by the party, the thing at hand (or nil)
	# and n, which picks among ways of saying the same.
	speak:	fn(trade: string, what: int, party: array of ref Save->Member,
			it: ref Rules->Item, n: int): string;

	# What the innkeeper says when the party has rested, or cannot pay to.
	inn:	fn(rested: int, n: int): string;
	INNKEEPER: con "Maren of Threshold";
	PUBLICAN: con "Corm of the Low Lantern";

	# Whose portrait goes with a name in the talk window, or "".
	faceof:	fn(name: string): string;
};
