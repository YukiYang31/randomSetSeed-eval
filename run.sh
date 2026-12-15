#!/bin/bash
# Describes one subject program, or runs the RandomSetSeed Checker on it.
#
#   ./run.sh count <subject>   describes the subject at its pinned commit.  Writes
#                                results/<subject>/counts.tsv   Java files, code lines, setSeed
#                                                               call sites and related counts
#                                results/<subject>/sites.tsv    each site that was counted
#   ./run.sh check <subject>   runs the checker.  Writes
#                                results/<subject>/unannotated.log   on the subject at its commit
#                                results/<subject>/annotated.log     with the annotations and
#                                                                    suppressions of
#                                                                    annotations/<subject>.patch,
#                                                                    if the subject has any
#
# Run setup.sh first.  The source is read from the pinned commit in subjects/<subject>; the
# annotated source is that source with the patch applied.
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
IFS='|' read -r _ _ _ _ pomdir src _ sourcepath <<< "$row"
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
# Directories of the source path are in the clone, which setup.sh leaves at the pinned commit.
if [ -n "$sourcepath" ]; then
  common+=(-sourcepath "$root/${sourcepath//:/:$root/}")
fi

# Copies the source of the pinned commit, without annotations, to a new temporary directory and
# prints that directory's name.
commit_tree() {
  local dir
  dir=$(mktemp -d)
  git -C "$root" archive HEAD "$src" | tar -x -C "$dir"
  echo "$dir"
}

# Writes the list of Java files under directory $1 to $sources.
list_sources() {
  find "$1" -name '*.java' ! -name 'module-info.java' | LC_ALL=C sort > "$sources"
}

# Runs the checker on the source tree $1 and writes its output to $2.  Further arguments are
# passed to javac.
#   -Awarns     report checker errors as warnings, so that one run reports everything
#   -proc:only  type-check but write no class files
#   -AatfCacheSize=1000000
#               keep the types the checker computes for each declaration for the whole run.  With
#               the default (300 entries), Symja, whose code statically imports thousands of
#               fields of a few large classes, takes a quarter longer; the warnings are the same.
#   -ArequirePrefixInWarningSuppressions
#               a @SuppressWarnings suppresses checker warnings only if it names the checker, as
#               in "randomsetseed:method.invocation"
#   -AwarnRedundantAnnotations
#               warn at an annotation that is the same as the default at its location
run_checker() {
  local tree=$1 log=$2 start
  shift 2
  list_sources "$tree/$src"
  start=$(date +%s)
  "$CF/checker/bin/javac" "${common[@]}" -proc:only \
    -cp "$cp:$CF/checker/dist/checker-qual.jar" \
    -processor org.checkerframework.checker.randomsetseed.RandomSetSeedChecker -Awarns \
    -AatfCacheSize=1000000 -ArequirePrefixInWarningSuppressions -AwarnRedundantAnnotations "$@" \
    "@$sources" 2>&1 | sed "s#$tree/##" > "$log"
  # A checker crash is reported as an error without a file name, followed by the file the checker
  # was checking and the line it last visited.  The checker does not finish checking that file.
  echo "$(basename "$log"): $(($(date +%s) - start)) s," \
    "$(grep -c ' error: ' "$log") compile errors," \
    "$(grep -c 'The Checker Framework crashed' "$log") checker crashes," \
    "$(grep -cE 'warning: \[' "$log") checker warnings"
  awk '/^  Compilation unit: / { file = $3 }
       /^  Last visited tree at line / { print file ":" $6 ": checker crashed" }' "$log"
  grep -E 'warning: \[' "$log"
}

case $mode in
  count)
    tree=$(commit_tree)
    list_sources "$tree/$src"
    mkdir -p "$EVAL/work/counter" "$tree/classes"
    javac -d "$EVAL/work/counter" "$EVAL/SetSeedSites.java" || exit 1
    # The counter runs after javac has attributed each class, which javac skips under -proc:only,
    # so this is a full compilation.  Its class files are not needed.
    javac "${common[@]}" -d "$tree/classes" -cp "$cp" -processorpath "$EVAL/work/counter" \
      -processor SetSeedSites "@$sources" > "$EVAL/work/$subject.count.log" 2>&1
    grep -c ' error: ' "$EVAL/work/$subject.count.log" | sed 's/^/compile errors: /'
    # Sites in the source path are compiled too; only those in the source directory are kept.
    grep '^SEEDSITE' "$EVAL/work/$subject.count.log" | cut -f2- \
      | awk -F'\t' -v dir="$tree/$src/" 'index($2, dir) == 1' | sed "s#$tree/##" \
      | LC_ALL=C sort -u > "$out/sites.tsv"
    {
      # Code lines are non-blank, non-comment lines.
      scc --no-cocomo --no-complexity -i java -f csv "$tree/$src" \
        | awk -F, '$1 == "Java" { print "Java files\t" $8; print "code lines\t" $3 }'
      awk -F'\t' '{ n[$1]++ } END {
        printf "setSeed call sites\t%d\n", n["CALL"]
        printf "Random subclasses\t%d\n", n["SUBCLASS"]
        printf "calls of ThreadLocalRandom.current() or Random.from\t%d\n", n["SOURCE"]
        printf "declarations of type Random\t%d\n", n["DECL"]
      }' "$out/sites.tsv"
    } | tee "$out/counts.tsv"
    rm -rf "$tree"
    ;;
  check)
    tree=$(commit_tree)
    run_checker "$tree" "$out/unannotated.log"
    patch=$EVAL/annotations/$subject.patch
    if [ -f "$patch" ]; then
      # The tree is made a repository of its own so that git apply cannot resolve paths against
      # an enclosing one.
      git -C "$tree" init -q
      git -C "$tree" apply "$patch" || exit 1
      # A @SuppressWarnings that suppresses nothing is reported, so no warning in this run means
      # that each suppression matches a warning.
      run_checker "$tree" "$out/annotated.log" -AwarnUnneededSuppressions
    fi
    rm -rf "$tree"
    ;;
  *) echo "unknown mode: $mode" >&2; exit 2 ;;
esac
