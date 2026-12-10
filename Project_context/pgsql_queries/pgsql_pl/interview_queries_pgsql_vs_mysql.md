# Interview Queries — PostgreSQL vs MySQL
### Practice DB: shop_db | Format: Q&A | Difficulty: Progressive

> Tables: `category` · `products` · `customers` · `orders` · `order_items`
> Joins, window functions, CTEs covered in later phases — not here.

---

## SECTION 1 — SELECT

---

### Q1 — Basic SELECT with WHERE
**Get all products that cost more than 50.**

```sql
-- MySQL
SELECT * FROM products WHERE price > 50;

-- PostgreSQL (identical)
SELECT * FROM products WHERE price > 50;
```
> No difference here. WHERE works the same.

**Expected output:** iPhone, Samsung TV, Nike Running Shoes, Sony Headphones

---

### Q2 — ORDER BY + LIMIT
**Get the 3 most expensive products, highest first.**

```sql
-- MySQL
SELECT name, price FROM products ORDER BY price DESC LIMIT 3;

-- PostgreSQL (identical)
SELECT name, price FROM products ORDER BY price DESC LIMIT 3;
```
> `LIMIT` and `ORDER BY` syntax is identical. No difference.

**Expected output:** iPhone (999.99), Samsung TV (599.99), Sony Headphones (149.99)

---

### Q3 — LIMIT + OFFSET (Pagination)
**Show products page 2, 3 items per page (items 4–6).**

```sql
-- MySQL
SELECT name, price FROM products ORDER BY id LIMIT 3 OFFSET 3;

-- PostgreSQL (identical — LIMIT/OFFSET works the same)
SELECT name, price FROM products ORDER BY id LIMIT 3 OFFSET 3;

-- PostgreSQL also accepts SQL standard syntax (MySQL does NOT support this)
SELECT name, price FROM products ORDER BY id OFFSET 3 ROWS FETCH FIRST 3 ROWS ONLY;
```
> `FETCH FIRST n ROWS ONLY` is ISO SQL standard — PgSQL supports both styles, MySQL only supports `LIMIT/OFFSET`.
> **Order matters:** `OFFSET` comes before `FETCH FIRST` in standard syntax.
> For pagination: page N = `OFFSET (N-1) * page_size LIMIT page_size`

**Expected output:** T-Shirt, Sherlock Holmes, Atomic Habits

---

### Q4 — Date Filter (customers who ordered in last 30 days)
**Get all customers who placed an order in the last 30 days.**

```sql
-- MySQL
SELECT DISTINCT customer_id FROM orders
WHERE created_at >= NOW() - INTERVAL 30 DAY;

-- PostgreSQL
SELECT DISTINCT customer_id FROM orders
WHERE created_at >= NOW() - INTERVAL '30 days';
```
> **Key difference:** MySQL uses `INTERVAL 30 DAY` (no quotes).
> PostgreSQL uses `INTERVAL '30 days'` (quoted string).

**Other interval examples:**
```sql
-- PostgreSQL interval syntax
NOW() - INTERVAL '1 year'
NOW() - INTERVAL '6 months'
NOW() - INTERVAL '7 days'
NOW() - INTERVAL '2 hours'
```

---

### Q5 — SELECT with column alias + calculated column
**Show each order with a formatted label: "Order #1 — pending".**

```sql
-- MySQL
SELECT
    CONCAT('Order #', id, ' — ', status) AS order_label,
    total
FROM orders
ORDER BY id;

-- PostgreSQL — two ways
SELECT
    'Order #' || id || ' — ' || status AS order_label,
    total
FROM orders
ORDER BY id;

-- OR (CONCAT works in PgSQL too)
SELECT
    CONCAT('Order #', id, ' — ', status) AS order_label,
    total
FROM orders
ORDER BY id;
```
> **Key difference:** PgSQL uses `||` for string concat. MySQL uses `CONCAT()`.
> Both work in PgSQL. `||` is PgSQL-native and preferred.

---

## SECTION 2 — UPDATE

---

### Q1 — Basic UPDATE with WHERE
**Mark order 6 as 'delivered'.**

```sql
-- MySQL
UPDATE orders SET status = 'delivered' WHERE id = 6;

-- PostgreSQL (identical)
UPDATE orders SET status = 'delivered' WHERE id = 6;
```
> No difference. Basic UPDATE syntax is the same.

---

