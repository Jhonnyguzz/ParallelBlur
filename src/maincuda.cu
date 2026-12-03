#include <iostream>
#include <stdlib.h>
#include <time.h>
#include <fstream>
#include <cuda_runtime.h>
#include <string>
#include <opencv2/opencv.hpp>

using namespace cv;

__global__ void blurEffect(int *R, int *G, int *B, int *RED, int *GREEN, int *BLUE, int size, int rows, int cols, int kernel, int NTHREADS)
{
  int id = blockDim.x * blockIdx.x + threadIdx.x;

  if (id < size)
  {
    int tmp_red = 0;
    int tmp_green = 0;
    int tmp_blue = 0;

    if ( (id - cols * kernel) > 0 ) {
      tmp_red += R[id - cols * kernel];
      tmp_green += G[id - cols * kernel];
      tmp_blue += B[id - cols * kernel];
    }

    if ( (id + cols * kernel) < size ) {
      tmp_red += R[id + cols * kernel];
      tmp_green += G[id + cols * kernel];
      tmp_blue += B[id + cols * kernel];
    }

    if ( id % cols == 0 ) {
      tmp_red += R[id + kernel];
      tmp_green += G[id + kernel];
      tmp_blue += B[id + kernel];
    }
    else if ( id % cols == cols - 1 ) {
      tmp_red += R[id - kernel];
      tmp_green += G[id - kernel];
      tmp_blue += B[id - kernel];
    }
    else {
      tmp_red += R[id + kernel] + R[id - kernel];
      tmp_green += G[id + kernel] + G[id - kernel];
      tmp_blue += B[id + kernel] + B[id - kernel];
    }

    RED[id] = tmp_red / 4;
    GREEN[id] = tmp_green / 4;
    BLUE[id] = tmp_blue / 4;
  }
}

void zeroFill(int *V, int row, int col) {
  for (int i = 0; i < row * col; i++) {
    V[i] = 0;
  }
}

void checkError(std::string s, cudaError_t err) {
  if (err != cudaSuccess) {
    std::cout << s << " " << cudaGetErrorString(err) << std::endl;
    exit(EXIT_FAILURE);
  }
}

