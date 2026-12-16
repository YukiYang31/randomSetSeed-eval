#!/bin/bash
# Reproduces everything in results/ and summary.csv: fetches the subject programs, counts and
# checks each one, and writes summary.csv, one row per subject.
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

# Writes work/github.tsv: each subject's GitHub stars and the date of the latest commit on its
# default branch.  Both are read at run time, so they change from run to run.
for subject in $subjects; do
  repo=$(grep "^$subject|" subjects.txt | cut -d'|' -f2)
  stars=$(curl -sf "https://api.github.com/repos/$repo" | grep -m1 '"stargazers_count"' | tr -dc 0-9)
  [ -n "$stars" ] || { echo "cannot read the stars of $repo from the GitHub API" >&2; exit 1; }
  # Fetches only the latest commit object, without its tree.
  tmp=$(mktemp -d)
  git init -q "$tmp"
  git -C "$tmp" fetch -q --depth 1 --filter=tree:0 "https://github.com/$repo.git" HEAD
  last_commit=$(git -C "$tmp" log -1 --format=%cs FETCH_HEAD)
  rm -rf "$tmp"
  printf '%s\t%s\t%s\n' "$subject" "$stars" "$last_commit"
done > work/github.tsv

{
  printf 'subject\trepository\tGitHub stars\tlast commit'
  printf '\tJava files\tcode lines\tsetSeed call sites\tRandom subclasses'
  printf '\tcalls of ThreadLocalRandom.current() or Random.from\tdeclarations of type Random'
  printf '\twarnings without annotations\t@SettableSeed annotations\ttrue positives'
  printf '\tfalse positives of the RandomSetSeed Checker\tfalse positives of the Checker Framework\n'
  for subject in $subjects; do
    dir=results/$subject
    repo=$(grep "^$subject|" subjects.txt | cut -d'|' -f2)
    printf '%s\thttps://github.com/%s\t%s' "$subject" "$repo" "$(grep "^$subject	" work/github.tsv | cut -f2-)"
    printf '\t%s' "$(cut -f2 "$dir/counts.tsv" | paste -s)"
    printf '\t%s' "$(warnings "$dir/unannotated.log")"
    patch=annotations/$subject.patch
    if [ -f "$patch" ]; then
      # Added lines that are not import statements: one @SettableSeed per annotation.
      annotations=$(grep '^+' "$patch" | grep -vE '^\+\+\+|^\+import ' | grep -o '@SettableSeed' | wc -l)
      # One @SuppressWarnings per warning, whose comment says whether it is a true positive, and
      # whether a false positive is one of the RandomSetSeed Checker or of the Checker Framework.
      tp=$(grep -c '^+.*@SuppressWarnings(.*// true positive' "$patch" || true)
      fp_checker=$(grep -c '^+.*@SuppressWarnings(.*// false positive of the RandomSetSeed Checker' "$patch" || true)
      fp_framework=$(grep -c '^+.*@SuppressWarnings(.*// false positive of the Checker Framework' "$patch" || true)
    else
      # No patch: nothing was annotated or classified.
      annotations=0
      tp=0
      fp_checker=0
      fp_framework=0
    fi
    printf '\t%s\t%s\t%s\t%s\n' "$annotations" "$tp" "$fp_checker" "$fp_framework"
  done
} | awk -F'\t' -v OFS=',' -v first=5 '
  # Columns before column first are not counts and get no total.
  NR > 1 { for (i = first; i <= NF; i++) total[i] += $i }
  # Writes CSV: a field that contains a comma or a double quote is quoted, its quotes doubled.
  {
    for (i = 1; i <= NF; i++) {
      if ($i ~ /[",]/) {
        gsub(/"/, "\"\"", $i)
        $i = "\"" $i "\""
      }
    }
    $1 = $1
    print
  }
  END {
    printf "total"
    for (i = 2; i < first; i++) printf ","
    for (i = first; i <= NF; i++) printf ",%d", total[i]
    printf "\n"
  }
' > summary.csv

echo "== summary.csv"
cat summary.csv
