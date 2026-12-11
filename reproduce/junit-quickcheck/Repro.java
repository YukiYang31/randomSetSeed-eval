import com.pholser.junit.quickcheck.random.SourceOfRandomness;

/** junit-quickcheck: its true positive. */
public class Repro {
  public static void main(String[] args) {
    Harness.check(
        "new SourceOfRandomness(r)",
        "SourceOfRandomness.java:66",
        r -> new SourceOfRandomness(r));
    Harness.finish();
  }
}
