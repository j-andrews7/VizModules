# bash controlsall.sh <app run> ...   Tests every control of each app in four parts, one app at a time; writes runs/<run>/controls.csv
RS="${RSCRIPT:-/c/Program Files/R/R-4.6.1/bin/x64/Rscript.exe}"; cd "$(dirname "$0")"; H="$(pwd -W 2>/dev/null || pwd)"
for r in "$@"; do case $r in *scratch*) L=("" "$H/lib_scratch");; *) L=("$H/lib_control");; esac
for s in 0 1 2 3; do "$RS" grade_controls.R "runs/$r/work" $((8600+s)) $s 4 "runs/$r/part$s.csv" "${L[@]}" > "runs/$r/part$s.log" 2>&1 & done; wait
{ head -1 "runs/$r/part0.csv"; cat "runs/$r"/part?.csv | grep -v '^"id"'; } > "runs/$r/controls.csv"; cat "runs/$r"/part?.log | grep rror; rm -f "runs/$r"/part?.csv "runs/$r"/part?.log
C="runs/$r/controls.csv"; echo "$r: $(grep -v null "$C" | grep -c TRUE,TRUE) work / $(grep -v null "$C" | grep -c 'TRUE\|FALSE') tested; missing $(grep -c 'FALSE,FALSE' "$C"); false positives $(grep null "$C" | grep -c TRUE,TRUE) / $(grep -c null "$C"); no effect: $(grep -v null "$C" | grep 'FALSE$' | cut -d, -f1 | tr -d '"' | tr '\n' ' ')"; done
