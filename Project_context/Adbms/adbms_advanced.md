# ADBMS Advanced — File 2
### Indexing · Query Optimization · Storage · Isolation Levels · Distributed DB · NoSQL · Interview Q&A
> Practice DB: shop_db | Every concept: theory → why → example → query → exam point

---

## 1. INDEXING

### What is an Index?
An index is a **separate data structure** that lets the DB find rows fast — without scanning every row.

**Without index:**
```sql
SELECT * FROM products WHERE name = 'iPhone';
-- PostgreSQL scans ALL 10+ rows, checks each one → Sequential Scan O(n)
```

**With index:**
```sql
CREATE INDEX idx_product_name ON products(name);
SELECT * FROM products WHERE name = 'iPhone';
-- PostgreSQL jumps directly to 'iPhone' → Index Scan O(log n)
```

**Cost analogy:** Book index vs reading every page to find a topic.

---

### B+ Tree Index (Default in PostgreSQL)

The most common index type. A balanced tree where:
- **Internal nodes** store keys used for routing (navigation only)
- **Leaf nodes** store the actual key values + pointer to the row
- **All leaf nodes are linked** → efficient range scans

```
                    [30 | 60]
                   /    |    \
            [10|20]  [40|50]  [70|80]
              ↓↓↓      ↓↓↓      ↓↓↓
           row ptrs  row ptrs  row ptrs
           ←─────────── linked ──────────→
```

**Why B+ Tree is great:**
- Point lookup: `WHERE id = 5` → O(log n)
- Range query: `WHERE price BETWEEN 50 AND 200` → walk leaf nodes
- ORDER BY: already sorted → no extra sort step
- Works for: `=`, `<`, `>`, `<=`, `>=`, `BETWEEN`, `LIKE 'prefix%'`

```sql
-- B+ Tree index (default)
CREATE INDEX idx_price ON products(price);

-- Check if it's being used
EXPLAIN SELECT * FROM products WHERE price BETWEEN 50 AND 200;
```

---

### Hash Index

Uses a hash function to map key → bucket → row pointer.

```
key: 'kishor@test.com'
hash('kishor@test.com') = bucket 42
bucket 42 → row pointer → customer row
```

**When to use Hash:**
- Only for **equality** lookups: `WHERE email = 'kishor@test.com'`
- Faster than B+ tree for single equality checks
- **Cannot** do range queries (`WHERE price > 100` → full scan)
- **Cannot** do ORDER BY optimization

```sql
-- Hash index
CREATE INDEX idx_email_hash ON customers USING HASH (email);

-- Good: equality lookup
SELECT * FROM customers WHERE email = 'kishor@test.com'; -- uses hash index

-- Bad: range query
SELECT * FROM customers WHERE email > 'k'; -- hash index IGNORED
```

---

### Clustered vs Non-Clustered Index

**Clustered Index:** The actual table data is **physically sorted** by this index.
- One per table (data can only be physically sorted one way)
- In PostgreSQL: achieved via `CLUSTER` command

**Non-Clustered Index:** Index is a **separate structure** with pointers to actual rows.
- Multiple per table
- Default `CREATE INDEX` in PostgreSQL = non-clustered

```sql
-- Cluster table by an index (physically sort data on disk)
CREATE INDEX idx_created ON orders(created_at);
CLUSTER orders USING idx_created;
-- Now rows are physically stored in created_at order
-- Benefit: range queries on created_at are much faster (sequential I/O)

-- Warning: CLUSTER locks the table and rewrites it. Run during maintenance.
```

---

### Composite Index (Multi-Column)

Index on multiple columns. **Column order matters critically.**

```sql
CREATE INDEX idx_customer_status ON orders(customer_id, status);
```

**This index helps:**
```sql
SELECT * FROM orders WHERE customer_id = 1;                       -- ✓ uses index
SELECT * FROM orders WHERE customer_id = 1 AND status = 'pending'; -- ✓ uses index fully
SELECT * FROM orders WHERE status = 'pending';                    -- ✗ cannot use index (leading column missing)
```

Rule: Index can be used if you filter on a **prefix** of the indexed columns (left to right).

```sql
-- Practical: most frequent query pattern decides column order
-- If you mostly filter by customer_id first → (customer_id, status)
-- If you mostly filter by status first → (status, customer_id)
```

---

### Partial Index (PostgreSQL-specific)

