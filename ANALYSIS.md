# RandomSetSeed Checker on nine libraries: analysis

`Random.setSeed` is an optional operation: it throws
`UnsupportedOperationException` on the result of `ThreadLocalRandom.current()`
and on most results of `Random.from(...)`. The RandomSetSeed Checker gives each
`Random` one of two qualifiers: `@SettableSeed` (`setSeed` works) or
`@MaybeSettableSeed` (it might throw; the default). It warns at every
`setSeed` call whose receiver is not `@SettableSeed`. In the annotated JDK,
`new Random(...)` and every `SecureRandom` are `@SettableSeed`;
`ThreadLocalRandom.current()` and `Random.from(...)` are `@MaybeSettableSeed`.

Checker version: the `seed-checker` branch of
[typetools/checker-framework#8792](https://github.com/typetools/checker-framework/pull/8792)
at commit `1fb25944b1`, with the annotated JDK of
[typetools/jdk#305](https://github.com/typetools/jdk/pull/305) at commit
`d22fe498df9`. Run on JDK 25.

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
   `UnsupportedOperationException`) or a false positive, and suppress it with
   one `@SuppressWarnings` on the enclosing method, constructor or class, commented
   `// true positive: ...` or `// false positive: ...`
   (in `annotations/<subject>.patch`, with the annotations).
5. Run the checker on the annotated library with `-AwarnUnneededSuppressions`.
   It reports no warning, so each suppression matches a warning.

## Summary

- 9 libraries, 863,946 lines of Java code checked (4,695 files), each at the
  last commit of its default branch on or before 2026-12-01, containing 17
  `Random.setSeed` call sites.
- 19 warnings on the unannotated code.
- 2 warnings resolved by 2 `@SettableSeed` annotations in 2 files.
- 11 true-positive warnings, all `setSeed` calls on a `Random` that a client
  supplies through a public constructor or method. Each was made to throw
  `UnsupportedOperationException`, in code that is unchanged at these commits
  (see "True positives").
- 6 false positives.
- The latest releases had 25 warnings and 14 true positives; 5 of those are
  gone by December 1, and 2 new ones appeared (see "The latest releases").

## Subject programs

Each subject is checked at one commit: the last commit of its default branch,
following first parents, whose commit date is on or before 2026-12-01 (UTC).
Bug reports go against this code, and it contains defects that no release
has. `setup.sh` fetches that exact commit and stops if a clone is at any other
one. "Checked directory" is the main source of the Maven module that contains
the `setSeed` calls of interest; other modules and all test code were not
checked. For commons-math this is `commons-math-legacy`, the successor of
3.x's `math3` packages.

| Subject | Repository | Branch | Commit | Commit date | Checked directory | Files | Code lines |
|---|---|---|---|---|---|---:|---:|
| junit-quickcheck | [pholser/junit-quickcheck](https://github.com/pholser/junit-quickcheck) | `master` | [`de9f5d7`](https://github.com/pholser/junit-quickcheck/tree/de9f5d75314d0cf9b703f625ae24a4ac598f56a7) | 2024-08-19 | `core/src/main/java` | 73 | 4,285 |
| JUNG | [jrtom/jung](https://github.com/jrtom/jung) | `master` | [`75fa234`](https://github.com/jrtom/jung/tree/75fa234820e4f65f7c2167855c32783cdbbe9c71) | 2026-11-08 | `jung-algorithms/src/main/java` | 95 | 6,599 |
| jsprit | [graphhopper/jsprit](https://github.com/graphhopper/jsprit) | `master` | [`da13281`](https://github.com/graphhopper/jsprit/tree/da13281b178f0c3c128763a718d87674db53fd6a) | 2026-11-19 | `jsprit-core/src/main/java` | 349 | 22,324 |
| Hipparchus | [Hipparchus-Math/hipparchus](https://github.com/Hipparchus-Math/hipparchus) | `develop` | [`5d9a97e`](https://github.com/Hipparchus-Math/hipparchus/tree/5d9a97eed55d1b2d65d833a38d8c2adb8d9eddbf) | 2026-11-28 | `hipparchus-core/src/main/java` | 524 | 67,759 |
| commons-math | [apache/commons-math](https://github.com/apache/commons-math) | `master` | [`a6b4a71`](https://github.com/apache/commons-math/tree/a6b4a710d7a0b1967b288f8d0c975ef8abcc6a26) | 2026-12-01 | `commons-math-legacy/src/main/java` | 564 | 50,996 |
| MOEA Framework | [MOEAFramework/MOEAFramework](https://github.com/MOEAFramework/MOEAFramework) | `master` | [`152c628`](https://github.com/MOEAFramework/MOEAFramework/tree/152c6287435c7539c7cf84b8917f204c76dc8d8c) | 2026-11-07 | `src` | 838 | 46,803 |
| CDK | [cdk/cdk](https://github.com/cdk/cdk) | `main` | [`12bb71f`](https://github.com/cdk/cdk/tree/12bb71f4c256d691627442484dccb406de3305f3) | 2026-11-26 | `base/standard/src/main/java` | 94 | 13,567 |
| Symja | [axkr/symja_android_library](https://github.com/axkr/symja_android_library) | `master` | [`034c6ab`](https://github.com/axkr/symja_android_library/tree/034c6ab38ccfcfce5a3e9aed77207e1dcc91c058) | 2026-12-01 | `symja_android_library/matheclipse-core/src/main/java` | 1,950 | 630,293 |
| Netty | [netty/netty](https://github.com/netty/netty) | `4.2` | [`c1cba1f`](https://github.com/netty/netty/tree/c1cba1f5445f030adec9a4f89d8ce2aa4d5a021a) | 2026-12-01 | `common/src/main/java` | 208 | 21,320 |
| **Total** | | | | | | **4,695** | **863,946** |

Code lines are non-blank, non-comment lines of Java, counted by `scc`.
`./run.sh count <subject>` prints the files, the code lines and the counts of
the next section, and writes them to `results/<subject>/counts.tsv`. It counts
the unmodified commit.

Some source is compiled but neither counted nor checked. Four checked modules
depend on modules of the same repository that have no release of this
version; those are compiled from the same commit: JUNG's `jung-api` (1k
lines), commons-math's `commons-math-core`, `commons-math-legacy-core` and
`commons-math-legacy-exception` (14k), CDK's `base/core` and
`base/interfaces` (14k), and Symja's `matheclipse-external` and
`matheclipse-parser` (141k). Netty's `common` depends on three unreleased stub
modules of JDK classes, which JDK 25 has, so they are not needed; its
primitive collections (4k lines) are generated from templates by its build.

Symja and Netty were added after the other seven, as candidates found earlier
but not yet run. Symja is a maintained library with the bug pattern. Netty is
the only candidate with a `Random` subclass that throws in `setSeed` that is
maintained and builds with Maven (the others are Quasar, NetLogo and Nacos).

## How much there is to check

Counted by `./run.sh count`, using `SetSeedSites.java`, a javac plugin
that resolves every call (it is not a text search). Per-site lists are in
`results/<subject>/sites.tsv`.

| Subject | `setSeed` call sites | `Random` subclasses | Calls of `ThreadLocalRandom.current()` or `Random.from` | Declarations of type `Random` |
|---|---:|---:|---:|---:|
| junit-quickcheck | 2 | 0 | 0 | 4 |
| JUNG | 2 | 0 | 0 | 17 |
| jsprit | 2 | 0 | 0 | 48 |
| Hipparchus | 3 | 1 | 1 | 3 |
| commons-math | 0 | 0 | 0 | 0 |
| MOEA Framework | 1 | 1 | 0 | 6 |
| CDK | 3 | 1 | 0 | 7 |
| Symja | 4 | 1 | 7 | 159 |
| Netty | 0 | 1 | 7 | 9 |
| **Total** | **17** | **5** | **15** | **253** |

- **`setSeed` call sites:** calls of `java.util.Random.setSeed(long)` or an
  override of it. These are the only places the checker can report
  `method.invocation`.
- **`Random` subclasses:** `RandomAdaptor` (Hipparchus),
  `ThreadLocalMersenneTwister` (MOEA Framework), `RandomNumbersTool` (CDK),
  `RandomFunctions.GeneratorRandom` (Symja),
  `io.netty.util.internal.ThreadLocalRandom` (Netty). All but CDK's override
  `setSeed`. Only Netty's throws `UnsupportedOperationException`, and only
  once constructed (`if (initialized) throw ...`), because `Random`'s
  constructor calls `setSeed`. The checker does not warn on it: its
  constructor is unannotated, so it produces a `@MaybeSettableSeed` value, and
  the throw is conditional. Symja's `GeneratorRandom.setSeed` forwards to a
  Hipparchus generator, skipping the call from `Random`'s constructor with
  `if (generator != null)`.
- **Declarations of type `Random`:** fields, parameters, local variables and
  method return types whose type is `Random` or a subtype. These are the places
  where a qualifier could be written. `commons-math-legacy` has none: it draws
  numbers from Commons RNG's `UniformRandomProvider`.
- **Unseedable sources:** `ThreadLocalRandom.current().nextDouble()` at
  Hipparchus `FastMath.java:1063`, and 7 calls each in Symja and Netty. All
  are used only to draw numbers; none reaches a `setSeed` call.

## Checker results

| Subject | Warnings, unannotated | Resolved by annotations | Annotations added | True positives | False positives |
|---|---:|---:|---:|---:|---:|
| junit-quickcheck | 2 | 0 | 0 | 1 | 1 |
| JUNG | 2 | 0 | 0 | 2 | 0 |
| jsprit | 2 | 1 | 1 | 1 | 0 |
| Hipparchus | 3 | 0 | 0 | 3 | 0 |
| commons-math | 1 | 0 | 0 | 0 | 1 |
| MOEA Framework | 2 | 0 | 0 | 1 | 1 |
| CDK | 2 | 1 | 1 | 1 | 0 |
| Symja | 4 | 0 | 0 | 2 | 2 |
| Netty | 1 | 0 | 0 | 0 | 1 |
| **Total** | **19** | **2** | **2** | **11** | **6** |

Line numbers below are those of the unmodified commits, except in "The latest
releases".

- **`setSeed` call sites with no warning (1 of 17):** CDK
  `FingerprinterTool.java:161`, which calls `setSeed` on a local variable
  initialized with `new Random(...)`.
- **Time per checker run** (javac with the checker, `-proc:only`): 4 s to
  18 s for every subject but Symja, which takes 378 s. A full compilation of
  Symja without the checker took 26 s (measured once, on commit `2db86e7`, five
  days later), so on Symja the checker costs about 15 times as much as javac.
  javac alone was not measured on the others.
- One test, `checker/tests/randomsetseed/Generics.java`, was added because of
  this evaluation.

### Annotations (2)

Each is on a `Random` that is seedable no matter what a client does.

| Subject | Annotation | Why it is true | Warnings resolved |
|---|---|---|---|
| jsprit | static field `RandomNumberGeneration.random` | only assigned `new Random(DEFAULT_SEED)` | `:37` |
| CDK | field `Fingerprinter.State.rand` | final, initialized with `new Random()` | `:355` |

Each changed file also gets one `import` line. The diffs are in `annotations/`.

### True positives (11)

Each of these warnings is about a `Random` that a client passed in. No true
annotation resolves it.

| Subject | Warning at | The client supplies the `Random` through | Client calls until the throw |
|---|---|---|---:|
| junit-quickcheck | `SourceOfRandomness.java:70` | `SourceOfRandomness(Random)` | 1 |
| jsprit | `RandomNumberGeneration.java:45` | `RandomNumberGeneration.reset(Random)` | 1 |
| JUNG | `KleinbergSmallWorld.java:91`, in `Builder.random(Random)` | `KleinbergSmallWorld.Builder.random(Random)` | 1 |
| JUNG | `KleinbergSmallWorld.java:81`, in `Builder.randomSeed(long)` | `KleinbergSmallWorld.Builder.random(Random)` | 2 |
| Hipparchus | `JDKRandomGenerator.java:76`, `:82`, `:88` | `JDKRandomGenerator(Random)` | 2 |
| MOEA Framework | `PRNG.java:66` | `PRNG.setRandom(Random)` | 2 |
| CDK | `RandomNumbersTool.java:64` | `RandomNumbersTool.setRandom(Random)` | 2 |
| Symja | `EvalEngine.java:7818`, in `EvalEngine.setSeed(long)` | `EvalEngine.setRandom(Random)` | 2 |
| Symja | `RandomFunctions.java:1469`, in the built-in `SeedRandom` | `EvalEngine.setRandom(Random)` | 2 |

- **Each call throws.** Each was made to throw with `ThreadLocalRandom.current()`
  and with `Random.from(...)`, and not with `new Random()`, in one of three
  ways. None of the warned methods differs between the code run and the
  checked commit.
  - Seven (junit-quickcheck, jsprit, Hipparchus, MOEA Framework, CDK): a separate
    program, `setseed-repro/run.sh` (not in this directory), runs client code
    against the latest released jars, and the stack trace of each
    `UnsupportedOperationException` names the warned line. The warned files
    of jsprit, Hipparchus and CDK are identical at the checked commits;
    junit-quickcheck's gained `@SuppressFBWarnings` annotations, and MOEA
    Framework's `PRNG` gained two `nextLong` methods.
  - JUNG: against classes compiled from the checked commit.
    `KleinbergSmallWorld.builder().random(ThreadLocalRandom.current())` throws
    at `:91`. `random(Random)` assigns the field before it throws, so a client
    that catches that exception and then calls `randomSeed` gets a second
    `UnsupportedOperationException`, at `:81`.
  - Symja: against classes compiled from commit `2db86e7` (2026-12-06), whose
    two warned files differ from the checked commit only in comments and a
    field unrelated to `Random`, with the client program not kept.
    `engine.setRandom(r); engine.setSeed(42)` throws in `EvalEngine.setSeed`.
    Evaluating `seedrandom[42]` after `setRandom(r)` throws in
    `SeedRandom.evaluate` (the JVM's exception log, `-Xlog:exceptions`, shows
    it), but Symja's evaluator catches it, prints `SeedRandom: null` and
    returns `$Aborted` instead of `42`.
- **11 warnings, 7 public entry points, 7 classes.** Hipparchus has three
  warnings (the `int`, `long` and `int[]` overloads of `setSeed`) behind one
  entry point; JUNG and Symja have two each.
- **Not documented.** The Javadoc of six of the seven entry points says
  nothing about `setSeed` (for example JUNG's "Specifies the random number
  generator to use"); jsprit's `reset(Random)` has no Javadoc.
- **Not reported.** None of this has been reported to the maintainers, and
  whether they already know is unchecked. A Sourcegraph search for clients
  that pass `ThreadLocalRandom.current()` or `Random.from(` directly found
  none; it covered four of the seven entry points (not jsprit's `reset`,
  JUNG's `Builder.random` or Symja's `setRandom`).
- **Two kinds.** For junit-quickcheck, jsprit and JUNG's `:91`, one client
  call throws. For the others, the client supplies the `Random` in one call
  and a later call reseeds it. Hipparchus's `JDKRandomGenerator` is an
  adaptor: the maintainers might consider a thrown exception from the wrapped
  `Random` to be intended.

### Suggested fix

Not proposed to the maintainers yet.

Each entry point needs a `Random` that supports `setSeed` but does not say so.
Fix: state it in the Javadoc and write `@SettableSeed` on the parameter and the
field that stores it, so that the checker reports the client that passes an
unseedable `Random`.

Checked on junit-quickcheck's latest release only: with both annotations, its
two warnings are no longer reported, and a client calling
`new SourceOfRandomness(ThreadLocalRandom.current())` gets `[argument]`.

Alternative where the library reseeds through its own method (JUNG's
`randomSeed`, MOEA Framework, CDK, Symja's `EvalEngine.setSeed`):
`random = new Random(seed)` instead of `random.setSeed(seed)`. It drops the
client's generator and changes the semantics.

### False positives (6)

**junit-quickcheck `SourceOfRandomness.java:187`.**

```java
public void setSeed(long seed) {
    this.seed = seed;
    delegate.setSeed(seed);   // line 187
}
```

This call cannot throw. The field `delegate` is final, and the only
constructor calls `delegate.setSeed` (line 70, a true positive) before it
returns, so no instance holds a delegate that rejects `setSeed`. The checker
does not know this, because the field's type is `@MaybeSettableSeed`.

Writing `@SettableSeed` on the field removes this warning, but the checker then
reports the constructor's `this.delegate = delegate;` (line 69, `assignment`)
in its place, because the constructor's parameter is client-supplied. The
annotation trades one warning for another, so it was not added.

**commons-math `AbstractListChromosome.java:62`.**

```java
Collections.unmodifiableList(copyList ? new ArrayList<>(representation) : representation);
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

**MOEA Framework `ReflectionUtils.java:361`** (a file not in v5.1).

```java
matchedParameters[i] = new MatchedParameter<>(array, array, distance);
```

The checker reports `[type.arguments.not.inferred]`. The code does not use
`Random`. Like the commons-math false positive, it comes from the framework:
the Tainting and Regex Checkers report the same warning, and so do the
RandomSetSeed and Tainting Checkers on this class:

```java
class M<T, R> {
  M(T t, R r) {}
  static void f(Object o) {
    M<?, ?>[] a = new M<?, ?>[1];
    a[0] = new M<>(o, o);
  }
}
```

**Symja `EvalEngine.java:1247` and `:2004`.**

```java
private transient Random fRandom = new Random();      // line 1083
...
public EvalEngine(String sessionID, ...) {            // the constructor
  fRandomSeed = fRandom.nextLong();
  fRandom.setSeed(fRandomSeed);                       // line 1247
...
public synchronized EvalEngine copyInit() {
  EvalEngine engine = new EvalEngine();
  engine.fRandomSeed = fRandom.nextLong();
  engine.fRandom.setSeed(engine.fRandomSeed);         // line 2004
```

Neither call can throw: in the constructor, and on an engine just created,
`fRandom` still holds its initializer's `new Random()`. The checker does not
know this, because `setRandom(Random)` can store any `Random` in the field, so
its type is `@MaybeSettableSeed`. As in junit-quickcheck, `@SettableSeed` on
the field would be false.

**Netty `WeakIdentityHashMap.java:365`.**

```java
private static final class KeySet<K, V> extends AbstractSet<K> {
    @NotNull
    private final EntrySet<K, V> entries;
```

The warning is `[type.anno.before.modifier]`, which the framework issues for
every checker: the type annotation `@NotNull` is written before the modifiers
`private final`. The code does not use `Random`. The suppression is on the
class, not the field: above `@NotNull` it makes `@SuppressWarnings` the
field's first annotation, which removes the warning and makes the suppression
unneeded; below `@NotNull` it causes `[type.anno.before.decl.anno]`.

## How hard it was

- **Time.** A first pass over the first seven libraries, at their releases,
  took 12 minutes of wall-clock time from first clone to a fully annotated
  state, measured from timestamps. That pass wrongly annotated the
  client-supplied parameters as `@SettableSeed`; redoing it under the
  procedure above was not timed separately. These are an AI agent's times and
  include waiting for javac and Gradle; no human effort was measured.
- **No build integration.** No subject's build file was touched and no subject
  was built with its own build system. `run.sh` calls javac directly on the
  source directory; the classpath comes from one
  `mvn dependency:build-classpath` per subject (MOEA Framework ships its jars
  in `lib/`). Where the module depends on unreleased modules of its
  repository, Maven resolves them from the reactor, which it does only once
  the build has reached the compile phase; `setup.sh` runs the phases up to
  `test-compile` with compilation skipped.
- **No compile problems.** All nine compiled with JDK 25 with no error, once
  the unreleased modules and Netty's generated source were on javac's source
  path.
- **Few checker runs.** At the releases, two per subject (one unannotated, one
  after adding annotations), except Netty, whose suppression needed three
  placements. Moving to the December 1 commits, the patches of jsprit,
  Hipparchus, CDK, Symja and Netty applied unchanged; JUNG's was rewritten,
  junit-quickcheck's needed one hunk moved past a new `@SuppressFBWarnings`,
  commons-math's moved to the new module, and MOEA Framework's gained one
  suppression.

What needed thought:

1. **Whether an annotation is true.** For each warning, read every assignment
   to the field or parameter to see whether a client-supplied `Random` can
   reach it.
2. **A subclass that calls `setSeed` on `this`** (commons-math 3.6.1).
   `JDKRandomGenerator extends Random` calls `setSeed(long)` from its
   `setSeed(int)` and `setSeed(int[])`. The annotation goes on the class
   (`@SettableSeed class JDKRandomGenerator`), which makes every use seedable.
3. **The framework false positive in commons-math.** Deciding that it comes
   from the framework and not from the RandomSetSeed Checker took a 12-line test case
   and three other checkers.
4. **Where a suppression can go.** On Netty's field, any `@SuppressWarnings`
   changes the order of its annotations, which is what the warning is about.
   The suppression went on the enclosing class.

## The latest releases

The same procedure was first run on each subject's latest release; its
scripts, patches, results and analysis are on the branch
[`latest-releases`](https://github.com/YukiYang31/randomSetSeed-eval/tree/latest-releases)
of this repository. Symja has had no release
since 2021 (its last tag is `version_2021-02-20`) and was checked at commit
`2db86e7`; Netty's release postdates December 1. Line numbers in this
section are those of the release.

| Subject | Release | Release date | Warnings at the release | By December 1 |
|---|---|---|---:|---|
| junit-quickcheck | [`junit-quickcheck-1.0`](https://github.com/pholser/junit-quickcheck/tree/junit-quickcheck-1.0) | 2020-11-21 | 2 | Both remain: the true positive `:66` is now `:70`, the false positive `:183` is `:187`. |
| JUNG | [`jung-2.1.1`](https://github.com/jrtom/jung/tree/jung-2.1.1) | 2016-09-07 | 4 | All four gone: both true positives and both resolved by annotations. Two new true positives. |
| jsprit | [`v2.0.0`](https://github.com/graphhopper/jsprit/tree/v2.0.0) | 2026-03-27 | 2 | Both remain; the file is unchanged. |
| Hipparchus | [`5.0`](https://github.com/Hipparchus-Math/hipparchus/tree/5.0) | 2026-11-24 | 3 | All three true positives remain; the file is unchanged. |
| commons-math | [`MATH_3_6_1`](https://github.com/apache/commons-math/tree/MATH_3_6_1) | 2016-03-17 | 6 | The three true positives and the two resolved by an annotation are gone; no main source of any module calls `setSeed`. The false positive remains. |
| MOEA Framework | [`v5.1`](https://github.com/MOEAFramework/MOEAFramework/tree/v5.1) | 2025-06-24 | 1 | The true positive remains. One new false positive. |
| CDK | [`cdk-2.14.1`](https://github.com/cdk/cdk/tree/cdk-2.14.1) | 2026-11-10 | 2 | Both remain; both files are unchanged. |
| Symja | none; commit `2db86e7` | 2026-12-06 | 4 | The same four; those in `EvalEngine.java` are 8 lines earlier at the checked commit. |
| Netty | [`netty-4.2.22.Final`](https://github.com/netty/netty/tree/netty-4.2.22.Final) | 2026-12-08 | 1 | The same false positive; the file is unchanged. |

Together the releases had 25 warnings: 14 true positives, 5 false positives
and 6 resolved by 5 annotations. Of the 14 true positives, 9 remain and 5
are gone (JUNG 2, commons-math 3); all 5 false positives remain. The
December 1 commits add 2 true positives (JUNG) and 1 false positive (MOEA
Framework). Each of the 14 was made to throw: 12 with `setseed-repro/run.sh`
against the released jars, and Symja's 2 against classes compiled from
`2db86e7`.

The 5 true positives that are gone remain in the released jars, which
clients use, but they cannot be reported upstream:

**JUNG.** 2.1.1 (2016) is the last release, though development continued.
`KleinbergSmallWorldGenerator` is gone, and `WeightedChoice`,
`EppsteinPowerLawGenerator` and `ErdosRenyiGenerator` replaced their
`setSeed`/`setRandomSeed(long)` with `setRandom(Random)`, which stores the
client's `Random` and never reseeds it. The release's true positives were
`KleinbergSmallWorldGenerator.setRandomSeed` (`:115`) and
`WeightedChoice.setRandomSeed` (`:165`). Its two annotations, on
`EppsteinPowerLawGenerator.mRandom` and `ErdosRenyiGenerator.mRandom`, would
now be false, since those fields take a client `Random`, but nothing calls
`setSeed` on them. The new class `KleinbergSmallWorld.Builder` has the two
new true positives.

**commons-math.** 3.6.1 (2016) is the last final release; the only later one
is `4.0-beta1` (2022). The project's README says that 3.6.1 "is quite old
and not supported anymore. Bug reports should be filed against the current
development version." The release's true positives were the three `setSeed`
overloads of the adaptor `RandomGeneratorFactory.createRandomGenerator(Random)`
(`:45`, `:50`, `:55`), and its annotation was on `class JDKRandomGenerator`.
Random number generation moved to a separate component,
[Commons RNG](https://github.com/apache/commons-rng). Its default branch
(`71e259a`, 2026-12-07; latest release 1.7) calls `setSeed` on a
`java.util.Random` in one place, `super.setSeed(0L)` in
`JDKRandomBridge.setSeed`, whose superclass is `Random` itself.
`JDKRandomWrapper` wraps a client-supplied `Random` like 3.6.1's
`RandomGeneratorFactory` does, but its interface has no `setSeed`. The
checker reports no warning on `commons-rng-client-api`, `-core` and `-simple`
(117 files).

## Limitations of this run

- **Small.** 17 call sites in 864k lines; the counts cannot be large in this
  domain.
- **Dominated by one subject.** Symja is 73% of the lines checked and 13 of
  the 16 minutes of `./run-all.sh`.
- **One artifact per repository.** Other modules (for example junit-quickcheck
  `generators`, `hipparchus-stat`, the other JUNG, CDK and Netty modules, and
  the modules on the source path) and all tests were not checked.
- **Unreleased code.** The checked commits are development code. Clients of
  the releases have the releases' defects, including 5 true positives that
  these commits no longer contain; see "The latest releases".
- **Annotated sources were not built by the subjects' own builds.** That would
  need `checker-qual` as a dependency of each subject.
- **One `setSeed` override that throws** (Netty's `ThreadLocalRandom`), and no
  code calls `setSeed` on it, so the checker's rule for such classes was
  exercised only in that it reports nothing.

## Files

`README.md` lists the files in this directory and how to rerun everything.
