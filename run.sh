#!/bin/bash
# Describes one subject program, or runs the RandomSetSeed Checker on it.
#
#   ./run.sh count <subject>   describes the subject as released.  Writes
#                                results/<subject>/counts.tsv   Java files, code lines, setSeed
#                                                               call sites and related counts
#                                results/<subject>/sites.tsv    each site that was counted
#   ./run.sh check <subject>   runs the checker.  Writes
#                                results/<subject>/unannotated.log   on the subject as released
#                                results/<subject>/annotated.log     with the annotations of
#                                                                    annotations/<subject>.patch,
#                                                                    if the subject has any
#
# Run setup.sh first.  The released source is read from the pinned commit in subjects/<subject>.
# The annotated source is the working tree of that clone, where setup.sh applied the patch.
#
# The environment variable CF names a built Checker Framework (default: ../checker-framework).
# Requires javac, git and scc.

set -u
cd "$(dirname "$0")"
EVAL=$PWD
CF=${CF:-$EVAL/../checker-framework}

mode=${1:-}
subject=${2:-}
row=$(grep "^$subject|" subjects.txt) || { echo "unknown subject: $subject" >&2; exit 2; }
IFS='|' read -r _ _ _ _ pomdir src <<< "$row"
root=$EVAL/subjects/$subject
out=$EVAL/results/$subject

if [ -z "$pomdir" ]; then
  cp=$(ls "$root"/lib/*.jar | paste -sd:)
else
  cp=$(cat "$EVAL/work/$subject.cp")
fi

mkdir -p "$out" "$EVAL/work"
sources=$EVAL/work/$subject.sources
common=(-encoding UTF-8 -nowarn -Xlint:none -Xmaxerrs 10000 -Xmaxwarns 10000)

# Copies the released source (the pinned commit, without annotations) to a new temporary
# directory and prints that directory's name.
release_tree() {
  local dir
  dir=$(mktemp -d)
  git -C "$root" archive HEAD "$src" | tar -x -C "$dir"
  echo "$dir"
}

# Writes the list of Java files under directory $1 to $sources.
list_sources() {
  find "$1" -name '*.java' ! -name 'module-info.java' | LC_ALL=C sort > "$sources"
}

# Runs the checker on the source tree $1 and writes its output to $2.
#   -Awarns     report checker errors as warnings, so that one run reports everything
#   -proc:only  type-check but write no class files
run_checker() {
  local start
  list_sources "$1/$src"
  start=$(date +%s)
  "$CF/checker/bin/javac" "${common[@]}" -proc:only \
    -cp "$cp:$CF/checker/dist/checker-qual.jar" \
    -processor org.checkerframework.checker.randomsetseed.RandomSetSeedChecker -Awarns \
    "@$sources" 2>&1 | sed "s#$1/##" > "$2"
  echo "$(basename "$2"): $(($(date +%s) - start)) s," \
    "$(grep -c ' error: ' "$2") compile errors," \
    "$(grep -cE 'warning: \[' "$2") checker warnings"
  grep -E 'warning: \[' "$2"
}

case $mode in
  count)
    release=$(release_tree)
    list_sources "$release/$src"
    mkdir -p "$EVAL/work/counter" "$release/classes"
    javac -d "$EVAL/work/counter" "$EVAL/SetSeedSites.java" || exit 1
    # The counter runs after javac has attributed each class, which javac skips under -proc:only,
    # so this is a full compilation.  Its class files are not needed.
    javac "${common[@]}" -d "$release/classes" -cp "$cp" -processorpath "$EVAL/work/counter" \
      -processor SetSeedSites "@$sources" > "$EVAL/work/$subject.count.log" 2>&1
    grep -c ' error: ' "$EVAL/work/$subject.count.log" | sed 's/^/compile errors: /'
    grep '^SEEDSITE' "$EVAL/work/$subject.count.log" | cut -f2- | sed "s#$release/##" | LC_ALL=C sort -u \
      > "$out/sites.tsv"
    {
      # Code lines are non-blank, non-comment lines.
      scc --no-cocomo --no-complexity -i java -f csv "$release/$src" \
        | awk -F, '$1 == "Java" { print "Java files\t" $8; print "code lines\t" $3 }'
      awk -F'\t' '{ n[$1]++ } END {
        printf "setSeed call sites\t%d\n", n["CALL"]
        printf "Random subclasses\t%d\n", n["SUBCLASS"]
        printf "calls of ThreadLocalRandom.current() or Random.from\t%d\n", n["SOURCE"]
        printf "declarations of type Random\t%d\n", n["DECL"]
      }' "$out/sites.tsv"
    } | tee "$out/counts.tsv"
    rm -rf "$release"
    ;;
  check)
    release=$(release_tree)
    run_checker "$release" "$out/unannotated.log"
    rm -rf "$release"
    patch=$EVAL/annotations/$subject.patch
    if [ -f "$patch" ]; then
      # Reversing the patch must be possible, which means that it is applied.
      if ! git -C "$root" apply --reverse --check "$patch"; then
        echo "annotations/$subject.patch is not applied in subjects/$subject." \
          "Delete that directory and rerun setup.sh." >&2
        exit 1
      fi
      run_checker "$root" "$out/annotated.log"
    fi
    ;;
  *) echo "unknown mode: $mode" >&2; exit 2 ;;
esac
