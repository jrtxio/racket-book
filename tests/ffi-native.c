/* SPDX-License-Identifier: MIT */
#include <stdint.h>
#include <stddef.h>

int32_t book_add(int32_t a, int32_t b) { return a + b; }
int32_t book_twice(int32_t (*f)(int32_t), int32_t x) {
    return f(x) + f(x);
}

/* No write when capacity is insufficient; no pointer escapes. */
size_t book_write_bytes(uint8_t *out, size_t capacity) {
    if (!out || capacity < 3) return 0;
    out[0] = 0;
    out[1] = 42;
    out[2] = 255;
    return 3;
}
