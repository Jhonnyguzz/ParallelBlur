import java.lang.foreign.*;
import java.lang.invoke.MethodHandle;

/**
 * Since Java 22+
 * 
 * javac JavaFFMInterface.java
 * java --enable-native-access=ALL-UNNAMED JavaFFMInterface
 * 
 */
public class JavaFFMInterface {
    public static void main(String[] args) throws Throwable {
        // 1. Cargar la librería .so desde su ruta
        Arena arena = Arena.ofConfined();
        SymbolLookup lib = SymbolLookup.libraryLookup("../../build/libblurcuda.so", arena);

        // 2. Buscar la función y definir sus tipos: (String, String, int, int) -> double
        MethodHandle applyBlur = Linker.nativeLinker().downcallHandle(
            lib.find("applyCudaBlur").orElseThrow(),
            FunctionDescriptor.of(
                ValueLayout.JAVA_DOUBLE, // Retorno: double
                ValueLayout.ADDRESS,     // const char* inputImagePath
                ValueLayout.ADDRESS,     // const char* outputImagePath
                ValueLayout.JAVA_INT,    // int radius
                ValueLayout.JAVA_INT     // int threadsPerBlock
            )
        );

        // 3. Convertir los Strings de Java a memoria nativa C y llamar la función
        MemorySegment entrada = arena.allocateFrom("../../images/1080.jpg");
        MemorySegment salida = arena.allocateFrom("../../images/java_ffm_external_blur.jpg");

        double tiempo = (double) applyBlur.invoke(entrada, salida, 8, 256);
        System.out.println("Tiempo en GPU: " + tiempo + " segundos");
        
        arena.close();
    }
}