int main(int argc, char** argv)
{
  if (argc < 2) {
    std::cout << "Uso: " << argv[0] << " <ruta_imagen> [radius] [threads_per_block]" << std::endl;
    return -1;
  }

  char* imageName = argv[1];
  Mat image = imread(imageName, IMREAD_COLOR);
  if (image.empty()) {
    std::cout << "No image data" << std::endl;
    return -1;
  }

  Mat blur = image.clone();

  int total_size = image.rows * image.cols;
  size_t the_size = total_size * sizeof(int);

  int radius = 3;
  int NTHREADS = 192;
  int threadsPerBlock = 256;

  if (argc < 3 || argv[2] == NULL) {
    std::cout << "Radius and CUDA NUM_THREADS are null, using defaults" << std::endl;
  } else {
    radius = atoi(argv[2]);
  }

  if (argc < 4 || argv[3] == NULL) {
    std::cout << "CUDA NUM_THREADS is null, using default" << std::endl;
  } else {
    NTHREADS = atoi(argv[3]);
    threadsPerBlock = atoi(argv[3]);
  }

  int blocksPerGrid = (total_size + threadsPerBlock - 1) / threadsPerBlock;

  struct timespec start, finish;
  double elapsed;
  cudaError_t err = cudaSuccess;

  int *h_R, *h_G, *h_B, *h_RED, *h_GREEN, *h_BLUE;
  int *d_R, *d_G, *d_B, *d_RED, *d_GREEN, *d_BLUE;

  // Reserva de memoria en Host (corregida a total_size)
  h_R = new int[total_size];
  h_G = new int[total_size];
  h_B = new int[total_size];
  h_RED = new int[total_size];
  h_GREEN = new int[total_size];
  h_BLUE = new int[total_size];

  zeroFill(h_RED, image.rows, image.cols);
  zeroFill(h_GREEN, image.rows, image.cols);
  zeroFill(h_BLUE, image.rows, image.cols);

  for (int i = 0; i < image.rows; ++i) {
    for (int j = 0; j < image.cols; ++j) {
      Vec3b pixel = image.at<Vec3b>(i, j);
      h_R[i * image.cols + j] = pixel[0];
      h_G[i * image.cols + j] = pixel[1];
      h_B[i * image.cols + j] = pixel[2];
    }
  }

  // Reserva de memoria en Device (GPU)
  err = cudaMalloc((void**)&d_R, the_size);
  checkError("Error al reservar memoria para R", err);

  err = cudaMalloc((void**)&d_G, the_size);
  checkError("Error al reservar memoria para G", err);

  err = cudaMalloc((void**)&d_B, the_size);
  checkError("Error al reservar memoria para B", err);

  err = cudaMalloc((void**)&d_RED, the_size);
  checkError("Error al reservar memoria para RED", err);

  err = cudaMalloc((void**)&d_GREEN, the_size);
  checkError("Error al reservar memoria para GREEN", err);

  err = cudaMalloc((void**)&d_BLUE, the_size);
  checkError("Error al reservar memoria para BLUE", err);

  // Copia de datos de Host a Device
  err = cudaMemcpy(d_R, h_R, the_size, cudaMemcpyHostToDevice);
  checkError("Error al pasar los datos de R al device", err);

  err = cudaMemcpy(d_G, h_G, the_size, cudaMemcpyHostToDevice);
  checkError("Error al pasar los datos de G al device", err);

  err = cudaMemcpy(d_B, h_B, the_size, cudaMemcpyHostToDevice);
  checkError("Error al pasar los datos de B al device", err);

  // Inicio de medición de tiempo
  clock_gettime(CLOCK_MONOTONIC, &start);

  blurEffect<<<blocksPerGrid, threadsPerBlock>>>(d_R, d_G, d_B, d_RED, d_GREEN, d_BLUE, total_size, image.rows, image.cols, radius, NTHREADS);

  err = cudaGetLastError();
  checkError("Error al lanzar el kernel", err);

  err = cudaDeviceSynchronize();
  checkError("Error durante la ejecución en GPU", err);

  // Copia de resultados de Device a Host
  err = cudaMemcpy(h_RED, d_RED, the_size, cudaMemcpyDeviceToHost);
  checkError("Error al traer los datos de RED al host", err);

  err = cudaMemcpy(h_GREEN, d_GREEN, the_size, cudaMemcpyDeviceToHost);
  checkError("Error al traer los datos de GREEN al host", err);

  err = cudaMemcpy(h_BLUE, d_BLUE, the_size, cudaMemcpyDeviceToHost);
  checkError("Error al traer los datos de BLUE al host", err);

  // Volcar resultados a la imagen OpenCV
  for (int i = 0; i < image.rows; ++i) {
    for (int j = 0; j < image.cols; ++j) {
      blur.at<Vec3b>(i, j)[0] = h_RED[i * image.cols + j];
      blur.at<Vec3b>(i, j)[1] = h_GREEN[i * image.cols + j];
      blur.at<Vec3b>(i, j)[2] = h_BLUE[i * image.cols + j];
    }
  }

  // Fin de medición de tiempo
  clock_gettime(CLOCK_MONOTONIC, &finish);
  elapsed = (finish.tv_sec - start.tv_sec) + (finish.tv_nsec - start.tv_nsec) / 1000000000.0;
  std::cout << "Time: " << elapsed << std::endl;

  // Guardar métricas en archivo
  std::ofstream output;
  output.open("../results/maincudaResult.txt", std::ofstream::app | std::ofstream::out);
  output << imageName << ", " << radius << ", " << threadsPerBlock << ", " << elapsed << std::endl;
  output.close();

  // Guardar imagen resultante
  imwrite("../images/blurimage.jpg", blur);

  // Liberar memoria en Device
  checkError("Error al liberar d_R", cudaFree(d_R));
  checkError("Error al liberar d_G", cudaFree(d_G));
  checkError("Error al liberar d_B", cudaFree(d_B));
  checkError("Error al liberar d_RED", cudaFree(d_RED));
  checkError("Error al liberar d_GREEN", cudaFree(d_GREEN));
  checkError("Error al liberar d_BLUE", cudaFree(d_BLUE));

  checkError("Error al resetear el device", cudaDeviceReset());

  // Liberar memoria en Host (corregido a delete[])
  delete[] h_R;
  delete[] h_G;
  delete[] h_B;
  delete[] h_RED;
  delete[] h_GREEN;
  delete[] h_BLUE;

  return 0;
}
