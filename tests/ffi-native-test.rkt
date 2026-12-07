#lang racket/base
;; SPDX-License-Identifier: MIT
(require ffi/unsafe rackunit)

(define library-path (getenv "BOOK_FFI_LIBRARY"))
(unless (and library-path (absolute-path? library-path))
  (error 'ffi-native-test "BOOK_FFI_LIBRARY must be an absolute shared library path"))
(define lib (ffi-lib library-path))
(define add (get-ffi-obj "book_add" lib (_fun _int32 _int32 -> _int32)))
(define twice
  (get-ffi-obj "book_twice" lib (_fun (_fun _int32 -> _int32) _int32 -> _int32)))
(define write-bytes
  (get-ffi-obj "book_write_bytes" lib (_fun _pointer _size -> _size)))

(check-equal? (add 2 3) 5)
(check-equal? (add -3 2) -1)
(check-equal? (twice (lambda (x) (* x x)) 3) 18)
(define calls 0)
(check-equal? (twice (lambda (x) (set! calls (add1 calls)) x) 4) 8)
(check-equal? calls 2)

(define ptr #f)
(dynamic-wind
 (lambda () (set! ptr (malloc 4 'raw)))
 (lambda ()
   (for ([i (in-range 4)]) (ptr-set! ptr _uint8 i 99))
   (check-equal? (write-bytes ptr 0) 0)
   (check-equal? (write-bytes ptr 2) 0)
   (check-equal? (for/list ([i (in-range 4)]) (ptr-ref ptr _uint8 i))
                 '(99 99 99 99))
   (define written (write-bytes ptr 3))
   (unless (= written 3) (error 'ffi-native-test "unexpected length"))
   (define result (list->bytes
                   (for/list ([i (in-range written)]) (ptr-ref ptr _uint8 i))))
   (check-equal? result (bytes 0 42 255))
   (check-equal? (ptr-ref ptr _uint8 3) 99))
 (lambda () (free ptr) (set! ptr #f)))
(displayln "[ffi-native] OK")
