package mj.jdwp;

import java.net.URI;
import java.nio.file.DirectoryStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Consumer;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import com.microsoft.java.debug.core.JavaBreakpointLocation;
import com.microsoft.java.debug.core.adapter.HotCodeReplaceEvent;
import com.microsoft.java.debug.core.adapter.ICompletionsProvider;
import com.microsoft.java.debug.core.adapter.IDebugAdapterContext;
import com.microsoft.java.debug.core.adapter.IEvaluationProvider;
import com.microsoft.java.debug.core.adapter.IHotCodeReplaceProvider;
import com.microsoft.java.debug.core.adapter.ISourceLookUpProvider;
import com.microsoft.java.debug.core.adapter.IVirtualMachineManagerProvider;
import com.microsoft.java.debug.core.adapter.ProtocolServer;
import com.microsoft.java.debug.core.adapter.ProviderContext;
import com.microsoft.java.debug.core.protocol.Types.CompletionItem;
import com.microsoft.java.debug.core.protocol.Types.SourceBreakpoint;
import com.sun.jdi.Bootstrap;
import com.sun.jdi.ObjectReference;
import com.sun.jdi.StackFrame;
import com.sun.jdi.ThreadReference;
import com.sun.jdi.Value;
import com.sun.jdi.VirtualMachineManager;

import io.reactivex.Observable;

/**
 * Stdio DAP server wrapping microsoft java-debug core. The mason
 * java-debug-adapter jar is an OSGi plugin (needs JDT LS); this launches the
 * nested core library so nvim-dap can attach to JDWP without jdtls.
 */
public final class JdwpDapLauncher {
  private static final Pattern PACKAGE = Pattern.compile("^\\s*package\\s+([\\w.]+)\\s*;");

  public static void main(String[] args) {
    ProviderContext ctx = new ProviderContext();
    ctx.registerProvider(IVirtualMachineManagerProvider.class, new VmProvider());
    ctx.registerProvider(ISourceLookUpProvider.class, new FileSourceLookup());
    ctx.registerProvider(IEvaluationProvider.class, new NoEval());
    ctx.registerProvider(IHotCodeReplaceProvider.class, new NoHotReplace());
    ctx.registerProvider(ICompletionsProvider.class, new NoCompletions());
    new ProtocolServer(System.in, System.out, ctx).run();
  }

  private static final class VmProvider implements IVirtualMachineManagerProvider {
    @Override
    public VirtualMachineManager getVirtualMachineManager() {
      return Bootstrap.virtualMachineManager();
    }
  }

  private static final class FileSourceLookup implements ISourceLookUpProvider {
    private static final String[] JAVA_PREFIXES = {
      "",
      "src/main/java",
      "src/test/java",
      "src/it/java",
    };

    private IDebugAdapterContext context;
    private final Map<String, Path> resolved = new ConcurrentHashMap<>();

    @Override
    public void initialize(IDebugAdapterContext debugContext, Map<String, Object> options) {
      this.context = debugContext;
    }

    @Override
    public boolean supportsRealtimeBreakpointVerification() {
      return false;
    }

    @Override
    public String[] getFullyQualifiedName(String uri, int[] lines, int[] columns) {
      String name = classNameFromUri(uri);
      String[] out = new String[lines == null ? 0 : lines.length];
      for (int i = 0; i < out.length; i++) {
        out[i] = name;
      }
      return out;
    }

    @Override
    public JavaBreakpointLocation[] getBreakpointLocations(String sourceUri, SourceBreakpoint[] sourceBreakpoints) {
      String className = classNameFromUri(sourceUri);
      if (sourceBreakpoints == null) {
        return new JavaBreakpointLocation[0];
      }
      JavaBreakpointLocation[] locs = new JavaBreakpointLocation[sourceBreakpoints.length];
      for (int i = 0; i < sourceBreakpoints.length; i++) {
        int line = sourceBreakpoints[i].line;
        JavaBreakpointLocation loc = new JavaBreakpointLocation(line, sourceBreakpoints[i].column);
        loc.setClassName(className);
        loc.setLineNumberInSourceFile(line);
        locs[i] = loc;
      }
      return locs;
    }

    @Override
    public String getSourceFileURI(String fullyQualifiedName, String sourcePath) {
      if (sourcePath != null && !sourcePath.isEmpty()) {
        Path resolved = resolveSource(sourcePath);
        if (resolved != null) {
          return resolved.toUri().toString();
        }
      }
      if (fullyQualifiedName != null && !fullyQualifiedName.isEmpty()) {
        String rel = fullyQualifiedName.replace('.', '/') + ".java";
        Path resolved = resolveSource(rel);
        if (resolved != null) {
          return resolved.toUri().toString();
        }
      }
      return sourcePath;
    }

    @Override
    public String getSourceContents(String uri) {
      try {
        return Files.readString(Path.of(URI.create(uri)));
      } catch (Exception e) {
        return "";
      }
    }

    @Override
    public List<MethodInvocation> findMethodInvocations(String uri, int line) {
      return Collections.emptyList();
    }

