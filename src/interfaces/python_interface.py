import ctypes

lib = ctypes.CDLL("../../build/libblurcuda.so")
lib.applyCudaBlur.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_int, ctypes.c_int]
lib.applyCudaBlur.restype = ctypes.c_double

tiempo = lib.applyCudaBlur(b"../../images/1080.jpg", b"../../images/python_external_blur.jpg", 8, 256)
print(f"Blur aplicado en: {tiempo} segundos")

# python3 python_interface.py