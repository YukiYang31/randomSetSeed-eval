import org.openscience.cdk.math.RandomNumbersTool;

/** CDK: its true positive. */
public class Repro {
  public static void main(String[] args) {
    Harness.check(
        "RandomNumbersTool.setRandom(r); RandomNumbersTool.setRandomSeed(1)",
        "RandomNumbersTool.java:64",
        r -> {
          RandomNumbersTool.setRandom(r);
          RandomNumbersTool.setRandomSeed(1);
        });
    Harness.finish();
  }
}
