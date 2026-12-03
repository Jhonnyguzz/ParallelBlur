# Authors:

- Jhonatan Javier Guzman - jhjguzmanri
- Jonathan Martinez Chingate - jomartinezch

# Set Up

## CUDA

	sudo apt update
	sudo apt install nvidia-cuda-toolkit
	sudo apt install libopencv-dev
	sudo apt install pkg-config

# How to compile: Just GNU/Linux or WSL2

**WARNING:** It is possible opencv and C++ Libraries in your machine are in different path to -I/usr/local/include	and -I/usr/local/include/opencv

### How to compile secuencial
	g++ -I/usr/local/include main.cpp -o main -I/usr/local/include/opencv -L/usr/local/lib -lopencv_calib3d -lopencv_contrib -lopencv_core -lopencv_features2d -lopencv_flann -lopencv_gpu -lopencv_highgui -lopencv_imgproc -lopencv_legacy -lopencv_ml -lopencv_nonfree -lopencv_objdetect -lopencv_ocl -lopencv_photo -lopencv_stitching -lopencv_superres -lopencv_ts -lopencv_video -lopencv_videostab -lrt -lpthread -lm -ldl

### How to compile parallel posix
	g++ -I/usr/local/include mainposix.cpp -o mainposix -I/usr/local/include/opencv -L/usr/local/lib -lopencv_calib3d -lopencv_contrib -lopencv_core -lopencv_features2d -lopencv_flann -lopencv_gpu -lopencv_highgui -lopencv_imgproc -lopencv_legacy -lopencv_ml -lopencv_nonfree -lopencv_objdetect -lopencv_ocl -lopencv_photo -lopencv_stitching -lopencv_superres -lopencv_ts -lopencv_video -lopencv_videostab -lrt -lpthread -lm -ldl

### How to compile parallel OpenMP
	g++ -I/usr/local/include -fopenmp mainopenmp.cpp -o mainopenmp -I/usr/local/include/opencv -L/usr/local/lib -lopencv_calib3d -lopencv_contrib -lopencv_core -lopencv_features2d -lopencv_flann -lopencv_gpu -lopencv_highgui -lopencv_imgproc -lopencv_legacy -lopencv_ml -lopencv_nonfree -lopencv_objdetect -lopencv_ocl -lopencv_photo -lopencv_stitching -lopencv_superres -lopencv_ts -lopencv_video -lopencv_videostab -lrt -lpthread -lm -ldl

### How to compile CUDA

Compile first

	nvcc -c maincuda.cu -o maincuda.o -diag-suppress 611 `pkg-config --cflags opencv4`

Linking libraries to the final bin

	g++ maincuda.o -o maincuda `pkg-config --libs opencv4` -L/usr/local/cuda/lib64 -lcudart

Check the process in GPU

	watch -n 0.5 nvidia-smi

### CUDA Lib

Create object

	nvcc -c blur_cuda.cu -o blur_cuda.o -Xcompiler -fPIC -diag-suppress 611 `pkg-config --cflags opencv4`

Package object as shared library

	g++ -shared blur_cuda.o -o libblurcuda.so `pkg-config --libs opencv4` -L/usr/local/cuda/lib64 -lcudart

**WARNING:** Do not use -lopencv_nonfree in lab

## Short way

	g++ main.cpp -o main `pkg-config --cflags --libs opencv4` -lpthread -lm

	g++ mainposix.cpp -o mainposix `pkg-config --cflags --libs opencv4` -lpthread -lm

	g++ -fopenmp mainopenmp.cpp -o mainopenmp `pkg-config --cflags --libs opencv4` -lpthread -lm

	nvcc -c maincuda.cu -o maincuda.o -diag-suppress 611 `pkg-config --cflags opencv4`
	g++ maincuda.o -o maincuda `pkg-config --libs opencv4` -L/usr/local/cuda/lib64 -lcudart
	

## How to execute secuencial

Normal

	./main ../images/720.jpg 

With kernel parameter: By default kernel is 3, this value can be between 2 and 16

	./main ../images/720.jpg 5

## How to execute parallel posix	

Normal: By default kernel is 3 and threads 4

	./mainposix ../images/720.jpg

With kernel parameter: By default kernel is 3, this value can be between 2 and 16

	./mainposix ../images/720.jpg 5

With kernel parameter and threads: By default threads is 4, this value can be 2,4,8 or 16

	./mainposix ../images/720.jpg 5 8

**WARNING:** If you want to specific number of threads, You must specific kernel size even if this value is default (3)

## How to execute parallel OpenMP

Normal: By default kernel is 3 and threads 4

	./mainopenmp ../images/720.jpg

With kernel parameter: By default kernel is 3, this value can be between 2 and 16

	./mainopenmp ../images/720.jpg 5

With kernel parameter and threads: By default threads is 4, this value can be 2,4,8 or 16

	./mainopenmp ../images/720.jpg 5 8

**WARNING:** If you want to specific number of threads, You must specific kernel size even if this value is default (3)

## Script

In order to use script for execute you should change permissons

	chmod +x ./script_ejecutar_todo.sh
	chmod +x ./just_cuda.sh

Be sure the three cpp files are in the same folder with ./script_ejecutar_todo.sh

## Interfaces

There are interfaces for Python, C++ and Java, check each code to understand how it works and how to run =)

## Issues

**WARNING:** Issue 1 is really common, please read the blog for fix

1. Shared library can't be shared: OpenCV runtime error: "libopencv_core.so.3.2: cannot open shared object file: No such file or directory"
	https://github.com/GaoHongchen/DIPDemoQt5/issues/1

2. Using Opencv libraries
	https://www.learnopencv.com/how-to-compile-opencv-sample-code/ 

3. Opencv doesn't work with C, only C++
	https://bugzilla.redhat.com/show_bug.cgi?id=991552
