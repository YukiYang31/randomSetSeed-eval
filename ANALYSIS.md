# RandomSetSeed Checker on seven libraries: analysis

This file was written by an AI assistant. It interprets the script output in
`results/`; see `README.md` for which files are measurements and which are
judgments.

Last run on 2026-12-04, on JDK 25, with the RandomSetSeed Checker of these
two pull requests:

- [typetools/checker-framework#8792](https://github.com/typetools/checker-framework/pull/8792),
  at commit `01126ae96d`
- [typetools/jdk#305](https://github.com/typetools/jdk/pull/305), the
  annotated JDK, at commit `d22fe498df9`

The checker's own tests (`./gradlew RandomSetSeedTest`, 10 tests) pass.

The two pull requests build on
[typetools/checker-framework#8780](https://github.com/typetools/checker-framework/pull/8780)
and [typetools/jdk#304](https://github.com/typetools/jdk/pull/304)
with three changes. The first is an annotation in the annotated JDK.

- Every `SecureRandom` is `@SettableSeed`.
- Any `new UnsupportedOperationException` in a `setSeed` implementation is
  reported, not only one that is the operand of a `throw` statement.
- `this` stays `@SettableSeed` in a constructor of a class whose declaration
  is `@SettableSeed`. When this change was made, the checker without it
  reported one more warning, a false positive, at commons-math
  `JDKRandomGenerator.java:46`.

The numbers below were first obtained with an earlier version of the checker
(qualifier `@Seedable`, commit `7028e6bb4e`). All 14 runs (7 subjects,
unannotated and annotated) were repeated at three later versions and gave
the same warnings each time:

- at checker commit `ad4f872e8f`, where the JDK annotations were in a stub
  file;
- at `8f71fb0c61` with JDK commit `b4ed129d403`, where the annotations are in
  the annotated JDK and `Random.from` was polymorphic;
- at the commits above, where `Random.from` returns `@MaybeSettableSeed`
  again and the rules for `setSeed` overrides and `super.setSeed` are
  stricter.

## Procedure

1. Run the checker on the unannotated library.
2. For each warning, add an annotation if one resolves it **and the annotation
   is true**: write `@SettableSeed` only on a `Random` that always supports
   `setSeed`, for example a field that the library only ever assigns
   `new Random(...)`. Count the annotation.
3. Do not write `@SettableSeed` on a `Random` that a client supplies. A client may
   pass `ThreadLocalRandom.current()`, which is not seedable, so the annotation
   would be false. The warning stays.
4. Classify each warning that stays as a true positive (the call can throw
   `UnsupportedOperationException`) or a false positive.

No warning was suppressed.

## Summary

- 7 libraries, 263,025 lines of Java code checked (2,962 files), containing 21
  `Random.setSeed` call sites.
- 20 warnings on the unannotated code.
- 6 warnings resolved by 5 `@SettableSeed` annotations in 5 files.
- 12 true-positive warnings, all `setSeed` calls on a `Random` that a client
  supplies through a public constructor or method. Each was made to throw
  `UnsupportedOperationException` on the released jar.
- 2 false positives.

## Subject programs

Each subject is checked at the commit of a release tag. `setup.sh` fetches
that exact commit and stops if a clone is at any other one. "Checked
directory" is the main source of the Maven artifact that contains the
`setSeed` calls of interest; other modules and all test code were not checked.

| Subject | Repository | Tag | Commit | Commit date | Checked directory | Files | Code lines |
|---|---|---|---|---|---|---:|---:|
| junit-quickcheck | [pholser/junit-quickcheck](https://github.com/pholser/junit-quickcheck) | [`junit-quickcheck-1.0`](https://github.com/pholser/junit-quickcheck/tree/junit-quickcheck-1.0) | `a238b13` | 2020-11-21 | `core/src/main/java` | 73 | 4,263 |
| JUNG | [jrtom/jung](https://github.com/jrtom/jung) | [`jung-2.1.1`](https://github.com/jrtom/jung/tree/jung-2.1.1) | `8fcad72` | 2016-09-07 | `jung-algorithms/src/main/java` | 98 | 7,651 |
| jsprit | [graphhopper/jsprit](https://github.com/graphhopper/jsprit) | [`v2.0.0`](https://github.com/graphhopper/jsprit/tree/v2.0.0) | `cc979d6` | 2026-03-27 | `jsprit-core/src/main/java` | 342 | 21,008 |
| Hipparchus | [Hipparchus-Math/hipparchus](https://github.com/Hipparchus-Math/hipparchus) | [`5.0`](https://github.com/Hipparchus-Math/hipparchus/tree/5.0) | `3d74532` | 2026-11-24 | `hipparchus-core/src/main/java` | 524 | 67,759 |
| commons-math | [apache/commons-math](https://github.com/apache/commons-math) | [`MATH_3_6_1`](https://github.com/apache/commons-math/tree/MATH_3_6_1) | `16abfe5` | 2016-03-17 | `src/main/java` | 990 | 100,364 |
| MOEA Framework | [MOEAFramework/MOEAFramework](https://github.com/MOEAFramework/MOEAFramework) | [`v5.1`](https://github.com/MOEAFramework/MOEAFramework/tree/v5.1) | `59158b8` | 2025-06-24 | `src` | 841 | 48,389 |
| CDK | [cdk/cdk](https://github.com/cdk/cdk) | [`cdk-2.14.1`](https://github.com/cdk/cdk/tree/cdk-2.14.1) | `4253aa2` | 2026-11-10 | `base/standard/src/main/java` | 94 | 13,591 |
| **Total** | | | | | | **2,962** | **263,025** |

Code lines are non-blank, non-comment lines of Java, counted by `scc`.
`./run.sh count <subject>` prints the files, the code lines and the counts of
the next section, and writes them to `results/<subject>/counts.tsv`. It counts
the unmodified release, whether or not the annotations are applied in the
clone.

## How much there is to check

Counted by `./run.sh count`, using `SetSeedSites.java`, a javac plugin
that resolves every call (it is not a text search). Per-site lists are in
`results/<subject>/sites.tsv`.

| Subject | `setSeed` call sites | `Random` subclasses | Calls of `ThreadLocalRandom.current()` or `Random.from` | Declarations of type `Random` |
|---|---:|---:|---:|---:|
| junit-quickcheck | 2 | 0 | 0 | 4 |
| JUNG | 4 | 0 | 0 | 11 |
| jsprit | 3 | 0 | 0 | 49 |
| Hipparchus | 3 | 1 | 1 | 3 |
| commons-math | 5 | 2 | 0 | 6 |
| MOEA Framework | 1 | 1 | 0 | 6 |
| CDK | 3 | 1 | 0 | 7 |
| **Total** | **21** | **5** | **1** | **86** |

- **`setSeed` call sites:** calls of `java.util.Random.setSeed(long)` or an
  override of it. These are the only places the checker can report
  `method.invocation`.
- **`Random` subclasses:** `RandomAdaptor` (Hipparchus and commons-math),
  `JDKRandomGenerator` (commons-math), `ThreadLocalMersenneTwister` (MOEA
  Framework), `RandomNumbersTool` (CDK). Three override `setSeed`; none of the
  three overrides mentions `UnsupportedOperationException`.
- **Declarations of type `Random`:** fields, parameters, local variables and
  method return types whose type is `Random` or a subtype. These are the places
  where a qualifier could be written.
- The one unseedable source is `ThreadLocalRandom.current().nextDouble()` at
  Hipparchus `FastMath.java:1063`; it never reaches a `setSeed` call.

## Checker results

| Subject | Warnings, unannotated | Resolved by annotations | Annotations added | True positives | False positives |
|---|---:|---:|---:|---:|---:|
| junit-quickcheck | 2 | 0 | 0 | 1 | 1 |
| JUNG | 4 | 2 | 2 | 2 | 0 |
| jsprit | 2 | 1 | 1 | 1 | 0 |
| Hipparchus | 3 | 0 | 0 | 3 | 0 |
| commons-math | 6 | 2 | 1 | 3 | 1 |
| MOEA Framework | 1 | 0 | 0 | 1 | 0 |
| CDK | 2 | 1 | 1 | 1 | 0 |
| **Total** | **20** | **6** | **5** | **12** | **2** |

Line numbers below are those of the unmodified release.

- **`setSeed` call sites with no warning (2 of 21):** jsprit
  `ConcurrentInsertionNoiseMaker.java:56` and CDK `FingerprinterTool.java:161`.
  Both call `setSeed` on a local variable initialized with `new Random(...)`.
- **Time per checker run** (javac with the checker): 5 s for junit-quickcheck
  up to 40 s for commons-math. javac without the checker was not measured, so
  the overhead is unknown.
- One test, `checker/tests/randomsetseed/Generics.java`, was added because of
  this run.

### Annotations (5)

Each is on a `Random` that is seedable no matter what a client does.

| Subject | Annotation | Why it is true | Warnings resolved |
|---|---|---|---|
| JUNG | field `EppsteinPowerLawGenerator.mRandom` | only assigned `new Random()` | `:126` |
| JUNG | field `ErdosRenyiGenerator.mRandom` | only assigned `new Random()` | `:92` |
| jsprit | static field `RandomNumberGeneration.random` | only assigned `new Random(DEFAULT_SEED)` | `:37` |
| commons-math | class `JDKRandomGenerator extends Random` | inherits `Random.setSeed` | `:51`, `:56` |
| CDK | field `Fingerprinter.State.rand` | final, initialized with `new Random()` | `:355` |

Each changed file also gets one `import` line. The diffs are in `annotations/`.

### True positives (12)

Each of these warnings is about a `Random` that a client passed in. No true
annotation resolves it.

| Subject | Warning at | The client supplies the `Random` through | Client calls until the throw |
|---|---|---|---:|
| junit-quickcheck | `SourceOfRandomness.java:66` | `SourceOfRandomness(Random)` | 1 |
| jsprit | `RandomNumberGeneration.java:45` | `RandomNumberGeneration.reset(Random)` | 1 |
| JUNG | `KleinbergSmallWorldGenerator.java:115` | `setRandom(Random)` | 2 |
| JUNG | `WeightedChoice.java:165` | `WeightedChoice(Map, Random)` and `WeightedChoice(Map, Random, double)` | 2 |
| Hipparchus | `JDKRandomGenerator.java:76`, `:82`, `:88` | `JDKRandomGenerator(Random)` | 2 |
| commons-math | `RandomGeneratorFactory.java:45`, `:50`, `:55` | `createRandomGenerator(Random)` | 2 |
| MOEA Framework | `PRNG.java:66` | `PRNG.setRandom(Random)` | 2 |
| CDK | `RandomNumbersTool.java:64` | `RandomNumbersTool.setRandom(Random)` | 2 |

- **Each call throws.** A separate program, `setseed-repro/run.sh` (not in
  this directory), runs client code against the
  released jars. With `new Random()` every call succeeds. With
  `ThreadLocalRandom.current()` and with `Random.from(...)`, the stack trace
  of the `UnsupportedOperationException` names each of the 12 lines above.
- **12 warnings, 9 public entry points, 8 classes.** Hipparchus and
  commons-math each have three warnings (the `int`, `long` and `int[]`
  overloads of `setSeed`) behind one entry point.
- **Not documented.** The Javadoc of eight of the nine entry points says
  nothing about `setSeed` (for example "the Random instance to use for
  selection"); jsprit's `reset(Random)` has no Javadoc.
- **Not reported.** None of this has been reported to the maintainers, and
  whether they already know is unchecked. A Sourcegraph search for clients
  that pass `ThreadLocalRandom.current()` or `Random.from(` directly found
  none; it covered six of the nine entry points (not jsprit's `reset` or the
  two `WeightedChoice` constructors).
- **Two kinds.** For junit-quickcheck and jsprit, one client call throws. For
  the others, the client supplies the `Random` in one call and a later call
  reseeds it. Hipparchus and commons-math are adaptors: the maintainers might
  consider a thrown exception from the wrapped `Random` to be intended.

### Suggested fix

Not proposed to the maintainers yet.

Each entry point needs a `Random` that supports `setSeed` but does not say so.
Fix: state it in the Javadoc and write `@SettableSeed` on the parameter and the
field that stores it, so that the checker reports the client that passes an
unseedable `Random`.

Checked on junit-quickcheck only: with both annotations, `:66` and `:183` are
no longer reported, and a client calling
`new SourceOfRandomness(ThreadLocalRandom.current())` gets `[argument]`.

Alternative where the library reseeds through its own method (JUNG, MOEA
Framework, CDK): `random = new Random(seed)` instead of `random.setSeed(seed)`.
It drops the client's generator and change the semantics. 

### False positives (2)

**junit-quickcheck `SourceOfRandomness.java:183`.**

```java
public void setSeed(long seed) {
    this.seed = seed;
    delegate.setSeed(seed);   // line 183
}
```

This call cannot throw. The field `delegate` is final, and the only
constructor calls `delegate.setSeed` (line 66, a true positive) before it
returns, so no instance holds a delegate that rejects `setSeed`. The checker
does not know this, because the field's type is `@MaybeSettableSeed`.

Writing `@SettableSeed` on the field removes this warning, but the checker then
reports the constructor's `this.delegate = delegate;` (line 65, `assignment`)
in its place, because the constructor's parameter is client-supplied. The
annotation trades one warning for another, so it was not added.

**commons-math `AbstractListChromosome.java:62`.**

```java
Collections.unmodifiableList(copyList ? new ArrayList<T>(representation) : representation);
```

The checker reports `[argument]` because of how the framework computes the
type of the conditional expression. The code does not use `Random`. It is not
specific to the RandomSetSeed Checker: the following class got the same error
from the Tainting, Regex and Grow checkers built from commit `340da81530`.

```java
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class Ternary<T> {
  List<T> representation;

  Ternary(List<T> representation, boolean copyList) {
    this.representation =
        Collections.unmodifiableList(copyList ? new ArrayList<T>(representation) : representation);
  }
}
```

The RandomSetSeed Checker still reports the warning when built on upstream
master `19daad0f2b`; the other three checkers were not rerun there.

## How hard it was

- **Time.** A first pass took 12 minutes of wall-clock time from first clone
  to a fully annotated state, measured from timestamps. That pass wrongly
  annotated the client-supplied parameters as `@SettableSeed`; redoing it under
  the procedure above was not timed separately. These are an AI agent's times
  and include waiting for javac and Gradle; no human effort was measured.
- **No build integration.** No subject's build file was touched and no subject
  was built with its own build system. `run.sh` calls javac directly on the
  source directory; the classpath comes from one
  `mvn dependency:build-classpath` per subject (MOEA Framework ships its jars
  in `lib/`).
- **No compile problems.** All seven compiled with JDK 25 on the first try.
- **At most two checker runs per subject:** one unannotated, one after adding
  annotations.

What needed thought:

1. **Whether an annotation is true.** For each warning, read every assignment
   to the field or parameter to see whether a client-supplied `Random` can
   reach it.
2. **A subclass that calls `setSeed` on `this`.** commons-math's
   `JDKRandomGenerator extends Random` calls `setSeed(long)` from its
   `setSeed(int)` and `setSeed(int[])`. The annotation goes on the class
   (`@SettableSeed class JDKRandomGenerator`), which makes every use seedable.
3. **The framework false positive in commons-math.** Deciding that it comes
   from the framework and not from the RandomSetSeed Checker took a 12-line test case
   and three other checkers.

## Limitations of this run

- **Small.** 21 call sites in 263k lines; the counts cannot be large in this
  domain.
- **One artifact per repository.** Other modules (for example junit-quickcheck
  `generators`, `hipparchus-stat`, the other JUNG and CDK modules) and all
  tests were not checked.
- **Old releases.** JUNG 2.1.1 and commons-math 3.6.1 are from 2016. JUNG's
  default branch has a different API (`KleinbergSmallWorld.Builder.random`)
  that was not checked.
- **Annotated sources were not built by the subjects' own builds.** That would
  need `checker-qual` as a dependency of each subject.
- **No subject has a `setSeed` override that throws,** so the checker's rule
  for such classes was not exercised.

## Files

`README.md` lists the files in this directory and how to rerun everything.
