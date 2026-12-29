include "battle.m";

Flow: module
{
	PATH: con "/dis/lib/vault/flow.dis";

	# FOES: a foe is next to act; foe() takes its turn, one at a time, so
	# that each can be shown before the next.
	COMMAND, ABILITY, ITEM, TARGET, OVER, FOES: con iota;

	State: adt
	{
		st: ref Battle->State;
		mode, cmd, target: int;
		ability, item, message: string;
		did: ref Battle->Action;	# what the last hero to act did
	};

	new:	fn(st: ref Battle->State): ref State;
	modeof:	fn(f: ref State): int;
	current:	fn(f: ref State): int;

	command:	fn(f: ref State, cmd: int): list of ref Battle->Event;
	ability:	fn(f: ref State, id: string): list of ref Battle->Event;
	item:	fn(f: ref State, id: string): list of ref Battle->Event;
	target:	fn(f: ref State, i: int): list of ref Battle->Event;
	foe:	fn(f: ref State): list of ref Battle->Event;
	cancel:	fn(f: ref State): int;

	abilities:	fn(f: ref State): list of string;
	lacks:	fn(f: ref State, id: string): string;
	items:	fn(f: ref State): list of string;
	targets:	fn(f: ref State): list of int;
};
