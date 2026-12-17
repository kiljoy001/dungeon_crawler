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
		equip: array of Rect;	# weapon, armor, charm, helm, boots, gloves, ring, amulet
		use: Rect;
		equipbtn: Rect;		# explicit EQUIP action button
		members: array of Rect;	# party recipient tabs
		off, vis: int;		# scroll window into the bag
		track, thumb: Rect;	# left-side scrollbar (empty if it fits)
	};

	B_SELECT, B_USE, B_EQUIP, B_MEMBER, B_SCROLL: con iota;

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

	CreateLayout: adt
	{
		w, h: int;
		header: Rect;
		rows, callrect, namerect: array of Rect;
		size, start: Rect;
	};

	C_CALLING, C_NAME, C_SIZE, C_START: con iota;

	CreateAction: adt
	{
		kind, index: int;
	};

	ConfirmLayout: adt
	{
		w, h: int;
		header, body, yes, no: Rect;
	};

	LevelLayout: adt
	{
		w, h: int;
		header, body: Rect;
		rows: array of Rect;	# five stats
		plus, minus: array of Rect;
		done: Rect;
	};

	L_PLUS, L_MINUS, L_DONE: con iota;

	LevelAction: adt
	{
		kind, index: int;
	};

	EndLayout: adt
	{
		w, h: int;
		header, title, body, prompt: Rect;
		rows: array of Rect;
	};

	TownLayout: adt
	{
		w, h: int;
		header, art, stock, detail, buy, sell, rest, launch, retire: Rect;
		rows: array of Rect;
	};

	T_SELECT, T_BUY, T_SELL, T_REST, T_SETOUT, T_LEAVE: con iota;

	TownAction: adt
	{
		kind, index: int;
	};

	BattleLayout: adt
	{
		w, h: int;
		header, enemy, log, party, command: Rect;
		commands: array of Rect;	# ATTACK..FLEE
		overlay: Rect;			# ability/item overlay
		overlayrows: array of Rect;	# up to 8 rows
	};

	bagLayout:	fn(w, h, items, off: int): ref BagLayout;
	drawBag:	fn(b: ref Draw9->Batch, l: ref BagLayout,
			bag: list of (string, int), cat: ref Data->Catalog,
			party: array of ref PartyMember, selected, member: int);
	drawBagGold:	fn(b: ref Draw9->Batch, l: ref BagLayout, gold: int);
	drawBagMsg:	fn(b: ref Draw9->Batch, l: ref BagLayout, msg: string);
	tapBag:		fn(l: ref BagLayout, items, selected: int,
			x, y: int): ref BagAction;

	logLayout:	fn(w, h, lines: int): ref LogLayout;
	drawLog:	fn(b: ref Draw9->Batch, l: ref LogLayout,
			lines: list of string, selected: int);
	tapLog:		fn(l: ref LogLayout, x, y: int): int;

	partyLayout:	fn(w, h, members: int): ref PartyLayout;
	skilllisted:	fn(c: ref Rules->Character, ab: ref Rules->Ability): int;
	drawParty:	fn(b: ref Draw9->Batch, l: ref PartyLayout,
			party: array of ref PartyMember, selected: int,
			cat: ref Data->Catalog);
	tapParty:	fn(l: ref PartyLayout, x, y: int): int;

	createLayout:	fn(w, h, rows: int): ref CreateLayout;
	drawCreate:	fn(b: ref Draw9->Batch, l: ref CreateLayout,
			cat: ref Data->Catalog, picks, pnames: array of int,
			rows: int);
	tapCreate:	fn(l: ref CreateLayout, x, y: int): ref CreateAction;

	confirmLayout:	fn(w, h: int): ref ConfirmLayout;
	drawConfirm:	fn(b: ref Draw9->Batch, l: ref ConfirmLayout,
			prompt: string);
	tapConfirm:	fn(l: ref ConfirmLayout, x, y: int): int;

	callingkit:	fn(c: ref Data->Calling): string;

	levelLayout:	fn(w, h: int): ref LevelLayout;
	drawLevel:	fn(b: ref Draw9->Batch, l: ref LevelLayout,
			c: ref Rules->Character);
	tapLevel:	fn(l: ref LevelLayout, x, y: int): ref LevelAction;

	endLayout:	fn(w, h, lines: int): ref EndLayout;
	drawEnd:	fn(b: ref Draw9->Batch, l: ref EndLayout,
			title: string, lines: list of string);
	tapEnd:		fn(l: ref EndLayout, x, y: int): int;

	townLayout:	fn(w, h, items: int): ref TownLayout;
	drawTown:	fn(b: ref Draw9->Batch, l: ref TownLayout,
			cat: ref Data->Catalog, bag: list of (string, int),
			gold, selected, complete: int, msg: string);
	tapTown:	fn(l: ref TownLayout, items, x, y: int): ref TownAction;

	battleLayout:	fn(w, h: int): ref BattleLayout;
	drawBattle:	fn(b: ref Draw9->Batch, l: ref BattleLayout,
			st: ref Battle->State, selectedcmd: int);
	drawFlow:	fn(b: ref Draw9->Batch, l: ref BattleLayout,
			f: ref Flow->State);
	tapBattle:	fn(l: ref BattleLayout, f: ref Flow->State,
			x, y: int): list of ref Battle->Event;
};
