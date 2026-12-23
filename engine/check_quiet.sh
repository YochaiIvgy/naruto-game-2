#!/bin/bash
# Same checks without a picture (no graphics card load) side by side, four at a time.
cd "$(dirname "$0")"; export SKIP_IMPORT=1; O="$1"; shift
one() { ./run_quiet.sh 90 ${2} > "$O/$1.txt" 2>&1; }
export -f one; export O
want="${@:-a b keys forest town off houses forward forward2 aiming edging loose moves random}"
declare -A M=([a]="--chaintest --a" [b]="--chaintest --b" [forest]="--chaintest --c" [town]="--chaintest --c --town" [keys]="--chaintest --b --keys" [houses]="--chaintest --c --houses" [forward]="--chaintest --c --forward" [forward2]="--chaintest --c --forward --two" [loose]="--loose" [hair]="--hair" [look]="--look --tag=after" [costs]="--look --costs" [free]="--chaintest --c --free" [mash]="--chaintest --c --mash" [aiming]="--chaintest --c --aiming" [edging]="--chaintest --c --edging" [off]="--chaintest --c --off" [spot]="--autotest --random --spot" [side]="--chaintest --side" [water]="--chaintest --water" [film]="--chaintest --zipfilm" [moves]="--autotest --moves" [random]="--autotest --random")
n=0
for k in $want; do one $k "${M[$k]}" & n=$((n+1)); [ $n -ge 3 ] && wait -n; done; wait
for f in $want; do echo "== $f"; grep -hE "PASS|FAIL|ENDED|RESULT|ERROR|rror:|swapped|stuck|pulled|ignored:|yanked|no Q|nothing there|arrive|kicked|backwards|chain lost at|refused:|momentum:|row |saved|no launch|at: " "$O/$f.txt" | head -40; grep -q "RESULT\|saved" "$O/$f.txt" || echo "DID NOT FINISH"; done
