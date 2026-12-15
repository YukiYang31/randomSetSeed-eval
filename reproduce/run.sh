#!/bin/bash
# Shows that each true positive in ../ANALYSIS.md throws UnsupportedOperationException.
#
#   ./run.sh [subject...]   runs the clients of the given subjects (default: every subject with one)
#
# <subject>/Repro.java passes a Random to the library through its public API, in one client call
# per true positive.  Harness.java runs each call three times: with new Random() it must not throw;
# with ThreadLocalRandom.current() and with Random.from(RandomGenerator.getDefault()) it must throw
# UnsupportedOperationException from the setSeed call at the warned line.  Each such line is then
# looked up among the warnings in ../results/<subject>/unannotated.log.
#
# The library is compiled from its source at the commit in ../subjects.txt, with the classpath that
# ../run.sh uses, so run ../setup.sh first.  Nothing is written outside a temporary directory.
# Requires JDK 19 or later (Random.from).

set -u
cd "$(dirname "$0")"
EVAL=$(dirname "$PWD")

[ $# -gt 0 ] || set -- $(ls */Repro.java | cut -d/ -f1)
status=0
for subject in "$@"; do
  row=$(grep "^$subject|" "$EVAL/subjects.txt") && [ -f "$subject/Repro.java" ] \
    || { echo "no client for subject: $subject" >&2; exit 2; }
  IFS='|' read -r _ _ _ _ pomdir src _ sourcepath <<< "$row"
  root=$EVAL/subjects/$subject
  if [ -z "$pomdir" ]; then
    cp=$(ls "$root"/lib/*.jar | paste -sd:)
  else
    cp=$(cat "$EVAL/work/$subject.cp")
  fi
  srcpath=$root/$src
  if [ -n "$sourcepath" ]; then
    srcpath+=":$root/${sourcepath//:/:$root/}"
  fi

  echo "== $subject"
  classes=$(mktemp -d)
  # javac compiles the library classes that the client uses from the source path.
  if ! log=$(javac -encoding UTF-8 -nowarn -Xlint:none -proc:none -d "$classes" -cp "$cp" \
      -sourcepath "$srcpath" Harness.java "$subject/Repro.java" 2>&1); then
    echo "$log"
    rm -rf "$classes"
    status=1
    continue
  fi
  # Resources that the library loads at run time: src/main/resources next to a Maven source
  # directory; for MOEA Framework, the source directory and META-INF/ at the repository root.
  out=$(java -cp "$classes:$root/${src%/java}/resources:$root/$src:$root:$cp" Repro) || status=1
  rm -rf "$classes"
  echo "$out"

  sites=$(sed -n 's/^ *=> reproduced the warning at //p' <<< "$out" | LC_ALL=C sort -u)
  for site in $sites; do
    if ! grep -q "/$site: warning: \[randomsetseed:method.invocation\]" "$EVAL/results/$subject/unannotated.log"
    then
      echo "    $site is not a warning in results/$subject/unannotated.log"
      status=1
    fi
  done
  reproduced=$(grep -c . <<< "$sites")
  claimed=$(awk -F, -v s="$subject" '$1 == s { print $13 }' "$EVAL/summary.csv")
  echo "    $reproduced of the $claimed true positives in summary.csv reproduced"
  [ "$reproduced" = "$claimed" ] || status=1
done
exit $status
