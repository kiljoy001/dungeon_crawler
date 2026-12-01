include "draw9.m";
include "flow.m";

Screen: module
{
	PATH: con "/dis/lib/vault/screen.dis";

	Rect: adt
	{
		x, y, w, h: int;
	};

	PartyMember: adt
	{
		c: ref Rules->Character;
		abilities: list of string;
	};

	PartyLayout: adt
	{
		w, h: int;
		header, body, tabs: Rect;
		tab: array of Rect;
		stats: array of Rect;	# five stat rows
		hpbar, mpbar, ppbar: Rect;
		abilities: Rect;
	};

	BattleLayout: adt
	{
		w, h: int;
		header, enemy, log, party, command: Rect;
		commands: array of Rect;	# ATTACK..FLEE
		overlay: Rect;			# ability/item overlay
		overlayrows: array of Rect;	# up to 8 rows
	};

	partyLayout:	fn(w, h, members: int): ref PartyLayout;
	drawParty:	fn(b: ref Draw9->Batch, l: ref PartyLayout,
			party: array of ref PartyMember, selected: int,
			cat: ref Data->Catalog);

	battleLayout:	fn(w, h: int): ref BattleLayout;
	drawBattle:	fn(b: ref Draw9->Batch, l: ref BattleLayout,
			st: ref Battle->State, selectedcmd: int);
	drawFlow:	fn(b: ref Draw9->Batch, l: ref BattleLayout,
			f: ref Flow->State);
	tapBattle:	fn(l: ref BattleLayout, f: ref Flow->State,
			x, y: int): list of ref Battle->Event;
};
