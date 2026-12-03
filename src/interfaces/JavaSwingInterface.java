import com.sun.jna.Library;
import com.sun.jna.Native;
import javax.imageio.ImageIO;
import javax.swing.*;
import javax.swing.border.EmptyBorder;
import java.awt.*;
import java.awt.image.BufferedImage;
import java.io.File;

/**
 * Requires jna-5.19.1.jar
 * javac -cp .:jna-5.19.1.jar JavaJNAInterface.java
 * java --enable-native-access=ALL-UNNAMED -cp .:jna-5.19.1.jar JavaJNAInterface
 */
public class JavaSwingInterface extends JFrame {

    // Interfaz JNA 5.19.1 mapeada a libblurcuda.so
    public interface BlurLibrary extends Library {
        // Ajusta la ruta si tu archivo .so está en otra carpeta
        BlurLibrary INSTANCE = Native.load("../../build/libblurcuda.so", BlurLibrary.class);

        double applyCudaBlur(String inputImagePath, String outputImagePath, int radius, int threadsPerBlock);
    }

    private JLabel lblImagenOriginal;
    private JLabel lblImagenProcesada;
    private JLabel lblEstado;
    private JSlider sliderRadio;
    private JComboBox<Integer> comboHilos;
    private JButton btnProcesar;
    private File archivoSeleccionado;

    public JavaSwingInterface() {
        setTitle("ParallelBlur - CUDA + Java (JNA 5.19.1)");
        setSize(1050, 620);
        setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);
        setLocationRelativeTo(null);
        setLayout(new BorderLayout(10, 10));

        // --- PANEL SUPERIOR: Controles ---
        JPanel panelControles = new JPanel(new FlowLayout(FlowLayout.LEFT, 15, 10));
        panelControles.setBorder(new EmptyBorder(5, 10, 5, 10));

        JButton btnCargar = new JButton("1. Seleccionar Imagen");
        btnCargar.addActionListener(e -> seleccionarImagen());

        JLabel lblRadioTexto = new JLabel("Radio Blur (3):");
        sliderRadio = new JSlider(1, 20, 3);
        sliderRadio.setPreferredSize(new Dimension(150, 40));
        sliderRadio.addChangeListener(e -> lblRadioTexto.setText("Radio Blur (" + sliderRadio.getValue() + "):"));

        JLabel lblHilos = new JLabel("Hilos/Bloque CUDA:");
        comboHilos = new JComboBox<>(new Integer[]{48, 96, 144, 192, 256, 512});
        comboHilos.setSelectedItem(256);

        btnProcesar = new JButton("2. Aplicar Blur en GPU");
        btnProcesar.setEnabled(false);
        btnProcesar.setBackground(new Color(46, 125, 50));
        btnProcesar.setForeground(Color.WHITE);
        btnProcesar.addActionListener(e -> ejecutarBlurEnGPU());

        panelControles.add(btnCargar);
        panelControles.add(lblRadioTexto);
        panelControles.add(sliderRadio);
        panelControles.add(lblHilos);
        panelControles.add(comboHilos);
        panelControles.add(btnProcesar);

        add(panelControles, BorderLayout.NORTH);

        // --- PANEL CENTRAL: Comparativa lado a lado ---
        JPanel panelImagenes = new JPanel(new GridLayout(1, 2, 15, 15));
        panelImagenes.setBorder(new EmptyBorder(0, 15, 0, 15));

        lblImagenOriginal = crearMarcoImagen("Imagen Original");
        lblImagenProcesada = crearMarcoImagen("Resultado GPU (CUDA)");

        panelImagenes.add(lblImagenOriginal);
        panelImagenes.add(lblImagenProcesada);

        add(panelImagenes, BorderLayout.CENTER);

        // --- PANEL INFERIOR: Barra de estado ---
        lblEstado = new JLabel("Selecciona una imagen para comenzar.");
        lblEstado.setBorder(new EmptyBorder(8, 15, 8, 15));
        lblEstado.setFont(new Font("SansSerif", Font.BOLD, 13));
        add(lblEstado, BorderLayout.SOUTH);
    }

    private JLabel crearMarcoImagen(String titulo) {
        JLabel label = new JLabel("Sin imagen", SwingConstants.CENTER);
        label.setBorder(BorderFactory.createTitledBorder(titulo));
        label.setOpaque(true);
        label.setBackground(new Color(35, 35, 35));
        label.setForeground(Color.LIGHT_GRAY);
        return label;
    }

    private void seleccionarImagen() {
        JFileChooser chooser = new JFileChooser(new File("."));
        if (chooser.showOpenDialog(this) == JFileChooser.APPROVE_OPTION) {
            archivoSeleccionado = chooser.getSelectedFile();
            mostrarImagenEnLabel(archivoSeleccionado, lblImagenOriginal);
            lblImagenProcesada.setIcon(null);
            lblImagenProcesada.setText("Listo para procesar");
            btnProcesar.setEnabled(true);
            lblEstado.setText("Imagen cargada: " + archivoSeleccionado.getName());
        }
    }

    private void ejecutarBlurEnGPU() {
        if (archivoSeleccionado == null) return;

        int radio = sliderRadio.getValue();
        int hilos = (Integer) comboHilos.getSelectedItem();
        String rutaEntrada = archivoSeleccionado.getAbsolutePath();
        String rutaSalida = new File("../../images/java_swing_external_blur.jpg").getAbsolutePath();

        btnProcesar.setEnabled(false);
        lblEstado.setText("Procesando en GPU...");

        // Ejecutar en segundo plano para no congelar la interfaz gráfica
        SwingWorker<Double, Void> worker = new SwingWorker<>() {
            @Override
            protected Double doInBackground() {
                return BlurLibrary.INSTANCE.applyCudaBlur(rutaEntrada, rutaSalida, radio, hilos);
            }

            @Override
            protected void done() {
                try {
                    double tiempo = get();
                    if (tiempo >= 0) {
                        mostrarImagenEnLabel(new File(rutaSalida), lblImagenProcesada);
                        lblEstado.setText(String.format(
                            "¡Listo! Tiempo GPU: %.6f seg | Radio: %d | Hilos/Bloque: %d",
                            tiempo, radio, hilos
                        ));
                    } else {
                        lblEstado.setText("Error al ejecutar el kernel CUDA.");
                    }
                } catch (Exception ex) {
                    lblEstado.setText("Error llamando a la librería nativa: " + ex.getMessage());
                    ex.printStackTrace();
                } finally {
                    btnProcesar.setEnabled(true);
                }
            }
        };
        worker.execute();
    }

    private void mostrarImagenEnLabel(File archivo, JLabel destino) {
        try {
            BufferedImage img = ImageIO.read(archivo);
            if (img == null) return;

            int anchoMax = destino.getWidth() > 0 ? destino.getWidth() - 20 : 460;
            int altoMax = destino.getHeight() > 0 ? destino.getHeight() - 30 : 440;

            double escala = Math.min((double) anchoMax / img.getWidth(), (double) altoMax / img.getHeight());
            int nuevoAncho = (int) (img.getWidth() * escala);
            int nuevoAlto = (int) (img.getHeight() * escala);

            Image escalada = img.getScaledInstance(nuevoAncho, nuevoAlto, Image.SCALE_SMOOTH);
            destino.setText("");
            destino.setIcon(new ImageIcon(escalada));
        } catch (Exception e) {
            destino.setText("No se pudo mostrar la vista previa");
        }
    }

    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> new JavaSwingInterface().setVisible(true));
    }
}
