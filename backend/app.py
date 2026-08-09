import json

import psycopg2
from flask import Flask, jsonify, request

from db import get_cursor

app = Flask(__name__)


@app.errorhandler(psycopg2.Error)
def handle_db_error(err):
    # Surfaces RAISE EXCEPTION messages from functions/procedures
    # (e.g. insufficient stock, order not found) as clean JSON errors
    # instead of a raw HTML traceback.
    return jsonify({"error": str(err).strip()}), 400


@app.get("/health")
def health():
    with get_cursor() as cur:
        cur.execute("SELECT 1 AS ok")
        cur.fetchone()
    return jsonify({"status": "healthy"})


@app.get("/customers")
def list_customers():
    with get_cursor() as cur:
        cur.execute("SELECT customer_id, full_name, email, created_at FROM shop.customers ORDER BY created_at")
        return jsonify(cur.fetchall())


@app.get("/products")
def list_products():
    with get_cursor() as cur:
        cur.execute("SELECT product_id, sku, name, unit_price, stock_quantity FROM shop.products ORDER BY sku")
        return jsonify(cur.fetchall())


@app.get("/customers/<customer_id>/orders")
def orders_for_customer(customer_id):
    # calls the SQL table function orders_for_customer()
    with get_cursor() as cur:
        cur.execute("SELECT * FROM shop.orders_for_customer(%s)", (customer_id,))
        return jsonify(cur.fetchall())


@app.get("/orders/<order_id>/summary")
def order_summary(order_id):
    # calls the SQL function returning the money_summary composite type
    with get_cursor() as cur:
        cur.execute("SELECT * FROM shop.calculate_order_summary(%s)", (order_id,))
        return jsonify(cur.fetchone())


@app.post("/orders")
def create_order():
    """
    Body: {"customer_id": "...", "items": [{"product_id": "...", "quantity": 2}]}
    Calls the create_order stored procedure.
    """
    payload = request.get_json(force=True)
    customer_id = payload["customer_id"]
    items = payload["items"]

    with get_cursor() as cur:
        cur.execute(
            "CALL shop.create_order(%s, %s::jsonb, NULL)",
            (customer_id, json.dumps(items)),
        )
        result = cur.fetchone()
        order_id = result["p_order_id"] if result else None

    return jsonify({"order_id": order_id}), 201


@app.post("/orders/<order_id>/pay")
def pay_order(order_id):
    with get_cursor() as cur:
        cur.execute("CALL shop.mark_order_paid(%s)", (order_id,))
    return jsonify({"order_id": order_id, "status": "paid"})


@app.post("/orders/<order_id>/cancel")
def cancel_order(order_id):
    with get_cursor() as cur:
        cur.execute("CALL shop.cancel_order(%s)", (order_id,))
    return jsonify({"order_id": order_id, "status": "cancelled"})


@app.get("/people")
def list_people():
    # demonstrates PostgreSQL table inheritance: this returns rows
    # inserted into people AND its subclasses (employees, managers)
    with get_cursor() as cur:
        cur.execute("SELECT person_id, full_name, email FROM shop.people ORDER BY full_name")
        return jsonify(cur.fetchall())


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000, debug=True)
