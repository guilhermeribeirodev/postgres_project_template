-- ============================================================
-- 03_functions.sql
-- SQL & PL/pgSQL functions: scalar, table-returning, composite
-- return types, and trigger functions.
-- ============================================================

SET search_path TO shop, public;

-- ---------- Scalar function (plain SQL) ----------
CREATE OR REPLACE FUNCTION full_name_upper(p_customer_id UUID)
RETURNS TEXT
LANGUAGE sql
STABLE
SET search_path = shop, public
AS $$
    SELECT UPPER(full_name) FROM customers WHERE customer_id = p_customer_id;
$$;

-- ---------- Function returning a set of rows (table function) ----------
CREATE OR REPLACE FUNCTION orders_for_customer(p_customer_id UUID)
RETURNS TABLE (
    order_id     UUID,
    status       TEXT,
    total_amount NUMERIC,
    created_at   TIMESTAMPTZ
)
LANGUAGE sql
STABLE
SET search_path = shop, public
AS $$
    SELECT order_id, status, total_amount, created_at
    FROM orders
    WHERE customer_id = p_customer_id
    ORDER BY created_at DESC;
$$;

-- ---------- Function returning the composite type "money_summary" ----------
CREATE OR REPLACE FUNCTION calculate_order_summary(p_order_id UUID, p_tax_rate NUMERIC DEFAULT 0.10)
RETURNS money_summary
LANGUAGE plpgsql
STABLE
SET search_path = shop, public
AS $$
DECLARE
    v_result money_summary;
BEGIN
    SELECT COALESCE(SUM(quantity * unit_price), 0)
    INTO v_result.subtotal
    FROM order_items
    WHERE order_id = p_order_id;

    v_result.tax   := ROUND(v_result.subtotal * p_tax_rate, 2);
    v_result.total := v_result.subtotal + v_result.tax;

    RETURN v_result;
END;
$$;

-- ---------- Function that validates and raises exceptions ----------
CREATE OR REPLACE FUNCTION check_stock_available(p_product_id UUID, p_quantity INTEGER)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SET search_path = shop, public
AS $$
DECLARE
    v_stock INTEGER;
BEGIN
    SELECT stock_quantity INTO v_stock FROM products WHERE product_id = p_product_id;

    IF v_stock IS NULL THEN
        RAISE EXCEPTION 'Product % does not exist', p_product_id
            USING ERRCODE = 'foreign_key_violation';
    END IF;

    IF v_stock < p_quantity THEN
        RAISE EXCEPTION 'Insufficient stock for product %: requested %, available %',
            p_product_id, p_quantity, v_stock
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN TRUE;
END;
$$;

-- ---------- Trigger function: keep updated_at fresh ----------
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_customers_updated_at ON customers;
CREATE TRIGGER trg_customers_updated_at
    BEFORE UPDATE ON customers
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

DROP TRIGGER IF EXISTS trg_products_updated_at ON products;
CREATE TRIGGER trg_products_updated_at
    BEFORE UPDATE ON products
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

DROP TRIGGER IF EXISTS trg_orders_updated_at ON orders;
CREATE TRIGGER trg_orders_updated_at
    BEFORE UPDATE ON orders
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();
