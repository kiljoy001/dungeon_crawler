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

	BagLayout: adt
	{
		w, h: int;
		header, body, entries, detail: Rect;
		rows: array of Rect;
		equip: array of Rect;	# weapon, armor, charm
		use: Rect;
	};

	B_SELECT, B_USE, B_EQUIP: con iota;

	BagAction: adt
	{
		kind, index: int;
	};

	LogLayout: adt
	{
		w, h: int;
		header, body: Rect;
		rows: array of Rect;
	};

	BattleLayout: adt
	{
		w, h: int;
		header, enemy, log, party, command: Rect;
		commands: array of Rect;	# ATTACK..FLEE
		overlay: Rect;			# ability/item overlay
		overlayrows: array of Rect;	# up to 8 rows
	};

	bagLayout:	fn(w, h, items: int): ref BagLayout;
	drawBag:	fn(b: ref Draw9->Batch, l: ref BagLayout,
			bag: list of (string, int), cat: ref Data->Catalog,
			party: array of ref PartyMember, selected, member: int);
	tapBag:		fn(l: ref BagLayout, items, selected: int,
			x, y: int): ref BagAction;

	logLayout:	fn(w, h, lines: int): ref LogLayout;
	drawLog:	fn(b: ref Draw9->Batch, l: ref LogLayout,
			lines: list of string, selected: int);
	tapLog:		fn(l: ref LogLayout, x, y: int): int;

	partyLayout:	fn(w, h, members: int): ref PartyLayout;
	drawParty:	fn(b: ref Draw9->Batch, l: ref PartyLayout,
			party: array of ref PartyMember, selected: int,
			cat: ref Data->Catalog);
	tapParty:	fn(l: ref PartyLayout, x, y: int): int;

	battleLayout:	fn(w, h: int): ref BattleLayout;
	drawBattle:	fn(b: ref Draw9->Batch, l: ref BattleLayout,
			st: ref Battle->State, selectedcmd: int);
	drawFlow:	fn(b: ref Draw9->Batch, l: ref BattleLayout,
			f: ref Flow->State);
	tapBattle:	fn(l: ref BattleLayout, f: ref Flow->State,
			x, y: int): list of ref Battle->Event;
};
