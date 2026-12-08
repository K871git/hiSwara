# PostgreSQL Learning Plan — shop_db Practice

> Background: MySQL-familiar dev. Goal: MySQL ↔ PostgreSQL seamless.
> Practice DB: `shop_db` (customers → orders → order_items → products → categories)
> Rule: No hiSwara DB until all phases done.

---

## Practice DB Schema (What We'll Build)

```
categories (id, name)
    ↓
products (id, name, price, category_id)
    ↓
customers (id, name, email, created_at)
    ↓
orders (id, customer_id, status, total, created_at)
    ↓
order_items (id, order_id, product_id, quantity, unit_price)
```

---

## Phase 1 — DDL: Build the Database

**Topics:**
- `CREATE DATABASE` vs MySQL (no ENGINE, CHARSET differences)
- `CREATE TABLE` syntax
- PostgreSQL data types vs MySQL:
  - `SERIAL` / `BIGSERIAL` / `GENERATED ALWAYS AS IDENTITY` vs `AUTO_INCREMENT`
  - `TEXT` vs `VARCHAR` (PgSQL TEXT has no performance penalty)
  - `BOOLEAN` (true/false) vs `TINYINT(1)`
  - `TIMESTAMPTZ` vs `DATETIME`
  - `NUMERIC(10,2)` vs `DECIMAL(10,2)` (same thing)
- Constraints: `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL`, `CHECK`, `DEFAULT`
- `ALTER TABLE`: add/drop column, rename column, change type
- `DROP TABLE`, `TRUNCATE TABLE` (TRUNCATE resets SERIAL in PgSQL)
- Schema concept (public schema — PgSQL default)

**Practice tasks:**
1. Create `shop_db`
2. Build all 5 tables with proper FKs and constraints
3. ALTER a column, add a CHECK constraint
4. TRUNCATE vs DELETE behavior test

---

## Phase 2 — DML: CRUD Queries

**Topics:**
- `INSERT` single row
- `INSERT` multiple rows (same as MySQL)
- `INSERT ... RETURNING` — PgSQL superpower (get inserted row back, no extra SELECT)
- `SELECT` with `WHERE`, `ORDER BY`, `LIMIT`, `OFFSET`
- `UPDATE` with conditions, `UPDATE ... RETURNING`
- `DELETE` with conditions, `DELETE ... RETURNING`
- Filtering:
  - `ILIKE` (case-insensitive LIKE — PgSQL only, MySQL LIKE is already case-insensitive)
  - `IN`, `NOT IN`
  - `BETWEEN`
  - `IS NULL`, `IS NOT NULL`
  - `COALESCE(col, 'default')` — NULL fallback
- String concatenation: `||` vs MySQL `CONCAT()`
- `DISTINCT`

**Practice tasks:**
1. Seed all 5 tables with sample data (10+ rows each)
2. Query customers who ordered in last 30 days
3. Update order status with RETURNING
4. Delete orphan records safely

---

## Phase 3 — Joins + Aggregations

**Topics:**
- `INNER JOIN` — only matching rows
- `LEFT JOIN` — all left + matching right (most common)
- `RIGHT JOIN` — all right + matching left
- `FULL OUTER JOIN` — all rows from both (MySQL needs UNION workaround)
- `SELF JOIN` — table joins itself (e.g., employee → manager)
- `CROSS JOIN` — cartesian product
- `GROUP BY` — **PgSQL is strict**: every non-aggregate column must be in GROUP BY
- `HAVING` — filter after grouping (WHERE filters before)
- Aggregate functions: `COUNT(*)`, `COUNT(col)`, `SUM`, `AVG`, `MIN`, `MAX`
- `COUNT(DISTINCT col)` — count unique values
- Subqueries in `WHERE`, `FROM`, `SELECT`
- `EXISTS` / `NOT EXISTS`

**Practice tasks:**
1. Total revenue per customer (JOIN + GROUP BY + SUM)
2. Products never ordered (LEFT JOIN + IS NULL)
3. Top 3 best-selling products
4. Customers with more than 2 orders (HAVING)
5. Average order value per category

---

## Phase 4 — PostgreSQL Power Features

**Topics:**
- `SERIAL` vs `BIGSERIAL` vs `GENERATED ALWAYS AS IDENTITY` (modern PgSQL)
- `ON CONFLICT DO NOTHING` — ignore duplicate inserts
- `ON CONFLICT DO UPDATE` (UPSERT) — insert or update in one query
- `RETURNING` clause — works with INSERT, UPDATE, DELETE
- CTEs — `WITH query AS (...)`:
  - Readable alternative to nested subqueries
  - Chain multiple CTEs together
