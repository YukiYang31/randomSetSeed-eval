import com.graphhopper.jsprit.core.util.RandomNumberGeneration;

/** jsprit: its true positive. */
public class Repro {
  public static void main(String[] args) {
    Harness.check(
        "RandomNumberGeneration.reset(r)",
        "RandomNumberGeneration.java:45",
        RandomNumberGeneration::reset);
    Harness.finish();
  }
}
