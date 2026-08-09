import os
from contextlib import contextmanager

import psycopg2
import psycopg2.extras

DB_CONFIG = {
    "host": os.environ.get("DB_HOST", "db"),
    "port": os.environ.get("DB_PORT", "5432"),
    "dbname": os.environ.get("DB_NAME", "app_db"),
    "user": os.environ.get("DB_USER", "app_user"),
    "password": os.environ.get("DB_PASSWORD", "app_password"),
}


@contextmanager
def get_connection():
    conn = psycopg2.connect(**DB_CONFIG)
    # Autocommit so CALLed procedures can manage their own transactions
    # (PL/pgSQL procedures may issue COMMIT/ROLLBACK, which Postgres only
    # allows when there isn't already a client-started transaction wrapping
    # the CALL).
    conn.autocommit = True
    try:
        yield conn
    finally:
        conn.close()


@contextmanager
def get_cursor():
    with get_connection() as conn:
        cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
        try:
            yield cur
        finally:
            cur.close()
