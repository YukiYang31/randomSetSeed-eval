#!/bin/bash
# Fetches the subject programs listed in subjects.txt.
#
# For each subject:
#   1. fetches its pinned commit into subjects/<name> (skipped if subjects/<name> already exists);
#   2. checks that subjects/<name> is at the pinned commit;
#   3. writes its compile classpath to work/<name>.cp, running Maven with the subject's Maven
#      arguments from subjects.txt.  With -am, each module of the reactor writes that file in
#      turn, and the module of the source directory, which depends on the others, writes it last.
#      Maven resolves a module of the reactor only once the build has reached its compile phase,
#      so these subjects run the phases up to test-compile with both compilations skipped.
#
# Requires git and Maven.  Nothing is compiled: run.sh calls javac directly.

set -eu
cd "$(dirname "$0")"
mkdir -p subjects work

grep -v '^#' subjects.txt | while IFS='|' read -r name repo branch commit pomdir _ mvnargs _; do
  if [ ! -d "subjects/$name" ]; then
    git init -q "subjects/$name"
    git -C "subjects/$name" remote add origin "https://github.com/$repo.git"
    git -C "subjects/$name" fetch -q --depth 1 origin "$commit"
    git -C "subjects/$name" checkout -q FETCH_HEAD
  fi
  actual=$(git -C "subjects/$name" rev-parse HEAD)
  if [ "$actual" != "$commit" ]; then
    echo "subjects/$name is at commit $actual, expected $commit ($branch)" >&2
    exit 1
  fi
  if [ -n "$pomdir" ]; then
    (cd "subjects/$name/$pomdir" \
      && mvn -q -B $mvnargs dependency:build-classpath -DincludeScope=compile \
        -Dmdep.outputFile="$OLDPWD/work/$name.cp" > "$OLDPWD/work/$name.mvn.log" 2>&1)
  fi
  echo "$name $actual"
done
