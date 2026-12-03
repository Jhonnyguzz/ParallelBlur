#!/bin/bash

g++ ../src/main.cpp -o ../build/main `pkg-config --cflags --libs opencv4` -lpthread -lm
g++ ../src/mainposix.cpp -o ../build/mainposix `pkg-config --cflags --libs opencv4` -lpthread -lm
g++ -fopenmp ../src/mainopenmp.cpp -o ../build/mainopenmp `pkg-config --cflags --libs opencv4` -lpthread -lm
nvcc -c ../src/maincuda.cu -o ../build/maincuda.o -diag-suppress 611 `pkg-config --cflags opencv4`
g++ ../build/maincuda.o -o ../build/maincuda `pkg-config --libs opencv4` -L/usr/local/cuda/lib64 -lcudart

#SECUENCIAL

echo "Executing secuencial version 720p image"
for(( radius=2 ; radius<=16 ; radius+=1 ))
do
    ../build/main ../images/720.jpg $radius
done

echo "Executing secuencial version 1080p image"
for(( radius=2 ; radius<=16 ; radius+=1 ))
do
    ../build/main ../images/1080.jpg $radius
done

echo "Executing secuencial version 4K image"
for(( radius=2 ; radius<=16 ; radius+=1 ))
do
    ../build/main ../images/4k.jpg $radius
done

#POSIX

echo "Executing parallel PTHREADS version 720p image"
for n_thread in 2 4 8 16
do
    for(( radius=2 ; radius<=16 ; radius+=1 ))
    do
        ../build/mainposix ../images/720.jpg $radius $n_thread
    done
done

echo "Executing parallel PTHREADS version 1080p image"
for n_thread in 2 4 8 16
do
    for(( radius=2 ; radius<=16 ; radius+=1 ))
    do
        ../build/mainposix ../images/1080.jpg $radius $n_thread
    done
done

echo "Executing parallel PTHREADS version 4K image"
for n_thread in 2 4 8 16
do
    for(( radius=2 ; radius<=16 ; radius+=1 ))
    do
        ../build/mainposix ../images/4k.jpg $radius $n_thread
    done
done

#OPENMP

echo "Executing parallel OPENMP version 720p image"
for n_thread in 2 4 8 16
do
    for(( radius=2 ; radius<=16 ; radius+=1 ))
    do
        ../build/mainopenmp ../images/720.jpg $radius $n_thread
    done
done

echo "Executing parallel OPENMP version 1080p image"
for n_thread in 2 4 8 16
do
    for(( radius=2 ; radius<=16 ; radius+=1 ))
    do
        ../build/mainopenmp ../images/1080.jpg $radius $n_thread
    done
done

echo "Executing parallel OPENMP version 4K image"
for n_thread in 2 4 8 16
do
    for(( radius=2 ; radius<=16 ; radius+=1 ))
    do
        ../build/mainopenmp ../images/4k.jpg $radius $n_thread
    done
done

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