### Q2 — UPDATE multiple columns
**Update product id=1: set price to 899.99 and name to 'iPhone 15'.**

```sql
-- MySQL
UPDATE products SET name = 'iPhone 15', price = 899.99 WHERE id = 1;

-- PostgreSQL (identical)
UPDATE products SET name = 'iPhone 15', price = 899.99 WHERE id = 1;
```
> No difference. Multiple columns in SET separated by comma.

---

### Q3 — UPDATE with RETURNING (PgSQL superpower)
**Cancel order 5 and get the updated row back in one query.**

```sql
-- MySQL (two queries needed)
UPDATE orders SET status = 'cancelled' WHERE id = 5;
SELECT * FROM orders WHERE id = 5; -- separate round trip

-- PostgreSQL (one query)
UPDATE orders
SET status = 'cancelled'
WHERE id = 5
RETURNING id, customer_id, status, total;
```
> **RETURNING** eliminates the extra SELECT after UPDATE.
> In Node.js/Express: `result.rows[0]` gives you the updated row immediately.
> Works with `RETURNING *` for all columns or specific columns.

---

### Q4 — UPDATE with subquery
**Give 10% discount to all products in the 'Books' category.**

```sql
-- MySQL
UPDATE products
SET price = price * 0.90
WHERE category_id = (SELECT id FROM category WHERE name = 'Books');

-- PostgreSQL (identical subquery syntax)
UPDATE products
SET price = price * 0.90
WHERE category_id = (SELECT id FROM category WHERE name = 'Books');
```
> Subquery in WHERE works the same in both.
> Books category id = 3, so products 5 and 6 get 10% off.

---

### Q5 — UPDATE with FROM (PgSQL) vs UPDATE JOIN (MySQL)
**Update order totals: add 10 delivery charge to all 'pending' orders.**

```sql
-- MySQL (uses JOIN in UPDATE)
UPDATE orders o
JOIN customers c ON o.customer_id = c.id
SET o.total = o.total + 10
WHERE o.status = 'pending';

-- PostgreSQL (uses FROM clause, not JOIN)
UPDATE orders
SET total = total + 10
FROM customers
WHERE orders.customer_id = customers.id
  AND orders.status = 'pending';
```
> **Key difference:** MySQL allows `UPDATE table JOIN`. PostgreSQL uses `UPDATE ... FROM`.
> PgSQL does NOT support `UPDATE table JOIN table` syntax — will error.
> Use `FROM` + `WHERE` for multi-table updates in PostgreSQL.

---

## SECTION 3 — DELETE

---

### Q1 — Basic DELETE with WHERE
**Delete the cancelled order (order 6).**

```sql
-- MySQL
DELETE FROM orders WHERE status = 'cancelled';

-- PostgreSQL (identical)
DELETE FROM orders WHERE status = 'cancelled';
```
> Always use WHERE with DELETE. No WHERE = delete every row (same as TRUNCATE but slower).

---

### Q2 — DELETE with RETURNING
**Delete order 6 and get the deleted row back.**

```sql
-- MySQL (not supported — no RETURNING)
DELETE FROM orders WHERE id = 6;
-- then SELECT to confirm — extra query

-- PostgreSQL
DELETE FROM orders
WHERE id = 6
RETURNING id, customer_id, status, total;
```
> **RETURNING** works on DELETE too. Useful for audit logs — capture what was deleted.
> MySQL has no equivalent. You must SELECT before DELETE to capture data.

---

### Q3 — DELETE orphan records safely
**Delete order_items that reference orders that no longer exist.**

```sql
-- MySQL (LEFT JOIN to find non-matching rows)
DELETE oi FROM order_items oi
LEFT JOIN orders o ON oi.order_id = o.id
WHERE o.id IS NULL;

-- PostgreSQL — NOT IN subquery (works in both)
DELETE FROM order_items
WHERE order_id NOT IN (SELECT id FROM orders);

-- PostgreSQL — NOT EXISTS (safest, NULL-proof)
DELETE FROM order_items
WHERE NOT EXISTS (
    SELECT 1 FROM orders WHERE orders.id = order_items.order_id
);

-- PostgreSQL — with RETURNING (see what got deleted)
DELETE FROM order_items
WHERE NOT EXISTS (
    SELECT 1 FROM orders WHERE orders.id = order_items.order_id
)
RETURNING *;
```
> **Key difference:** MySQL uses `DELETE ... LEFT JOIN ... WHERE o.id IS NULL`. PgSQL has no LEFT JOIN in DELETE.
> PgSQL has `DELETE ... USING` but it acts as INNER JOIN (matching rows only) — useless for finding orphans.
> Use `NOT IN` or `NOT EXISTS` for orphan detection in PostgreSQL.
> `NOT EXISTS` is safer than `NOT IN` — `NOT IN` returns 0 rows if subquery contains any NULL value.
> Since we have `ON DELETE CASCADE` on our FK, PgSQL handles this automatically — this is for tables without CASCADE.