Index only a subset of rows. Smaller, faster, more efficient.

```sql
-- Only index pending orders (most queried)
CREATE INDEX idx_pending_orders ON orders(customer_id)
WHERE status = 'pending';

-- Only active products
CREATE INDEX idx_active_products ON products(name)
WHERE category_id IS NOT NULL;
```

---

### When to Add / NOT Add an Index

**Add index when:**
- Column is frequently in WHERE, JOIN ON, ORDER BY
- Column has high cardinality (many unique values — email, id)
- Table is large (1000+ rows with frequent queries)

**Do NOT add index when:**
- Table is small (full scan is fine, index has overhead)
- Column has low cardinality (boolean, status with 3 values — not worth it)
- Column is frequently updated (every update must also update the index)
- Too many indexes slow down INSERT/UPDATE/DELETE

```sql
-- Check existing indexes on a table
SELECT indexname, indexdef FROM pg_indexes WHERE tablename = 'orders';

-- Check index usage statistics
SELECT * FROM pg_stat_user_indexes WHERE relname = 'orders';
-- idx_scan = 0 means index is never used → consider dropping it
```

---

## 2. QUERY PROCESSING & OPTIMIZATION

### How PostgreSQL Processes a Query

```
SQL Query
   ↓
1. Parser           → Check syntax, build parse tree
   ↓
2. Analyzer/Rewriter → Resolve table names, check semantics, apply rules/views
   ↓
3. Planner/Optimizer → Generate multiple execution plans, estimate cost, pick cheapest
   ↓
4. Executor          → Run the chosen plan, return results
```

---

### Query Execution Plans

PostgreSQL chooses HOW to execute a query. Use `EXPLAIN` to see the plan.

```sql
-- EXPLAIN: show plan without executing
EXPLAIN SELECT * FROM products WHERE price > 100;

-- EXPLAIN ANALYZE: execute AND show actual timing
EXPLAIN ANALYZE SELECT * FROM products WHERE price > 100;
```

**Reading EXPLAIN output:**
```
Seq Scan on products  (cost=0.00..1.15 rows=5 width=50)
              ↑              ↑          ↑        ↑
         node type    startup cost   rows    row width in bytes
                      total cost ↗
```

**Cost = estimated disk I/O units.** Lower is better. Not milliseconds — relative units.

---

### Common Plan Nodes

| Node | Meaning | When used |
|---|---|---|
| `Seq Scan` | Read all rows | No useful index, small table |
| `Index Scan` | Use index, fetch rows | Index exists, selective WHERE |
| `Index Only Scan` | Use index only, don't fetch rows | All needed columns are in index |
| `Bitmap Heap Scan` | Use index to find row locations, then fetch | Multiple index conditions |
| `Nested Loop` | For each row in A, find matching rows in B | Small tables, indexed join |
| `Hash Join` | Hash one table, probe with other | Large unsorted tables |
| `Merge Join` | Sort both sides, merge | Both sides already sorted |
| `Sort` | Sort rows | ORDER BY, GROUP BY |
| `Aggregate` | COUNT, SUM, AVG etc. | GROUP BY |

---

### Join Algorithms Deep Dive

**Nested Loop Join:**
```
For each row in outer table:
    For each row in inner table:
        If join condition matches → emit
Cost: O(n × m)
Best when: outer table small OR inner table has an index
```

**Hash Join:**
```
Phase 1 (Build): Hash the smaller table into memory
Phase 2 (Probe): For each row in larger table, probe the hash
Cost: O(n + m)
Best when: large tables, no index, enough memory
```

**Merge Join:**
```
Phase 1: Sort both tables on join key (if not already sorted)
Phase 2: Walk both sorted lists simultaneously
Cost: O(n log n + m log m)
Best when: data already sorted (index exists), or sort is cheap
```

```sql
-- Force PostgreSQL to use specific join type (for learning/testing)
SET enable_hashjoin = off;
SET enable_mergejoin = off;
-- Now EXPLAIN will show nested loop only
-- Reset:
SET enable_hashjoin = on;
SET enable_mergejoin = on;
```

---

### Cost-Based Optimization

PostgreSQL's planner **estimates** the cost of each possible plan and picks the cheapest.

Cost estimation uses **statistics** about the table:
- Row count
- Column value distribution (histograms)
- Number of distinct values

