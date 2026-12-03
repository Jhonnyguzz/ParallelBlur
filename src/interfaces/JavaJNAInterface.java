import com.sun.jna.Library;
import com.sun.jna.Native;

/**
 * Requires jna-5.19.1.jar
 * javac -cp .:jna-5.19.1.jar JavaJNAInterface.java
 * java --enable-native-access=ALL-UNNAMED -cp .:jna-5.19.1.jar JavaJNAInterface
 */
public class JavaJNAInterface {

    // 1. Mapeas la librería .so mediante una interfaz Java
    public interface BlurLibrary extends Library {
        // Carga /ruta/absoluta/a/libblurcuda.so
        BlurLibrary INSTANCE = Native.load("../../build/libblurcuda.so", BlurLibrary.class);

        // Firma exacta de tu función C++:
        // double aplicarBlurCUDA(const char* inputImagePath, const char* outputImagePath, int radius, int threadsPerBlock)
        double applyCudaBlur(String inputImagePath, String outputImagePath, int radius, int threadsPerBlock);
    }

    public static void main(String[] args) {
        System.out.println("Ejecutando blur en GPU desde Java...");

        double tiempo = BlurLibrary.INSTANCE.applyCudaBlur("../../images/1080.jpg", "../../images/java_jna_external_blur.jpg", 8, 256);

        if (tiempo >= 0) {
            System.out.println("Proceso completado en: " + tiempo + " segundos.");
        } else {
            System.err.println("Error al procesar la imagen en CUDA.");
        }
    }
}
