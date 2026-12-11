import org.apache.commons.math3.random.RandomGeneratorFactory;

/** commons-math: its three true positives, one per setSeed overload of the adaptor. */
public class Repro {
  public static void main(String[] args) {
    Harness.check(
        "RandomGeneratorFactory.createRandomGenerator(r).setSeed(1)",
        "RandomGeneratorFactory.java:45",
        r -> RandomGeneratorFactory.createRandomGenerator(r).setSeed(1));
    Harness.check(
        "RandomGeneratorFactory.createRandomGenerator(r).setSeed(new int[] {1})",
        "RandomGeneratorFactory.java:50",
        r -> RandomGeneratorFactory.createRandomGenerator(r).setSeed(new int[] {1}));
    Harness.check(
        "RandomGeneratorFactory.createRandomGenerator(r).setSeed(1L)",
        "RandomGeneratorFactory.java:55",
        r -> RandomGeneratorFactory.createRandomGenerator(r).setSeed(1L));
    Harness.finish();
  }
}