---

### Q4 — TRUNCATE vs DELETE
**Clear all order_items for a fresh test.**

```sql
-- DELETE (both MySQL and PgSQL) — slow, logged, can rollback
DELETE FROM order_items;

-- TRUNCATE (both MySQL and PgSQL) — fast, minimal logging
TRUNCATE TABLE order_items;

-- PostgreSQL TRUNCATE also resets IDENTITY sequence
TRUNCATE TABLE order_items RESTART IDENTITY;

-- PostgreSQL TRUNCATE multiple tables at once
TRUNCATE TABLE order_items, orders RESTART IDENTITY CASCADE;
```
> **Key differences:**
> | | DELETE | TRUNCATE |
> |---|---|---|
> | Speed | Slow (row by row) | Fast (deallocates pages) |
> | WHERE clause | Yes | No |
> | Rollback | Yes | Yes in PgSQL, No in MySQL |
> | Resets SERIAL/IDENTITY | No | Yes (with RESTART IDENTITY) |
> | Fires triggers | Yes | No (by default) |

---

### Q5 — DELETE with subquery (conditional)
**Delete products that have never been ordered.**

```sql
-- MySQL
DELETE FROM products
WHERE id NOT IN (SELECT DISTINCT product_id FROM order_items);

-- PostgreSQL (same subquery works)
DELETE FROM products
WHERE id NOT IN (SELECT DISTINCT product_id FROM order_items);

-- Better with NOT EXISTS (handles NULLs safely)
DELETE FROM products
WHERE NOT EXISTS (
    SELECT 1 FROM order_items WHERE order_items.product_id = products.id
);

-- With RETURNING (PgSQL only)
DELETE FROM products
WHERE NOT EXISTS (
    SELECT 1 FROM order_items WHERE order_items.product_id = products.id
)
RETURNING id, name;
```
> **NOT IN vs NOT EXISTS with NULLs:**
> `NOT IN` returns no rows if any value in the subquery is NULL (NULL poison).
> `NOT EXISTS` is NULL-safe — always prefer it for safety.

---

## SECTION 4 — DDL COMMANDS

---

### Q1 — ALTER TABLE: Add a column
**Add a `phone` column to customers table.**

```sql
-- MySQL
ALTER TABLE customers ADD COLUMN phone VARCHAR(15);

-- PostgreSQL (COLUMN keyword is optional)
ALTER TABLE customers ADD COLUMN phone VARCHAR(15);
ALTER TABLE customers ADD phone VARCHAR(15); -- also valid
```
> No real difference. PgSQL makes `COLUMN` keyword optional in ALTER.
> New column is NULL for all existing rows unless you set a DEFAULT.

---

### Q2 — ALTER TABLE: Drop a column
**Remove the phone column we just added.**

```sql
-- MySQL
ALTER TABLE customers DROP COLUMN phone;

-- PostgreSQL
ALTER TABLE customers DROP COLUMN phone;

-- PostgreSQL: if column might not exist
ALTER TABLE customers DROP COLUMN IF EXISTS phone;
```
> `IF EXISTS` guard is good practice — prevents error if column was already removed.
> MySQL also supports `DROP COLUMN IF EXISTS` from v8.0+.

---

### Q3 — ALTER TABLE: Rename a column
**Rename customers.name to customers.full_name.**

```sql
-- MySQL (v8.0+)
ALTER TABLE customers RENAME COLUMN name TO full_name;

-- PostgreSQL
ALTER TABLE customers RENAME COLUMN name TO full_name;

-- Revert
ALTER TABLE customers RENAME COLUMN full_name TO name;
```
> Syntax is identical in modern MySQL (8+) and PgSQL.
> Older MySQL used: `ALTER TABLE customers CHANGE name full_name VARCHAR(100)` — verbose.

---

### Q4 — ALTER TABLE: Change column type
**Change products.price from NUMERIC(10,2) to NUMERIC(12,2).**

