#lang racket/base
;; SPDX-License-Identifier: MIT
(require json racket/list racket/match racket/port net/url
         web-server/http web-server/servlet-env
         "core.rkt" "store.rkt")
(provide make-task-handler)

;; A loopback-only teaching API. Keep HTTP concerns outside the domain.
(struct exn:fail:request exn:fail (status reason) #:transparent)
(define (reject status reason)
  (raise (exn:fail:request reason (current-continuation-marks) status reason)))

(define (reply code data [extra '()])
  (response/output
   #:code code
   #:mime-type #"application/json; charset=utf-8"
   #:headers (cons (header #"Cache-Control" #"no-store") extra)
   (lambda (out) (write-json data out))))

(define (error-reply code reason [extra '()])
  (reply code (hasheq 'error reason) extra))

(define (get-header req name)
  (for/first ([h (in-list (request-headers/raw req))]
              #:when (string-ci=? name
                       (bytes->string/latin-1 (header-field h))))
    (header-value h)))

(define (snapshot tasks)
  (hasheq 'version 1
          'tasks (for/list ([t (in-list tasks)])
                   (hasheq 'id (task-id t)
                           'title (task-title t)
                           'done (task-done? t)))))

(define (json-body req)
  (unless (equal? (get-header req "Content-Type") #"application/json")
    (reject 415 "expected application/json"))
  (define raw (request-post-data/raw req))
  (unless (bytes? raw) (reject 400 "missing JSON body"))
  ;; Limit parsing work; the server has already received the request body.
  (when (> (bytes-length raw) 4096) (reject 413 "body too large"))
  (define value
    (with-handlers ([exn:fail:read? (lambda (_) (reject 400 "invalid JSON"))])
      (call-with-input-bytes
       raw
       (lambda (in)
         (define v (read-json in))
         (unless (eof-object? (read-json in))
           (reject 400 "unexpected trailing JSON"))
         v))))
  (unless (hash? value) (reject 400 "expected JSON object"))
  value)

;; Only domain failures are translated to bad requests. Storage failures
;; reach the outer handler and are not disguised as invalid user input.
(define (domain-change work)
  (with-handlers ([exn:fail:contract?
                   (lambda (_) (reject 400 "invalid task data"))])
    (work)))

(define (make-task-handler path token)
  (unless (and (string? token) (positive? (string-length token)))
    (raise-argument-error 'make-task-handler "nonempty string token" token))
  (define authorization (string->bytes/utf-8 (string-append "Bearer " token)))
  ;; Serialize requests within this handler. External CLI writers are not
  ;; covered by this lock; do not use two writers in this teaching example.
  (define lock (make-semaphore 1))
  (lambda (req)
    (with-handlers ([exn:fail:request?
                     (lambda (e)
                       (error-reply (exn:fail:request-status e)
                                    (exn:fail:request-reason e)))]
                    [exn:fail?
                     (lambda (_)
                       (error-reply 500 "storage or server failure"))])
      (cond
        [(not (equal? (get-header req "Authorization") authorization))
         (error-reply 401 "authorization required"
                      (list (header #"WWW-Authenticate" #"Bearer")))]
        [else
         (define segments (map path/param-path (url-path (request-uri req))))
         (define method (request-method req))
         (define (read-snapshot)
           (call-with-semaphore lock
             (lambda ()
               (call-with-store path
                 (lambda (conn) (snapshot (load-tasks conn)))))))
         (define (change-snapshot change)
           (call-with-semaphore lock
             (lambda ()
               (call-with-store path
                 (lambda (conn) (snapshot (store-change! conn change)))))))
         (match segments
           [(list "tasks")
            (cond
              [(bytes=? method #"GET") (reply 200 (read-snapshot))]
              [(bytes=? method #"POST")
               (define data (json-body req))
               (unless (and (= (hash-count data) 1)
                            (hash-has-key? data 'title))
                 (reject 400 "expected title"))
               (reply 201
                 (change-snapshot
                  (lambda (tasks)
                    (domain-change
                     (lambda () (add-task tasks (hash-ref data 'title)))))))]
              [else (error-reply 405 "method not allowed"
                                 (list (header #"Allow" #"GET, POST")))])]
           [(list "tasks" raw-id "completion")
            (cond
              [(not (bytes=? method #"POST"))
               (error-reply 405 "method not allowed"
                            (list (header #"Allow" #"POST")))]
              [else
               (unless (regexp-match? #px"^[1-9][0-9]{0,18}$" raw-id)
                 (reject 400 "invalid task id"))
               (define id (string->number raw-id))
               (unless (<= id (sub1 (expt 2 63)))
                 (reject 400 "invalid task id"))
               (define data (json-body req))
               (unless (and (= (hash-count data) 1)
                            (hash-has-key? data 'done)
                            (boolean? (hash-ref data 'done)))
                 (reject 400 "expected boolean done"))
               (reply 200
                 (change-snapshot
                  (lambda (tasks)
                    (unless (ormap (lambda (t) (= (task-id t) id)) tasks)
                      (reject 404 "task not found"))
                    (domain-change
                     (lambda ()
                       (set-task-done tasks id (hash-ref data 'done)))))))])]
           [_ (error-reply 404 "route not found")])]))))

(module+ main
  (match (vector->list (current-command-line-arguments))
    [(list path)
     (define token (getenv "TASKBOOK_TOKEN"))
     (unless (and token (positive? (string-length token)))
       (raise-user-error 'taskbook "set TASKBOOK_TOKEN before starting"))
     ;; Fail early rather than launch with an uninitialized database.
     (call-with-store path load-tasks)
     (serve/servlet (make-task-handler path token)
                    #:listen-ip "127.0.0.1"
                    #:port 8766
                    #:launch-browser? #f
                    #:servlet-path "/"
                    #:servlet-regexp #rx"")]
    [_ (raise-user-error 'taskbook "Usage: racket api.rkt DATABASE")]))
