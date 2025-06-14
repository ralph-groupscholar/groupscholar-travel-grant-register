#lang racket

(require rackunit
         "../lib/config.rkt")

(module+ test
  (define test-url "postgres://user:pass@db.example.com:5433/grants")
  (define-values (user password host port dbname)
    (parse-database-url test-url))
  (check-equal? user "user")
  (check-equal? password "pass")
  (check-equal? host "db.example.com")
  (check-equal? port 5433)
  (check-equal? dbname "grants")
  (check-true (member "requested" status-values))
  (check-false (member "unknown" status-values)))
