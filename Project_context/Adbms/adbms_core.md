# ADBMS Core — File 1
### Transactions · ACID · Schedules · Concurrency · Recovery · Normalization
> Practice DB: shop_db | Every concept: theory → why → example → query → exam point

---

## 1. TRANSACTIONS

### What is a Transaction?
A transaction is a **unit of work** — a sequence of operations that must execute completely or not at all.

**Real example:** Customer places an order on shop_db.
```
1. Deduct stock from products
2. Insert into orders
3. Insert into order_items
4. Charge the customer
```
If step 3 crashes, steps 1 and 2 must be rolled back. The DB cannot be left in a half-done state.

### PostgreSQL — Basic Transaction
```sql
BEGIN;

    UPDATE products SET price = 899.99 WHERE id = 1;
    INSERT INTO orders (customer_id, total, status) VALUES (1, 899.99, 'pending');

COMMIT;
-- Both succeed together, or neither happens
```

```sql
BEGIN;

    UPDATE products SET price = 899.99 WHERE id = 1;
    -- something goes wrong
ROLLBACK;
-- price is NOT updated — rolled back to original
```

> **Exam point:** A transaction takes the DB from one **consistent state** to another. It is the unit of recovery and the unit of concurrency control.

---

## 2. ACID PROPERTIES

ACID is what makes a transaction reliable. Every serious RDBMS (MySQL, PostgreSQL, Oracle) guarantees ACID.

---

### A — Atomicity
**All or nothing.** Either every operation in the transaction succeeds, or none of them do.

**Example:** Transfer ₹500 from account A to account B.
```sql
BEGIN;
    UPDATE accounts SET balance = balance - 500 WHERE id = 1; -- debit A
    UPDATE accounts SET balance = balance + 500 WHERE id = 2; -- credit B
COMMIT;
```
If the second UPDATE fails — the first is rolled back. ₹500 is NOT lost in the air.

**How PgSQL ensures it:** Transaction log (WAL). On failure, it replays the log to undo partial work.

---

### C — Consistency
**DB goes from one valid state to another valid state.** All constraints, rules, and triggers must hold before and after the transaction.

**Example:** order_items has `CHECK (quantity > 0)`.
```sql
BEGIN;
    INSERT INTO order_items (order_id, product_id, quantity, unit_price)
    VALUES (1, 1, -5, 99.99); -- negative quantity — violates CHECK
COMMIT;
-- Transaction is ABORTED. DB stays consistent.
```
Consistency is enforced by: `NOT NULL`, `UNIQUE`, `CHECK`, `FOREIGN KEY`, application logic.

> **Exam point:** ACID's C is different from CAP's C. ACID C = DB rules not broken. CAP C = all nodes see same data.

---

### I — Isolation
**Concurrent transactions don't interfere with each other.** Each transaction sees a consistent snapshot — as if it ran alone.

**Without isolation (problem):**
```
T1 reads order total = 100
T2 reads order total = 100
T1 updates total = 150 → commits
T2 updates total = 120 → commits (overwrites T1's work) → LOST UPDATE
```

**With isolation:** T2 either sees T1's committed result or waits. Lost update is prevented.

PgSQL practical:
```sql
-- Session 1
BEGIN;
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT total FROM orders WHERE id = 1; -- reads 100

-- Session 2 (concurrent)
BEGIN;
UPDATE orders SET total = 200 WHERE id = 1;
COMMIT;

-- Session 1 continues
SELECT total FROM orders WHERE id = 1; -- still sees 100 (snapshot isolation)
COMMIT;
```

---

### D — Durability
**Once committed, data survives crashes.** Power goes off — data is still there when DB restarts.

**How PgSQL ensures it:** WAL (Write-Ahead Log). Every change is written to the log on disk BEFORE applying it. On restart, WAL is replayed.

```sql
BEGIN;
    INSERT INTO customers (name, email) VALUES ('Kishor', 'k@test.com');
COMMIT;
-- Even if server crashes 1 second after COMMIT, this row will be there on restart
```

---

### ACID Summary Table

