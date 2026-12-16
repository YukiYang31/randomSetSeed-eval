# RandomSetSeed Checker on nine libraries: analysis

> **Snapshot of the run on each library's latest release.** The scripts are
> the same as on the
> [`main`](https://github.com/YukiYang31/randomSetSeed-eval/tree/main) branch;
> only the checked commits and what follows from them differ. `main` has the
> current results, on each library's default branch as of 2026-12-01; this
> branch's are not updated.
> The section "The subjects upstream" below checked the default branches as of
> 2026-12-10, a few days after `main`'s cutoff; `main` checks every library at
> the one cutoff, with annotations and classifications redone for that code.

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
   `UnsupportedOperationException`) or a false positive, either of the
   RandomSetSeed Checker or of the Checker Framework, and suppress it with one
   `@SuppressWarnings` on the enclosing method, constructor or class, commented
   `// true positive: ...`, `// false positive of the RandomSetSeed Checker: ...`
   or `// false positive of the Checker Framework: ...`
   (in `annotations/<subject>.patch`, with the annotations).
5. Run the checker on the annotated library with `-AwarnUnneededSuppressions`.
   It reports no warning, so each suppression matches a warning.

## Summary

- 9 libraries, 932,527 lines of Java code checked (5,141 files), containing 25
  `Random.setSeed` call sites.
- 25 warnings on the unannotated code.
- 6 warnings resolved by 5 `@SettableSeed` annotations in 5 files.
- 14 true-positive warnings, all `setSeed` calls on a `Random` that a client
  supplies through a public constructor or method. `reproduce/run.sh` makes
  each one throw `UnsupportedOperationException`.
- 5 false positives.

## Subject programs

Each subject is checked at the commit of a release tag. `setup.sh` fetches
that exact commit and stops if a clone is at any other one. "Checked
directory" is the main source of the Maven artifact that contains the
`setSeed` calls of interest; other modules and all test code were not checked.

Each tag is the subject's latest stable release; the only later tags are
pre-releases (jsprit `v2.1.0-beta.*`, commons-math `4.0-beta1`). Symja has
had no release since 2021 (its last tag is `version_2021-02-20`), so it is
checked at the head of its default branch on 2026-12-10. "Release date" is
the date of the checked commit, not of the project's latest activity, which
is the `last commit` column of `summary.csv`.

