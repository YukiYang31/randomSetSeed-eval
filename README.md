# RandomSetSeed Checker: evaluation on nine libraries

> **Snapshot of the run on each library's latest release.** The scripts are
> the same as on the
> [`main`](https://github.com/YukiYang31/randomSetSeed-eval/tree/main) branch;
> only the checked commits and what follows from them (annotations, results,
> analysis) differ. `main` has the current results, on each library's default
> branch as of 2026-12-01; this branch's are not updated.

This repository runs the RandomSetSeed Checker on nine open-source Java
libraries and records what it reports.

## The checker

The RandomSetSeed Checker is not yet part of a Checker Framework release. It
is in two open pull requests, and this evaluation requires both:

| Pull request | Contents | Commit used |
|---|---|---|
| [typetools/checker-framework#8792](https://github.com/typetools/checker-framework/pull/8792) | the checker | `1fb25944b1` |
| [typetools/jdk#305](https://github.com/typetools/jdk/pull/305) | its annotations in the annotated JDK | `d22fe498df9` |

The branch of both pull requests is `seed-checker`, in
`YukiYang31/checker-framework` and `YukiYang31/jdk`. The Checker Framework
build uses the annotated JDK in the sibling directory `jdk`, so clone the two
side by side and build:

```sh
git clone -b seed-checker https://github.com/YukiYang31/checker-framework.git
git clone -b seed-checker --depth 1 https://github.com/YukiYang31/jdk.git
(cd checker-framework && ./gradlew assembleForJavac)
```

The scripts here use `checker/bin/javac` and `checker/dist/checker-qual.jar`
from that build. They look for it in `../checker-framework`, which is where it
is if this repository is cloned next to the two above. Set the environment
variable `CF` to use another location.

## Reproducing

```sh
./run-all.sh
```

This fetches the nine libraries at fixed commits, counts and type-checks each
one, and rewrites `summary.csv` and every file in `results/`. If the run
reproduces, `git status` shows no change afterwards, except in the
`GitHub stars` and `last commit` columns of `summary.csv`: these are read from
GitHub at run time, the last commit being the latest on each library's
default branch.

A run takes about 16 minutes, 13 of them for Symja (648k lines; about 6.5
minutes per checker run). The other eight take under a minute each.

To run one library: `./setup.sh`, then `./run.sh count <subject>` and
`./run.sh check <subject>`. The subject names are in `subjects.txt`.

### Checking the true positives

`reproduce/run.sh [subject...]` shows that each true positive throws. For
each subject it compiles a small client, `reproduce/<subject>/Repro.java`,
with the library's source at the checked commit, and makes each client call
with `new Random()`, `ThreadLocalRandom.current()` and `Random.from(...)`.
The last two must throw `UnsupportedOperationException` from the line the
checker warned about. Run `./setup.sh` first. `reproduce/run.sh` is not part
of `run-all.sh`, writes no files, and takes under a minute.

### Other requirements

| Tool | Version used | Used for |
|---|---|---|
| JDK (`java`, `javac` on the path) | 25 | running the checker and the counter |
| git | 2.52 | fetching the libraries and the date of their latest commit |
| curl | 8.12 | reading each library's GitHub stars |
| Maven | 3.9.9 | resolving each library's compile classpath, and generating Netty's collection classes |
| [scc](https://github.com/boyter/scc) | 3.7.0 | counting code lines |

## What is in this repository

Everything here was written by an AI assistant (Claude) directed by the
authors. The files are of three kinds, kept apart because they need different
amounts of trust.

### 1. Scripts and their fixed inputs

These decide nothing. They can be read and rerun.

| Path | Contents |
|---|---|
| `subjects.txt` | The nine libraries: repository, release tag, commit (the commit of the latest release; for Symja, which has none since 2021, the head of its default branch on 2026-12-10), the directory that is checked, and how to resolve its classpath |
| `setup.sh` | Fetches each library at its commit and resolves its classpath. Symja's own modules are unreleased and Netty's sibling modules stub JDK classes that JDK 25 has, so for those two the modules are left off the classpath; `run.sh` compiles Symja's from source. |
| `run.sh` | `count` describes one library; `check` runs the checker on it |
| `run-all.sh` | Runs the two scripts above on every library and writes `summary.csv` |
| `SetSeedSites.java` | The javac plugin that `run.sh count` uses to find `setSeed` call sites |
| `reproduce/run.sh` | Shows that each true positive throws `UnsupportedOperationException`; not run by `run-all.sh` |
| `reproduce/Harness.java`, `reproduce/<subject>/Repro.java` | The check each client call must pass, and the client calls, one per true positive |

### 2. Results: output of the scripts

Nothing in `summary.csv` or `results/` was written or edited by hand or by the
AI assistant. `./run-all.sh` regenerates all of it.

| Path | Contents |
|---|---|
| `summary.csv` | One row per library, and a total: every number below |
| `results/<subject>/counts.tsv` | Java files, code lines, `setSeed` call sites, `Random` subclasses, calls that create an unseedable `Random`, declarations of type `Random` |
| `results/<subject>/sites.tsv` | Each site behind those counts, with file and line |
| `results/<subject>/unannotated.log` | Checker output on the library at its commit |
| `results/<subject>/annotated.log` | Checker output with `annotations/<subject>.patch` applied, run with `-AwarnUnneededSuppressions`. No warning means each remaining warning is suppressed and each suppression is needed. |

Counts, `sites.tsv` and `unannotated.log` use the line numbers of the checked
commit; `annotated.log` those of the patched source.

### 3. Judgments made by the AI assistant

These are claims, not measurements.

| Path | Contents | How to check it |
|---|---|---|
| `annotations/<subject>.patch` | Diffs against the checked commit with the 5 `@SettableSeed` annotations (in four libraries) and one `@SuppressWarnings` for each warning that remains, commented `true positive` or `false positive`. No script generates or changes them; `run.sh` applies them as they are, and `run-all.sh` counts the annotations and the two kinds of comment. | Read the diffs. `ANALYSIS.md` gives the reason for each annotation and each classification. |
| `ANALYSIS.md` | The procedure, the classification of each remaining warning as a true or false positive, and the effort | Its counts are those of `summary.csv`. Its reasons can be read against the library source in `subjects/`. |

### Not kept

`subjects/` (the fetched libraries, and Netty's generated source) and `work/`
(classpaths and file lists) are created by the scripts.
