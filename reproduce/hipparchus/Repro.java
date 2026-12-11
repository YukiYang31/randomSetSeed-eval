import org.hipparchus.random.JDKRandomGenerator;

/** Hipparchus: its three true positives, one per setSeed overload of JDKRandomGenerator. */
public class Repro {
  public static void main(String[] args) {
    Harness.check(
        "new JDKRandomGenerator(r).setSeed(1)",
        "JDKRandomGenerator.java:76",
        r -> new JDKRandomGenerator(r).setSeed(1));
    Harness.check(
        "new JDKRandomGenerator(r).setSeed(1L)",
        "JDKRandomGenerator.java:82",
        r -> new JDKRandomGenerator(r).setSeed(1L));
    Harness.check(
        "new JDKRandomGenerator(r).setSeed(new int[] {1})",
        "JDKRandomGenerator.java:88",
        r -> new JDKRandomGenerator(r).setSeed(new int[] {1}));
    Harness.finish();
  }
}