| Subject | Repository | Tag | Commit | Release date | Checked directory | Files | Code lines |
|---|---|---|---|---|---|---:|---:|
| junit-quickcheck | [pholser/junit-quickcheck](https://github.com/pholser/junit-quickcheck) | [`junit-quickcheck-1.0`](https://github.com/pholser/junit-quickcheck/tree/junit-quickcheck-1.0) | `a238b13` | 2020-11-21 | `core/src/main/java` | 73 | 4,263 |
| JUNG | [jrtom/jung](https://github.com/jrtom/jung) | [`jung-2.1.1`](https://github.com/jrtom/jung/tree/jung-2.1.1) | `8fcad72` | 2016-09-07 | `jung-algorithms/src/main/java` | 98 | 7,651 |
| jsprit | [graphhopper/jsprit](https://github.com/graphhopper/jsprit) | [`v2.0.0`](https://github.com/graphhopper/jsprit/tree/v2.0.0) | `cc979d6` | 2026-03-27 | `jsprit-core/src/main/java` | 342 | 21,008 |
| Hipparchus | [Hipparchus-Math/hipparchus](https://github.com/Hipparchus-Math/hipparchus) | [`5.0`](https://github.com/Hipparchus-Math/hipparchus/tree/5.0) | `3d74532` | 2026-11-24 | `hipparchus-core/src/main/java` | 524 | 67,759 |
| commons-math | [apache/commons-math](https://github.com/apache/commons-math) | [`MATH_3_6_1`](https://github.com/apache/commons-math/tree/MATH_3_6_1) | `16abfe5` | 2016-03-17 | `src/main/java` | 990 | 100,364 |
| MOEA Framework | [MOEAFramework/MOEAFramework](https://github.com/MOEAFramework/MOEAFramework) | [`v5.1`](https://github.com/MOEAFramework/MOEAFramework/tree/v5.1) | `59158b8` | 2025-06-24 | `src` | 841 | 48,389 |
| CDK | [cdk/cdk](https://github.com/cdk/cdk) | [`cdk-2.14.1`](https://github.com/cdk/cdk/tree/cdk-2.14.1) | `4253aa2` | 2026-11-10 | `base/standard/src/main/java` | 94 | 13,591 |
| Symja | [axkr/symja_android_library](https://github.com/axkr/symja_android_library) | none | `2db86e7` | 2026-12-06 | `symja_android_library/matheclipse-core/src/main/java` | 1,971 | 648,182 |
| Netty | [netty/netty](https://github.com/netty/netty) | [`netty-4.2.22.Final`](https://github.com/netty/netty/tree/netty-4.2.22.Final) | `047be55` | 2026-12-08 | `common/src/main/java` | 208 | 21,320 |
| **Total** | | | | | | **5,141** | **932,527** |

Code lines are non-blank, non-comment lines of Java, counted by `scc`.
`./run.sh count <subject>` prints the files, the code lines and the counts of
the next section, and writes them to `results/<subject>/counts.tsv`. It counts
the unmodified release.

Two subjects need source that is compiled but neither counted nor checked:
Netty's primitive collections, which its build generates from templates
(`setup.sh` runs Maven's phases up to `test-compile`, compilation skipped),
and the Symja modules that `matheclipse-core` depends on
(`matheclipse-external`, 131k lines, and `matheclipse-parser`, 9k lines),
compiled from the pinned commit.

Symja and Netty were added after the other seven, as candidates found earlier
but not yet run. Symja is a maintained library with the bug pattern, while
commons-math's true positives are in an unsupported release. Netty is the
only candidate with a `Random` subclass that throws in `setSeed` that is
maintained and builds with Maven (the others are Quasar, NetLogo and Nacos).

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
| Symja | 4 | 1 | 7 | 160 |
| Netty | 0 | 1 | 7 | 9 |
| **Total** | **25** | **7** | **15** | **255** |

- **`setSeed` call sites:** calls of `java.util.Random.setSeed(long)` or an
  override of it. These are the only places the checker can report
  `method.invocation`.
- **`Random` subclasses:** `RandomAdaptor` (Hipparchus and commons-math),
  `JDKRandomGenerator` (commons-math), `ThreadLocalMersenneTwister` (MOEA
  Framework), `RandomNumbersTool` (CDK), `RandomFunctions.GeneratorRandom`
  (Symja), `io.netty.util.internal.ThreadLocalRandom` (Netty). Five override
  `setSeed`. Only Netty's throws `UnsupportedOperationException`, and only
  once constructed (`if (initialized) throw ...`), because `Random`'s
  constructor calls `setSeed`. The checker does not warn on it: its
  constructor is unannotated, so it produces a `@MaybeSettableSeed` value, and
  the throw is conditional. Symja's `GeneratorRandom.setSeed` forwards to a
  Hipparchus generator, skipping the call from `Random`'s constructor with
  `if (generator != null)`.
- **Declarations of type `Random`:** fields, parameters, local variables and
  method return types whose type is `Random` or a subtype. These are the places
  where a qualifier could be written.
- **Unseedable sources:** `ThreadLocalRandom.current().nextDouble()` at
  Hipparchus `FastMath.java:1063`, and 7 calls each in Symja and Netty. All
  are used only to draw numbers; none reaches a `setSeed` call.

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
| Symja | 4 | 0 | 0 | 2 | 2 |
| Netty | 1 | 0 | 0 | 0 | 1 |
| **Total** | **25** | **6** | **5** | **14** | **5** |

Line numbers below are those of the unmodified release.

- **`setSeed` call sites with no warning (2 of 25):** jsprit
  `ConcurrentInsertionNoiseMaker.java:56` and CDK `FingerprinterTool.java:161`.
  Both call `setSeed` on a local variable initialized with `new Random(...)`.
- **Time per checker run** (javac with the checker, `-proc:only`): 3 s to
  18 s for every subject but Symja, which takes 381 s to 398 s. A full
  compilation of Symja without the checker took 26 s (measured once), so on
  Symja the checker costs about 15 times as much as javac. javac alone was not
  measured on the others.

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

### True positives (14)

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
| Symja | `EvalEngine.java:7826`, in `EvalEngine.setSeed(long)` | `EvalEngine.setRandom(Random)` | 2 |
| Symja | `RandomFunctions.java:1469`, in the built-in `SeedRandom` | `EvalEngine.setRandom(Random)` | 2 |

- **Each call throws.** `reproduce/run.sh` compiles a small client per
  subject, `reproduce/<subject>/Repro.java`, with the checked commit's source,
  and runs each client call three times. With `new Random()` it succeeds; with
  `ThreadLocalRandom.current()` and with `Random.from(...)` it throws
  `UnsupportedOperationException` from the warned line. It is not part of
  `run-all.sh`.
  - Symja `:1469`: the client calls the evaluator of the built-in
    `SeedRandom` directly. Through the engine, a client does not see the
    exception: `EvalEngine`'s evaluation loop catches every
    `UnsupportedOperationException`, prints its message (`SeedRandom: null`)
    and aborts the evaluation.
- **14 warnings, 10 public entry points, 10 classes.** Hipparchus and
  commons-math each have three warnings (the `int`, `long` and `int[]`
  overloads of `setSeed`) behind one entry point; Symja has two.
- **Not documented.** The Javadoc of nine of the ten entry points says
  nothing about `setSeed` (for example "the Random instance to use for
  selection"); jsprit's `reset(Random)` has no Javadoc.
- **Not reported.** None of this has been reported to the maintainers, and
  whether they already know is unchecked. A Sourcegraph search for clients
  that pass `ThreadLocalRandom.current()` or `Random.from(` directly found
  none; it covered six of the ten entry points (not jsprit's `reset`, the
  two `WeightedChoice` constructors or Symja's `setRandom`).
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

### False positives (5)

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

**Symja `EvalEngine.java:1255` and `:2012`.**

```java
private transient Random fRandom = new Random();      // line 1091
...
public EvalEngine(String sessionID, ...) {            // the constructor
  fRandomSeed = fRandom.nextLong();
  fRandom.setSeed(fRandomSeed);                       // line 1255
...
public synchronized EvalEngine copyInit() {
  EvalEngine engine = new EvalEngine();
  engine.fRandomSeed = fRandom.nextLong();
  engine.fRandom.setSeed(engine.fRandomSeed);         // line 2012
```

Neither call can throw: in the constructor, and on an engine just created,
`fRandom` still holds its initializer's `new Random()`. The checker does not
know this, because `setRandom(Random)` can store any `Random` in the field, so
its type is `@MaybeSettableSeed`. As in junit-quickcheck, `@SettableSeed` on
the field would be false.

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

- **Time.** A first pass took 12 minutes of wall-clock time from first clone
  to a fully annotated state, measured from timestamps. That pass wrongly
  annotated the client-supplied parameters as `@SettableSeed`; redoing it under
  the procedure above was not timed separately. These are an AI agent's times
  and include waiting for javac and Gradle; no human effort was measured.
- **No build integration.** No subject's build file was touched and no subject
  was built with its own build system. `run.sh` calls javac directly on the
  source directory; the classpath comes from one
  `mvn dependency:build-classpath` per subject (MOEA Framework ships its jars
  in `lib/`). For Symja, whose own modules are unreleased, Maven resolves them
  from the reactor, which it does only once the build has reached the compile
  phase; `setup.sh` runs the phases up to `test-compile` with compilation
  skipped.
- **No compile problems.** All nine compiled with JDK 25 with no error, once
  Netty's generated source and Symja's sibling modules were on javac's source
  path.
- **At most two checker runs per subject,** one unannotated and one after
  adding annotations, except Netty, whose suppression needed three placements.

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
4. **Where a suppression can go.** On Netty's field, any `@SuppressWarnings`
   changes the order of its annotations, which is what the warning is about.
   The suppression went on the enclosing class.

## The subjects upstream

Checked on 2026-12-10 against the head of each default branch, for all seven
subjects and every warning, true or false positive. Each head was cloned and
checked like `./run.sh check`: the same module (for commons-math, its successor
`commons-math-legacy`), the same javac options, no annotations. JUNG and
commons-math depend on unreleased sibling modules, so Maven compiled those
first. Five heads still contain warned code; on each, the subject's
`annotations/<subject>.patch` was applied (junit-quickcheck: one hunk by hand,
because the constructor gained a `@SuppressFBWarnings`) and the checker, run
with `-AwarnUnneededSuppressions`, reports no warning except MOEA Framework's
new one below.

| Subject | Release → default branch | Warnings at the head | The release's warnings there |
|---|---|---:|---|
| junit-quickcheck | 2020-11-21 → `de9f5d7`, 2024-08-19 | 2 | Both remain: the true positive is now `SourceOfRandomness.java:70`, the false positive `:187`. |
| JUNG | 2016-09-07 → `75fa234`, 2026-11-08 | 2 | All four gone: both true positives and both annotated ones. Two new true positives (below). |
| jsprit | 2026-03-27 → `da13281`, 2026-11-19 | 2 | Both remain; the file is unchanged. |
| Hipparchus | 2026-11-24 → `5d9a97e`, 2026-11-28 | 3 | All three true positives remain; the file is unchanged. |
| commons-math | 2016-03-17 → `7d1ee80`, 2026-12-07 | 1 | The three true positives and the annotated class are gone; no main source of any module calls `setSeed`. The false positive remains at `AbstractListChromosome.java:62`. |
| MOEA Framework | 2025-06-24 → `7482416`, 2026-12-08 | 2 | The true positive remains at `PRNG.java:66`. One new false positive (below). |
| CDK | 2026-11-10 → `7522691`, 2026-12-10 | 2 | Both remain; both files are unchanged. |

Of the 12 true positives, 7 remain and 5 are gone (JUNG 2, commons-math 3).
Both false positives remain. The heads add 2 true positives (JUNG) and 1
false positive (MOEA Framework).

Symja and Netty are not in the table: Symja is checked at the head of its
default branch, and Netty's release is from 2026-12-08.

**JUNG.** `KleinbergSmallWorldGenerator` is gone, and `WeightedChoice`,
`EppsteinPowerLawGenerator` and `ErdosRenyiGenerator` replaced their
`setSeed`/`setRandomSeed(long)` with `setRandom(Random)`, which stores the
client's `Random` and never reseeds it. (The two release annotations would now
be false, since those fields take a client `Random`, but nothing calls
`setSeed` on them.) The new class `KleinbergSmallWorld.Builder` has two
warnings, both reproduced against the head's classes:

- `:91`, in `random(Random)`: the method stores the client's `Random` and
  calls `setSeed` on it, so
  `KleinbergSmallWorld.builder().random(ThreadLocalRandom.current())` throws.
  One client call.
- `:81`, in `randomSeed(long)`: `random(Random)` assigns the field before it
  throws, so a client that catches that exception and then calls
  `randomSeed` gets a second `UnsupportedOperationException`, at `:81`.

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

**commons-math.** 3.6.1 (2016) is the last final release; the only later one
is `4.0-beta1` (2022). The project's README says that 3.6.1 "is quite old
and not supported anymore. Bug reports should be filed against the current
development version." Random number generation moved to a separate
component, [Commons RNG](https://github.com/apache/commons-rng). Its default
branch (`71e259a`, 2026-12-07; latest release 1.7) calls `setSeed` on a
`java.util.Random` in one place, `super.setSeed(0L)` in
`JDKRandomBridge.setSeed`, whose superclass is `Random` itself.
`JDKRandomWrapper` wraps a client-supplied `Random` like 3.6.1's
`RandomGeneratorFactory` does, but its interface has no `setSeed`. The
checker reports no warning on `commons-rng-client-api`, `-core` and `-simple`
(117 files). So the three commons-math true positives exist only in a release
that is no longer supported, and cannot be reported upstream.

## Limitations of this run

- **Small.** 25 call sites in 933k lines; the counts cannot be large in this
  domain.
- **Dominated by one subject.** Symja is 70% of the lines checked and 13 of
  the 16 minutes of `./run-all.sh`.
- **One artifact per repository.** Other modules (for example junit-quickcheck
  `generators`, `hipparchus-stat`, the other JUNG, CDK and Netty modules, and
  the Symja modules on the source path) and all tests were not checked.
- **Two files partly unchecked.** The checker crashed in Netty
  `CleanerJava24Linker.java` and Symja `sympy/core/strategies/Core.java`,
  leaving 218 lines (0.02%) unchecked. The crashes are Checker Framework bugs,
  which the Nullness Checker hits too:
  [#8886](https://github.com/typetools/checker-framework/issues/8886) and
  [#8887](https://github.com/typetools/checker-framework/issues/8887). Neither
  file uses `Random`.
- **Old releases.** JUNG 2.1.1 and commons-math 3.6.1 are from 2016, and
  commons-math 3.6.1 is unsupported; see "The subjects upstream".
- **Symja is not a release.** It is pinned to a commit of its default branch.
- **Annotated sources were not built by the subjects' own builds.** That would
  need `checker-qual` as a dependency of each subject.
- **One `setSeed` override that throws** (Netty's `ThreadLocalRandom`), and no
  code calls `setSeed` on it, so the checker's rule for such classes was
  exercised only in that it reports nothing.

## Files

`README.md` lists the files in this directory and how to rerun everything.
