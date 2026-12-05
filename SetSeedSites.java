import com.sun.source.tree.ClassTree;
import com.sun.source.tree.CompilationUnitTree;
import com.sun.source.tree.ExpressionTree;
import com.sun.source.tree.MemberSelectTree;
import com.sun.source.tree.MethodInvocationTree;
import com.sun.source.tree.MethodTree;
import com.sun.source.tree.Tree;
import com.sun.source.tree.VariableTree;
import com.sun.source.util.JavacTask;
import com.sun.source.util.TaskEvent;
import com.sun.source.util.TaskListener;
import com.sun.source.util.TreePath;
import com.sun.source.util.TreePathScanner;
import com.sun.source.util.Trees;
import java.util.Set;
import javax.annotation.processing.AbstractProcessor;
import javax.annotation.processing.ProcessingEnvironment;
import javax.annotation.processing.RoundEnvironment;
import javax.annotation.processing.SupportedAnnotationTypes;
import javax.lang.model.SourceVersion;
import javax.lang.model.element.Element;
import javax.lang.model.element.ElementKind;
import javax.lang.model.element.ExecutableElement;
import javax.lang.model.element.TypeElement;
import javax.lang.model.type.TypeKind;
import javax.lang.model.type.TypeMirror;
import javax.lang.model.util.Types;

/**
 * Measures how much of a program the RandomSetSeed Checker has anything to say about. It does not use the
 * Checker Framework. For each compiled class it prints one line, prefixed by {@code SEEDSITE}, for
 * every:
 *
 * <ul>
 *   <li>{@code CALL}: call of {@code java.util.Random.setSeed(long)} or an override of it
 *   <li>{@code SUBCLASS}: declaration of a subclass of {@code java.util.Random}
 *   <li>{@code SOURCE}: call of {@code ThreadLocalRandom.current()} or {@code Random.from(...)},
 *       the two JDK methods that return a {@code Random} that does not support {@code setSeed}
 *   <li>{@code DECL}: field, parameter, local variable, or method return type whose type is {@code
 *       java.util.Random} or a subtype, that is, a place where a Seed qualifier could be written
 * </ul>
 *
 * Run it as an annotation processor: {@code javac -processor SetSeedSites ...}.
 */
@SupportedAnnotationTypes("*")
public class SetSeedSites extends AbstractProcessor implements TaskListener {

  private Trees trees;
  private Types types;
  private TypeMirror randomType;

  @Override
  public SourceVersion getSupportedSourceVersion() {
    return SourceVersion.latestSupported();
  }

  @Override
  public synchronized void init(ProcessingEnvironment env) {
    super.init(env);
    trees = Trees.instance(env);
    types = env.getTypeUtils();
    randomType = env.getElementUtils().getTypeElement("java.util.Random").asType();
    JavacTask.instance(env).addTaskListener(this);
  }

  @Override
  public boolean process(Set<? extends TypeElement> annotations, RoundEnvironment roundEnv) {
    return false;
  }

  @Override
  public void finished(TaskEvent event) {
    // One ANALYZE event is delivered per top-level class, after it has been attributed.
    if (event.getKind() != TaskEvent.Kind.ANALYZE || event.getTypeElement() == null) {
      return;
    }
    TreePath classPath = trees.getPath(event.getTypeElement());
    if (classPath != null) {
      new SiteScanner(classPath.getCompilationUnit()).scan(classPath, null);
    }
  }

  private boolean isRandom(TypeMirror type) {
    return type != null
        && type.getKind() == TypeKind.DECLARED
        && types.isSubtype(types.erasure(type), randomType);
  }

  private class SiteScanner extends TreePathScanner<Void, Void> {

    private final CompilationUnitTree unit;

    SiteScanner(CompilationUnitTree unit) {
      this.unit = unit;
    }

    private void report(String kind, Tree tree, String detail) {
      long position = trees.getSourcePositions().getStartPosition(unit, tree);
      long line = unit.getLineMap().getLineNumber(position);
      String file = unit.getSourceFile().toUri().getPath();
      System.out.println(String.join("\t", "SEEDSITE", kind, file + ":" + line, detail));
    }

    @Override
    public Void visitMethodInvocation(MethodInvocationTree tree, Void p) {
      Element element = trees.getElement(getCurrentPath());
      if (element instanceof ExecutableElement) {
        ExecutableElement method = (ExecutableElement) element;
        String name = method.getSimpleName().toString();
        TypeMirror declaringType = method.getEnclosingElement().asType();
        String declaringName = types.erasure(declaringType).toString();
        if (name.equals("setSeed")
            && method.getParameters().size() == 1
            && method.getParameters().get(0).asType().getKind() == TypeKind.LONG
            && isRandom(declaringType)) {
          ExpressionTree select = tree.getMethodSelect();
          String receiver = "this";
          String receiverType = "(implicit)";
          if (select instanceof MemberSelectTree) {
            ExpressionTree receiverTree = ((MemberSelectTree) select).getExpression();
            receiver = receiverTree.toString();
            TypeMirror type = trees.getTypeMirror(new TreePath(getCurrentPath(), receiverTree));
            receiverType = type == null ? "?" : types.erasure(type).toString();
          }
          report("CALL", tree, receiver + "\t" + receiverType + "\t" + declaringName);
        } else if ((name.equals("current")
                && declaringName.equals("java.util.concurrent.ThreadLocalRandom"))
            || (name.equals("from") && declaringName.equals("java.util.Random"))) {
          report("SOURCE", tree, declaringName + "." + name);
        }
      }
      return super.visitMethodInvocation(tree, p);
    }

    @Override
    public Void visitClass(ClassTree tree, Void p) {
      Element element = trees.getElement(getCurrentPath());
      if (element instanceof TypeElement
          && isRandom(element.asType())
          && !types.isSameType(types.erasure(element.asType()), randomType)) {
        boolean overrides = false;
        for (Tree member : tree.getMembers()) {
          if (member instanceof MethodTree) {
            MethodTree method = (MethodTree) member;
            if (method.getName().contentEquals("setSeed")
                && method.getParameters().size() == 1
                && method.getParameters().get(0).getType().toString().equals("long")) {
              overrides = true;
            }
          }
        }
        String name = ((TypeElement) element).getQualifiedName().toString();
        report(
            "SUBCLASS",
            tree,
            (name.isEmpty() ? "(anonymous)" : name)
                + "\t"
                + (overrides ? "overrides setSeed" : "inherits setSeed"));
      }
      return super.visitClass(tree, p);
    }

    @Override
    public Void visitVariable(VariableTree tree, Void p) {
      Element element = trees.getElement(getCurrentPath());
      if (element != null && isRandom(element.asType())) {
        ElementKind kind = element.getKind();
        String what =
            kind == ElementKind.FIELD
                ? "field"
                : kind == ElementKind.PARAMETER ? "parameter" : "local";
        report("DECL", tree, what + "\t" + element.getSimpleName());
      }
      return super.visitVariable(tree, p);
    }

    @Override
    public Void visitMethod(MethodTree tree, Void p) {
      Element element = trees.getElement(getCurrentPath());
      if (element instanceof ExecutableElement
          && element.getKind() == ElementKind.METHOD
          && isRandom(((ExecutableElement) element).getReturnType())) {
        report("DECL", tree, "return\t" + element.getSimpleName());
      }
      return super.visitMethod(tree, p);
    }
  }
}
