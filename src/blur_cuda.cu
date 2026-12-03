#include <iostream>
#include <stdlib.h>
#include <time.h>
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
  for(int i = 0; i < row * col; i++) {
    V[i] = 0;
  }
}

bool checkError(std::string s, cudaError_t err) {
  if (err != cudaSuccess) {
    std::cerr << s << " " << cudaGetErrorString(err) << std::endl;
    return false;
  }
  return true;
}

extern "C" double applyCudaBlur(const char* inputImagePath, const char* outputImagePath, int radius, int threadsPerBlock)
{
  Mat image = imread(inputImagePath, IMREAD_COLOR);
  if (image.empty()) {
    std::cerr << "Error: No se pudo cargar la imagen " << inputImagePath << std::endl;
    return -1.0;
  }

  if (radius <= 0) radius = 3;
  if (threadsPerBlock <= 0) threadsPerBlock = 256;

  Mat blur = image.clone();
  int total_size = image.rows * image.cols;
  size_t the_size = total_size * sizeof(int);
  int blocksPerGrid = (total_size + threadsPerBlock - 1) / threadsPerBlock;

  struct timespec start, finish;
  double elapsed = 0.0;
  cudaError_t err = cudaSuccess;

  // Memoria en Host (corregido a total_size elementos)
  int *h_R = new int[total_size];
  int *h_G = new int[total_size];
  int *h_B = new int[total_size];
  int *h_RED = new int[total_size];
  int *h_GREEN = new int[total_size];
  int *h_BLUE = new int[total_size];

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

  // Memoria en Device (GPU)
  int *d_R, *d_G, *d_B, *d_RED, *d_GREEN, *d_BLUE;
  cudaMalloc((void**)&d_R, the_size);
  cudaMalloc((void**)&d_G, the_size);
  cudaMalloc((void**)&d_B, the_size);
  cudaMalloc((void**)&d_RED, the_size);
  cudaMalloc((void**)&d_GREEN, the_size);
  cudaMalloc((void**)&d_BLUE, the_size);

  cudaMemcpy(d_R, h_R, the_size, cudaMemcpyHostToDevice);
  cudaMemcpy(d_G, h_G, the_size, cudaMemcpyHostToDevice);
  cudaMemcpy(d_B, h_B, the_size, cudaMemcpyHostToDevice);

  clock_gettime(CLOCK_MONOTONIC, &start);

  blurEffect<<<blocksPerGrid, threadsPerBlock>>>(d_R, d_G, d_B, d_RED, d_GREEN, d_BLUE, total_size, image.rows, image.cols, radius, threadsPerBlock);

  err = cudaGetLastError();
  if (!checkError("Error al ejecutar el kernel:", err)) return -1.0;

  cudaMemcpy(h_RED, d_RED, the_size, cudaMemcpyDeviceToHost);
  cudaMemcpy(h_GREEN, d_GREEN, the_size, cudaMemcpyDeviceToHost);
  cudaMemcpy(h_BLUE, d_BLUE, the_size, cudaMemcpyDeviceToHost);

  for (int i = 0; i < image.rows; ++i) {
    for (int j = 0; j < image.cols; ++j) {
      blur.at<Vec3b>(i, j)[0] = h_RED[i * image.cols + j];
      blur.at<Vec3b>(i, j)[1] = h_GREEN[i * image.cols + j];
      blur.at<Vec3b>(i, j)[2] = h_BLUE[i * image.cols + j];
    }
  }

  clock_gettime(CLOCK_MONOTONIC, &finish);
  elapsed = (finish.tv_sec - start.tv_sec) + (finish.tv_nsec - start.tv_nsec) / 1000000000.0;

  // Guardar la imagen procesada
  imwrite(outputImagePath, blur);

  // Liberar memoria en GPU y Host
  cudaFree(d_R);
  cudaFree(d_G);
  cudaFree(d_B);
  cudaFree(d_RED);
  cudaFree(d_GREEN);
  cudaFree(d_BLUE);

  delete[] h_R;
  delete[] h_G;
  delete[] h_B;
  delete[] h_RED;
  delete[] h_GREEN;
  delete[] h_BLUE;

  return elapsed;
}
