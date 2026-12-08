# App-layer 9P client for bitnet9p.  Not used by headless modules.
Rumor9P: module
{
	PATH: con "/dis/lib/vault/rumor9p.dis";

	# Dial/mount one session, pin world and persona, write the talk
	# request, poll /info, read the narration.  Returns (text, err).
	ask:	fn(addr, world, persona, prompt: string): (string, string);

	# 1 when /info says generation is finished.
	done:	fn(info: string): int;

	# Up-check: 1 when the LLM endpoint is mounted/reachable and ready.
	ready:	fn(addr: string): int;
};
