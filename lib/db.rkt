#lang racket

(require db
         racket/format
         "config.rkt")

(provide connect-db
         ensure-schema
         with-connection
         insert-grant
         list-grants
         summarize-grants
         insert-log
         seed-data)

(define (connect-db)
  (define-values (user password host port dbname) (load-db-config))
  (when (or (not user) (not password) (not host) (not dbname))
    (error 'connect-db "Missing database configuration. Set DATABASE_URL or PG* env vars."))
  (define conn
    (postgresql-connect
     #:user user
     #:password password
     #:server host
     #:port port
     #:database dbname
     #:ssl 'require))
  (query-exec conn (format "SET search_path TO ~a" schema-name))
  conn)

(define (with-connection proc)
  (define conn (connect-db))
  (dynamic-wind
    void
    (lambda () (proc conn))
    (lambda () (disconnect conn))))

(define (ensure-schema conn)
  (query-exec conn (format "CREATE SCHEMA IF NOT EXISTS ~a" schema-name))
  (query-exec conn
              (string-append
               "CREATE TABLE IF NOT EXISTS grants ("
               "id SERIAL PRIMARY KEY,"
               "scholar_name TEXT NOT NULL,"
               "program TEXT NOT NULL,"
               "destination TEXT NOT NULL,"
               "amount NUMERIC(10,2) NOT NULL,"
               "status TEXT NOT NULL,"
               "departure_date DATE,"
               "return_date DATE,"
               "requested_at TIMESTAMP NOT NULL DEFAULT NOW(),"
               "notes TEXT"
               ")"))
  (query-exec conn
              (string-append
               "CREATE TABLE IF NOT EXISTS grant_logs ("
               "id SERIAL PRIMARY KEY,"
               "grant_id INT NOT NULL REFERENCES grants(id) ON DELETE CASCADE,"
               "action TEXT NOT NULL,"
               "notes TEXT,"
               "logged_at TIMESTAMP NOT NULL DEFAULT NOW()"
               ")"))
  (query-exec conn
              "CREATE INDEX IF NOT EXISTS grants_status_idx ON grants(status)")
  (query-exec conn
              "CREATE INDEX IF NOT EXISTS grant_logs_grant_idx ON grant_logs(grant_id)"))

(define (insert-grant conn name program destination amount status depart return notes)
  (define result
    (query-row conn
               (string-append
                "INSERT INTO grants (scholar_name, program, destination, amount, status, departure_date, return_date, notes) "
                "VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING id")
               name program destination amount status depart return notes))
  (vector-ref result 0))

(define (list-grants conn)
  (query-rows conn
              (string-append
               "SELECT id, scholar_name, program, destination, amount, status, "
               "departure_date, return_date, requested_at "
               "FROM grants ORDER BY requested_at DESC")))

(define (summarize-grants conn)
  (query-rows conn
              (string-append
               "SELECT status, COUNT(*) AS total, COALESCE(SUM(amount),0) AS amount_total "
               "FROM grants GROUP BY status ORDER BY status")))

(define (insert-log conn grant-id action notes)
  (query-exec conn
              "INSERT INTO grant_logs (grant_id, action, notes) VALUES ($1,$2,$3)"
              grant-id action notes))

(define (seed-data conn)
  (define sample
    (list
     (list "Avery Coleman" "STEM Summit" "Austin" 420.00 "requested" "2026-04-18" "2026-04-21" "Awaiting itinerary")
     (list "Jordan Miles" "Global Scholars" "Mexico City" 850.00 "under_review" "2026-05-12" "2026-05-19" "Conference travel")
     (list "Priya Desai" "Research Fellows" "Boston" 620.00 "approved" "2026-03-08" "2026-03-12" "Flight booked")
     (list "Luis Ortega" "Leadership Lab" "Seattle" 310.00 "scheduled" "2026-02-25" "2026-02-27" "Hotel pending")
     (list "Maya Chen" "Impact Exchange" "Chicago" 500.00 "disbursed" "2026-01-15" "2026-01-18" "Receipts collected")
     (list "Noah Johnson" "Innovation Forum" "Denver" 460.00 "closed" "2025-12-02" "2025-12-05" "Complete")))
  (for ([row sample])
    (apply insert-grant conn row))
  (void))
