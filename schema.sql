-- CLE Data Engineering Lab 1: retail order analytics
DROP SCHEMA IF EXISTS cle_lab CASCADE;
CREATE SCHEMA cle_lab;
SET search_path TO cle_lab, public;

CREATE TABLE customers (
    customer_id       INTEGER PRIMARY KEY,
    source_customer_id TEXT,
    full_name         TEXT,
    email             TEXT,
    city              TEXT,
    state_code        TEXT,
    updated_at        TIMESTAMP
);

CREATE TABLE products (
    product_id   INTEGER PRIMARY KEY,
    sku          TEXT NOT NULL,
    product_name TEXT,
    category     TEXT,
    unit_price   NUMERIC(10,2)
);

-- raw_order_date preserves the source value when it cannot be parsed.
CREATE TABLE orders (
    order_id          INTEGER PRIMARY KEY,
    source_order_id   TEXT NOT NULL,
    customer_id       INTEGER REFERENCES customers(customer_id),
    order_date        DATE,
    raw_order_date    TEXT,
    order_status      TEXT,
    loaded_at         TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    source_updated_at TIMESTAMP
);

CREATE TABLE order_items (
    order_item_id INTEGER PRIMARY KEY,
    order_id      INTEGER NOT NULL REFERENCES orders(order_id),
    product_id    INTEGER REFERENCES products(product_id),
    quantity      INTEGER,
    unit_price    NUMERIC(10,2)
);

-- This view uses only valid, parsed order dates and keeps the item-level grain.
CREATE OR REPLACE VIEW v_order_line_analytics AS
SELECT
    o.order_id,
    o.source_order_id,
    o.order_date,
    o.order_status,
    o.customer_id,
    c.full_name AS customer_name,
    c.email,
    oi.order_item_id,
    oi.product_id,
    p.product_name,
    p.category,
    oi.quantity,
    oi.unit_price,
    (oi.quantity * oi.unit_price)::NUMERIC(12,2) AS line_revenue
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
LEFT JOIN products p ON p.product_id = oi.product_id
WHERE o.order_date IS NOT NULL;