- `CASE WHEN` — inline conditional logic
- `NULLIF(a, b)` — returns NULL if a = b (division by zero safety)
- `EXTRACT(year FROM date)`, `DATE_TRUNC('month', date)`
- `TO_CHAR(date, 'YYYY-MM-DD')` — date formatting
- `GENERATE_SERIES` — PgSQL only, fill date gaps

**Practice tasks:**
1. UPSERT a product price (ON CONFLICT DO UPDATE)
2. Monthly revenue report using CTE + DATE_TRUNC
3. CASE WHEN for order status labels
4. Find months with zero orders using GENERATE_SERIES

---

## Phase 5 — Functions

**Topics:**
- Difference: **Function** returns a value, **Procedure** performs an action (PgSQL 11+)
- `CREATE OR REPLACE FUNCTION`
- Language options: `SQL` (simple), `plpgsql` (procedural — like stored proc in MySQL)
- Return types: scalar, `TABLE`, `SETOF`
- Parameters: `IN`, `OUT`, `INOUT`
- Variables in `plpgsql`: `DECLARE` block
- `IF / ELSIF / ELSE` logic
- `LOOP`, `FOR`, `WHILE` loops
- `RETURN` vs `RETURN QUERY`
- `RAISE NOTICE` — debug output (like `console.log`)
- Calling a function: `SELECT my_function(args)`
- Drop function: `DROP FUNCTION name(arg_types)`

**Practice tasks:**
1. Function: `get_customer_total(customer_id INT)` → returns total spent
2. Function: `get_top_products(n INT)` → returns TABLE of top N products
3. Function with `plpgsql`: calculate discount tier based on total orders
4. Function with loop: generate a summary report

---

## Phase 6 — Stored Procedures

**Topics:**
- `CREATE OR REPLACE PROCEDURE` (PgSQL 11+ only)
- Difference from function: procedures use `CALL`, can commit/rollback transactions
- Functions cannot do transaction control; procedures can
- `CALL procedure_name(args)` syntax
- `IN` / `INOUT` parameters (no RETURN in procedure)
- Transaction control inside procedure: `BEGIN`, `COMMIT`, `ROLLBACK`
- When to use procedure vs function:
  - Function → when you need a return value, use in SELECT
  - Procedure → when you're doing multi-step DML with transaction control

**Practice tasks:**
1. Procedure: `place_order(customer_id, product_id, quantity)` — inserts order + order_item in one transaction
2. Procedure: `cancel_order(order_id)` — updates status, restores stock, with ROLLBACK on failure
3. Procedure with INOUT: returns affected row count

---

## Phase 7 — Triggers

