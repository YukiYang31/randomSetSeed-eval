import edu.uci.ics.jung.algorithms.generators.random.KleinbergSmallWorldGenerator;
import edu.uci.ics.jung.algorithms.util.WeightedChoice;
import edu.uci.ics.jung.graph.Graph;
import edu.uci.ics.jung.graph.util.EdgeType;
import java.lang.reflect.Proxy;
import java.util.Map;

/** JUNG: its two true positives. */
public class Repro {
  public static void main(String[] args) {
    Harness.check(
        "generator.setRandom(r); generator.setRandomSeed(1)",
        "KleinbergSmallWorldGenerator.java:115",
        r -> {
          KleinbergSmallWorldGenerator<Integer, Integer> generator =
              new KleinbergSmallWorldGenerator<>(Repro::graph, () -> 0, () -> 0, 3, 2.0);
          generator.setRandom(r);
          generator.setRandomSeed(1);
        });
    Harness.check(
        "new WeightedChoice<>(weights, r).setRandomSeed(1)",
        "WeightedChoice.java:165",
        r -> new WeightedChoice<>(Map.of("a", 1.0, "b", 2.0), r).setRandomSeed(1));
    Harness.check(
        "new WeightedChoice<>(weights, r, 1e-6).setRandomSeed(1)",
        "WeightedChoice.java:165",
        r -> new WeightedChoice<>(Map.of("a", 1.0, "b", 2.0), r, 1e-6).setRandomSeed(1));
    Harness.finish();
  }

  /**
   * A graph for the generator's constructor, which only asks for its default edge type. The
   * classpath has no Graph implementation: that is in jung-graph-impl, which jung-algorithms does
   * not depend on.
   */
  @SuppressWarnings("unchecked")
  static Graph<Integer, Integer> graph() {
    return (Graph<Integer, Integer>)
        Proxy.newProxyInstance(
            Graph.class.getClassLoader(),
            new Class<?>[] {Graph.class},
            (proxy, method, methodArgs) -> {
              if (method.getName().equals("getDefaultEdgeType")) {
                return EdgeType.UNDIRECTED;
              }
              throw new UnsupportedOperationException(method.getName());
            });
  }
}
