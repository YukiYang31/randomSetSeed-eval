import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Random;
import java.util.concurrent.ThreadLocalRandom;
import java.util.function.Consumer;
import java.util.function.Supplier;
import java.util.random.RandomGenerator;

/**
 * Runs a client call with three kinds of {@link Random} and checks that only the two unseedable
 * ones make it throw {@link UnsupportedOperationException}, from the expected line. Used by each
 * subject's Repro.java; see run.sh.
 */
public final class Harness {

  private Harness() {}

  /** The kinds of Random each client call is run with. Only the first supports setSeed. */
  private static final Map<String, Supplier<Random>> RANDOMS = new LinkedHashMap<>();

  static {
    RANDOMS.put("new Random()", Random::new);
    RANDOMS.put("ThreadLocalRandom.current()", ThreadLocalRandom::current);
    RANDOMS.put(
        "Random.from(RandomGenerator.getDefault())",
        () -> Random.from(RandomGenerator.getDefault()));
  }

  /** The number of client calls that did not behave as expected. */
  private static int failures = 0;

  /**
   * Runs a client call once with each kind of Random. It must not throw with {@code new Random()},
   * and must throw UnsupportedOperationException from {@code site} with the other two.
   *
   * @param description what the client call does
   * @param site the warned setSeed call, as "File.java:line"
   * @param client the client call, which passes the Random to the library
   */
  public static void check(String description, String site, Consumer<Random> client) {
    System.out.println(description);
    boolean reproduced = true;
    String expected = "no exception";
    for (Map.Entry<String, Supplier<Random>> kind : RANDOMS.entrySet()) {
      String outcome;
      try {
        client.accept(kind.getValue().get());
        outcome = "no exception";
      } catch (UnsupportedOperationException e) {
        outcome = "UnsupportedOperationException at " + librarySite(e);
      } catch (RuntimeException e) {
        outcome = e.toString();
      }
      boolean ok = outcome.equals(expected);
      reproduced &= ok;
      System.out.printf(
          "    %-42s %s%s%n", kind.getKey(), outcome, ok ? "" : "   (expected: " + expected + ")");
      expected = "UnsupportedOperationException at " + site;
    }
    if (reproduced) {
      System.out.println("    => reproduced the warning at " + site);
    } else {
      System.out.println("    => FAILED");
      failures++;
    }
  }

  /** Exits with status 1 if a client call did not behave as expected. */
  public static void finish() {
    System.exit(failures == 0 ? 0 : 1);
  }

  /** The innermost stack frame outside the JDK, as "File.java:line": the library's setSeed call. */
  private static String librarySite(Throwable t) {
    for (StackTraceElement frame : t.getStackTrace()) {
      String cls = frame.getClassName();
      if (!cls.startsWith("java.") && !cls.startsWith("jdk.")) {
        return frame.getFileName() + ":" + frame.getLineNumber();
      }
    }
    return "an unknown line";
  }
}
