#!/bin/bash

nvcc -c ../src/maincuda.cu -o ../build/maincuda.o -diag-suppress 611 `pkg-config --cflags opencv4`
g++ ../build/maincuda.o -o ../build/maincuda `pkg-config --libs opencv4` -L/usr/local/cuda/lib64 -lcudart

#CUDA

echo "Executing parallel with CUDA version 720p image"
for n_thread in 48 96 144 192 256
do
	for(( radius=2 ; radius<=16 ; radius+=1 ))
	do
		../build/maincuda ../images/720.jpg $radius $n_thread
	done
done

echo "Executing parallel with CUDA version 1080p image"
for n_thread in 48 96 144 192 256
do
	for(( radius=2 ; radius<=16 ; radius+=1 ))
	do
		../build/maincuda ../images/1080.jpg $radius $n_thread
	done
done

echo "Executing parallel with CUDA version 4K image"
for n_thread in 144 192 256
do
	for(( radius=2 ; radius<=16 ; radius+=1 ))
	do
		../build/maincuda ../images/4k.jpg $radius $n_thread
	done
done

exit 0