```sql
-- MySQL
ALTER TABLE products MODIFY COLUMN price NUMERIC(12,2) NOT NULL;

-- PostgreSQL (uses ALTER COLUMN ... TYPE)
ALTER TABLE products ALTER COLUMN price TYPE NUMERIC(12,2);
```
> **Key difference:** MySQL uses `MODIFY COLUMN`. PostgreSQL uses `ALTER COLUMN ... TYPE`.
> PgSQL will error if data can't be cast to new type. Use `USING` to explicit cast:
```sql
ALTER TABLE products ALTER COLUMN price TYPE NUMERIC(12,2) USING price::NUMERIC(12,2);
```

---

### Q5 — ADD / DROP CONSTRAINT
**Add a CHECK constraint on products.price, then drop it.**

```sql
-- Add constraint (both MySQL and PgSQL)
ALTER TABLE products
ADD CONSTRAINT chk_price CHECK (price >= 0);

-- Drop constraint
-- MySQL
ALTER TABLE products DROP CHECK chk_price;

-- PostgreSQL
ALTER TABLE products DROP CONSTRAINT chk_price;

-- Add NOT NULL to a column
-- MySQL
ALTER TABLE products MODIFY COLUMN price NUMERIC(10,2) NOT NULL;

-- PostgreSQL
ALTER TABLE products ALTER COLUMN price SET NOT NULL;

-- Remove NOT NULL
ALTER TABLE products ALTER COLUMN price DROP NOT NULL;
```
> **Key difference:** MySQL `DROP CHECK`, PgSQL `DROP CONSTRAINT` (unified — covers FK, CHECK, UNIQUE).
> PgSQL has dedicated `SET NOT NULL` / `DROP NOT NULL` — no need to rewrite the whole column definition.

---

## SECTION 5 — FILTERING + OTHER QUERIES

---

### Q1 — ILIKE (case-insensitive search)
**Find all products with 'phone' in the name, regardless of case.**

```sql
-- MySQL (LIKE is case-insensitive by default on utf8_general_ci)
SELECT * FROM products WHERE name LIKE '%phone%';

-- PostgreSQL (LIKE is case-SENSITIVE)
SELECT * FROM products WHERE name LIKE '%phone%';    -- won't match 'Phone' or 'PHONE'
SELECT * FROM products WHERE name ILIKE '%phone%';   -- case-insensitive ✓
SELECT * FROM products WHERE LOWER(name) LIKE '%phone%'; -- alternative (works in both)
```
> **Key difference:** MySQL `LIKE` is case-insensitive by default.
> PostgreSQL `LIKE` is case-sensitive. Use `ILIKE` for case-insensitive.
> `ILIKE` is PostgreSQL-only — not in MySQL or SQL standard.

**Expected output:** iPhone, Sony Headphones

---

### Q2 — IN / NOT IN
**Get products in Electronics and Clothing categories. Then get everything else.**

```sql
-- MySQL (identical syntax)
SELECT name, category_id FROM products
WHERE category_id IN (1, 2);

SELECT name, category_id FROM products
WHERE category_id NOT IN (1, 2);

-- PostgreSQL (identical syntax)
SELECT name, category_id FROM products
WHERE category_id IN (1, 2);

SELECT name, category_id FROM products
WHERE category_id NOT IN (1, 2);
```
> `IN` / `NOT IN` syntax is identical.
> **NULL trap:** `NOT IN` returns 0 rows if any value in the list is NULL.
```sql
-- This returns NOTHING if any category_id in products is NULL
SELECT * FROM products WHERE category_id NOT IN (1, 2, NULL); -- dangerous!
-- Use NOT EXISTS instead when NULLs possible
```

---

### Q3 — BETWEEN
**Get products priced between 20 and 100. Get orders created this year.**

```sql
-- MySQL (identical)
SELECT name, price FROM products WHERE price BETWEEN 20 AND 100;

-- PostgreSQL (identical)
SELECT name, price FROM products WHERE price BETWEEN 20 AND 100;

-- BETWEEN with dates
-- MySQL
SELECT * FROM orders WHERE created_at BETWEEN '2026-01-01' AND '2026-12-31';

-- PostgreSQL
SELECT * FROM orders WHERE created_at BETWEEN '2026-01-01' AND '2026-12-31';

-- Better PostgreSQL pattern for dates (timezone aware)
SELECT * FROM orders
WHERE created_at >= '2026-01-01 00:00:00+00'
  AND created_at <  '2027-01-01 00:00:00+00';
```
> `BETWEEN` is inclusive on both ends (>= AND <=). Same in both.
> With TIMESTAMPTZ in PgSQL, explicit timezone in date strings is safer.

