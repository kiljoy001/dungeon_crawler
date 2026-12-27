#!/bin/sh
# The game played by itself: soak.sh first count actions
# The even seeds play heroes who do not tire.  A run that goes wrong prints
# its seed, which finds it again: make soak FIRST=7 SEEDS=1
first=$1
count=$2
actions=$3
root=$PWD/build/root
mkdir -p build "$root/tmp"
logs=$(mktemp -d build/soak-XXXXXX)
one() {
	mkdir -p "$root/tmp/$(basename "$logs")-$1"
	timeout 900 "$root/emu" -r "$root" /dis/sh.dis -c \
		"/dis/vault/vaultfall.dis '-soak=$actions' '-seed=$1' '-save=/tmp/$(basename "$logs")-$1'" \
		>"$logs/$1" 2>&1
	grep -q '^soak:' "$logs/$1" || echo "soak: seed $1 did not finish" >>"$logs/$1"
}
i=0
while [ "$i" -lt "$count" ]; do
	one $((first + i)) &
	i=$((i + 1))
	[ $((i % 8)) -eq 0 ] && wait
done
wait
cat "$logs"/* | grep -v fsqid
ok=$(cat "$logs"/* | grep -c '^soak: .* ok,')
echo "$ok of $count games played through; logs in $logs"
[ "$ok" -eq "$count" ]
