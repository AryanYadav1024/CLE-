# Celebal Learning Engagement — Data Engineering Lab 1

This PostgreSQL lab uses a small retail order dataset to practice schema design, data profiling and basic business analysis. The sample contains deliberate source-data problems so the profiling queries have something real to find.

## Files

- `schema.sql` creates the `cle_lab` schema and four related tables, plus the reusable `v_order_line_analytics` view.
- `load_data.sql` loads the sample customers, products, orders and order lines.
- `queries.sql` includes quality checks, business metrics, a CTE, two window-function examples and a view check.

## Run it

Create an empty PostgreSQL database first (for example, `cle_lab_db`). From this folder run:

```sh
psql -d cle_lab_db -v ON_ERROR_STOP=1 -f schema.sql
psql -d cle_lab_db -v ON_ERROR_STOP=1 -f load_data.sql
psql -d cle_lab_db -v ON_ERROR_STOP=1 -f queries.sql
```

`schema.sql` drops and recreates only the `cle_lab` schema, so re-running it resets this lab's objects. Run the files in order. PostgreSQL 12 or later is recommended.

## Dataset notes

The tables keep source and analytic values side by side where useful. `orders.raw_order_date` retains the unparsed source date, while `orders.order_date` is nullable for an invalid source date. An order with a `NULL` date is excluded from date-based analytics and the view. Source IDs are not unique by design: a repeated order delivery and changed customer attributes are included for investigation. A late order has an old business date and source update timestamp but a much later load timestamp. Missing customer fields, repeated emails, a negative quantity and a null quantity are also intentional.

The schema enforces relationships and primary keys but does not reject these source-quality cases. That lets the profiling work inspect them without making the load fail. For revenue examples, cancelled and returned orders and nonpositive quantities are excluded. This is a simple lab rule; a production model would define return handling and customer identity resolution more carefully.

## Evidence to capture

Run `queries.sql` in `psql` or a PostgreSQL client and capture screenshots of the results for: duplicate identifiers/emails, invalid dates and quantities, late arrivals, daily revenue, top products, repeat customers, order status, AOV and the two window examples. Keep the query visible with its result when possible. Save genuine screenshots or exported query results in an `evidence/` folder in your submission. Do not write expected output by hand; the commands above reproduce it.

A few quick checks after loading:

```sql
SET search_path TO cle_lab, public;
SELECT COUNT(*) FROM customers;   -- 14
SELECT COUNT(*) FROM products;    -- 8
SELECT COUNT(*) FROM orders;      -- 27
SELECT COUNT(*) FROM order_items; -- 45
SELECT COUNT(*) FROM v_order_line_analytics; -- 26 rows with valid dates and order lines
```
