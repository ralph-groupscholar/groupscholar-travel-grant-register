#lang racket

(provide schema-name
         status-values
         parse-database-url
         load-db-config)

(define schema-name "groupscholar_travel_grant_register")

(define status-values
  '("requested" "under_review" "approved" "scheduled" "disbursed" "closed"))

(define (parse-database-url db-url)
  (define rx #px"^postgres(?:ql)?://([^:/?#]+)(?::([^@/?#]*))?@([^:/?#]+)(?::([0-9]+))?/([^?#]+)")
  (define match (regexp-match rx db-url))
  (unless match
    (error 'parse-database-url "Invalid DATABASE_URL format."))
  (define user (list-ref match 1))
  (define password (list-ref match 2))
  (define host (list-ref match 3))
  (define port-str (list-ref match 4))
  (define dbname (list-ref match 5))
  (define port (if port-str (string->number port-str) 5432))
  (values user password host port dbname))

(define (env name)
  (define val (getenv name))
  (if (and val (not (string=? val ""))) val #f))

(define (load-db-config)
  (define db-url (env "DATABASE_URL"))
  (cond
    [db-url
     (define-values (user password host port dbname)
       (parse-database-url db-url))
     (values user password host port dbname)]
    [else
     (define p (env "PGPORT"))
     (values (env "PGUSER")
             (env "PGPASSWORD")
             (env "PGHOST")
             (if p (string->number p) 5432)
             (env "PGDATABASE"))]))