| Property | Question it answers | Mechanism in PgSQL |
|---|---|---|
| Atomicity | Did all operations complete? | WAL + ROLLBACK |
| Consistency | Are all rules still valid? | Constraints + Triggers |
| Isolation | Did transactions interfere? | MVCC + Locks |
| Durability | Did committed data survive? | WAL (fsync) |

---

## 3. TRANSACTION STATES

A transaction moves through these states during its lifetime:

```
                  ┌─────────────┐
      BEGIN ──▶   │   ACTIVE    │  ── executing operations
                  └──────┬──────┘
                         │ last operation done
                         ▼
                  ┌──────────────────┐
                  │ PARTIALLY        │  ── done executing, not yet committed
                  │ COMMITTED        │
                  └──────┬───────────┘
              success ───┤─── failure (e.g. disk write fails)
                         │                    │
                         ▼                    ▼
                  ┌────────────┐      ┌────────────┐
                  │ COMMITTED  │      │   FAILED   │
                  └────────────┘      └─────┬──────┘
                                            │ rollback triggered
                                            ▼
                                     ┌────────────┐
                                     │  ABORTED   │  ── DB restored to before state
                                     └────────────┘
```

| State | Meaning |
|---|---|
| Active | Transaction is executing |
| Partially Committed | Last operation done, output in memory, not yet written to disk |
| Committed | All changes written, permanent |
| Failed | Error occurred, cannot proceed |
| Aborted | Rolled back, DB restored to pre-transaction state |

> **Exam point:** After Aborted, the system can either restart the transaction (if failure was not logical) or kill it (if logical error like bad input).

---

## 4. SCHEDULES & SERIALIZABILITY

### What is a Schedule?
When multiple transactions run **concurrently**, their operations are interleaved. A **schedule** is the order in which these interleaved operations execute.

**Serial Schedule:** T1 runs completely, then T2 runs completely. No interleaving.
```
T1: R(A) W(A) COMMIT
T2:                   R(B) W(B) COMMIT
```
Serial schedules are always correct — but slow (no concurrency).

**Concurrent Schedule:** Operations interleaved.
```
T1: R(A)      W(A)       COMMIT
T2:      R(B)       W(B)        COMMIT
```

### Serializable Schedule
A concurrent schedule is **serializable** if it produces the same result as SOME serial schedule of the same transactions.

Goal: allow concurrency (performance) while ensuring correctness (serializability).

---

### Conflict Serializability

Two operations **conflict** if:
1. They belong to **different** transactions
2. They access the **same data item**
3. At least one of them is a **WRITE**

| Pair | Conflict? |
|---|---|
| R(X) and R(X) | NO — both just reading |
| R(X) and W(X) | YES |
| W(X) and R(X) | YES |
| W(X) and W(X) | YES |

**Precedence Graph (Serialization Graph):**
- One node per transaction
- Draw edge Ti → Tj if Ti has a conflicting operation BEFORE Tj's conflicting operation
- If the graph has **no cycle** → schedule is conflict serializable → safe to execute

**Example:**
```
Schedule: R1(A), R2(B), W1(A), R2(A), W2(B)

T1 writes A before T2 reads A → edge T1 → T2
No edge T2 → T1
No cycle → Conflict Serializable ✓
```

> **Exam point:** Conflict serializable ⊂ View serializable ⊂ Serializable. Conflict serializable is what DBMS typically checks.

---

## 5. CONCURRENCY PROBLEMS

When transactions run concurrently WITHOUT proper control, these problems occur:

### Problem 1 — Dirty Read (WR Conflict)
T2 reads data written by T1 that **has not committed yet**. T1 then rolls back.

```
T1: W(X=50)
T2:          R(X) → reads 50 (dirty!)
T1:                  ROLLBACK → X goes back to original
T2: used wrong value → incorrect result
```
**shop_db example:** T1 updates order total to 999. T2 reads total (999) and sends invoice. T1 rolls back (payment failed). Invoice was wrong.

---

### Problem 2 — Lost Update (WW Conflict)
Both transactions read the same value, both update it. One update **overwrites** the other.

