#lang racket/base
;; SPDX-License-Identifier: MIT
(require rackunit racket/port crc)

;; CRC-8/SMBUS: width=8, poly=0x07, init=0, no reflection, xorout=0.
;; The high bit is tested before shifting; the mask keeps eight bits.
(define (crc8-reference data)
  (for/fold ([reg 0]) ([byte (in-bytes data)])
    (for/fold ([r (bitwise-xor reg byte)]) ([i (in-range 8)])
      (bitwise-and #xff
        (bitwise-xor (arithmetic-shift r 1)
                     (if (bitwise-bit-set? r 7) #x07 0))))))

(define params (make-crc-params 'crc-8/smbus 8 #x07 0 #f #f 0 #xf4))
(check-equal? (crc8-reference #"123456789") #xf4)
(check-equal? (crc-compute params #"123456789") #xf4)
(for ([payload (in-list (list #"" #"a" #"123456789" (bytes 0 255 128 1)
                             (list->bytes (build-list 256 values))))])
  (check-equal? (crc-compute params payload) (crc8-reference payload))
  (check-equal? (crc-compute/bitwise params payload) (crc8-reference payload)))

(define payload #"123456789")
(check-equal? (crc-compute crc-32 payload) #xcbf43926)
(for ([split (in-range (add1 (bytes-length payload)))])
  (define reg (crc-extend crc-32 (crc-begin crc-32) (subbytes payload 0 split)))
  (check-equal? (crc-result crc-32
                           (crc-extend crc-32 reg (subbytes payload split)))
                #xcbf43926))
(check-equal? (call-with-input-bytes payload
                (lambda (in) (crc-input-port crc-32 in)))
              #xcbf43926)
(check-not-equal? (crc-compute params #"123456788")
                  (crc-compute params payload))