**Expected output:** Levi Jeans (49.99), T-Shirt (19.99 — excluded, < 20), Sherlock Holmes (20.99), Atomic Habits (10.99 — excluded), Nike Shoes (89.99), Coffee Maker (49.99), Lego (39.99)

---

### Q4 — IS NULL / IS NOT NULL + COALESCE
**Find orders with no customer (orphan). Show product category name, use 'Uncategorized' if NULL.**

```sql
-- IS NULL: find orphan orders
-- MySQL
SELECT * FROM orders WHERE customer_id IS NULL;
-- PostgreSQL (identical)
SELECT * FROM orders WHERE customer_id IS NULL;

-- IS NOT NULL
SELECT * FROM orders WHERE customer_id IS NOT NULL;

-- COALESCE — return first non-NULL value
-- MySQL: IFNULL(col, 'default') or COALESCE(col, 'default')
SELECT name, IFNULL(category_id, 0) AS cat FROM products;    -- MySQL only
SELECT name, COALESCE(category_id, 0) AS cat FROM products;  -- both

-- PostgreSQL: COALESCE only (no IFNULL)
SELECT
    p.name,
    COALESCE(c.name, 'Uncategorized') AS category_name
FROM products p
LEFT JOIN category c ON p.category_id = c.id;
```
> **Key difference:** MySQL has `IFNULL(a, b)` — PgSQL does not. Use `COALESCE(a, b)` in both.
> `COALESCE` accepts multiple args: `COALESCE(a, b, c)` — returns first non-NULL.
> `NULLIF(a, b)` — returns NULL if a = b, else returns a. Useful for division by zero:
```sql
SELECT total / NULLIF(quantity, 0) FROM order_items; -- prevents division by zero error
```

---

### Q5 — DISTINCT + String Concatenation
**Get unique statuses from orders. Show customer full label as "ID: 1 | Kishor — kishor@test.com".**

```sql
-- DISTINCT: unique values (identical in both)
-- MySQL
SELECT DISTINCT status FROM orders;
-- PostgreSQL (identical)
SELECT DISTINCT status FROM orders;

-- DISTINCT ON (PostgreSQL-only — get one row per group)
SELECT DISTINCT ON (customer_id) customer_id, total, status
FROM orders
ORDER BY customer_id, total DESC;
-- Returns the highest-value order per customer. No MySQL equivalent.

-- String concatenation
-- MySQL
SELECT CONCAT('ID: ', id, ' | ', name, ' — ', email) AS label FROM customers;

-- PostgreSQL: || operator (preferred)
SELECT 'ID: ' || id || ' | ' || name || ' — ' || email AS label FROM customers;

-- PostgreSQL: CONCAT also works
SELECT CONCAT('ID: ', id, ' | ', name, ' — ', email) AS label FROM customers;
```
> **Key difference:** PgSQL native concat is `||`. MySQL uses `CONCAT()`.
> `||` with NULL returns NULL. `CONCAT()` treats NULL as empty string in MySQL.
> PgSQL `CONCAT()` also ignores NULLs (treats as empty string).
> `DISTINCT ON (col)` is a PgSQL-only feature — powerful for "latest per group" without subquery.

---

## Quick Reference — Differences That Bite

| Operation | MySQL | PostgreSQL |
|---|---|---|
| Case-insensitive search | `LIKE` (default) | `ILIKE` |
| NULL fallback | `IFNULL(a, b)` | `COALESCE(a, b)` |
| String concat | `CONCAT(a, b)` | `a \|\| b` or `CONCAT(a,b)` |
| Interval syntax | `INTERVAL 30 DAY` | `INTERVAL '30 days'` |
| Update with join | `UPDATE t1 JOIN t2` | `UPDATE t1 FROM t2` |
| Drop constraint | `DROP CHECK name` | `DROP CONSTRAINT name` |
| Alter column type | `MODIFY COLUMN` | `ALTER COLUMN ... TYPE` |
| Get inserted/updated/deleted row | Not supported | `RETURNING *` |
| Unique row per group | No native | `DISTINCT ON (col)` |
| NOT NULL toggle | Rewrite column | `SET NOT NULL` / `DROP NOT NULL` |