```
T1: R(stock=10)
T2: R(stock=10)
T1: W(stock=9)   -- sold 1 unit
T2: W(stock=8)   -- sold 2 units (read old value, wrote old-2)
-- Should be 7, but T1's write is lost
```

---

### Problem 3 — Non-Repeatable Read
T1 reads a value. T2 updates it. T1 reads again — **gets a different value**.

```
T1: R(price=100)
T2: W(price=200) COMMIT
T1: R(price=200) ← different from first read!
```

---

### Problem 4 — Phantom Read
T1 reads a set of rows matching a condition. T2 **inserts** a new row matching that condition. T1 reads again — **sees a new "phantom" row**.

```
T1: SELECT * FROM products WHERE price < 50 → 4 rows
T2: INSERT INTO products (name, price) VALUES ('New Item', 29.99) → COMMIT
T1: SELECT * FROM products WHERE price < 50 → 5 rows (phantom!)
```

---

## 6. CONCURRENCY CONTROL

### Lock-Based Protocol

**Shared Lock (S):** Read lock. Multiple transactions can hold it simultaneously.
**Exclusive Lock (X):** Write lock. Only ONE transaction can hold it. Blocks everyone else.

| Request \ Held | S Lock | X Lock |
|---|---|---|
| S Lock | Compatible ✓ | Conflict ✗ |
| X Lock | Conflict ✗ | Conflict ✗ |

---

### Two-Phase Locking (2PL)

Rule: A transaction has two phases.
1. **Growing Phase:** Acquire locks. Cannot release any lock.
2. **Shrinking Phase:** Release locks. Cannot acquire any new lock.

```
Growing ──────────────────► Lock Point ◄── Shrinking ────────────►
Acquire S(A), X(B), S(C)                  Release S(A), X(B), S(C)
```

**Lock Point** = moment all required locks are acquired. Transactions are ordered by lock point for serializability.

**Variants:**

| Type | Rule | Guarantees |
|---|---|---|
| Basic 2PL | Two phases as above | Conflict serializability |
| Strict 2PL | Hold X locks until commit/abort | No dirty reads + cascading aborts prevented |
| Rigorous 2PL | Hold ALL locks (S + X) until commit/abort | Strongest guarantee |

> **PostgreSQL uses MVCC (see below), not 2PL. But 2PL is fundamental exam theory.**

---

### MVCC — Multi-Version Concurrency Control (How PostgreSQL Actually Works)

Instead of locking readers, PostgreSQL **keeps multiple versions** of each row.

