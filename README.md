# PostgreSQL + Python Project Template

A minimal, self-contained template demonstrating core PostgreSQL SQL
concepts — schema design, custom types, table inheritance ("OOP" in
Postgres), functions, and stored procedures — wired up to a simple
Python (Flask) backend, all runnable with Docker Compose.

## Folder structure

```
postgres_project_template/
├── docker-compose.yml       # Orchestrates the db + backend containers
├── .env.example             # Copy to .env to override defaults
├── db/
│   └── init/                # SQL scripts, auto-run by Postgres on first boot (alphabetical order)
│       ├── 01_schema.sql          # Tables, constraints, indexes
│       ├── 02_types_and_oop.sql   # ENUM, DOMAIN, composite type, table inheritance
│       ├── 03_functions.sql       # Scalar / table / composite-returning functions, triggers
│       ├── 04_procedures.sql      # Stored procedures (CALL) with transaction control
│       └── 05_seed.sql            # Sample data
└── backend/
    ├── Dockerfile
    ├── requirements.txt
    ├── db.py                # psycopg2 connection helper
    └── app.py                # Flask API exposing the SQL functions/procedures as HTTP endpoints
```

### `db/init` — what each file teaches

| File | Concepts |
|---|---|
| `01_schema.sql` | Basic table design: primary keys (UUID), foreign keys, `CHECK` constraints, indexes |
| `02_types_and_oop.sql` | `CREATE TYPE ... AS ENUM`, `CREATE DOMAIN` (validated scalar type), `CREATE TYPE ... AS (...)` composite type ("value object"), and **table inheritance** (`INHERITS`) — Postgres's closest equivalent to OOP base/subclasses (`people` → `employees` → `managers`) |
| `03_functions.sql` | `LANGUAGE sql` scalar function, a table-returning function (`RETURNS TABLE`), a function returning a composite type, exception handling (`RAISE EXCEPTION`), and trigger functions (`BEFORE UPDATE` to auto-maintain `updated_at`) |
| `04_procedures.sql` | `CREATE PROCEDURE` + `CALL`, multi-statement transactional workflows (create an order + items, adjust stock, `COMMIT`), `INOUT` parameters |
| `05_seed.sql` | Sample rows so the API has data to query immediately |

### `backend/`

A small Flask app that talks to Postgres via `psycopg2` and calls the
SQL functions/procedures defined above instead of re-implementing
that logic in Python — business logic stays in the database layer.

| Endpoint | Description |
|---|---|
| `GET /health` | DB connectivity check |
| `GET /customers` | List customers |
| `GET /products` | List products |
| `GET /people` | List `people` (includes inherited `employees`/`managers` rows) |
| `GET /customers/<id>/orders` | Calls `orders_for_customer()` function |
| `GET /orders/<id>/summary` | Calls `calculate_order_summary()` (returns the `money_summary` composite type) |
| `POST /orders` | Calls `create_order()` procedure — body: `{"customer_id": "...", "items": [{"product_id": "...", "quantity": 2}]}` |
| `POST /orders/<id>/pay` | Calls `mark_order_paid()` procedure |
| `POST /orders/<id>/cancel` | Calls `cancel_order()` procedure (restocks items) |

## How to run with Docker

1. (Optional) copy the env file and adjust credentials/ports:

   ```bash
   cp .env.example .env
   ```

2. Build and start both containers:

   ```bash
   docker compose up --build
   ```

   This starts:
   - `db` — Postgres 16, automatically running every script in `db/init/` in
     alphabetical order the **first time** the data volume is created.
   - `backend` — Flask API on `http://localhost:8000` (waits for the DB
     healthcheck before starting).

3. Try it out:

   ```bash
   curl http://localhost:8000/health
   curl http://localhost:8000/customers
   curl http://localhost:8000/products

   curl -X POST http://localhost:8000/orders \
     -H "Content-Type: application/json" \
     -d '{"customer_id":"11111111-1111-1111-1111-111111111111","items":[{"product_id":"33333333-3333-3333-3333-333333333333","quantity":2}]}'
   ```

4. Stop everything:

   ```bash
   docker compose down
   ```

   Add `-v` to also drop the Postgres data volume and start fresh next time
   (needed if you edit files under `db/init/`, since they only run on first
   initialization):

   ```bash
   docker compose down -v
   ```

## Connecting directly to Postgres

```bash
docker exec -it pg_template_db psql -U app_user -d app_db
```

Useful things to try in `psql`:

```sql
-- table inheritance in action
SELECT * FROM shop.people;        -- includes employees & managers
SELECT * FROM ONLY shop.people;   -- only rows inserted directly into people

-- call a function
SELECT * FROM shop.calculate_order_summary('<order_id>');

-- call a procedure
CALL shop.mark_order_paid('<order_id>');
```
