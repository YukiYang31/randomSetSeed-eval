#!/bin/bash
# Reproduces everything in results/: fetches the subject programs, counts and checks each one,
# and writes results/summary.tsv, one row per subject.
#
# See README.md for what must be installed.

set -eu
cd "$(dirname "$0")"

./setup.sh
subjects=$(grep -v '^#' subjects.txt | cut -d'|' -f1)
for subject in $subjects; do
  echo "== $subject"
  ./run.sh count "$subject"
  ./run.sh check "$subject"
done

# Prints the number of checker warnings in log file $1.
warnings() {
  grep -cE 'warning: \[' "$1" || true
}

{
  printf 'subject\tJava files\tcode lines\tsetSeed call sites\tRandom subclasses'
  printf '\tcalls of ThreadLocalRandom.current() or Random.from\tdeclarations of type Random'
  printf '\twarnings without annotations\t@SettableSeed annotations\ttrue positives\tfalse positives'
  printf '\twarnings with annotations\n'
  for subject in $subjects; do
    dir=results/$subject
    printf '%s\t%s' "$subject" "$(cut -f2 "$dir/counts.tsv" | paste -s)"
    log=$dir/unannotated.log
    printf '\t%s' "$(warnings "$log")"
    patch=annotations/$subject.patch
    if [ -f "$patch" ]; then
      # Added lines that are not import statements: one @SettableSeed per annotation.
      annotations=$(grep '^+' "$patch" | grep -vE '^\+\+\+|^\+import ' | grep -o '@SettableSeed' | wc -l)
      # One @SuppressWarnings per warning, whose comment says whether it is a true positive.
      tp=$(grep -c '^+.*@SuppressWarnings(.*// true positive' "$patch" || true)
      fp=$(grep -c '^+.*@SuppressWarnings(.*// false positive' "$patch" || true)
      log=$dir/annotated.log
    else
      # No patch: the annotated source is the released source.
      annotations=0
      tp=0
      fp=0
    fi
    printf '\t%s\t%s\t%s\t%s\n' "$annotations" "$tp" "$fp" "$(warnings "$log")"
  done
} | awk -F'\t' -v OFS='\t' '
  { print }
  NR > 1 { for (i = 2; i <= NF; i++) total[i] += $i }
  END { printf "total"; for (i = 2; i <= NF; i++) printf "\t%d", total[i]; printf "\n" }
' > results/summary.tsv

echo "== results/summary.tsv"
cat results/summary.tsv
