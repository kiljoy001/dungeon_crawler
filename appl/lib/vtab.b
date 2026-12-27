implement Vtab;

include "sys.m";
	sys: Sys;

include "vtab.m";

inits()
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
}

# ---- list helpers -------------------------------------------------

# Lists are gathered last first and turned over once: to add at the end
# walks the whole list every time.
revs(l: list of string): list of string
{
	out: list of string;
	for(; l != nil; l = tl l)
		out = hd l :: out;
	return out;
}

revf(l: list of (string, string)): list of (string, string)
{
	out: list of (string, string);
	for(; l != nil; l = tl l)
		out = hd l :: out;
	return out;
}

appendf(l: list of (string, string), kv: (string, string)): list of (string, string)
{
	if(l == nil)
		return kv :: nil;
	return hd l :: appendf(tl l, kv);
}

# The entries in the file's order, with the fields of each.
reve(l: list of ref Entry): list of ref Entry
{
	out: list of ref Entry;
	for(; l != nil; l = tl l){
		(hd l).fields = revf((hd l).fields);
		out = hd l :: out;
	}
	return out;
}

# ---- codec --------------------------------------------------------

hexval(c: int): int
{
	if(c >= '0' && c <= '9')
		return c - '0';
	if(c >= 'a' && c <= 'f')
		return c - 'a' + 10;
	if(c >= 'A' && c <= 'F')
		return c - 'A' + 10;
	return -1;
}

charstr(v: int): string
{
	b := array[1] of byte;
	b[0] = byte v;
	return string b;
}

matchat(s: string, i: int, lit: string): int
{
	if(i + len lit > len s)
		return 0;
	return s[i:i + len lit] == lit;
}

escape(s: string): string
{
	out := "";
	for(i := 0; i < len s; i++){
		case s[i] {
		'&' =>
			out += "&amp;";
		'"' =>
			out += "&quot;";
		'<' =>
			out += "&lt;";
		'>' =>
			out += "&gt;";
		'\n' =>
			out += "&#10;";
		'\r' =>
			out += "&#13;";
		'\t' =>
			out += "&#9;";
		* =>
			out += s[i:i+1];
		}
	}
	return out;
}

unescape(s: string): string
{
	# Most text is one quoted run with nothing escaped in it.
	inits();
	(n, l) := sys->tokenize(s, "&\"");
	if(n == 1 && s[0] == '"' && len hd l == len s - 2)
		return hd l;
	out := "";
	i := 0;
	if(len s > 0 && s[0] == '"')
		i = 1;
	while(i < len s && s[i] != '"'){
		if(s[i] == '&'){
			if(matchat(s, i, "&amp;")){
				out += "&";
				i += 5;
				continue;
			}
			if(matchat(s, i, "&quot;")){
				out += "\"";
				i += 6;
				continue;
			}
			if(matchat(s, i, "&apos;")){
				out += "'";
				i += 6;
				continue;
			}
			if(matchat(s, i, "&lt;")){
				out += "<";
				i += 4;
				continue;
			}
			if(matchat(s, i, "&gt;")){
				out += ">";
				i += 4;
				continue;
			}
			if(i + 1 < len s && s[i+1] == '#'){
				j := i + 2;
				v := 0;
				ok := 0;
				if(j < len s && (s[j] == 'x' || s[j] == 'X')){
					j++;
					while(j < len s && hexval(s[j]) >= 0){
						v = v * 16 + hexval(s[j]);
						j++;
						ok = 1;
					}
				} else {
					while(j < len s && s[j] >= '0' && s[j] <= '9'){
						v = v * 10 + (s[j] - '0');
						j++;
						ok = 1;
					}
				}
				if(ok && j < len s && s[j] == ';' && v > 0 && v < 256){
					out += charstr(v);
					i = j + 1;
					continue;
				}
			}
		}
		out += s[i:i+1];
		i++;
	}
	return out;
}

cellval(key, val: string): string
{
	if(key == "text")
		return unescape(val);
	if(len val > 0 && val[0] == '"')
		return unescape(val);
	return val;
}

# ---- parse --------------------------------------------------------

prefix(s, p: string): int
{
	return len s >= len p && s[0:len p] == p;
}

