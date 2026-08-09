-- ============================================================
-- 02_types_and_oop.sql
-- Custom types, domains and "object oriented" modeling in
-- PostgreSQL: composite types, ENUMs, domains and table
-- inheritance (the closest thing Postgres has to classes).
-- ============================================================

SET search_path TO shop, public;

-- ---------- ENUM type ----------
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'order_status') THEN
        CREATE TYPE order_status AS ENUM ('pending', 'paid', 'shipped', 'cancelled');
    END IF;
END $$;

-- ---------- Domain (reusable, validated scalar type) ----------
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'email_address') THEN
        CREATE DOMAIN email_address AS TEXT
            CHECK (VALUE ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');
    END IF;
END $$;

-- ---------- Composite type ("value object") ----------
-- Used as a return type for functions, similar to a lightweight DTO/class.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'money_summary') THEN
        CREATE TYPE money_summary AS (
            subtotal   NUMERIC(12, 2),
            tax        NUMERIC(12, 2),
            total      NUMERIC(12, 2)
        );
    END IF;
END $$;

-- ------------------------------------------------------------
-- Table inheritance: PostgreSQL's closest analogue to OOP
-- classes/subclasses. A "base class" table with shared columns,
-- and "subclass" tables that inherit and add specialized columns.
-- Child rows are automatically included in queries on the parent
-- (unless ONLY is used), similar to polymorphism.
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS people (
    person_id     UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name     TEXT NOT NULL,
    email         email_address NOT NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- "Employee" IS-A "Person" (inherits person_id, full_name, email, created_at)
-- NOTE: INHERITS only carries over columns/CHECKs, not the parent's PRIMARY
-- KEY/UNIQUE constraints, so each child re-declares its own primary key.
CREATE TABLE IF NOT EXISTS employees (
    job_title     TEXT NOT NULL,
    salary        NUMERIC(10, 2) NOT NULL CHECK (salary >= 0),
    hired_at      DATE NOT NULL DEFAULT CURRENT_DATE,
    PRIMARY KEY (person_id)
) INHERITS (people);

-- "Manager" IS-A "Employee" IS-A "Person" (multi-level inheritance)
CREATE TABLE IF NOT EXISTS managers (
    department    TEXT NOT NULL,
    bonus         NUMERIC(10, 2) NOT NULL DEFAULT 0,
    PRIMARY KEY (person_id)
) INHERITS (employees);

-- Querying `people` returns rows from employees/managers too:
--   SELECT * FROM people;            -- all people (base + subclasses)
--   SELECT * FROM ONLY people;       -- only rows inserted directly into people
