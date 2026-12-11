import org.moeaframework.core.PRNG;

/** MOEA Framework: its true positive. */
public class Repro {
  public static void main(String[] args) {
    Harness.check(
        "PRNG.setRandom(r); PRNG.setSeed(1)",
        "PRNG.java:66",
        r -> {
          PRNG.setRandom(r);
          PRNG.setSeed(1);
        });
    Harness.finish();
  }
}