findeq(s: string): int
{
	for(i := 0; i < len s; i++)
		if(s[i] == '=')
			return i;
	return -1;
}

parse(text: string): ref Tab
{
	t := ref Tab("", nil, nil);
	sawschema := 0;
	inentry := 0;
	cur: ref Entry = nil;
	inits();
	for((nil, lines) := sys->tokenize(text, "\n"); lines != nil; lines = tl lines){
		line := hd lines;
		if(len line > 0 && line[len line - 1] == '\r')
			line = line[0:len line - 1];
		if(len line == 0)
			continue;
		if(prefix(line, "# end"))
			break;
		if(line[0] == '#')
			continue;
		if(prefix(line, "schema=")){
			t.schema = line[7:];
			sawschema = 1;
			inentry = 0;
			continue;
		}
		if(line[0] == '\t' || line[0] == ' '){
			kv := line;
			while(len kv > 0 && (kv[0] == '\t' || kv[0] == ' '))
				kv = kv[1:];
			eq := findeq(kv);
			if(eq > 0){
				key := kv[0:eq];
				val := kv[eq+1:];
				if(key == "col" && !inentry)
					t.cols = val :: t.cols;
				else if(inentry && cur != nil)
					cur.fields = (key, cellval(key, val)) :: cur.fields;
			}
			continue;
		}
		cur = ref Entry(nil);
		t.entries = cur :: t.entries;
		inentry = 1;
		eq := findeq(line);
		if(eq > 0)
			cur.fields = (line[0:eq], cellval(line[0:eq], line[eq+1:])) :: nil;
	}
	if(!sawschema)
		return nil;
	t.cols = revs(t.cols);
	t.entries = reve(t.entries);
	return t;
}

# ---- serialise ----------------------------------------------------

needsquote(key, val: string): int
{
	if(key == "text")
		return 1;
	if(len val == 0)
		return 0;
	if(val[0] == ' ' || val[len val - 1] == ' ')
		return 1;
	for(i := 0; i < len val; i++){
		case val[i] {
		'&' or '"' or '<' or '>' or '\n' or '\r' or '\t' =>
			return 1;
		* =>
			;
		}
	}
	return 0;
}

serialise(t: ref Tab): string
{
	if(t == nil)
		return "";
	out := "schema=" + t.schema + "\n";
	for(cl := t.cols; cl != nil; cl = tl cl)
		out += "\tcol=" + hd cl + "\n";
	out += "\n";
	for(el := t.entries; el != nil; el = tl el){
		e := hd el;
		first := 1;
		for(fl := e.fields; fl != nil; fl = tl fl){
			(k, v) := hd fl;
			if(!first)
				out += "\t";
			first = 0;
			out += k + "=";
			if(needsquote(k, v))
				out += "\"" + escape(v) + "\"";
			else
				out += v;
			out += "\n";
		}
		out += "\n";
	}
	out += "# end\n";
	return out;
}

# ---- access -------------------------------------------------------

get(e: ref Entry, key: string): string
{
	if(e == nil)
		return "";
	for(fl := e.fields; fl != nil; fl = tl fl){
		(k, v) := hd fl;
		if(k == key)
			return v;
	}
	return "";
}

has(e: ref Entry, key: string): int
{
	if(e == nil)
		return 0;
	for(fl := e.fields; fl != nil; fl = tl fl){
		(k, v) := hd fl;
		if(k == key)
			return 1;
	}
	return 0;
}

set(e: ref Entry, key: string, val: string)
{
	if(e == nil)
		return;
	out: list of (string, string);
	done := 0;
	for(fl := e.fields; fl != nil; fl = tl fl){
		(k, v) := hd fl;
		if(k == key && !done){
			out = appendf(out, (key, val));
			done = 1;
		} else
			out = appendf(out, (k, v));
	}
	if(!done)
		out = appendf(out, (key, val));
	e.fields = out;
}

find(t: ref Tab, key: string, val: string): ref Entry
{
	if(t == nil)
		return nil;
	for(el := t.entries; el != nil; el = tl el){
		e := hd el;
		if(get(e, key) == val)
			return e;
	}
	return nil;
}
