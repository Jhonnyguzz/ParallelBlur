#include <iostream>

extern "C" double applyCudaBlur(const char* inputImagePath, const char* outputImagePath, int radius, int threadsPerBlock);

int main() {
    double time = applyCudaBlur("../../images/1080.jpg", "../../images/cpp_external_blur.jpg", 8, 256);
    if (time >= 0) {
        std::cout << "Blur aplicado en: " << time << " segundos." << std::endl;
    }
    return 0;
}

//g++ cpp_interface.cpp -o cpp_interface -L../../build -lblurcuda -Wl,-rpath,../../build
