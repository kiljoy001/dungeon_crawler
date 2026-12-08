implement Rumor9P;

include "sys.m";
	sys: Sys;

include "rumor9p.m";

MNT: con "/n/vaultrumor";

readfile(path: string): (string, string)
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return (nil, path+": "+sys->sprint("%r"));
	buf := array[65536] of byte;
	n := 0;
	for(;;){
		m := sys->read(fd, buf[n:], len buf - n);
		if(m <= 0)
			break;
		n += m;
		if(n == len buf)
			break;
	}
	return (string buf[0:n], nil);
}

writefile(path, text: string): string
{
	fd := sys->open(path, Sys->OWRITE);
	if(fd == nil)
		return path+": "+sys->sprint("%r");
	b := array of byte text;
	if(sys->write(fd, b, len b) != len b)
		return path+": "+sys->sprint("%r");
	return nil;
}

contains(s, p: string): int
{
	if(len p == 0)
		return 1;
	for(i := 0; i + len p <= len s; i++)
		if(s[i:i+len p] == p)
			return 1;
	return 0;
}

ask(addr, world, persona, prompt: string): (string, string)
{
	sys = load Sys Sys->PATH;
	if(sys == nil)
		return (nil, "no Sys");
	if(addr == "")
		return (nil, "no 9P address");
	mounted := 0;
	if(addr != "local"){
		(fd, conn) := sys->dial(addr, nil);
		if(fd < 0)
			return (nil, "dial: "+sys->sprint("%r"));
		sys->create(MNT, Sys->OREAD, Sys->DMDIR|8r777);
		if(sys->mount(conn.dfd, nil, MNT, Sys->MREPL, "") < 0)
			return (nil, "mount: "+sys->sprint("%r"));
		mounted = 1;
	}
	err := writefile(MNT+"/world", world);
	if(err == nil)
		err = writefile(MNT+"/ctl", "sys "+persona);
	if(err == nil)
		err = writefile(MNT+"/prompt", prompt);
	if(err != nil){
		if(mounted)
			sys->unmount(MNT, nil);
		return (nil, err);
	}
	(info, ierr) := readfile(MNT+"/info");
	for(k := 0; k < 45; k++){
		if(ierr == nil && done(info))
			break;
		sys->sleep(100);
		(info, ierr) = readfile(MNT+"/info");
	}
	(text, terr) := readfile(MNT+"/stream");
	if(mounted){
		sys->unmount(MNT, nil);
		sys->remove(MNT);
	}
	if(ierr == nil && !done(info))
		return (nil, "generation incomplete");
	if(terr != nil)
		return (nil, terr);
	return (text, nil);
}

done(info: string): int
{
	if(info == "")
		return 0;
	if(contains(info, "OFFLINE") || contains(info, "GENERATING"))
		return 0;
	if(contains(info, "Status: IDLE"))
		return 1;
	return 0;
}

ready(addr: string): int
{
	sys = load Sys Sys->PATH;
	if(sys == nil || addr == "")
		return 0;
	if(addr == "local"){
		(info, err) := readfile(MNT+"/info");
		if(err != nil)
			return 0;
		return done(info);
	}
	(fd, nil) := sys->dial(addr, nil);
	if(fd < 0)
		return 0;
	return 1;
}