```sql
-- Update statistics so planner makes better decisions
ANALYZE products;
ANALYZE orders;

-- Check statistics
SELECT attname, n_distinct, correlation
FROM pg_stats
WHERE tablename = 'products';
-- n_distinct: number of unique values (-1 = all unique, 0.5 = 50% unique)
-- correlation: how sorted the column is (1.0 = perfectly sorted = great for index scan)
```

---

## 3. STORAGE & BUFFER MANAGEMENT

### How PostgreSQL Stores Data on Disk

**Hierarchy:**
```
Database
  └── Tables (called "relations")
        └── Pages / Blocks (default 8KB each)
              └── Rows (called "tuples")
                    └── Columns (called "attributes")
```

Every read/write goes through **pages** (8KB chunks). Even reading one row reads the whole page.

---

### Buffer Pool (Shared Buffers)

PostgreSQL keeps frequently used pages **in memory** (RAM) to avoid disk reads.

```
Disk (slow)              RAM - Buffer Pool (fast)
┌──────────────┐         ┌────────────────────────┐
│  products    │  ◄────► │  Page 1 (products)     │
│  orders      │         │  Page 3 (orders)       │
│  order_items │         │  Page 2 (order_items)  │
└──────────────┘         └────────────────────────┘
```

**Buffer Manager:**
- When a query needs a page: check buffer pool first
- **Cache hit:** page is in buffer → return immediately (fast)
- **Cache miss:** load page from disk → put in buffer → return (slow)
- When buffer is full: evict least recently used page (LRU policy)

```sql
-- Check buffer pool size (default 128MB — set higher for performance)
SHOW shared_buffers;

-- See what's in the buffer pool (requires pg_buffercache extension)
CREATE EXTENSION IF NOT EXISTS pg_buffercache;
SELECT * FROM pg_buffercache LIMIT 10;

-- See buffer hit ratio (should be > 95%)
SELECT
    sum(heap_blks_hit) / (sum(heap_blks_hit) + sum(heap_blks_read)) AS buffer_hit_ratio
FROM pg_statio_user_tables;
```

---

### MVCC and Dead Tuples (PostgreSQL-specific)

Because PostgreSQL uses MVCC (multiple row versions):
- When you UPDATE a row → old version is NOT deleted immediately
- It's marked as "dead" (xmax set) but stays on disk
- **Dead tuples accumulate** → table grows → performance degrades

**VACUUM** cleans up dead tuples:
```sql
-- Manual vacuum
VACUUM products;

-- Vacuum + update statistics
VACUUM ANALYZE products;

-- Aggressive: reclaim disk space (locks table briefly)
VACUUM FULL products;

-- Check dead tuple count
SELECT relname, n_live_tup, n_dead_tup
FROM pg_stat_user_tables
WHERE relname = 'products';
```

> **Exam point:** PostgreSQL's autovacuum runs automatically. MySQL's InnoDB handles this differently (uses a purge thread, no manual VACUUM needed). This is a key operational difference.

---

## 4. ISOLATION LEVELS (Deep Dive)

### Read Phenomena — What Can Go Wrong

| Problem | Description |
|---|---|
| Dirty Read | Reading uncommitted data from another transaction |
| Non-Repeatable Read | Same row read twice gives different values (another txn updated it) |
| Phantom Read | Same query returns different number of rows (another txn inserted) |
| Lost Update | Two txns read + update same value, one overwrites the other |

---

### Isolation Levels — What They Prevent

| Isolation Level | Dirty Read | Non-Repeatable Read | Phantom Read |
|---|---|---|---|
| READ UNCOMMITTED | Possible | Possible | Possible |
| READ COMMITTED | Prevented | Possible | Possible |
| REPEATABLE READ | Prevented | Prevented | Possible |
| SERIALIZABLE | Prevented | Prevented | Prevented |

**PostgreSQL note:** PgSQL does NOT implement READ UNCOMMITTED (treats it as READ COMMITTED). PgSQL's REPEATABLE READ also prevents phantom reads in practice (due to MVCC snapshot).

---

### PostgreSQL Isolation Level Practical

```sql
-- Set isolation level for a transaction
BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;   -- default
-- or
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
-- or
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;

-- Query, then commit
SELECT * FROM orders WHERE customer_id = 1;
COMMIT;
```

**Default is READ COMMITTED.** Most applications are fine with this.

**When to use SERIALIZABLE:** Financial transactions, inventory management, anywhere lost updates are catastrophic.

