# Group Scholar Travel Grant Register

A Racket CLI for tracking travel grant requests, approvals, and disbursement readiness for Group Scholar programs. The tool logs grant records to PostgreSQL, summarizes pipeline status, and keeps lightweight action logs for follow-ups.

## Features
- Create and list travel grant records
- Status pipeline summary with totals and dollar amounts
- Action log entries for approvals, follow-ups, and disbursement steps
- PostgreSQL-backed persistence with schema isolation
- Seed command for production starter data

## Tech
- Racket (CLI)
- PostgreSQL (production data store)

## Setup
1. Install Racket.
2. Export database environment variables (do not commit credentials):
   - `DATABASE_URL` **or** `PGHOST`, `PGPORT`, `PGUSER`, `PGPASSWORD`, `PGDATABASE`
3. Run schema creation:
   ```
   racket main.rkt init
   ```
4. Load sample data:
   ```
   racket main.rkt seed
   ```

## Usage
```
# Add a grant
racket main.rkt add --name "Jordan Miles" --program "Global Scholars" --destination "Mexico City" --amount 850 --status requested --depart 2026-05-12 --return 2026-05-19 --notes "Conference travel"

# List grants
racket main.rkt list

# Summary by status
racket main.rkt summary

# Add an action log entry
racket main.rkt log --grant-id 1 --action "approved" --notes "Approved by finance"
```

## Status values
`requested`, `under_review`, `approved`, `scheduled`, `disbursed`, `closed`

## Tests
```
racket -l rackunit -t tests/config-test.rkt
```

## Notes
- Production data is stored under the schema `groupscholar_travel_grant_register`.
- Use `racket main.rkt init` and `racket main.rkt seed` to prepare the production database.
