-- ============================================================
-- 05_seed.sql
-- Sample data for local development / demoing the API
-- ============================================================

SET search_path TO shop, public;

INSERT INTO customers (customer_id, full_name, email) VALUES
    ('11111111-1111-1111-1111-111111111111', 'Ada Lovelace', 'ada@example.com'),
    ('22222222-2222-2222-2222-222222222222', 'Alan Turing', 'alan@example.com')
ON CONFLICT (customer_id) DO NOTHING;

INSERT INTO products (product_id, sku, name, unit_price, stock_quantity) VALUES
    ('33333333-3333-3333-3333-333333333333', 'SKU-001', 'Mechanical Keyboard', 89.90, 50),
    ('44444444-4444-4444-4444-444444444444', 'SKU-002', 'Wireless Mouse', 29.90, 100),
    ('55555555-5555-5555-5555-555555555555', 'SKU-003', 'USB-C Hub', 45.00, 30)
ON CONFLICT (product_id) DO NOTHING;

INSERT INTO people (person_id, full_name, email) VALUES
    ('66666666-6666-6666-6666-666666666666', 'Grace Hopper', 'grace@example.com')
ON CONFLICT (person_id) DO NOTHING;

INSERT INTO employees (person_id, full_name, email, job_title, salary) VALUES
    ('77777777-7777-7777-7777-777777777777', 'Margaret Hamilton', 'margaret@example.com', 'Software Engineer', 9500.00)
ON CONFLICT (person_id) DO NOTHING;

INSERT INTO managers (person_id, full_name, email, job_title, salary, department, bonus) VALUES
    ('88888888-8888-8888-8888-888888888888', 'Katherine Johnson', 'katherine@example.com', 'Engineering Manager', 13000.00, 'Platform', 1500.00)
ON CONFLICT (person_id) DO NOTHING;