```sql
-- Demo: READ COMMITTED allows non-repeatable reads
-- Session 1:
BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT total FROM orders WHERE id = 1; -- reads 100

-- Session 2 (concurrent):
UPDATE orders SET total = 999 WHERE id = 1; COMMIT;

-- Session 1 again:
SELECT total FROM orders WHERE id = 1; -- now reads 999 (non-repeatable!) ← READ COMMITTED allows this
COMMIT;

-- If Session 1 used REPEATABLE READ instead:
-- Second read would still return 100 (snapshot from transaction start)
```

---

## 5. DISTRIBUTED DATABASES

### Why Distributed?
Single server hits limits: storage, throughput, availability. Solution: spread data across multiple servers.

---

### Fragmentation (Partitioning)

**Horizontal Fragmentation (Sharding):**
Split rows across servers based on a shard key.

```
Server 1: orders WHERE customer_id BETWEEN 1 AND 1000000
Server 2: orders WHERE customer_id BETWEEN 1000001 AND 2000000
Server 3: orders WHERE customer_id > 2000000
```

```sql
-- PostgreSQL table partitioning (local equivalent of sharding)
CREATE TABLE orders_2025 PARTITION OF orders
    FOR VALUES FROM ('2025-01-01') TO ('2026-01-01');

CREATE TABLE orders_2026 PARTITION OF orders
    FOR VALUES FROM ('2026-01-01') TO ('2027-01-01');
```

**Vertical Fragmentation:**
Split columns across servers.

```
Server 1: customers(id, name, email)              -- frequently accessed
Server 2: customers(id, address, credit_card_hash) -- sensitive/rare
```

---

### Replication

Keep **copies of data** on multiple servers.

**Primary-Replica (Master-Slave):**
- Writes go to Primary
- Reads can go to Replica
- Primary streams changes to Replica

```sql
-- Check replication status (on primary)
SELECT * FROM pg_stat_replication;

-- Check lag (on replica)
SELECT now() - pg_last_xact_replay_timestamp() AS replication_lag;
```

**Synchronous replication:** Primary waits for replica to confirm before COMMIT returns.
- **Pro:** Zero data loss
- **Con:** Higher latency

**Asynchronous replication:** Primary COMMITs without waiting for replica.
- **Pro:** Low latency
- **Con:** Replica may lag → data loss on primary crash

---

### CAP Theorem

A distributed system can only guarantee **2 of 3**:

```
        Consistency
           /\
          /  \
         /    \
        / RDBMS \
       /  (CA)   \
      /────────────\
Availability ────── Partition
  (AP)         Tolerance
 Cassandra        (CP)
                MongoDB
```

| Property | Meaning |
|---|---|
| **C**onsistency | Every read gets the most recent write (or an error) |
| **A**vailability | Every request gets a response (not guaranteed to be latest data) |
| **P**artition Tolerance | System works even if network splits (messages lost between nodes) |

**Real choices:**
| System | Guarantees | Sacrifices |
|---|---|---|
| PostgreSQL (single node) | C + A | P (not distributed) |
| MongoDB | C + P | A (may refuse requests during partition) |
| Cassandra | A + P | C (may return stale data) |
| Zookeeper | C + P | A |

> **Exam point:** In any real distributed system, **P (partition tolerance) cannot be sacrificed** — network failures happen. So the real choice is C vs A.

---

### Two-Phase Commit (2PC) — Distributed Transactions

Coordinates a transaction across multiple DB servers.

**Phase 1 — Prepare:**
Coordinator asks all participants: "Can you commit?"
Each participant replies: Yes (and locks its data) or No.

**Phase 2 — Commit/Abort:**
If ALL said Yes → Coordinator sends COMMIT to all.
If ANY said No → Coordinator sends ROLLBACK to all.

```
Coordinator ──── Prepare ───► Node 1: "Yes, I'm ready"
            ──── Prepare ───► Node 2: "Yes, I'm ready"
            ──── COMMIT  ───► Node 1: Commits
            ──── COMMIT  ───► Node 2: Commits
```

**Problem with 2PC:** If coordinator crashes after Phase 1 but before Phase 2 → participants are blocked (they voted Yes and are locked, waiting for COMMIT that never comes). This is the **blocking problem** of 2PC.

> **Exam point:** 3PC (Three-Phase Commit) adds a pre-commit phase to solve the blocking problem but adds more network round-trips.

