#lang racket/base
;; SPDX-License-Identifier: MIT
(require db "core.rkt")
(provide create-store! call-with-store load-tasks store-change!)

(define (with-connection path mode work)
  (define conn (sqlite3-connect #:database path #:mode mode))
  (dynamic-wind void (lambda () (work conn))
                (lambda () (disconnect conn))))

;; Reserve a new file without truncating an existing path.
;; If initialization fails, leave the new file for inspection.
(define (create-store! path)
  (call-with-output-file* path void #:exists 'error)
  (with-connection
   path 'create
   (lambda (conn)
     (call-with-transaction
      conn
      (lambda ()
        (query-exec conn
          "CREATE TABLE tasks (id INTEGER PRIMARY KEY CHECK(id > 0), title TEXT NOT NULL CHECK(length(title) BETWEEN 1 AND 100), done INTEGER NOT NULL CHECK(done IN (0,1)))")
        (query-exec conn "PRAGMA user_version = 1"))))))

(define (call-with-store path work)
  ;; Never interpret a missing/corrupt database as an empty list.
  (with-connection
   path 'read/write
   (lambda (conn)
     (unless (= (query-value conn "PRAGMA user_version") 1)
       (error 'call-with-store "unsupported database version"))
     (work conn))))

(define (load-tasks conn)
  (for/list ([row (in-list (query-rows conn
                           "SELECT id, title, done FROM tasks ORDER BY id"))])
    (define flag (vector-ref row 2))
    (unless (or (equal? flag 0) (equal? flag 1))
      (error 'load-tasks "invalid completion state"))
    (task (vector-ref row 0) (vector-ref row 1) (= flag 1))))

;; Small teaching dataset: read, transform and replace within one transaction.
;; The callback must be a pure transformation, not perform external effects.
(define (store-change! conn change)
  (call-with-transaction
   conn
   (lambda ()
     (define next (change (load-tasks conn)))
     (unless (valid-tasks? next)
       (raise-argument-error 'store-change! "valid unique task list" next))
     (query-exec conn "DELETE FROM tasks")
     (for ([t (in-list next)])
       (query-exec conn "INSERT INTO tasks (id, title, done) VALUES (?, ?, ?)"
                   (task-id t) (task-title t) (if (task-done? t) 1 0)))
     (load-tasks conn))))
