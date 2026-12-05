#lang racket/base
;; SPDX-License-Identifier: MIT
(require rackunit db json racket/file racket/runtime-path racket/system
         "core.rkt" "store.rkt")

(define a (task 1 "Read" #f))
(define b (task 2 "Read" #f))
(check-equal? (add-task (list a) " Read ") (list a b))
(check-equal? (add-task '() " Read ") (list a))
(check-equal? (set-task-done (list a b) 1 #t)
              (list (task 1 "Read" #t) b))
(check-false (task-done? a))
(check-equal? (pending-tasks (list (task 1 "Read" #t) b)) (list b))
(check-false (valid-tasks? (list a a)))
(check-exn exn:fail:contract? (lambda () (add-task '() "  ")))
(check-exn exn:fail:contract? (lambda () (add-task '() (make-string 101 #\a))))
(check-exn exn:fail:contract? (lambda () (task 0 "Read" #f)))
(check-exn exn:fail? (lambda () (set-task-done (list a) 99 #t)))
(define mutable-title (string-copy "Read"))
(define fixed-title (task 1 mutable-title #f))
(string-set! mutable-title 0 #\B)
(check-equal? (task-title fixed-title) "Read")

(define-runtime-path cli "cli.rkt")
(define racket-exe (find-executable-path "racket"))
(unless racket-exe (error 'taskbook-test "racket not found on PATH"))

;; Real subprocesses exercise the executable entry point and exit status.
(define (invoke path . args)
  (define out (open-output-string))
  (define err (open-output-string))
  (define status
    (parameterize ([current-input-port (open-input-string "")]
                   [current-output-port out]
                   [current-error-port err])
      (apply system*/exit-code racket-exe cli (path->string path) args)))
  (list status (get-output-string out) (get-output-string err)))

(define (expect path args stdout)
  (check-equal? (apply invoke path args) (list 0 stdout "")))

(define dir (make-temporary-file "taskbook-~a" 'directory))
(dynamic-wind
  void
  (lambda ()
    (define path (build-path dir "tasks.sqlite"))
    (check-equal? (car (invoke path "list")) 1)
    (check-false (file-exists? path))
    (expect path '("init") "initialized\n")
    (expect path '("list") "")
    (expect path '("add" " Read ") "added 1\n")
    (expect path '("add" "Read") "added 2\n")
    (expect path '("done" "1") "done 1\n")
    (expect path '("list") "1 [x] Read\n2 [ ] Read\n")
    (expect path '("reopen" "1") "reopen 1\n")
    (check-equal? (car (invoke path "add" " ")) 1)
    (check-equal? (car (invoke path "done" "99")) 1)
    (check-equal? (car (invoke path "done" "1/1")) 1)
    (check-equal? (car (invoke path "init")) 1)
    (check-equal? (car (invoke path "unknown")) 2)
    (expect path '("list") "1 [ ] Read\n2 [ ] Read\n")
    (define exported (invoke path "export"))
    (check-equal? (car exported) 0)
    (check-equal? (caddr exported) "")
    (check-equal? (string->jsexpr (cadr exported))
                  (hasheq 'version 1
                          'tasks (list (hasheq 'id 1 'title "Read" 'done #f)
                                       (hasheq 'id 2 'title "Read" 'done #f))))
    ;; Failure after DELETE and partial INSERT must roll back everything.
    (call-with-store path
      (lambda (conn)
        (query-exec conn
          "CREATE TRIGGER fail_insert BEFORE INSERT ON tasks WHEN NEW.id = 2 BEGIN SELECT RAISE(ABORT, 'injected failure'); END")
        (check-exn exn:fail:sql?
                   (lambda ()
                     (store-change! conn
                       (lambda (tasks) (set-task-done tasks 1 #t)))))
        (check-equal? (load-tasks conn) (list a b))
        (query-exec conn "DROP TRIGGER fail_insert")))
    (expect path '("list") "1 [ ] Read\n2 [ ] Read\n")
    (define wrong (build-path dir "wrong.sqlite"))
    (call-with-output-file* wrong (lambda (out) (display "not a database" out)))
    (check-equal? (car (invoke wrong "list")) 1)
    (check-equal? (file->string wrong) "not a database"))
  (lambda () (delete-directory/files dir)))
