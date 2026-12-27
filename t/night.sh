#!/bin/sh
# Self-played games for hours, on a copy of the build so that work can go on:
# night.sh hours jobs firstseed.  One line a game in results, and the last
# actions of any that went wrong in failures.
hours=$1
jobs=$2
seed=$3
mkdir -p build
dir=$(mktemp -d "$PWD/build/night-XXXXXX")
cp -a build/root "$dir/root"
end=$(($(date +%s) + hours * 3600))
echo "$dir"
player() {
	s=$1
	mkdir -p "$dir/root/tmp/p$1"
	while [ "$(date +%s)" -lt "$end" ]; do
		timeout 1800 "$dir/root/emu" -r "$dir/root" /dis/sh.dis -c \
			"/dis/vault/vaultfall.dis '-soak=60000' '-seed=$s' '-save=/tmp/p$1'" \
			>"$dir/out$1" 2>&1
		grep '^soak:' "$dir/out$1" >>"$dir/results" ||
			echo "soak: seed $s did not finish" >>"$dir/results"
		grep -q '^soak: .* ok,' "$dir/out$1" || {
			echo "== seed $s"
			cat "$dir/out$1"
		} >>"$dir/failures"
		s=$((s + jobs))
	done
}
j=0
while [ "$j" -lt "$jobs" ]; do
	player $((seed + j)) &
	j=$((j + 1))
done
wait
echo "finished: $(grep -c ' ok,' "$dir/results") of $(wc -l <"$dir/results") games played through" >>"$dir/results"