---

## 6. NoSQL

### Why NoSQL?
Relational databases struggle with:
- Massive scale (billions of rows)
- Flexible/dynamic schemas (every row can have different columns)
- Specific access patterns (key-value lookups, graph traversal)
- Horizontal scaling (sharding is hard in RDBMS)

---

### 4 Types of NoSQL

#### Type 1 — Key-Value Store
```
key → value (any blob: string, JSON, binary)
```
**Examples:** Redis, DynamoDB, Memcached
**Use when:** Caching, session storage, leaderboards, rate limiting
**Not for:** Complex queries, relationships

```
SET user:1:session "jwt_token_abc123"  GET user:1:session
```

---

#### Type 2 — Document Store
```
key → JSON document (flexible schema per document)
```
**Examples:** MongoDB, CouchDB, Firestore
**Use when:** Product catalogs (each product has different attributes), CMS, user profiles
**Not for:** Complex joins across documents (expensive)

```json
{
  "_id": "product_1",
  "name": "iPhone",
  "specs": { "ram": "8GB", "storage": "256GB" },
  "tags": ["mobile", "electronics"]
}
```

---

#### Type 3 — Column-Family Store (Wide Column)
```
Row key → columns (but each row can have DIFFERENT columns)
```
**Examples:** Cassandra, HBase, BigTable
**Use when:** Time-series data, IoT sensor data, analytics, write-heavy workloads
**Not for:** Ad-hoc queries, frequent schema changes

```
row_key: "sensor_42"
columns: { "2026-12-11T10:00": 23.5, "2026-12-11T10:01": 23.7, ... }
```

---

#### Type 4 — Graph Database
```
Nodes (entities) + Edges (relationships) + Properties
```
**Examples:** Neo4j, ArangoDB, Amazon Neptune
**Use when:** Social networks, recommendation engines, fraud detection, knowledge graphs
**Not for:** Tabular data, aggregate analytics

```
(Kishor)-[:FOLLOWS]->(Rahul)
(Kishor)-[:PURCHASED]->(iPhone)
(iPhone)-[:BELONGS_TO]->(Electronics)
```

---

### NoSQL Summary

| Type | Best For | Example DB |
|---|---|---|
| Key-Value | Cache, session | Redis, DynamoDB |
| Document | Flexible records | MongoDB, Firestore |
| Column-Family | Time-series, analytics | Cassandra, HBase |
| Graph | Relationships, networks | Neo4j |

---

### BASE vs ACID

| | ACID (RDBMS) | BASE (NoSQL) |
|---|---|---|
| Full form | Atomicity, Consistency, Isolation, Durability | Basically Available, Soft state, Eventually consistent |
| Consistency | Immediate, strict | Eventual (nodes sync over time) |
| Availability | May refuse (to stay consistent) | Always responds |
| Transactions | Full ACID transactions | Limited or no transactions |
| Use case | Banking, inventory, orders | Social feeds, analytics, caching |

**Eventual Consistency example:**
You post on Instagram. Your friend in another country sees it 2 seconds later.
The system was **eventually consistent** — not immediately, but eventually everyone sees the same data.

> **Exam point:** NoSQL doesn't mean "no consistency" — it means "eventual consistency." Many NoSQL systems (MongoDB, Cassandra) now offer configurable consistency levels.

---

## 7. VIEWS & MATERIALIZED VIEWS

### Regular View
A **saved SELECT query** — no data stored, runs query fresh every time.

```sql
-- Create view: hides join complexity
CREATE OR REPLACE VIEW customer_order_summary AS
SELECT
    c.name AS customer,
    c.email,
    COUNT(o.id) AS total_orders,
    SUM(o.total) AS lifetime_spend
FROM customers c
LEFT JOIN orders o ON c.id = o.customer_id
GROUP BY c.id, c.name, c.email;

-- Use it like a table
SELECT * FROM customer_order_summary WHERE lifetime_spend > 100;
SELECT * FROM customer_order_summary ORDER BY lifetime_spend DESC LIMIT 5;

-- Drop view
DROP VIEW customer_order_summary;
```

**Uses of views:**
- Security: expose only certain columns to certain users
- Abstraction: hide complex joins from application
- Consistency: single source of truth for a common query

---

### Materialized View (PostgreSQL)
A view that **stores the result on disk**. Fast to query, but needs manual refresh.

