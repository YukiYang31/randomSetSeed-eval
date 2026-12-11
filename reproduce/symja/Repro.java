import org.matheclipse.core.eval.EvalEngine;
import org.matheclipse.core.eval.ExprEvaluator;
import org.matheclipse.core.expression.F;
import org.matheclipse.core.expression.S;

/** Symja: its two true positives, both reached through EvalEngine.setRandom. */
public class Repro {
  public static void main(String[] args) {
    Harness.check(
        "engine.setRandom(r); engine.setSeed(42)",
        "EvalEngine.java:7818",
        r -> {
          EvalEngine engine = new ExprEvaluator().getEvalEngine();
          engine.setRandom(r);
          engine.setSeed(42);
        });
    // The built-in's own evaluator, which the engine calls for SeedRandom(42).  Through the engine,
    // a client does not see the exception: EvalEngine's evaluation loop catches every
    // UnsupportedOperationException, prints its message ("SeedRandom: null") and aborts, so
    // evaluating SeedRandom(42) gives $Aborted instead of 42.
    Harness.check(
        "engine.setRandom(r); the built-in SeedRandom evaluates SeedRandom(42)",
        "RandomFunctions.java:1469",
        r -> {
          EvalEngine engine = new ExprEvaluator().getEvalEngine();
          engine.setRandom(r);
          S.SeedRandom.getEvaluator().evaluate(F.unaryAST1(S.SeedRandom, F.ZZ(42)), engine);
        });
    Harness.finish();
  }
}
