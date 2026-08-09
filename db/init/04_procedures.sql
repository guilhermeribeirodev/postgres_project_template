-- ============================================================
-- 04_procedures.sql
-- Stored procedures (CALL): multi-statement transactional
-- workflows, unlike functions these can manage their own
-- transaction control (COMMIT/ROLLBACK) when run outside a
-- transaction block.
--
-- NOTE: Postgres does not allow a procedure to attach a `SET`
-- configuration clause (e.g. SET search_path = ...) if it also
-- issues COMMIT/ROLLBACK, so these procedures fully-qualify every
-- table/function reference with the `shop.` schema instead of
-- relying on search_path.
-- ============================================================

SET search_path TO shop, public;

-- ---------- Procedure: create an order with items in one transaction ----------
-- p_items is a JSON array: [{"product_id": "...", "quantity": 2}, ...]
CREATE OR REPLACE PROCEDURE create_order(
    p_customer_id UUID,
    p_items       JSONB,
    INOUT p_order_id UUID DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_item        JSONB;
    v_product_id  UUID;
    v_quantity    INTEGER;
    v_unit_price  NUMERIC(10, 2);
    v_total       NUMERIC(12, 2) := 0;
BEGIN
    INSERT INTO shop.orders (customer_id, status)
    VALUES (p_customer_id, 'pending')
    RETURNING order_id INTO p_order_id;

    FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
    LOOP
        v_product_id := (v_item ->> 'product_id')::UUID;
        v_quantity   := (v_item ->> 'quantity')::INTEGER;

        PERFORM shop.check_stock_available(v_product_id, v_quantity);

        SELECT unit_price INTO v_unit_price FROM shop.products WHERE product_id = v_product_id;

        INSERT INTO shop.order_items (order_id, product_id, quantity, unit_price)
        VALUES (p_order_id, v_product_id, v_quantity, v_unit_price);

        UPDATE shop.products
        SET stock_quantity = stock_quantity - v_quantity
        WHERE product_id = v_product_id;

        v_total := v_total + (v_unit_price * v_quantity);
    END LOOP;

    UPDATE shop.orders SET total_amount = v_total WHERE order_id = p_order_id;

    COMMIT;
END;
$$;

-- ---------- Procedure: mark an order as paid ----------
CREATE OR REPLACE PROCEDURE mark_order_paid(p_order_id UUID)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE shop.orders SET status = 'paid' WHERE order_id = p_order_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order % not found', p_order_id;
    END IF;

    COMMIT;
END;
$$;

-- ---------- Procedure: cancel an order and restock items ----------
CREATE OR REPLACE PROCEDURE cancel_order(p_order_id UUID)
LANGUAGE plpgsql
AS $$
DECLARE
    v_item RECORD;
BEGIN
    FOR v_item IN SELECT product_id, quantity FROM shop.order_items WHERE order_id = p_order_id
    LOOP
        UPDATE shop.products
        SET stock_quantity = stock_quantity + v_item.quantity
        WHERE product_id = v_item.product_id;
    END LOOP;

    UPDATE shop.orders SET status = 'cancelled' WHERE order_id = p_order_id;

    COMMIT;
END;
$$;

-- Example usage:
--   CALL create_order('11111111-1111-1111-1111-111111111111',
--       '[{"product_id": "...", "quantity": 2}]'::jsonb, NULL);
--   CALL mark_order_paid('...');
--   CALL cancel_order('...');