- Writers create a **new version** of a row (don't overwrite)
- Readers see the version that was **committed before their transaction started**
- Readers never block writers. Writers never block readers.

```
Row X history:
  Version 1: price=100 (committed by T1 at time 10)
  Version 2: price=200 (committed by T2 at time 20)

T3 starts at time 15:
  Sees Version 1 (price=100) — T2 hadn't committed yet when T3 started
```

PgSQL practical:
```sql
-- PgSQL shows transaction IDs (xmin, xmax) — versioning under the hood
SELECT xmin, xmax, name, price FROM products WHERE id = 1;
-- xmin = txid that created this version
-- xmax = txid that deleted/updated this version (0 if current)
```

> **Exam point:** MVCC solves dirty reads and non-repeatable reads without locking readers. That's why PostgreSQL has high read concurrency.

---

## 7. DEADLOCK

### What is Deadlock?
Two or more transactions **wait for each other** to release locks — circular wait. Nobody can proceed.

```
T1 holds lock on products row 1, wants lock on orders row 5
T2 holds lock on orders row 5, wants lock on products row 1

T1 waits for T2 → T2 waits for T1 → DEADLOCK
```

**shop_db example:**
```sql
-- Session 1 (T1)
BEGIN;
UPDATE products SET price = 100 WHERE id = 1;  -- holds lock on product 1
-- now wants to update order 5...

-- Session 2 (T2) — runs at same time
BEGIN;
UPDATE orders SET total = 200 WHERE id = 5;    -- holds lock on order 5
UPDATE products SET price = 150 WHERE id = 1;  -- WAITS for T1 to release product 1

-- Session 1 continues
UPDATE orders SET total = 300 WHERE id = 5;    -- WAITS for T2 to release order 5

-- DEADLOCK: T1 waits for T2, T2 waits for T1
-- PostgreSQL detects this and kills one transaction automatically
```

### Wait-For Graph
Directed graph. Edge Ti → Tj means "Ti is waiting for Tj."
If the graph has a **cycle** → deadlock exists.

```
T1 → T2 → T3 → T1  (cycle = deadlock)
```

### Deadlock Detection
Periodically check wait-for graph for cycles.
PostgreSQL does this automatically (`deadlock_timeout` default = 1 second).
When detected: kills one transaction (the "victim"), the other proceeds.

### Deadlock Prevention Schemes

**Wait-Die (non-preemptive):**
- Older transaction (lower timestamp) **waits**
- Younger transaction (higher timestamp) **dies** (rolls back)
- Old waits for young, young dies if it needs what old has

**Wound-Wait (preemptive):**
- Older transaction **wounds** (preempts/kills) younger
- Younger transaction **waits** for older
- Old kills young, young waits for old

| Scheme | Older needs what Younger holds | Younger needs what Older holds |
|---|---|---|
| Wait-Die | Older WAITS | Younger DIES |
| Wound-Wait | Older WOUNDS younger | Younger WAITS |

> **Exam point:** In both schemes, the older transaction always gets priority. This prevents starvation. Rolled-back transactions restart with their ORIGINAL timestamp to avoid perpetual youth.

---

## 8. RECOVERY

### Why Recovery is Needed
Failures happen:
- **Transaction failure:** Logic error, deadlock victim
- **System failure:** Power cut, OS crash (memory lost, disk OK)
- **Media failure:** Disk crash (data lost)

Recovery ensures: committed transactions survive, uncommitted ones are undone.

---

### Write-Ahead Logging (WAL)

**Rule:** Before writing any change to the actual database, write it to the log first.

Log records:
```
<T1, START>
<T1, products.price, OLD=999.99, NEW=899.99>   -- before & after values
<T1, COMMIT>
```

PostgreSQL WAL location: `pg_wal/` directory. Every change goes here before the data file.

```sql
-- Check WAL config in PostgreSQL
SHOW wal_level;        -- minimal / replica / logical
SHOW synchronous_commit;  -- on = wait for WAL to disk before COMMIT returns
```

---

### Undo and Redo

**Undo:** Roll back uncommitted changes (transaction failed mid-way).
Uses OLD values from log.

**Redo:** Re-apply committed changes that didn't make it to disk before crash.
Uses NEW values from log.

**Which transactions need what after crash:**

| Transaction state at crash | Action |
|---|---|
| Committed, changes on disk | Nothing needed |
| Committed, changes NOT on disk | REDO |
| Not committed (partial) | UNDO |

---

### Checkpoints
**Problem:** On recovery, we might have to scan the entire log from the beginning — could be huge.

**Solution:** Checkpoint = periodic "sync point" where:
1. All dirty buffer pages are flushed to disk
2. A `<CHECKPOINT>` record is written to log

On recovery: start scan from **last checkpoint**, not from beginning.

```sql
-- PostgreSQL: force a checkpoint
CHECKPOINT;

-- Check last checkpoint time
SELECT pg_last_checkpoint() as last_checkpoint_time;
```

---

### ARIES Algorithm (Most Important Recovery Algorithm)

ARIES = **A**lgorithm for **R**ecovery and **I**solation **E**xploiting **S**emantics

Three passes on the log after a crash:

#### Pass 1 — Analysis
- Scan log forward from last checkpoint
- Find: which transactions were active at crash time
- Find: which pages were dirty (modified but not flushed to disk)
- Output: **Dirty Page Table** + **Active Transaction Table**

#### Pass 2 — Redo
- Scan log forward from the **earliest dirty page**
- Redo ALL operations (even for transactions that will be undone)
- Goal: **Repeat history** — restore DB to exact state at crash moment

#### Pass 3 — Undo
- Scan log **backward**
- Undo all operations of transactions that were **not committed** at crash time
- Writes **Compensation Log Records (CLR)** as it undoes (for crash-during-recovery safety)

```
Crash ──────────────────────────────────────────────────► Recovery
        Analysis: find dirty pages + active txns
                  Redo: repeat history forward
                            Undo: roll back incomplete txns
```

> **Exam point:** ARIES repeats history during Redo before undoing. This simplifies recovery logic and handles nested crashes. The key insight: redo EVERYTHING first, then undo only what wasn't committed.

---

## 9. NORMALIZATION

### Why Normalize?
An unnormalized table has **anomalies** — problems when inserting, updating, or deleting.

**Bad table (un-normalized):**
```
OrderDetails(order_id, customer_name, customer_email, product_name, product_price, category_name)
```

| order_id | customer_name | customer_email | product_name | price | category |
|---|---|---|---|---|---|
| 1 | Kishor | k@test.com | iPhone | 999 | Electronics |
| 2 | Kishor | k@test.com | Jeans | 50 | Clothing |
| 3 | Rahul | r@test.com | iPhone | 999 | Electronics |

**Anomalies:**
- **Insert anomaly:** Can't add a new category without an order
- **Delete anomaly:** Deleting order 3 loses info that Rahul existed
- **Update anomaly:** If iPhone price changes, must update EVERY row — miss one = inconsistency

---

### Functional Dependency (FD)

X → Y means: if two rows have the same X, they must have the same Y.
X **determines** Y. X is the **determinant**.

```
customer_email → customer_name   (email determines name)
product_name → product_price     (product name determines price)
order_id, product_name → quantity (composite key determines quantity)
```

**Trivial FD:** X → Y where Y ⊆ X (Y is part of X). Always holds, not interesting.
**Non-trivial FD:** Y is NOT a subset of X. These are what we care about.

**Closure of FD set (F+):** All FDs that can be derived from a given set F using Armstrong's Axioms:
- **Reflexivity:** If Y ⊆ X then X → Y
- **Augmentation:** If X → Y then XZ → YZ
- **Transitivity:** If X → Y and Y → Z then X → Z

---

### First Normal Form (1NF)
**Rule:** Every column must have **atomic (indivisible) values**. No repeating groups. Each row must be unique.

**Violation:**
```
products: id=1, name='iPhone', tags='electronics, mobile, apple'
-- 'tags' is multi-valued — not atomic
```

**Fix:** Separate table for tags, or one tag per row.

```sql
-- Check atomicity: PostgreSQL arrays technically violate strict 1NF
-- Use a separate table for multi-valued attributes
CREATE TABLE product_tags (product_id BIGINT, tag VARCHAR(50));
```

---

### Second Normal Form (2NF)
**Rule:** Must be in 1NF + **no partial dependencies**. Every non-key attribute must depend on the WHOLE primary key (not just part of it).

Only relevant when the primary key is **composite**.

**Violation:**
```
OrderDetails(order_id, product_id, quantity, product_name, product_price)
PK = (order_id, product_id)

product_name → depends on product_id ONLY (partial dependency — not the whole PK)
product_price → depends on product_id ONLY (partial dependency)
quantity → depends on (order_id, product_id) BOTH ✓ (full dependency)
```

**Fix:** Split into two tables:
```sql
-- order_items: only fully-dependent attributes
CREATE TABLE order_items (order_id BIGINT, product_id BIGINT, quantity INT);

-- products: attributes that depend on product_id alone
CREATE TABLE products (id BIGINT PRIMARY KEY, name VARCHAR(100), price NUMERIC(10,2));
```

---

### Third Normal Form (3NF)
**Rule:** Must be in 2NF + **no transitive dependencies**. Non-key attributes must NOT depend on other non-key attributes.

**Violation:**
```
Customers(customer_id, customer_name, zip_code, city, state)
PK = customer_id

zip_code → city, state  (transitive: customer_id → zip_code → city/state)
customer_id → zip_code ✓ (direct)
city, state depend on zip_code, not directly on customer_id
```

**Fix:**
```sql
CREATE TABLE customers (id BIGINT PRIMARY KEY, name VARCHAR(100), zip_code VARCHAR(10));
CREATE TABLE zip_codes (zip_code VARCHAR(10) PRIMARY KEY, city VARCHAR(100), state VARCHAR(50));
```

---

### Boyce-Codd Normal Form (BCNF)
**Rule:** Must be in 3NF + for EVERY functional dependency X → Y, **X must be a superkey**.

Stricter than 3NF. Eliminates ALL anomalies based on FDs.

**Violation (a 3NF table that violates BCNF):**
```
CourseInstructor(student_id, course_id, instructor)
PK = (student_id, course_id)
FD: instructor → course_id  (one instructor teaches one course)

Here: instructor is NOT a superkey, but instructor → course_id holds
→ BCNF violation
```

**3NF vs BCNF trade-off:**
| | 3NF | BCNF |
|---|---|---|
| Lossless decomposition | Always achievable | Always achievable |
| Dependency preservation | Always achievable | NOT always achievable |
| Anomaly elimination | Partial | Complete |

> **Exam point:** BCNF is preferred when anomaly elimination matters more than dependency preservation. 3NF is preferred when dependency preservation is critical.

---

### Lossless Decomposition
When you split a table, you must be able to **reconstruct the original** by joining the pieces back.

A decomposition of R into R1 and R2 is **lossless** if:
- R1 ∩ R2 → R1 (the common attribute is a key of R1), OR
- R1 ∩ R2 → R2 (the common attribute is a key of R2)

**shop_db example:**
```
products decomposed into:
  products(id, name, price, category_id)
  category(id, name)

Common attribute: category_id in products = id in category
category.id is PK of category → lossless ✓
JOIN restores original: products JOIN category ON category_id = id
```

---

### Normalization Summary

| Form | Removes |
|---|---|
| 1NF | Multi-valued, non-atomic attributes |
| 2NF | Partial dependencies (non-key on part of composite PK) |
| 3NF | Transitive dependencies (non-key → non-key) |
| BCNF | All FD anomalies (every determinant must be superkey) |

---

### Our shop_db — Is it Normalized?

```
category(id, name)
  → 1NF ✓, 2NF ✓, 3NF ✓, BCNF ✓

products(id, name, price, category_id → FK)
  → 1NF ✓ (atomic), 2NF ✓ (single PK, no partial dep), 3NF ✓, BCNF ✓

customers(id, name, email)
  → BCNF ✓

orders(id, customer_id, total, status, created_at)
  → 3NF ✓ (total is computed but stored — acceptable denormalization for performance)

order_items(id, order_id, product_id, quantity, unit_price)
  → 2NF ✓ (all non-key attrs depend on full PK), BCNF ✓
```

`shop_db` is well-normalized. The `total` in `orders` is a **controlled denormalization** — avoids recalculating SUM every query.

---

## Quick Reference — Core Concepts

| Concept | One Line |
|---|---|
| Transaction | Unit of work: all or nothing |
| ACID | Guarantees that make transactions reliable |
| Atomicity | All ops complete or none do |
| Consistency | DB rules always hold |
| Isolation | Concurrent txns don't interfere |
| Durability | Committed data survives crashes |
| Serial Schedule | Txns run one after another |
| Serializable | Concurrent schedule = equivalent to some serial schedule |
| Conflict | Two ops on same item, different txns, at least one write |
| 2PL | Acquire all locks before releasing any |
| MVCC | Multiple row versions — readers don't block writers |
| Deadlock | Circular wait — nobody can proceed |
| Wait-Die | Old waits, young dies |
| Wound-Wait | Old wounds young, young waits |
| WAL | Write log before writing data |
| ARIES | Analysis → Redo → Undo |
| 1NF | Atomic values |
| 2NF | No partial FDs |
| 3NF | No transitive FDs |
| BCNF | Every determinant is a superkey |