```sql
-- Create materialized view (data is stored)
CREATE MATERIALIZED VIEW monthly_revenue AS
SELECT
    DATE_TRUNC('month', created_at) AS month,
    SUM(total) AS revenue
FROM orders
GROUP BY DATE_TRUNC('month', created_at);

-- Query it instantly (no joins/aggregation run — reads stored result)
SELECT * FROM monthly_revenue ORDER BY month;

-- Refresh when underlying data changes
REFRESH MATERIALIZED VIEW monthly_revenue;

-- Refresh without locking (old data still readable during refresh)
REFRESH MATERIALIZED VIEW CONCURRENTLY monthly_revenue;
-- Note: CONCURRENTLY requires a unique index on the materialized view
CREATE UNIQUE INDEX ON monthly_revenue(month);
```

**Regular View vs Materialized View:**
| | View | Materialized View |
|---|---|---|
| Data stored | No (runs live) | Yes (snapshot) |
| Speed | Slower (runs query) | Fast (reads stored) |
| Freshness | Always current | Stale until REFRESH |
| Use when | Small/fast queries | Expensive aggregations |

---

## 8. TRIGGERS IN ADBMS CONTEXT

### What is a Trigger?
A trigger **automatically executes a function** when a specified event (INSERT/UPDATE/DELETE) occurs on a table.

---

### Trigger for Audit Logging
Track every deletion from orders table.

```sql
-- Step 1: Create audit table
CREATE TABLE orders_audit (
    id BIGINT,
    customer_id BIGINT,
    total NUMERIC(10,2),
    status VARCHAR(20),
    deleted_at TIMESTAMPTZ DEFAULT NOW()
);

-- Step 2: Create trigger function
CREATE OR REPLACE FUNCTION log_deleted_order()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO orders_audit (id, customer_id, total, status)
    VALUES (OLD.id, OLD.customer_id, OLD.total, OLD.status);
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

-- Step 3: Attach trigger to table
CREATE TRIGGER trg_order_delete
AFTER DELETE ON orders
FOR EACH ROW
EXECUTE FUNCTION log_deleted_order();

-- Test it
DELETE FROM orders WHERE id = 6;
SELECT * FROM orders_audit; -- row appears here automatically
```

---

### Trigger for updated_at Auto-Update

```sql
-- Trigger function (reusable for any table)
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add updated_at column to orders
ALTER TABLE orders ADD COLUMN updated_at TIMESTAMPTZ;

-- Attach trigger
CREATE TRIGGER trg_orders_updated_at
BEFORE UPDATE ON orders
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

-- Test
UPDATE orders SET status = 'delivered' WHERE id = 1;
SELECT id, status, updated_at FROM orders WHERE id = 1; -- updated_at is auto-set
```

**BEFORE vs AFTER triggers:**
- `BEFORE`: runs before the operation. Can modify `NEW` values. Use to auto-set fields.
- `AFTER`: runs after the operation. Cannot modify the row. Use for audit logs, side effects.

**`NEW` vs `OLD`:**
- `NEW`: the new row being inserted/updated
- `OLD`: the old row being updated/deleted
- INSERT: only NEW available
- DELETE: only OLD available
- UPDATE: both NEW and OLD available

---

## 9. INTERVIEW Q&A — 20 Most Asked ADBMS Questions

---

**Q1: What is the difference between DELETE, TRUNCATE, and DROP?**

| | DELETE | TRUNCATE | DROP |
|---|---|---|---|
| What | Removes rows | Removes all rows | Removes entire table |
| WHERE clause | Yes | No | No |
| Rollback | Yes | Yes in PgSQL, No in MySQL | No |
| Resets identity | No | Yes (RESTART IDENTITY) | Table is gone |
| Triggers | Fires | Doesn't fire (by default) | Fires DROP trigger |
| Speed | Slow | Fast | Instant |

---

**Q2: What is the difference between WHERE and HAVING?**

- `WHERE` filters rows **before** grouping. Cannot use aggregate functions.
- `HAVING` filters groups **after** grouping. Can use aggregate functions.

```sql
-- Wrong:
SELECT customer_id, COUNT(*) FROM orders WHERE COUNT(*) > 2 GROUP BY customer_id;

-- Correct:
SELECT customer_id, COUNT(*) FROM orders GROUP BY customer_id HAVING COUNT(*) > 2;
```