**Topics:**
- What is a trigger: auto-execute function on INSERT/UPDATE/DELETE
- Two parts: **Trigger Function** + **Trigger**
- Trigger function must return `TRIGGER` type
- `NEW` — the new row (INSERT/UPDATE)
- `OLD` — the old row (UPDATE/DELETE)
- Timing:
  - `BEFORE` — run before the operation (can modify NEW)
  - `AFTER` — run after the operation (can't modify, but can audit/log)
- Level:
  - `FOR EACH ROW` — fires per row changed
  - `FOR EACH STATEMENT` — fires once per SQL statement
- `CREATE TRIGGER` syntax
- `DROP TRIGGER name ON table`
- Practical uses: audit logs, auto-update timestamps, enforce business rules

**Practice tasks:**
1. `updated_at` auto-update trigger on `orders` table
2. Audit log trigger: on DELETE from `orders`, log to `orders_audit` table
3. BEFORE INSERT trigger: auto-set `status = 'pending'` if NULL
4. AFTER UPDATE trigger: recalculate order total when order_items change

---

## Phase 8 — User Management & Roles

**Topics:**
- PostgreSQL users = roles (unified concept, unlike MySQL)
- `CREATE ROLE name` — role (no login by default)
- `CREATE USER name WITH PASSWORD '...'` — same as `CREATE ROLE ... LOGIN`
- `ALTER ROLE name WITH PASSWORD '...'`
- `DROP ROLE name`
- Privileges:
  - `GRANT CONNECT ON DATABASE shop_db TO role`
  - `GRANT USAGE ON SCHEMA public TO role`
  - `GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE ... TO role`
  - `GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO role`
  - `REVOKE` to remove privileges
- Role inheritance: `GRANT role_name TO user_name`
- Superuser: `CREATE ROLE admin_role SUPERUSER`
- `\du` in psql — list all roles
- `\dp tablename` — show table permissions
- Common pattern: create read-only role, read-write role, admin role

**Practice tasks:**
1. Create `shop_readonly` role — SELECT only on all tables
2. Create `shop_app` user — INSERT, UPDATE, DELETE (no DROP, no ALTER)
3. Create `shop_admin` user — full privileges
4. Test: login as `shop_readonly`, try to INSERT → should fail
5. GRANT `shop_readonly` to `shop_app` (role inheritance)

---

## Phase 9 — Window Functions

**Topics:**
- Run calculations across rows WITHOUT collapsing them (unlike GROUP BY)
- Syntax: `function() OVER (PARTITION BY col ORDER BY col)`
- `ROW_NUMBER()` — unique sequential number per partition
- `RANK()` — rank with gaps (1, 1, 3)
- `DENSE_RANK()` — rank without gaps (1, 1, 2)
- `LAG(col, n)` — value from N rows before current
- `LEAD(col, n)` — value from N rows after current
- `SUM() OVER ()` — running total
- `AVG() OVER (PARTITION BY ...)` — group average without GROUP BY collapse
- `NTILE(n)` — divide rows into N buckets (quartiles etc.)
- `FIRST_VALUE()`, `LAST_VALUE()` with frame spec

**Practice tasks:**
1. Rank customers by total spend (DENSE_RANK)
2. Running total of daily revenue (SUM OVER ORDER BY date)
3. Compare each order's value vs customer's average (AVG OVER PARTITION BY)
4. Top 1 product per category (ROW_NUMBER + PARTITION BY)
5. Month-over-month revenue change (LAG)

---

## Phase 10 — Transactions + Performance

**Topics:**
- `BEGIN` / `COMMIT` / `ROLLBACK`
- `SAVEPOINT name` — partial rollback inside transaction
- `RELEASE SAVEPOINT name`
- Isolation levels:
  - `READ COMMITTED` (PgSQL default) — sees only committed data
  - `REPEATABLE READ` — consistent snapshot for whole transaction
  - `SERIALIZABLE` — full isolation, slowest
- Indexes:
  - `CREATE INDEX ON table(col)` — B-tree (default)
  - `CREATE UNIQUE INDEX`
  - `CREATE INDEX ON table(col) WHERE condition` — partial index
  - When to index: WHERE, JOIN ON, ORDER BY columns with high cardinality
  - `DROP INDEX name`
- `EXPLAIN SELECT ...` — show query plan
- `EXPLAIN ANALYZE SELECT ...` — run query + show actual timing
- `VACUUM` — reclaim space from dead rows (PgSQL-specific, MySQL has no equivalent)
- `ANALYZE` — update statistics for query planner

**Practice tasks:**
1. Transaction: place_order that rolls back if product out of stock
2. SAVEPOINT: multi-step insert with partial rollback
3. Add indexes to FK columns, compare EXPLAIN before/after
4. EXPLAIN ANALYZE a complex JOIN query

---

## Quick MySQL → PostgreSQL Cheatsheet

| Thing | MySQL | PostgreSQL |
|---|---|---|
| Auto increment | `AUTO_INCREMENT` | `SERIAL` or `GENERATED ALWAYS AS IDENTITY` |
| Case-insensitive search | `LIKE` (default) | `ILIKE` |
| String concat | `CONCAT(a,b)` | `a \|\| b` or `CONCAT(a,b)` |
| Limit rows | `LIMIT 10` | `LIMIT 10` (same) |
| Get inserted ID | `LAST_INSERT_ID()` | `RETURNING id` |
| Upsert | `ON DUPLICATE KEY UPDATE` | `ON CONFLICT DO UPDATE` |
| Show tables | `SHOW TABLES` | `\dt` or `SELECT * FROM pg_tables` |
| Show columns | `DESCRIBE table` | `\d tablename` |
| Comment syntax | `#` or `--` | `--` only |
| Boolean | `TINYINT(1)` | `BOOLEAN` (true/false) |
| GROUP BY strictness | Flexible (non-standard) | Strict (standard SQL) |
| Full outer join | No native (use UNION) | `FULL OUTER JOIN` |
| Stored procedure call | `CALL proc()` | `CALL proc()` (same) |
| Function call | `SELECT func()` | `SELECT func()` (same) |
| Date diff | `DATEDIFF(a,b)` | `a - b` (returns interval) |
| Current timestamp | `NOW()` | `NOW()` (same) |
| Regex match | `REGEXP` | `~` (case sensitive), `~*` (insensitive) |
| Fill date gaps | No native | `GENERATE_SERIES` |
| Reclaim dead space | `OPTIMIZE TABLE` | `VACUUM` |

---

## Progress Tracker

- [ ] Phase 1 — DDL: Build the Database
- [ ] Phase 2 — DML: CRUD Queries
- [ ] Phase 3 — Joins + Aggregations
- [ ] Phase 4 — PostgreSQL Power Features
- [ ] Phase 5 — Functions
- [ ] Phase 6 — Stored Procedures
- [ ] Phase 7 — Triggers
- [ ] Phase 8 — User Management & Roles
- [ ] Phase 9 — Window Functions
- [ ] Phase 10 — Transactions + Performance

---

> After Phase 10 → hiSwara DB is fair game.
