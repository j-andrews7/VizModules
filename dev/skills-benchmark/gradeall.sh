# bash gradeall.sh <run> ...   Grades two runs at a time against their prompts; more at once makes Chrome time out
RS="${RSCRIPT:-/c/Program Files/R/R-4.6.1/bin/x64/Rscript.exe}"; cd "$(dirname "$0")"; i=0
for r in "$@"; do i=$((i+1)); "$RS" grade.R "$r" $((8100+i*7)) > "runs/$r/grade.txt" 2>&1 & [ $((i%2)) -eq 0 ] && wait; done; wait
for r in "$@"; do grep "FAIL\|NO app\|rror in" "runs/$r/grade.txt"; echo "$r: $(grep -c PASS "runs/$r/grade.txt") pass / $(grep -c 'PASS\|FAIL' "runs/$r/grade.txt")"; done
