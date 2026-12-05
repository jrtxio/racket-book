#lang racket/base
;; SPDX-License-Identifier: MIT
(require racket/list racket/string)
(provide (struct-out task) valid-tasks? add-task set-task-done pending-tasks)

(define max-id (sub1 (expt 2 63)))

(define (valid-id? id)
  (and (exact-positive-integer? id) (<= id max-id)))

(define (valid-title? title)
  (and (string? title)
       (<= 1 (string-length title) 100)
       (string=? title (string-trim title))))

(struct task (id title done?) #:transparent
  #:guard
  (lambda (id title done? name)
    (unless (valid-id? id)
      (raise-argument-error name "positive SQLite integer" id))
    (unless (valid-title? title)
      (raise-argument-error name "trimmed title of 1–100 characters" title))
    (unless (boolean? done?)
      (raise-argument-error name "boolean?" done?))
    (values id (string->immutable-string title) done?)))

(define (valid-tasks? tasks)
  (and (list? tasks)
       (andmap task? tasks)
       (let ([ids (map task-id tasks)])
         (= (length ids) (length (remove-duplicates ids))))))

(define (check-tasks who tasks)
  (unless (valid-tasks? tasks)
    (raise-argument-error who "list of tasks with unique ids" tasks)))

;; No deletion in this teaching version; IDs remain stable.
(define (add-task tasks title)
  (check-tasks 'add-task tasks)
  (unless (string? title)
    (raise-argument-error 'add-task "string?" title))
  (define id (add1 (apply max 0 (map task-id tasks))))
  (append tasks (list (task id (string-trim title) #f))))

(define (set-task-done tasks id done?)
  (check-tasks 'set-task-done tasks)
  (unless (valid-id? id)
    (raise-argument-error 'set-task-done "positive SQLite integer" id))
  (unless (boolean? done?)
    (raise-argument-error 'set-task-done "boolean?" done?))
  (unless (ormap (lambda (t) (= (task-id t) id)) tasks)
    (error 'set-task-done "unknown task id: ~a" id))
  (map (lambda (t)
         (if (= (task-id t) id)
             (struct-copy task t [done? done?])
             t))
       tasks))

(define (pending-tasks tasks)
  (check-tasks 'pending-tasks tasks)
  (filter (lambda (t) (not (task-done? t))) tasks))
