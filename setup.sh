#!/bin/bash
# Fetches the subject programs listed in subjects.txt.
#
# For each subject:
#   1. fetches its pinned commit into subjects/<name> and applies annotations/<name>.patch, if
#      the subject has one (both skipped if subjects/<name> already exists);
#   2. checks that subjects/<name> is at the pinned commit;
#   3. writes its compile classpath to work/<name>.cp.
#
# Requires git and Maven.  Nothing is built: run.sh calls javac directly.

set -eu
cd "$(dirname "$0")"
mkdir -p subjects work

grep -v '^#' subjects.txt | while IFS='|' read -r name repo tag commit pomdir _; do
  if [ ! -d "subjects/$name" ]; then
    git init -q "subjects/$name"
    git -C "subjects/$name" remote add origin "https://github.com/$repo.git"
    git -C "subjects/$name" fetch -q --depth 1 origin "$commit"
    git -C "subjects/$name" checkout -q FETCH_HEAD
    # Three subjects have no annotations and therefore no patch.
    if [ -f "annotations/$name.patch" ]; then
      git -C "subjects/$name" apply "$PWD/annotations/$name.patch"
    fi
  fi
  actual=$(git -C "subjects/$name" rev-parse HEAD)
  if [ "$actual" != "$commit" ]; then
    echo "subjects/$name is at commit $actual, expected $commit ($tag)" >&2
    exit 1
  fi
  if [ -n "$pomdir" ]; then
    (cd "subjects/$name/$pomdir" \
      && mvn -q -B dependency:build-classpath -DincludeScope=compile \
        -Dmdep.outputFile="$OLDPWD/work/$name.cp" > "$OLDPWD/work/$name.mvn.log" 2>&1)
  fi
  echo "$name $actual"
done
