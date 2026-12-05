#lang racket/base
;; SPDX-License-Identifier: MIT
(require rackunit racket/list racket/string json validate)

;; Schema checks shape; core business invariants remain separate.
(define task-schema
  (object #:closed? #t
          #:fields
          (list (field 'id (int-schema #:min 1))
                (field 'title
                       (refine (string-schema #:min-length 1 #:max-length 100)
                               (lambda (s)
                                 (and (positive? (string-length (string-trim s)))
                                      (string=? s (string-trim s))))
                               "a nonblank trimmed title"))
                (field 'done (boolean-schema)))))
(define tasks-schema
  (object #:closed? #t
          #:fields (list (field 'version (literal 1))
                         (field 'tasks (list-of task-schema)))))

(define (decode-snapshot payload)
  (parse-safe tasks-schema payload))

(define (unique-ids? snapshot)
  (define ids (map (lambda (t) (hash-ref t 'id)) (hash-ref snapshot 'tasks)))
  (= (length ids) (length (remove-duplicates ids))))

(define good (string->jsexpr
              "{\"version\":1,\"tasks\":[{\"id\":1,\"title\":\"Read\",\"done\":false}]}"))
(define result (decode-snapshot good))
(check-true (ok? result))
(check-equal? (ok-value result) good)
(check-false (hash-ref (car (hash-ref (ok-value result) 'tasks)) 'done))
(check-true (unique-ids? (ok-value result)))

(define bad (hasheq 'version 1
                    'tasks (list (hasheq 'id 1 'title "Read" 'done #f)
                                 (hasheq 'id 0 'title " " 'done "false"))))
(define failure (decode-snapshot bad))
(check-true (err? failure))
(define paths (map validate-error-path (err-errors failure)))
(check-equal? (length paths) 3)
(for ([path (in-list '((tasks 1 id) (tasks 1 title) (tasks 1 done)))])
  (check-not-false (member path paths)))
(check-true (err? (decode-snapshot (hasheq 'version 2 'tasks '()))))
(check-true (err? (decode-snapshot (hash-set good 'unknown #t))))
(check-true (err? (decode-snapshot
                  (hasheq 'version 1 'tasks (list (hasheq 'id 1 'title "Read"))))))
(check-exn exn:fail:validate? (lambda () (parse tasks-schema bad)))

;; Both records meet the schema, but the business rule rejects duplicate IDs.
(define duplicate (hasheq 'version 1
                         'tasks (append (hash-ref good 'tasks) (hash-ref good 'tasks))))
(define repeated (decode-snapshot duplicate))
(check-true (ok? repeated))
(check-false (unique-ids? (ok-value repeated)))
