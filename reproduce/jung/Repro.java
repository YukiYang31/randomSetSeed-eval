import edu.uci.ics.jung.algorithms.generators.random.KleinbergSmallWorld;

/** JUNG: its two true positives, both in KleinbergSmallWorld.Builder. */
public class Repro {
  public static void main(String[] args) {
    Harness.check(
        "KleinbergSmallWorld.builder().random(r)",
        "KleinbergSmallWorld.java:91",
        r -> KleinbergSmallWorld.builder().random(r));
    // random(r) stores r before it calls setSeed, so a client that catches the exception holds a
    // builder whose randomSeed throws too.
    Harness.check(
        "builder.random(r), catching its exception; builder.randomSeed(1)",
        "KleinbergSmallWorld.java:81",
        r -> {
          KleinbergSmallWorld.Builder<Object, Object> builder = KleinbergSmallWorld.builder();
          try {
            builder.random(r);
          } catch (UnsupportedOperationException e) {
            // the true positive of the first check
          }
          builder.randomSeed(1);
        });
    Harness.finish();
  }
}