    private Path resolveSource(String sourcePath) {
      if (sourcePath == null || sourcePath.isEmpty()) {
        return null;
      }
      sourcePath = sourcePath.replace('\\', '/');
      if (sourcePath.startsWith("file:")) {
        try {
          Path uriPath = Path.of(URI.create(sourcePath));
          if (Files.isRegularFile(uriPath)) {
            return uriPath.toAbsolutePath().normalize();
          }
          sourcePath = uriPath.toString().replace('\\', '/');
        } catch (Exception ignored) {
        }
      }
      Path asPath = Path.of(sourcePath);
      if (asPath.isAbsolute() && Files.isRegularFile(asPath)) {
        return asPath.toAbsolutePath().normalize();
      }
      String rel = sourcePath;
      if (asPath.isAbsolute()) {
        String s = asPath.toString().replace('\\', '/');
        int pkg = indexOfPackageRoot(s);
        rel = pkg >= 0 ? s.substring(pkg + 1) : s.substring(1);
      }
      Path cached = resolved.get(rel);
      if (cached != null) {
        return cached;
      }
      if (context == null) {
        return null;
      }
      String[] roots = context.getSourcePaths();
      if (roots == null) {
        return null;
      }
      for (String root : roots) {
        Path hit = findUnderRoot(Path.of(root), rel);
        if (hit != null) {
          resolved.put(rel, hit);
          return hit;
        }
      }
      return null;
    }

    private static Path findUnderRoot(Path root, String rel) {
      for (String prefix : JAVA_PREFIXES) {
        Path candidate = prefix.isEmpty() ? root.resolve(rel) : root.resolve(prefix).resolve(rel);
        if (Files.isRegularFile(candidate)) {
          return candidate.toAbsolutePath().normalize();
        }
      }
      try (DirectoryStream<Path> ds = Files.newDirectoryStream(root)) {
        for (Path mod : ds) {
          if (!Files.isDirectory(mod)) {
            continue;
          }
          String name = mod.getFileName().toString();
          if (name.startsWith(".") || name.startsWith("bazel-")) {
            continue;
          }
          for (String prefix : new String[] { "src/main/java", "src/test/java", "src/it/java" }) {
            Path candidate = mod.resolve(prefix).resolve(rel);
            if (Files.isRegularFile(candidate)) {
              return candidate.toAbsolutePath().normalize();
            }
          }
        }
      } catch (Exception ignored) {
      }
      return null;
    }

    private static int indexOfPackageRoot(String path) {
      for (String pkg : new String[] { "/com/", "/org/", "/net/", "/io/", "/javax/" }) {
        int idx = path.indexOf(pkg);
        if (idx >= 0) {
          return idx;
        }
      }
      return -1;
    }

    private static String classNameFromUri(String uri) {
      if (uri == null || uri.isEmpty()) {
        return null;
      }
      Path path;
      try {
        if (uri.startsWith("file:")) {
          path = Path.of(URI.create(uri));
        } else {
          path = Path.of(uri);
        }
      } catch (Exception e) {
        return null;
      }
      String base = path.getFileName().toString().replaceFirst("\\.java$", "");
      String pkg = "";
      try {
        for (String line : Files.readAllLines(path)) {
          Matcher m = PACKAGE.matcher(line);
          if (m.find()) {
            pkg = m.group(1);
            break;
          }
        }
      } catch (Exception ignored) {
      }
      return pkg.isEmpty() ? base : pkg + "." + base;
    }
  }

  private static final class NoEval implements IEvaluationProvider {
    @Override
    public boolean isInEvaluation(ThreadReference thread) {
      return false;
    }

    @Override
    public CompletableFuture<Value> evaluate(String expression, ThreadReference thread, int depth) {
      return CompletableFuture.failedFuture(new UnsupportedOperationException("evaluation requires JDT"));
    }

    @Override
    public CompletableFuture<Value> evaluate(String expression, ObjectReference thisContext, ThreadReference thread) {
      return CompletableFuture.failedFuture(new UnsupportedOperationException("evaluation requires JDT"));
    }

    @Override
    public CompletableFuture<Value> evaluateForBreakpoint(
        com.microsoft.java.debug.core.IEvaluatableBreakpoint breakpoint, ThreadReference thread) {
      return CompletableFuture.failedFuture(new UnsupportedOperationException("evaluation requires JDT"));
    }

    @Override
    public CompletableFuture<Value> invokeMethod(
        ObjectReference thisContext,
        String methodName,
        String methodSignature,
        Value[] args,
        ThreadReference thread,
        boolean invokeSuper) {
      return CompletableFuture.failedFuture(new UnsupportedOperationException("evaluation requires JDT"));
    }

    @Override
    public void clearState(ThreadReference thread) {}
  }

  private static final class NoHotReplace implements IHotCodeReplaceProvider {
    @Override
    public void onClassRedefined(Consumer<List<String>> consumer) {}

    @Override
    public CompletableFuture<List<String>> redefineClasses() {
      return CompletableFuture.completedFuture(List.of());
    }

    @Override
    public Observable<HotCodeReplaceEvent> getEventHub() {
      return Observable.empty();
    }
  }

  private static final class NoCompletions implements ICompletionsProvider {
    @Override
    public List<CompletionItem> codeComplete(StackFrame frame, String snippet, int line, int column) {
      return new ArrayList<>();
    }
  }
}
