Dialog: module
{
	PATH: con "/dis/lib/vault/dialog.dis";

	Node: adt
	{
		id, text, nextid: string;
		choices: list of (string, string);	# label, node id
	};

	Runner: adt
	{
		nodes: list of ref Node;
		cur: ref Node;
		history: list of string;
		done: int;
	};

	# Text is a libtab document with schema=dialog and columns id,
	# text, next, choices.  choices is space-separated label:node.
	loadtext:	fn(text, start: string): (ref Runner, string);
	single:	fn(text: string): ref Runner;
	text:	fn(r: ref Runner): string;
	choices:	fn(r: ref Runner): list of string;
	choose:	fn(r: ref Runner, index: int): string;
	advance:	fn(r: ref Runner): string;
	done:	fn(r: ref Runner): int;
	history:	fn(r: ref Runner): list of string;
};