---

**Q3: What is a primary key vs unique key vs foreign key?**

| | PRIMARY KEY | UNIQUE KEY | FOREIGN KEY |
|---|---|---|---|
| Uniqueness | Required | Required | Not required |
| NULL allowed | No | Yes (one NULL per column in PgSQL) | Yes |
| Count per table | Only one | Multiple allowed | Multiple allowed |
| Purpose | Identify row | Enforce uniqueness | Link to another table |

---

**Q4: What is an index and when would you NOT use one?**

An index is a data structure (B+ tree by default) that speeds up data retrieval.

Do NOT use when:
- Table is small (sequential scan is faster than index overhead)
- Column has low cardinality (boolean, gender — index doesn't help much)
- Column is updated very frequently (index must be updated too = slower writes)
- Too many indexes → INSERT/UPDATE/DELETE performance degrades

---

**Q5: What is MVCC and why does PostgreSQL use it?**

Multi-Version Concurrency Control. PostgreSQL keeps multiple versions of each row.
- Readers see the version as of their transaction start
- Writers create a new version (don't overwrite in-place)
- Result: **readers never block writers, writers never block readers**
- High read concurrency without locking
- Trade-off: dead tuples accumulate → need VACUUM

---

**Q6: What is a deadlock? How does PostgreSQL handle it?**

Deadlock = circular wait. T1 holds A waits for B, T2 holds B waits for A.

PostgreSQL automatically detects deadlocks using a wait-for graph. After `deadlock_timeout` (default 1s), one transaction is chosen as victim and aborted. The other proceeds.

Prevention: always acquire locks in the same order across all transactions.

---

**Q7: What are the ACID properties? Give one example of each failure.**

- **Atomicity failure:** Transfer debit succeeds, credit fails → money disappears
- **Consistency failure:** INSERT with negative quantity violates CHECK constraint
- **Isolation failure:** Lost update — two transactions both increment a counter, one increment is lost
- **Durability failure:** Transaction commits, power cuts, row not in DB on restart (without WAL)

---

**Q8: What is 2PL and what problem does it solve?**

Two-Phase Locking. Transactions must acquire all needed locks before releasing any.
- Growing phase: acquire locks
- Shrinking phase: release locks

Solves: conflict non-serializability (ensures schedule is conflict serializable).
Problem: can cause deadlocks (two txns waiting for each other's locks).

---

**Q9: Difference between INNER JOIN, LEFT JOIN, and FULL OUTER JOIN?**

```sql
INNER JOIN  → only matching rows from both tables
LEFT JOIN   → all rows from left + matching from right (NULL if no match on right)
RIGHT JOIN  → all rows from right + matching from left (NULL if no match on left)
FULL OUTER  → all rows from both (NULL where no match on either side)
             → MySQL doesn't support this natively (use LEFT UNION ALL RIGHT WHERE IS NULL)
```

---

**Q10: What is normalization? Up to which normal form is usually enough?**

Normalization = organizing tables to reduce redundancy and anomalies.

For most applications: **3NF is sufficient.**
- 3NF eliminates the most common anomalies
- BCNF is more strict but can break dependency preservation
- Beyond BCNF (4NF, 5NF) handles multi-valued dependencies — rare in practice

---

**Q11: What is a view vs a materialized view?**

- View = saved SQL query. Runs fresh every time. No data stored. Always current.
- Materialized view = saved result. Stored on disk. Fast. Must REFRESH to update.

Use materialized view for expensive aggregations (monthly reports, dashboards).

---

**Q12: What is the CAP theorem?**

A distributed system can only guarantee 2 of:
- **C**onsistency: every read returns most recent write
- **A**vailability: every request gets a response
- **P**artition tolerance: works despite network splits

Since network partitions are unavoidable in real distributed systems, the real choice is **CP vs AP**.

---

**Q13: What is ARIES? What are its three phases?**

ARIES = Algorithm for Recovery and Isolation Exploiting Semantics.

1. **Analysis:** Scan log forward from last checkpoint → find dirty pages + active transactions at crash
2. **Redo:** Replay ALL operations from earliest dirty page → restore exact pre-crash state
3. **Undo:** Reverse all uncommitted transactions backward

Key insight: Redo EVERYTHING first (repeats history), then Undo only incomplete transactions.

---

**Q14: What is the difference between clustered and non-clustered index?**

- **Clustered:** Table data physically ordered by this index. One per table. Range queries very fast.
- **Non-clustered:** Separate structure with pointers to rows. Multiple allowed. Slightly more overhead per lookup.

PostgreSQL achieves clustering via `CLUSTER table USING index` command.

---

**Q15: What is a trigger? When would you use one vs when would you not?**

Trigger = auto-executed function on INSERT/UPDATE/DELETE.

**Use:** Audit logging, auto-setting timestamps, enforcing complex business rules, maintaining denormalized data.

**Don't use:** For logic that belongs in application code (debugging triggers is hard), when performance is critical (triggers add overhead to every DML), when you need to test the logic easily.

---

**Q16: What is sharding? How is it different from replication?**

- **Sharding (Horizontal Partitioning):** Split rows across multiple servers. Each server holds a subset of data. Scales WRITE capacity.
- **Replication:** Copy the same data to multiple servers. Each server has all data. Scales READ capacity + availability.

Often used together: shard the data, then replicate each shard.

---

**Q17: When would you choose NoSQL over PostgreSQL?**

Choose NoSQL when:
- Schema is highly dynamic (each document/row has different structure)
- Massive write throughput needed (Cassandra handles millions of writes/second)
- Simple access patterns (always access by key — Redis)
- Graph relationships are core (Neo4j)
- Horizontal scaling is a primary requirement from day one

Choose PostgreSQL when:
- ACID transactions are needed (financial, inventory)
- Complex queries and joins are needed
- Schema is relatively stable
- Reporting/analytics required

---

**Q18: What is eventual consistency? Give a real-world example.**

A system is eventually consistent if, given no new updates, all replicas will EVENTUALLY converge to the same value.

**Example:** You update your profile photo on Twitter. Users in different regions may see your old photo for a few seconds to minutes. Eventually, all servers sync and everyone sees the new photo. No strong consistency — but acceptable for social media.

---

**Q19: What is the difference between a stored procedure and a function in PostgreSQL?**

| | Function | Stored Procedure |
|---|---|---|
| Call syntax | `SELECT func()` | `CALL proc()` |
| Returns value | Yes (must) | No (uses INOUT params) |
| Transaction control | Cannot (BEGIN/COMMIT/ROLLBACK not allowed) | Can (supports transaction control) |
| Use in SQL | Yes (in SELECT, WHERE, etc.) | No |
| When to use | Calculations, return values | Multi-step DML with transaction control |

---

**Q20: What happens if you don't have a WHERE clause in UPDATE or DELETE?**

Every row in the table is updated/deleted. No WHERE = affects ALL rows.

```sql
DELETE FROM orders;        -- deletes ALL orders
UPDATE products SET price = 0; -- sets ALL product prices to 0
```

Always test with a SELECT using the same WHERE condition before running UPDATE/DELETE in production:
```sql
-- Test first:
SELECT * FROM orders WHERE status = 'cancelled';
-- Then delete:
DELETE FROM orders WHERE status = 'cancelled';
```

---

## Quick Reference — Advanced Concepts

| Concept | One Line |
|---|---|
| B+ Tree | Balanced tree, all data in leaves, linked leaves, great for range |
| Hash Index | Direct lookup, equality only, no range queries |
| Clustered Index | Data physically sorted by this index |
| Composite Index | Multi-column index, leading column rule applies |
| EXPLAIN ANALYZE | Show plan + actual timing (must run the query) |
| Seq Scan | Full table scan (no index or small table) |
| Hash Join | Hash smaller table, probe with larger → O(n+m) |
| Buffer Pool | RAM cache for disk pages, goal >95% hit ratio |
| VACUUM | Clean dead tuples created by MVCC |
| READ COMMITTED | Default PgSQL isolation, allows non-repeatable reads |
| SERIALIZABLE | Strongest isolation, full transaction ordering |
| Horizontal shard | Split rows across servers |
| Vertical fragment | Split columns across servers |
| Replication | Copy data to multiple servers |
| CAP theorem | Pick 2 of: Consistency, Availability, Partition tolerance |
| 2PC | Distributed transaction protocol: Prepare → Commit/Abort |
| BASE | Eventually consistent, available, soft state (NoSQL) |
| Materialized View | Stored query result, needs REFRESH |
| BEFORE trigger | Can modify NEW before write |
| AFTER trigger | Cannot modify row, used for audit |
