#lang racket/base
;; SPDX-License-Identifier: MIT
(require rackunit keel)

;; Values are independent of any HTTP, RPC or GUI transport.
(define payload (hash "id" 1 "title" "Read" "done" #f))
(define wire (encode-app-value payload))
(check-equal? (decode-app-value wire) payload)
(check-equal? wire
              (encode-app-value (hash "done" #f "title" "Read" "id" 1)))
(check-equal? (encode-app-value 42) (bytes #x03 42 0 0 0 0 0 0 0))
(check-false (app-value? (hash 'id 1)))
(check-false (app-value? +nan.0))
(check-false (app-value? (expt 2 63)))
(check-exn exn:fail? (lambda () (decode-app-value (bytes-append wire #"x"))))
(check-exn exn:fail? (lambda () (decode-app-value (bytes #xff))))

(define failure (make-app-error "invalid-args" "Expected a title"
                                (hash "field" "title")))
(define recovered (decode-app-value (encode-app-value failure)))
(check-equal? (app-error-code recovered) "invalid-args")
(check-equal? (app-error-message recovered) "Expected a title")
(check-equal? (app-error-data recovered) (hash "field" "title"))

;; The schema describes the boundary, not the implementation of the command.
(define fields (list (schema-field 'id Int64)
                     (schema-field 'title String)
                     (schema-field 'done Bool)))
(define (make-contract revision fields)
  (make-app-schema
   "org.example.taskbook" revision
   #:records (list (schema-record 'Task fields))
   #:commands (list (schema-command 'create-task
                                    (list (schema-parameter 'title String))
                                    (reference-type 'Task)
                                    '("invalid-args"))
                    (schema-command 'list-tasks '()
                                    (list-type (reference-type 'Task)) '()))))

(define v1 (make-contract 1 fields))
(define v2 (make-contract 2 (append fields
                                   (list (schema-field 'note (optional-type String))))))
(define breaking
  (make-contract 2 (append fields (list (schema-field 'priority Int64)))))
(check-equal? (decode-app-value (encode-app-schema v1))
              (app-schema->app-value v1))
(check-true (schema-compatible? v1 v2))
(check-false (schema-compatible? v1 breaking))
(check-equal? (map schema-change-path (app-schema-changes v1 breaking))
              '("records.Task.fields.priority"))
(check-equal? (map schema-change-severity (app-schema-changes v1 breaking))
              '(breaking))
;; Compatibility is directional: removing a field is breaking.
(check-false (schema-compatible? v2 v1))
