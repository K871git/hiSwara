-- ============================================================
-- hiSwara — PostgreSQL vs MySQL: Practical Problem-Solving
-- File: pgsql_mysql_practicalapproach.sql
-- Purpose: Interview prep + real-world SQL patterns
--          Every problem shown in both MySQL and PostgreSQL
-- Tables used: users, vocabulary, user_vocabulary,
--              translations, user_translations,
--              chat_sessions, chat_messages
-- ============================================================


-- ============================================================
-- SECTION 0 — MASTER CHEATSHEET (MySQL vs PostgreSQL)
-- ============================================================

-- ┌─────────────────────────────┬──────────────────────┬──────────────────────┐
-- │ Operation                   │ MySQL                │ PostgreSQL           │
-- ├─────────────────────────────┼──────────────────────┼──────────────────────┤
-- │ Auto increment              │ AUTO_INCREMENT        │ SERIAL / GENERATED   │
-- │ Current time                │ NOW()                │ NOW()  (same)        │
-- │ Current date                │ CURDATE()            │ CURRENT_DATE         │
-- │ Show tables                 │ SHOW TABLES          │ \dt  or info_schema  │
-- │ Describe table              │ DESCRIBE users       │ \d users             │
-- │ Case-insensitive search     │ LIKE (default)       │ ILIKE                │
-- │ NULL fallback               │ IFNULL(a, b)         │ COALESCE(a, b)       │
-- │ Last inserted id            │ LAST_INSERT_ID()     │ lastval() / RETURNING│
-- │ String concat               │ CONCAT(a, b)         │ a || b  or CONCAT    │
-- │ Format date                 │ DATE_FORMAT(d,'%Y')  │ TO_CHAR(d,'YYYY')    │
-- │ Date arithmetic             │ DATE_ADD(d,INTERVAL) │ d + INTERVAL '7 days'│
-- │ Interval syntax             │ INTERVAL 7 DAY       │ INTERVAL '7 days'    │
-- │ Duplicate handling          │ ON DUPLICATE KEY     │ ON CONFLICT          │
-- │ Update value reference      │ VALUES(col)          │ EXCLUDED.col         │
-- │ Regex match                 │ REGEXP 'pattern'     │ ~ 'pattern'          │
-- │ Regex case-insensitive      │ REGEXP               │ ~* 'pattern'         │
-- │ Random                      │ RAND()               │ RANDOM()             │
-- │ Top N rows                  │ LIMIT N              │ LIMIT N  (same)      │
-- │ Offset rows                 │ LIMIT 10 OFFSET 5    │ LIMIT 10 OFFSET 5    │
-- │ Get part of date            │ YEAR(d), MONTH(d)    │ EXTRACT(YEAR FROM d) │
-- │ Truncate to day/month       │ DATE(d)              │ DATE_TRUNC('day', d) │
-- │ Transaction start           │ START TRANSACTION    │ BEGIN                │
-- │ Check constraint enforced   │ MySQL 8+ only        │ Always               │
-- │ GROUP BY strictness         │ Flexible             │ Strict (all cols)    │
-- │ Row count after query       │ ROW_COUNT()          │ GET DIAGNOSTICS      │
-- │ Table size                  │ information_schema   │ pg_total_relation_size│
-- └─────────────────────────────┴──────────────────────┴──────────────────────┘


-- ============================================================
-- SECTION 1 — CRUD FUNDAMENTALS
-- ============================================================


-- ─────────────────────────────────────────
-- 1.1 SELECT with conditions
-- ─────────────────────────────────────────
-- Both MySQL and PostgreSQL: identical syntax

-- Get all users registered after a date:
SELECT id, name, email, created_at
FROM users
WHERE created_at > '2026-12-01'
ORDER BY created_at DESC;

-- Get users with native_language = marathi (case-insensitive search):
-- MySQL  : WHERE native_language = 'marathi'  (case-insensitive by default)
-- PgSQL  : WHERE LOWER(native_language) = 'marathi'
--          or:  WHERE native_language ILIKE 'marathi'
SELECT * FROM users WHERE LOWER(native_language) = 'marathi';

-- BETWEEN (both identical):
SELECT * FROM vocabulary WHERE date BETWEEN '2026-12-01' AND '2026-12-31';

-- IN list:
SELECT * FROM vocabulary WHERE category IN ('greeting', 'daily', 'learning');

-- NOT IN:
SELECT * FROM users WHERE id NOT IN (1, 2, 3);

-- LIKE pattern matching:
-- MySQL  : LIKE (case-insensitive default), % = any chars, _ = one char
-- PgSQL  : LIKE (case-sensitive), ILIKE (case-insensitive)
-- MySQL  :
SELECT * FROM users WHERE name LIKE 'K%';     -- names starting with K

-- PgSQL exact equivalent:
SELECT * FROM users WHERE name ILIKE 'k%';    -- case-insensitive start with k


-- ─────────────────────────────────────────
-- 1.2 INSERT patterns
-- ─────────────────────────────────────────

-- Basic INSERT (identical):
INSERT INTO vocabulary (word, marathi_meaning, example_sentence, pronunciation_hint, date)
VALUES ('Gratitude', 'कृतज्ञता', 'Show gratitude for small things.', 'grat-i-tood', '2026-12-07');

-- INSERT multiple rows at once (identical):
INSERT INTO vocabulary (word, marathi_meaning, example_sentence, pronunciation_hint, date)
VALUES
  ('Patience', 'धीर',    'Patience is a virtue.',         'pay-shens',  '2026-12-08'),
  ('Wisdom',   'शहाणपण', 'Wisdom comes with experience.', 'wiz-dom',    '2026-12-09');

-- INSERT and get back the new row:
-- MySQL  : INSERT ... ; then SELECT LAST_INSERT_ID();  (two queries)
-- PgSQL  : INSERT ... RETURNING id, created_at;        (one query)

-- MySQL:
-- INSERT INTO users (name, email, password_hash) VALUES ('Test', 'a@b.com', 'hash');
-- SELECT LAST_INSERT_ID();

-- PgSQL (cleaner — one round trip):
INSERT INTO users (name, email, password_hash)
VALUES ('Test User', 'test@example.com', '$2b$10$hash')
RETURNING id, name, created_at;


-- ─────────────────────────────────────────
-- 1.3 UPDATE patterns
-- ─────────────────────────────────────────

-- Basic UPDATE (identical):
UPDATE users SET name = 'Kishor G' WHERE id = 1;

-- UPDATE multiple columns:
UPDATE users
SET name = 'Kishor G', native_language = 'marathi'
WHERE id = 1;

-- UPDATE with RETURNING (PgSQL only):
-- MySQL  : UPDATE ... ; then SELECT ... (two queries)
-- PgSQL  :
UPDATE users
SET name = 'Kishor G'
WHERE id = 1
RETURNING id, name, updated_at;

-- UPDATE based on condition from another table (UPDATE with JOIN):
-- MySQL  :
-- UPDATE users u
-- JOIN user_vocabulary uv ON u.id = uv.user_id
-- SET u.name = CONCAT(u.name, ' ★')
-- WHERE uv.user_id IS NOT NULL;

-- PgSQL  : uses FROM instead of JOIN
UPDATE users
SET name = name || ' ★'
FROM user_vocabulary uv
WHERE users.id = uv.user_id;

-- UPDATE with subquery:
-- Set all users who have learned at least 3 words to 'advanced' level
-- (hypothetical column for the example)
-- MySQL  :
-- UPDATE users SET level = 'advanced'
-- WHERE id IN (SELECT user_id FROM user_vocabulary GROUP BY user_id HAVING COUNT(*) >= 3);

-- PgSQL  : same syntax works, plus cleaner alternative with EXISTS:
UPDATE users
SET native_language = 'marathi'  -- just an example
WHERE EXISTS (
  SELECT 1 FROM user_vocabulary
  WHERE user_vocabulary.user_id = users.id
  GROUP BY user_id
  HAVING COUNT(*) >= 3
);


-- ─────────────────────────────────────────
-- 1.4 DELETE patterns
-- ─────────────────────────────────────────

-- Basic DELETE (identical):
DELETE FROM users WHERE email = 'test@example.com';

-- DELETE with subquery:
-- Delete users who have never logged a translation:
-- MySQL  :
-- DELETE FROM users
-- WHERE id NOT IN (SELECT DISTINCT user_id FROM user_translations);

-- PgSQL  : same syntax works. Also supports USING (like UPDATE FROM):
DELETE FROM users
WHERE NOT EXISTS (
  SELECT 1 FROM user_translations
  WHERE user_translations.user_id = users.id
);

-- DELETE with JOIN (MySQL style):
-- MySQL  : DELETE u FROM users u LEFT JOIN user_translations ut ON u.id = ut.user_id WHERE ut.id IS NULL;

-- PgSQL  : uses USING:
DELETE FROM users
USING users u
LEFT JOIN user_translations ut ON u.id = ut.user_id
WHERE ut.id IS NULL;
-- Note: Use CASCADE in DB design to avoid manual cleanup


-- ============================================================
-- SECTION 2 — JOIN MASTERY
-- ============================================================


-- ─────────────────────────────────────────
-- 2.1 JOIN types visualized
-- ─────────────────────────────────────────
-- users: [1=Kishor, 2=Anjali, 3=Rahul]
-- user_vocabulary: [user_id=1 word_id=1, user_id=1 word_id=2, user_id=2 word_id=1]
-- Note: Rahul (3) has NOT learned any word

-- INNER JOIN — only rows that match in BOTH tables:
-- Returns: Kishor (1), Kishor (1), Anjali (2) — Rahul excluded (no words)
SELECT u.name, v.word
FROM users u
INNER JOIN user_vocabulary uv ON u.id = uv.user_id
INNER JOIN vocabulary v ON uv.vocabulary_id = v.id;

-- LEFT JOIN — ALL rows from left (users) + matches from right:
-- Returns: Kishor (1), Kishor (1), Anjali (2), Rahul (NULL) — Rahul included with NULL
SELECT u.name, v.word
FROM users u
LEFT JOIN user_vocabulary uv ON u.id = uv.user_id
LEFT JOIN vocabulary v ON uv.vocabulary_id = v.id;

-- RIGHT JOIN — ALL rows from right (user_vocabulary) + matches from left:
-- Rarely used — just reverse the tables and use LEFT JOIN instead
-- MySQL  : RIGHT JOIN (available)
-- PgSQL  : RIGHT JOIN (available but just flip and use LEFT JOIN)

-- FULL OUTER JOIN — ALL rows from BOTH tables:
-- MySQL  : No FULL OUTER JOIN! Workaround needed
-- PgSQL  : FULL OUTER JOIN natively supported

-- MySQL workaround:
-- SELECT * FROM users u LEFT JOIN user_vocabulary uv ON u.id = uv.user_id
-- UNION
-- SELECT * FROM users u RIGHT JOIN user_vocabulary uv ON u.id = uv.user_id;

-- PgSQL (clean):
SELECT u.name, uv.vocabulary_id
FROM users u
FULL OUTER JOIN user_vocabulary uv ON u.id = uv.user_id;

-- CROSS JOIN — every combination of rows (cartesian product):
-- Useful for generating all possible combinations
-- Both MySQL and PgSQL: same syntax
SELECT u.name, v.word AS potential_match
FROM users u
CROSS JOIN vocabulary v;
-- Returns: every user × every word (3 users × 5 words = 15 rows)

-- SELF JOIN — table joins with itself:
-- Example: users table where manager_id references users.id
-- (hypothetical column for the example)
-- Both identical:
-- SELECT e.name AS employee, m.name AS manager
-- FROM users e
-- LEFT JOIN users m ON e.manager_id = m.id;


-- ─────────────────────────────────────────
-- 2.2 Multi-table JOIN
-- ─────────────────────────────────────────
-- Get user name + all words they learned + when they learned:
SELECT
  u.name,
  v.word,
  v.marathi_meaning,
  uv.learned_at
FROM users u
INNER JOIN user_vocabulary uv ON u.id = uv.user_id
INNER JOIN vocabulary v ON uv.vocabulary_id = v.id
ORDER BY u.name, uv.learned_at;

-- Get user translation history with phrase details:
SELECT
  u.name,
  ut.query_text,
  ut.result_text,
  ut.direction,
  COALESCE(t.category, 'deleted') AS category,  -- handles NULL if translation deleted
  ut.created_at
FROM users u
INNER JOIN user_translations ut ON u.id = ut.user_id
LEFT JOIN translations t ON ut.translation_id = t.id   -- LEFT: translation might be deleted
ORDER BY ut.created_at DESC;


-- ─────────────────────────────────────────
-- 2.3 Find rows with NO match (classic interview question)
-- ─────────────────────────────────────────
-- "Find users who have NOT learned any vocabulary word"

-- Method 1: LEFT JOIN + IS NULL (most common — works in both)
SELECT u.id, u.name, u.email
FROM users u
LEFT JOIN user_vocabulary uv ON u.id = uv.user_id
WHERE uv.id IS NULL;
-- How it works: LEFT JOIN includes all users, uv.id is NULL for users with no matches

-- Method 2: NOT IN subquery (works in both — beware of NULL in subquery)
SELECT id, name FROM users
WHERE id NOT IN (SELECT DISTINCT user_id FROM user_vocabulary);
-- WARNING: If user_vocabulary has a NULL user_id, NOT IN returns nothing!
-- Safer to use NOT EXISTS or LEFT JOIN method

-- Method 3: NOT EXISTS (safest — works in both):
SELECT id, name FROM users u
WHERE NOT EXISTS (
  SELECT 1 FROM user_vocabulary WHERE user_id = u.id
);
-- SELECT 1: we don't care about the value, just if a row exists


-- ============================================================
-- SECTION 3 — AGGREGATIONS & GROUP BY
-- ============================================================


-- ─────────────────────────────────────────
-- 3.1 Basic aggregation (identical in both)
-- ─────────────────────────────────────────
-- COUNT, SUM, AVG, MIN, MAX — same in both MySQL and PostgreSQL

-- Count users per native language:
SELECT native_language, COUNT(*) AS user_count
FROM users
GROUP BY native_language
ORDER BY user_count DESC;

-- Count words learned per user:
SELECT user_id, COUNT(*) AS words_learned
FROM user_vocabulary
GROUP BY user_id
ORDER BY words_learned DESC;

-- Count translations per direction:
SELECT direction, COUNT(*) AS total
FROM user_translations
GROUP BY direction;

-- Count messages per role:
SELECT role, COUNT(*) AS total
FROM chat_messages
GROUP BY role;


-- ─────────────────────────────────────────
-- 3.2 HAVING — filter AFTER aggregation
-- ─────────────────────────────────────────
-- WHERE filters rows BEFORE aggregation
-- HAVING filters groups AFTER aggregation
-- Both MySQL and PostgreSQL: same syntax

-- Users who have learned MORE than 2 words:
SELECT user_id, COUNT(*) AS words_learned
FROM user_vocabulary
GROUP BY user_id
HAVING COUNT(*) > 2;        -- HAVING, not WHERE (operates on aggregated result)

-- Wrong way (would error):
-- SELECT user_id, COUNT(*) AS total FROM user_vocabulary
-- WHERE total > 2  ← ERROR: 'total' doesn't exist at WHERE evaluation time
-- GROUP BY user_id;

-- Combined WHERE + GROUP BY + HAVING:
-- Users who learned words AFTER Dec 1 AND learned more than 1 word:
SELECT user_id, COUNT(*) AS recent_words
FROM user_vocabulary
WHERE learned_at > '2026-12-01'   -- filter ROWS first
GROUP BY user_id
HAVING COUNT(*) > 1               -- then filter GROUPS
ORDER BY recent_words DESC;


-- ─────────────────────────────────────────
-- 3.3 GROUP BY strictness difference
-- ─────────────────────────────────────────
-- This is a KEY interview point about MySQL vs PostgreSQL

-- MySQL is FLEXIBLE (non-standard):
-- SELECT user_id, name, COUNT(*)  ← MySQL allows 'name' even though it's not in GROUP BY
-- FROM users GROUP BY user_id;    ← Only primary key in GROUP BY

-- PostgreSQL is STRICT (SQL standard):
-- SELECT user_id, name, COUNT(*)  ← ERROR: 'name' must be in GROUP BY
-- FROM users GROUP BY user_id;

-- PostgreSQL: ALL non-aggregated SELECT columns MUST be in GROUP BY
SELECT
  u.id,
  u.name,          -- must be in GROUP BY
  u.email,         -- must be in GROUP BY
  COUNT(uv.id) AS words_learned
FROM users u
LEFT JOIN user_vocabulary uv ON u.id = uv.user_id
GROUP BY u.id, u.name, u.email    -- all three listed
ORDER BY words_learned DESC;


-- ─────────────────────────────────────────
-- 3.4 COUNT variations (both identical)
-- ─────────────────────────────────────────
-- COUNT(*) = count all rows (including NULLs)
-- COUNT(col) = count non-NULL values in that column
-- COUNT(DISTINCT col) = count unique non-NULL values

SELECT
  COUNT(*)                        AS total_messages,
  COUNT(content)                  AS messages_with_content,  -- same here, content NOT NULL
  COUNT(DISTINCT session_id)      AS unique_sessions,
  COUNT(DISTINCT role)            AS distinct_roles          -- should be 2
FROM chat_messages;


-- ============================================================
-- SECTION 4 — CLASSIC INTERVIEW PROBLEMS
-- ============================================================


-- ─────────────────────────────────────────
-- 4.1 Find the Nth highest value
-- ─────────────────────────────────────────
-- "Find the user who learned the 2nd most words"

-- Method 1: Subquery (works in both MySQL and PostgreSQL)
SELECT user_id, COUNT(*) AS word_count
FROM user_vocabulary
GROUP BY user_id
ORDER BY word_count DESC
LIMIT 1 OFFSET 1;              -- OFFSET 1 = skip 1 row (the highest) → get 2nd
-- OFFSET 0 = 1st, OFFSET 1 = 2nd, OFFSET 2 = 3rd, etc.

-- Method 2: Window function (MySQL 8+, all PgSQL versions)
SELECT * FROM (
  SELECT
    user_id,
    COUNT(*) AS word_count,
    DENSE_RANK() OVER (ORDER BY COUNT(*) DESC) AS rnk
  FROM user_vocabulary
  GROUP BY user_id
) ranked
WHERE rnk = 2;      -- change to any N

-- DENSE_RANK vs RANK vs ROW_NUMBER for Nth highest:
-- ROW_NUMBER : 1,2,3,4 — always unique; ties broken arbitrarily
-- RANK       : 1,2,2,4 — ties share rank; next rank has a gap
-- DENSE_RANK : 1,2,2,3 — ties share rank; NO gap (best for "Nth highest" problems)
-- For "2nd highest", DENSE_RANK = 2 gives the actual 2nd highest value


-- ─────────────────────────────────────────
-- 4.2 Find duplicate rows
-- ─────────────────────────────────────────
-- "Find duplicate emails in users table"

-- Method 1: GROUP BY + HAVING COUNT > 1 (both MySQL and PostgreSQL)
SELECT email, COUNT(*) AS occurrences
FROM users
GROUP BY email
HAVING COUNT(*) > 1;

-- Get the full rows that are duplicates:
SELECT u.*
FROM users u
INNER JOIN (
  SELECT email FROM users GROUP BY email HAVING COUNT(*) > 1
) dups ON u.email = dups.email;

-- Find duplicate (user_id, vocabulary_id) in user_vocabulary:
SELECT user_id, vocabulary_id, COUNT(*) AS count
FROM user_vocabulary
GROUP BY user_id, vocabulary_id
HAVING COUNT(*) > 1;


-- ─────────────────────────────────────────
-- 4.3 Delete duplicates — keep only one
-- ─────────────────────────────────────────
-- Keep the row with the LOWEST id, delete the rest

-- PgSQL (cleanest — uses ctid: PostgreSQL internal row identifier):
DELETE FROM users
WHERE id NOT IN (
  SELECT MIN(id)
  FROM users
  GROUP BY email     -- group by the duplicate column
);

-- MySQL equivalent (MySQL doesn't have ctid):
-- DELETE u1 FROM users u1
-- INNER JOIN users u2
-- WHERE u1.id > u2.id AND u1.email = u2.email;

-- PgSQL alternative using CTE (very readable):
WITH duplicates AS (
  SELECT id,
         ROW_NUMBER() OVER (PARTITION BY email ORDER BY id) AS rn
  FROM users
)
DELETE FROM users
WHERE id IN (
  SELECT id FROM duplicates WHERE rn > 1  -- rn=1 is kept, rn > 1 is deleted
);
-- ROW_NUMBER PARTITION BY email: numbers rows within each email group
-- rn=1 = first (lowest id), rn=2,3... = duplicates to delete


-- ─────────────────────────────────────────
-- 4.4 Get the most recent record per group
-- ─────────────────────────────────────────
-- "Get the last message in each chat session"
-- Classic problem: latest order per customer, latest status per ticket, etc.

-- Method 1: Subquery with MAX (both MySQL and PostgreSQL)
SELECT cm.*
FROM chat_messages cm
INNER JOIN (
  SELECT session_id, MAX(created_at) AS latest
  FROM chat_messages
  GROUP BY session_id
) latest ON cm.session_id = latest.session_id
         AND cm.created_at = latest.latest;

-- Method 2: Window function ROW_NUMBER (MySQL 8+, all PgSQL)
SELECT * FROM (
  SELECT *,
    ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY created_at DESC) AS rn
  FROM chat_messages
) ranked
WHERE rn = 1;
-- PARTITION BY session_id = restart numbering for each session
-- ORDER BY created_at DESC = most recent gets rn=1
-- WHERE rn = 1 = keep only the latest

-- Method 3: LEFT JOIN (classic — works in all MySQL versions and PgSQL)
-- "Get messages that have no newer message in the same session"
SELECT cm1.*
FROM chat_messages cm1
LEFT JOIN chat_messages cm2
  ON cm1.session_id = cm2.session_id
  AND cm1.created_at < cm2.created_at   -- cm2 is newer than cm1
WHERE cm2.id IS NULL;                   -- no newer message exists → cm1 is the latest


-- ─────────────────────────────────────────
-- 4.5 Running Total (Cumulative Sum)
-- ─────────────────────────────────────────
-- "Show words learned by each user, with running total"
-- MySQL 8+ and PostgreSQL: same window function syntax

SELECT
  user_id,
  vocabulary_id,
  learned_at,
  COUNT(*) OVER (
    PARTITION BY user_id          -- restart count for each user
    ORDER BY learned_at           -- order matters for running total
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
  ) AS running_total
FROM user_vocabulary
ORDER BY user_id, learned_at;

-- ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW:
--   = "from the first row of this partition to the current row"
--   This is the standard frame for a running total
--   Short form: SUM() OVER (PARTITION BY ... ORDER BY ...) also works
--   (default frame when ORDER BY is specified is RANGE UNBOUNDED PRECEDING)

-- Simpler running total (cumulative count of translations per user per day):
SELECT
  user_id,
  created_at::date AS day,
  COUNT(*) AS daily_count,
  SUM(COUNT(*)) OVER (
    PARTITION BY user_id
    ORDER BY created_at::date
  ) AS cumulative_total
FROM user_translations
GROUP BY user_id, created_at::date
ORDER BY user_id, day;


-- ─────────────────────────────────────────
-- 4.6 Rows that exist in one table but not another
-- ─────────────────────────────────────────
-- "Find vocabulary words nobody has learned yet"

-- Method 1: LEFT JOIN + IS NULL (both):
SELECT v.id, v.word, v.date
FROM vocabulary v
LEFT JOIN user_vocabulary uv ON v.id = uv.vocabulary_id
WHERE uv.id IS NULL;

-- Method 2: NOT EXISTS (both):
SELECT id, word FROM vocabulary v
WHERE NOT EXISTS (
  SELECT 1 FROM user_vocabulary WHERE vocabulary_id = v.id
);

-- Method 3: EXCEPT (set operation) — PgSQL native, MySQL 8+ uses EXCEPT too
-- MySQL < 8: use NOT IN or NOT EXISTS instead
SELECT id FROM vocabulary
EXCEPT
SELECT DISTINCT vocabulary_id FROM user_vocabulary;
-- EXCEPT = rows in first query that are NOT in second query
-- MySQL equivalent: MINUS (Oracle) or NOT IN / NOT EXISTS


-- ─────────────────────────────────────────
-- 4.7 Pivot: Rows to Columns
-- ─────────────────────────────────────────
-- "Show count of translations per direction, side by side"
-- Original: direction | count
-- Pivoted : mr_to_en | en_to_mr (two columns, one row per user)

-- MySQL (uses IF or CASE):
-- SELECT
--   user_id,
--   SUM(IF(direction='mr-en', 1, 0)) AS mr_to_en,
--   SUM(IF(direction='en-mr', 1, 0)) AS en_to_mr
-- FROM user_translations GROUP BY user_id;

-- PgSQL (uses CASE WHEN — more standard):
SELECT
  user_id,
  SUM(CASE WHEN direction = 'mr-en' THEN 1 ELSE 0 END) AS mr_to_en,
  SUM(CASE WHEN direction = 'en-mr' THEN 1 ELSE 0 END) AS en_to_mr
FROM user_translations
GROUP BY user_id
ORDER BY user_id;

-- PgSQL also has crosstab() in tablefunc extension (not in MySQL):
-- CREATE EXTENSION IF NOT EXISTS tablefunc;
-- But CASE WHEN approach is simpler and more portable


-- ─────────────────────────────────────────
-- 4.8 Consecutive days / Streak detection
-- ─────────────────────────────────────────
-- "Find the longest consecutive learning streak for user 1"

-- Step 1: Get all distinct active dates for user
WITH active_days AS (
  SELECT DISTINCT learned_at::date AS active_date
  FROM user_vocabulary
  WHERE user_id = 1
),
-- Step 2: Assign group numbers using the gaps-and-islands technique
-- Subtract ROW_NUMBER from the date — consecutive dates give the same result
-- MySQL 8+: same CTE syntax
grouped AS (
  SELECT
    active_date,
    active_date - ROW_NUMBER() OVER (ORDER BY active_date) * INTERVAL '1 day' AS grp
    -- MySQL: active_date - INTERVAL ROW_NUMBER() OVER (...) DAY
    -- PgSQL: active_date - ROW_NUMBER()::int * INTERVAL '1 day'
  FROM active_days
)
-- Step 3: Count rows per group = streak length
SELECT
  MIN(active_date) AS streak_start,
  MAX(active_date) AS streak_end,
  COUNT(*) AS streak_length
FROM grouped
GROUP BY grp
ORDER BY streak_length DESC
LIMIT 1;  -- longest streak

-- MySQL version of the interval subtraction:
-- active_date - INTERVAL (ROW_NUMBER() OVER (ORDER BY active_date)) DAY


-- ─────────────────────────────────────────
-- 4.9 Percentage of total
-- ─────────────────────────────────────────
-- "What % of all translations does each user account for?"

-- MySQL:
-- SELECT user_id,
--   COUNT(*) AS my_count,
--   ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM user_translations), 2) AS percentage
-- FROM user_translations GROUP BY user_id;

-- PgSQL (also works with window function — more efficient):
SELECT
  user_id,
  COUNT(*) AS my_count,
  ROUND(
    COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),   -- SUM OVER () = total across all rows
    2
  ) AS percentage
FROM user_translations
GROUP BY user_id
ORDER BY percentage DESC;

-- SUM(COUNT(*)) OVER () — window function without PARTITION BY:
--   = sum across ALL groups (the grand total)
--   Each row divides its count by the grand total → percentage
-- ROUND(x, 2) = round to 2 decimal places (identical in both)


-- ─────────────────────────────────────────
-- 4.10 Users who did A but NOT B
-- ─────────────────────────────────────────
-- "Find users who used the translator but have NOT started a chat"

-- Method 1: LEFT JOIN + IS NULL (both):
SELECT DISTINCT u.id, u.name
FROM users u
INNER JOIN user_translations ut ON u.id = ut.user_id      -- HAS translations
LEFT JOIN chat_sessions cs ON u.id = cs.user_id            -- LEFT: might have no chat
WHERE cs.id IS NULL;                                        -- no chat session found

-- Method 2: NOT EXISTS (both):
SELECT id, name FROM users u
WHERE EXISTS (
  SELECT 1 FROM user_translations WHERE user_id = u.id     -- has done translation
)
AND NOT EXISTS (
  SELECT 1 FROM chat_sessions WHERE user_id = u.id         -- has NOT done chat
);

-- Method 3: EXCEPT (PgSQL native, MySQL 8+):
SELECT DISTINCT user_id FROM user_translations
EXCEPT
SELECT DISTINCT user_id FROM chat_sessions;


-- ─────────────────────────────────────────
-- 4.11 Top N per group
-- ─────────────────────────────────────────
-- "Get the top 2 most used translation categories per user"

-- Window function approach (MySQL 8+, all PgSQL):
SELECT * FROM (
  SELECT
    user_id,
    COALESCE(t.category, 'unknown') AS category,
    COUNT(*) AS usage_count,
    ROW_NUMBER() OVER (
      PARTITION BY ut.user_id              -- restart numbering per user
      ORDER BY COUNT(*) DESC               -- most used category gets rn=1
    ) AS rn
  FROM user_translations ut
  LEFT JOIN translations t ON ut.translation_id = t.id
  GROUP BY ut.user_id, t.category
) ranked
WHERE rn <= 2;    -- top 2 per user (change to any N)


-- ─────────────────────────────────────────
-- 4.12 Self JOIN — hierarchical / comparison
-- ─────────────────────────────────────────
-- "Find pairs of users who learned the same vocabulary word"
-- (users table joined with itself via shared vocabulary)

SELECT
  u1.name AS user_1,
  u2.name AS user_2,
  v.word  AS shared_word
FROM user_vocabulary uv1
INNER JOIN user_vocabulary uv2
  ON uv1.vocabulary_id = uv2.vocabulary_id
  AND uv1.user_id < uv2.user_id          -- prevent (A,B) and (B,A) duplicates
INNER JOIN users u1 ON uv1.user_id = u1.id
INNER JOIN users u2 ON uv2.user_id = u2.id
INNER JOIN vocabulary v ON uv1.vocabulary_id = v.id;

-- u1.user_id < u2.user_id is the classic trick for self joins:
-- Without it you'd get (Kishor, Anjali) AND (Anjali, Kishor)
-- < ensures each pair only appears once


-- ─────────────────────────────────────────
-- 4.13 Pagination
-- ─────────────────────────────────────────
-- "Get page 3 of translations (10 per page)"
-- MySQL and PostgreSQL: identical LIMIT + OFFSET syntax

-- Page formula: OFFSET = (page_number - 1) * page_size
-- Page 1: LIMIT 10 OFFSET 0
-- Page 2: LIMIT 10 OFFSET 10
-- Page 3: LIMIT 10 OFFSET 20

SELECT id, query_text, result_text, created_at
FROM user_translations
WHERE user_id = 1
ORDER BY created_at DESC
LIMIT 10
OFFSET 20;    -- (3-1) * 10 = 20

-- Include total count for frontend pagination UI:
-- MySQL  : SQL_CALC_FOUND_ROWS + FOUND_ROWS() (deprecated in MySQL 8)
-- PgSQL  : Use window COUNT or run a separate COUNT query

-- PgSQL total count in same query:
SELECT
  id,
  query_text,
  result_text,
  created_at,
  COUNT(*) OVER () AS total_count      -- total across ALL rows (before LIMIT)
FROM user_translations
WHERE user_id = 1
ORDER BY created_at DESC
LIMIT 10
OFFSET 20;
-- total_count is the same on every row — use first row's value in app


-- ─────────────────────────────────────────
-- 4.14 Conditional aggregation (FILTER vs CASE WHEN)
-- ─────────────────────────────────────────
-- "Count user messages and AI messages separately per session"

-- MySQL (use CASE WHEN inside SUM):
-- SELECT session_id,
--   SUM(CASE WHEN role='user' THEN 1 ELSE 0 END) AS user_messages,
--   SUM(CASE WHEN role='assistant' THEN 1 ELSE 0 END) AS ai_messages
-- FROM chat_messages GROUP BY session_id;

-- PgSQL has a cleaner FILTER clause (SQL standard, MySQL doesn't support):
SELECT
  session_id,
  COUNT(*) FILTER (WHERE role = 'user')      AS user_messages,
  COUNT(*) FILTER (WHERE role = 'assistant') AS ai_messages,
  COUNT(*)                                   AS total_messages
FROM chat_messages
GROUP BY session_id
ORDER BY total_messages DESC;

-- FILTER (WHERE condition): counts only rows matching the condition
-- Much cleaner than CASE WHEN — PgSQL exclusive feature


-- ─────────────────────────────────────────
-- 4.15 UPSERT — Insert or Update
-- ─────────────────────────────────────────
-- "Track last seen date per user — insert first time, update on return"

-- MySQL:
-- INSERT INTO user_progress (user_id, last_active_date)
-- VALUES (1, CURDATE())
-- ON DUPLICATE KEY UPDATE last_active_date = VALUES(last_active_date);

-- PgSQL:
INSERT INTO user_progress (user_id, last_active_date, updated_at)
VALUES (1, CURRENT_DATE, NOW())
ON CONFLICT (user_id)
DO UPDATE SET
  last_active_date = EXCLUDED.last_active_date,
  updated_at       = EXCLUDED.updated_at;

-- EXCLUDED table (PgSQL):
--   When conflict occurs, EXCLUDED holds the VALUES that were attempted
--   EXCLUDED.last_active_date = CURRENT_DATE from the INSERT above
--   This is cleaner than MySQL's VALUES() function (also deprecated in MySQL 8.0.20)

-- PgSQL also supports DO NOTHING (ignore if conflict):
INSERT INTO user_vocabulary (user_id, vocabulary_id)
VALUES (1, 3)
ON CONFLICT (user_id, vocabulary_id) DO NOTHING;


-- ============================================================
-- SECTION 5 — WINDOW FUNCTIONS IN DEPTH
-- ============================================================
-- MySQL 8+ and PostgreSQL: same syntax
-- PostgreSQL has more window functions available


-- ─────────────────────────────────────────
-- 5.1 ROW_NUMBER, RANK, DENSE_RANK
-- ─────────────────────────────────────────
-- Rank users by words learned — show all three to see the difference:

SELECT
  u.name,
  COUNT(uv.id) AS words_learned,
  ROW_NUMBER() OVER (ORDER BY COUNT(uv.id) DESC) AS row_num,    -- 1,2,3,4 always unique
  RANK()       OVER (ORDER BY COUNT(uv.id) DESC) AS rank_val,   -- 1,2,2,4 gap after tie
  DENSE_RANK() OVER (ORDER BY COUNT(uv.id) DESC) AS dense_rnk   -- 1,2,2,3 no gap
FROM users u
LEFT JOIN user_vocabulary uv ON u.id = uv.user_id
GROUP BY u.id, u.name
ORDER BY words_learned DESC;

-- When to use which:
-- ROW_NUMBER  → pagination, unique sequential numbering, pick exactly 1 per group
-- RANK        → sports ranking (tied positions leave gap: 1,2,2,4)
-- DENSE_RANK  → Nth highest value problem (no gaps: 1,2,2,3)


-- ─────────────────────────────────────────
-- 5.2 LAG and LEAD — access previous/next row
-- ─────────────────────────────────────────
-- MySQL 8+, PostgreSQL: same syntax
-- LAG: access the PREVIOUS row's value
-- LEAD: access the NEXT row's value

-- For each translation, show days since last translation:
SELECT
  user_id,
  created_at::date AS translation_date,
  LAG(created_at::date) OVER (
    PARTITION BY user_id
    ORDER BY created_at
  ) AS previous_date,
  created_at::date - LAG(created_at::date) OVER (
    PARTITION BY user_id
    ORDER BY created_at
  ) AS days_since_last
FROM user_translations
ORDER BY user_id, translation_date;

-- LAG(col, n, default):
--   col     = column to look at
--   n       = how many rows back (default 1)
--   default = value to use when no previous row exists (NULL otherwise)
-- MySQL  : LAG(created_at, 1, NULL) OVER (...)
-- PgSQL  : same syntax


-- ─────────────────────────────────────────
-- 5.3 FIRST_VALUE and LAST_VALUE
-- ─────────────────────────────────────────
-- Get each user's first word learned alongside every row:

SELECT
  user_id,
  vocabulary_id,
  learned_at,
  FIRST_VALUE(vocabulary_id) OVER (
    PARTITION BY user_id
    ORDER BY learned_at
    ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
  ) AS first_word_learned
FROM user_vocabulary
ORDER BY user_id, learned_at;

-- ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING:
-- = "look at the entire partition"
-- Needed for LAST_VALUE especially (default frame excludes rows after current)
-- LAST_VALUE default frame: ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
-- Without the full frame, LAST_VALUE just returns the current row's value

SELECT
  user_id,
  vocabulary_id,
  learned_at,
  LAST_VALUE(vocabulary_id) OVER (
    PARTITION BY user_id
    ORDER BY learned_at
    ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING  -- important!
  ) AS most_recent_word
FROM user_vocabulary
ORDER BY user_id, learned_at;


-- ─────────────────────────────────────────
-- 5.4 NTILE — divide rows into buckets
-- ─────────────────────────────────────────
-- MySQL 8+, PostgreSQL: same syntax
-- Divide users into 4 activity quartiles based on words learned:

SELECT
  u.name,
  COUNT(uv.id) AS words,
  NTILE(4) OVER (ORDER BY COUNT(uv.id)) AS quartile
  -- quartile 1 = bottom 25%, quartile 4 = top 25%
FROM users u
LEFT JOIN user_vocabulary uv ON u.id = uv.user_id
GROUP BY u.id, u.name;


-- ============================================================
-- SECTION 6 — DATE & TIME OPERATIONS
-- ============================================================


-- ─────────────────────────────────────────
-- 6.1 Current date and time
-- ─────────────────────────────────────────
-- MySQL  : NOW() = datetime, CURDATE() = date, CURTIME() = time
-- PgSQL  : NOW() = timestamp, CURRENT_DATE = date, CURRENT_TIME = time

SELECT NOW();              -- both: current timestamp
SELECT CURRENT_DATE;       -- PgSQL; MySQL: SELECT CURDATE();
SELECT CURRENT_TIME;       -- PgSQL; MySQL: SELECT CURTIME();


-- ─────────────────────────────────────────
-- 6.2 Date arithmetic
-- ─────────────────────────────────────────
-- MySQL  : DATE_ADD(date, INTERVAL 7 DAY)
-- PgSQL  : date + INTERVAL '7 days'

-- Add days:
-- MySQL  : SELECT DATE_ADD(CURDATE(), INTERVAL 7 DAY);
-- PgSQL  :
SELECT CURRENT_DATE + INTERVAL '7 days';
SELECT CURRENT_DATE + INTERVAL '1 month';
SELECT CURRENT_DATE + INTERVAL '1 year 2 months 3 days';

-- Subtract:
-- MySQL  : SELECT DATE_SUB(NOW(), INTERVAL 30 DAY);
-- PgSQL  :
SELECT NOW() - INTERVAL '30 days';

-- Difference between dates:
-- MySQL  : DATEDIFF(d1, d2) = integer days
-- PgSQL  : (d1::date - d2::date) = integer days
SELECT
  (NOW()::date - created_at::date) AS days_since_registration
FROM users
WHERE id = 1;


-- ─────────────────────────────────────────
-- 6.3 Extract parts of a date
-- ─────────────────────────────────────────
-- MySQL  : YEAR(d), MONTH(d), DAY(d), HOUR(d), MINUTE(d), WEEKDAY(d)
-- PgSQL  : EXTRACT(YEAR FROM d), EXTRACT(MONTH FROM d), etc.

SELECT
  EXTRACT(YEAR  FROM created_at) AS year,
  EXTRACT(MONTH FROM created_at) AS month,
  EXTRACT(DAY   FROM created_at) AS day,
  EXTRACT(HOUR  FROM created_at) AS hour,
  EXTRACT(DOW   FROM created_at) AS day_of_week   -- 0=Sunday, 6=Saturday
FROM users
WHERE id = 1;

-- MySQL equivalents:
-- YEAR(created_at), MONTH(created_at), DAY(created_at), HOUR(created_at), WEEKDAY(created_at)


-- ─────────────────────────────────────────
-- 6.4 Truncate dates (group by day/month/year)
-- ─────────────────────────────────────────
-- MySQL  : DATE(ts) = truncate to day
-- PgSQL  : DATE_TRUNC('day', ts) = truncate to day

-- Group translations by month:
-- MySQL  : GROUP BY DATE_FORMAT(created_at, '%Y-%m')
-- PgSQL  :
SELECT
  DATE_TRUNC('month', created_at) AS month,
  COUNT(*) AS translations
FROM user_translations
GROUP BY DATE_TRUNC('month', created_at)
ORDER BY month;

-- DATE_TRUNC levels: 'microseconds','milliseconds','second','minute','hour',
--                    'day','week','month','quarter','year','decade','century'


-- ─────────────────────────────────────────
-- 6.5 Format dates as strings
-- ─────────────────────────────────────────
-- MySQL  : DATE_FORMAT(d, '%d %M %Y')   → "02 December 2026"
-- PgSQL  : TO_CHAR(d, 'DD Month YYYY')  → "02 December 2026"

SELECT TO_CHAR(created_at, 'DD Month YYYY')   AS long_date  FROM users WHERE id = 1;
SELECT TO_CHAR(created_at, 'YYYY-MM-DD')      AS iso_date   FROM users WHERE id = 1;
SELECT TO_CHAR(created_at, 'HH24:MI:SS')      AS time_only  FROM users WHERE id = 1;
SELECT TO_CHAR(created_at, 'Day, DD Mon YYYY') AS full_date FROM users WHERE id = 1;

-- PgSQL format codes:
-- YYYY=4-digit year, YY=2-digit, MM=month num, Month=full name, Mon=abbrev
-- DD=day, Day=full name, HH24=24hr, HH12=12hr, MI=minutes, SS=seconds
-- MySQL uses: %Y=%Y, %m=month, %M=month name, %d=day, %H=24hr, %i=min, %S=sec


-- ─────────────────────────────────────────
-- 6.6 Last N days / weeks / months
-- ─────────────────────────────────────────
-- MySQL  : WHERE created_at >= NOW() - INTERVAL 7 DAY
-- PgSQL  : WHERE created_at >= NOW() - INTERVAL '7 days'

-- Last 7 days:
SELECT * FROM user_translations
WHERE created_at >= NOW() - INTERVAL '7 days'
ORDER BY created_at DESC;

-- This week (from Monday):
-- MySQL  : WHERE YEARWEEK(created_at) = YEARWEEK(NOW())
-- PgSQL  :
SELECT * FROM user_translations
WHERE created_at >= DATE_TRUNC('week', NOW());

-- This month:
SELECT * FROM user_translations
WHERE created_at >= DATE_TRUNC('month', NOW());


-- ─────────────────────────────────────────
-- 6.7 GENERATE_SERIES — fill in missing dates (PgSQL only)
-- ─────────────────────────────────────────
-- MySQL has no equivalent — requires a "numbers" table or calendar table
-- PgSQL: GENERATE_SERIES generates a sequence

-- Show all days in December with translation count (including 0 for missing days):
SELECT
  g.day::date,
  COUNT(ut.id) AS translation_count
FROM
  GENERATE_SERIES(
    '2026-12-01'::date,
    '2026-12-31'::date,
    '1 day'::interval
  ) AS g(day)
LEFT JOIN user_translations ut
  ON ut.created_at::date = g.day::date
  AND ut.user_id = 1
GROUP BY g.day
ORDER BY g.day;

-- GENERATE_SERIES(start, stop, step) generates a sequence
-- Without it, days with 0 translations would be missing from results
-- MySQL workaround: create a calendar table or use a recursive CTE


-- ============================================================
-- SECTION 7 — STRING FUNCTIONS
-- ============================================================


-- ─────────────────────────────────────────
-- 7.1 String comparison
-- ─────────────────────────────────────────
-- MySQL  : LIKE (case-insensitive default), = (case-insensitive)
-- PgSQL  : LIKE (case-sensitive), ILIKE (case-insensitive), = (case-sensitive)

-- Exact match, case-insensitive:
-- MySQL  : WHERE word = 'confidence'   (matches 'Confidence' too)
-- PgSQL  : WHERE LOWER(word) = 'confidence'
--          or:  WHERE word ILIKE 'confidence'

-- Pattern match:
-- MySQL  : WHERE word LIKE '%conf%'
-- PgSQL  : WHERE word ILIKE '%conf%'   (case-insensitive)

-- Regex match:
-- MySQL  : WHERE word REGEXP '^[A-Z]'   (starts with uppercase)
-- PgSQL  : WHERE word ~ '^[A-Z]'        (~ = case-sensitive regex)
--          WHERE word ~* '^[a-z]'       (~* = case-insensitive regex)
SELECT * FROM vocabulary WHERE word ~ '^[A-Z]';    -- starts with uppercase letter


-- ─────────────────────────────────────────
-- 7.2 String manipulation
-- ─────────────────────────────────────────
-- CONCAT:
-- MySQL  : CONCAT(a, b, c)   (NULL + anything = NULL)
-- PgSQL  : a || b || c       (NULL || anything = NULL in SQL standard)
--          CONCAT(a, b, c)   (NULL treated as empty string in PgSQL CONCAT)

SELECT name || ' <' || email || '>' AS display FROM users;    -- PgSQL style
SELECT CONCAT(name, ' <', email, '>') AS display FROM users;  -- both styles

-- UPPER / LOWER / TRIM (identical in both):
SELECT UPPER(word), LOWER(word), TRIM('  hello  ') FROM vocabulary LIMIT 1;

-- LENGTH (character count):
-- MySQL  : LENGTH = byte count, CHAR_LENGTH = character count (use for UTF-8)
-- PgSQL  : LENGTH = character count always
SELECT word, LENGTH(word) AS char_count FROM vocabulary;

-- SUBSTRING:
-- MySQL  : SUBSTRING(str, start, length) — start is 1-based
-- PgSQL  : SUBSTRING(str FROM start FOR length)  — also SUBSTR(str, start, length)
-- MySQL  :
-- SELECT SUBSTRING(word, 1, 3) FROM vocabulary;  -- first 3 chars

-- PgSQL:
SELECT SUBSTRING(word FROM 1 FOR 3) FROM vocabulary;  -- same result
SELECT SUBSTR(word, 1, 3) FROM vocabulary;             -- MySQL-style also works

-- REPLACE (identical):
SELECT REPLACE(word, 'e', 'E') FROM vocabulary;

-- SPLIT_PART (PgSQL only — splits string by delimiter):
-- MySQL equivalent: SUBSTRING_INDEX(str, delim, count)
-- MySQL  : SUBSTRING_INDEX('mr-en', '-', 1)   → 'mr'
-- PgSQL  : SPLIT_PART('mr-en', '-', 1)         → 'mr'   (1-based position)
SELECT SPLIT_PART(direction, '-', 1) AS from_lang FROM user_translations LIMIT 1;

-- POSITION / INSTR (find substring):
-- MySQL  : INSTR(str, substr)
-- PgSQL  : POSITION(substr IN str)
SELECT POSITION('conf' IN 'Confidence') AS pos;    -- returns 1 (1-based)


-- ─────────────────────────────────────────
-- 7.3 NULL-safe operations
-- ─────────────────────────────────────────
-- COALESCE returns first non-NULL value (both MySQL and PostgreSQL):
SELECT COALESCE(NULL, NULL, 'third', 'fourth');  -- returns 'third'

-- NULLIF returns NULL if two values are equal (both):
SELECT NULLIF('marathi', 'marathi');   -- returns NULL
SELECT NULLIF('hindi',   'marathi');   -- returns 'hindi'

-- Use case: prevent division by zero:
SELECT words_learned / NULLIF(chat_messages_sent, 0) AS ratio
FROM user_progress;
-- If chat_messages_sent = 0 → NULLIF returns NULL → division returns NULL (not error)

-- MySQL IFNULL vs PgSQL COALESCE:
-- MySQL  : IFNULL(col, 'default')    — 2 args only
-- PgSQL  : COALESCE(col, 'default')  — multiple args, returns first non-null
SELECT COALESCE(title, 'Untitled Session') FROM chat_sessions;


-- ============================================================
-- SECTION 8 — PERFORMANCE & INDEXES
-- ============================================================


-- ─────────────────────────────────────────
-- 8.1 When to add an index
-- ─────────────────────────────────────────
-- Add index on columns used in:
-- WHERE col = val     → equality filter
-- WHERE col > val     → range filter
-- JOIN ON col         → foreign keys always benefit from index
-- ORDER BY col        → sort
-- GROUP BY col        → grouping

-- Without index: DB scans every row (full table scan)
-- With index: DB jumps to matching rows (index seek) — much faster on large tables

-- Index on foreign key columns (should always exist):
-- MySQL  : CREATE INDEX idx_name ON table(col);
-- PgSQL  : CREATE INDEX idx_name ON table(col);  (same)
--          CREATE INDEX CONCURRENTLY (safe on live DB — no write lock)

CREATE INDEX IF NOT EXISTS idx_uv_user_id    ON user_vocabulary(user_id);
CREATE INDEX IF NOT EXISTS idx_uv_vocab_id   ON user_vocabulary(vocabulary_id);
CREATE INDEX IF NOT EXISTS idx_ut_user_id    ON user_translations(user_id);
CREATE INDEX IF NOT EXISTS idx_cs_user_id    ON chat_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_cm_session_id ON chat_messages(session_id);

-- Composite index (covers multiple columns in a WHERE clause):
CREATE INDEX IF NOT EXISTS idx_cm_session_role
  ON chat_messages(session_id, role);
-- Useful for: WHERE session_id = 1 AND role = 'user'
-- Column order matters: most selective column first


-- ─────────────────────────────────────────
-- 8.2 EXPLAIN — see the query plan
-- ─────────────────────────────────────────
-- MySQL  : EXPLAIN SELECT ...        → shows query plan
--          EXPLAIN ANALYZE SELECT... → runs query + shows actual stats
-- PgSQL  : EXPLAIN SELECT ...        → shows planned cost
--          EXPLAIN ANALYZE SELECT... → runs query + shows actual time + rows

-- Check if index is being used:
EXPLAIN ANALYZE
SELECT * FROM user_vocabulary WHERE user_id = 1;

-- Look for:
-- "Seq Scan"   → full table scan (bad if table is large)
-- "Index Scan" → using index (good)
-- "Bitmap Index Scan" → PgSQL specific, uses index bitmap (good)
-- "cost=X..Y" → estimated cost (Y = total cost)
-- "actual time=X..Y" → real execution time in ms


-- ─────────────────────────────────────────
-- 8.3 VACUUM and ANALYZE (PostgreSQL only)
-- ─────────────────────────────────────────
-- MySQL auto-manages this internally
-- PgSQL needs periodic VACUUM to reclaim dead rows and update stats

-- VACUUM: reclaims storage from deleted/updated rows
-- ANALYZE: updates statistics used by query planner
-- VACUUM ANALYZE: both in one go (run this if queries suddenly get slower)

VACUUM ANALYZE users;           -- maintenance on users table
VACUUM ANALYZE user_vocabulary; -- after bulk inserts/deletes

-- Check table sizes:
SELECT
  relname AS table_name,
  pg_size_pretty(pg_total_relation_size(relid)) AS total_size,
  pg_size_pretty(pg_relation_size(relid)) AS table_size,
  n_live_tup AS live_rows,
  n_dead_tup AS dead_rows
FROM pg_stat_user_tables
ORDER BY pg_total_relation_size(relid) DESC;


-- ============================================================
-- SECTION 9 — TRANSACTIONS
-- ============================================================


-- ─────────────────────────────────────────
-- 9.1 Basic transaction
-- ─────────────────────────────────────────
-- MySQL  : START TRANSACTION; ... COMMIT; or ROLLBACK;
-- PgSQL  : BEGIN; ... COMMIT; or ROLLBACK;

-- Example: Register user AND create welcome chat session atomically
-- If either INSERT fails → ROLLBACK undoes both
BEGIN;

  -- Step 1: Insert user
  INSERT INTO users (name, email, password_hash)
  VALUES ('New User', 'newuser@example.com', '$2b$10$hash')
  RETURNING id;    -- PgSQL returns new user id

  -- Step 2: Create their first chat session using new user's id
  -- (In practice, app code captures the RETURNING id above and uses it here)
  INSERT INTO chat_sessions (user_id, title)
  VALUES (currval('users_id_seq'), 'Welcome Session');
  -- currval('sequence_name') = current value of a sequence (last used in this session)
  -- MySQL equivalent: LAST_INSERT_ID()

COMMIT;
-- If anything between BEGIN and COMMIT failed, ROLLBACK would fire

-- currval vs lastval:
-- currval('users_id_seq') → value from SPECIFIC sequence
-- lastval()               → value from WHICHEVER sequence was used last
-- lastval() is risky if multiple sequences are used in one transaction


-- ─────────────────────────────────────────
-- 9.2 SAVEPOINT — partial rollback
-- ─────────────────────────────────────────
-- PgSQL supports SAVEPOINT (MySQL also supports this):
BEGIN;
  INSERT INTO chat_sessions (user_id, title) VALUES (1, 'Session A');

  SAVEPOINT before_messages;    -- create a checkpoint

  INSERT INTO chat_messages (session_id, role, content)
  VALUES (currval('chat_sessions_id_seq'), 'user', 'Test message');

  ROLLBACK TO before_messages;  -- undo only the message INSERT, keep session INSERT

COMMIT;   -- only chat_sessions insert is committed


-- ─────────────────────────────────────────
-- 9.3 Transaction isolation levels
-- ─────────────────────────────────────────
-- Both MySQL and PostgreSQL support:
-- READ UNCOMMITTED → can read uncommitted changes (dirty read)
-- READ COMMITTED   → can only read committed data (default in PgSQL)
-- REPEATABLE READ  → same query returns same results within transaction (default in MySQL)
-- SERIALIZABLE     → strictest — transactions execute as if sequential

-- MySQL default: REPEATABLE READ
-- PgSQL default: READ COMMITTED

-- Set isolation level (both):
-- MySQL  : SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;
-- PgSQL  :
BEGIN;
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
-- ... queries ...
COMMIT;


-- ============================================================
-- SECTION 10 — VIEWS AND CTEs
-- ============================================================


-- ─────────────────────────────────────────
-- 10.1 Views — reusable saved queries
-- ─────────────────────────────────────────
-- MySQL and PostgreSQL: same syntax
-- CREATE VIEW = named query you can SELECT from like a table

CREATE OR REPLACE VIEW user_stats AS
SELECT
  u.id,
  u.name,
  u.email,
  u.created_at                                  AS registered_at,
  COUNT(DISTINCT uv.id)                         AS words_learned,
  COUNT(DISTINCT ut.id)                         AS translations_done,
  COUNT(DISTINCT cs.id)                         AS chat_sessions,
  MAX(COALESCE(uv.learned_at, ut.created_at))   AS last_active
FROM users u
LEFT JOIN user_vocabulary uv    ON u.id = uv.user_id
LEFT JOIN user_translations ut  ON u.id = ut.user_id
LEFT JOIN chat_sessions cs      ON u.id = cs.user_id
GROUP BY u.id, u.name, u.email, u.created_at;

-- Use it:
SELECT * FROM user_stats;
SELECT * FROM user_stats WHERE words_learned > 2;
SELECT * FROM user_stats ORDER BY last_active DESC;

-- Drop view:
DROP VIEW IF EXISTS user_stats;


-- ─────────────────────────────────────────
-- 10.2 CTEs — named temporary queries
-- ─────────────────────────────────────────
-- MySQL 8+, PostgreSQL: same syntax
-- CTE = Common Table Expression — defined with WITH keyword
-- Think: SQL variable that holds a query result

-- Simple CTE (no performance benefit over subquery — just readability):
WITH active_users AS (
  SELECT DISTINCT user_id FROM user_vocabulary
  WHERE learned_at >= NOW() - INTERVAL '7 days'
)
SELECT u.name, u.email
FROM users u
INNER JOIN active_users au ON u.id = au.user_id;

-- Multiple CTEs (chain them):
WITH
  word_counts AS (
    SELECT user_id, COUNT(*) AS words
    FROM user_vocabulary
    GROUP BY user_id
  ),
  translation_counts AS (
    SELECT user_id, COUNT(*) AS translations
    FROM user_translations
    GROUP BY user_id
  )
SELECT
  u.name,
  COALESCE(wc.words, 0)        AS words_learned,
  COALESCE(tc.translations, 0) AS translations_done
FROM users u
LEFT JOIN word_counts wc       ON u.id = wc.user_id
LEFT JOIN translation_counts tc ON u.id = tc.user_id;

-- Recursive CTE (find hierarchy — MySQL 8+, PostgreSQL):
-- Example: category hierarchy (parent → child categories)
-- MySQL  : WITH RECURSIVE cte AS (... UNION ALL ...)
-- PgSQL  : WITH RECURSIVE cte AS (... UNION ALL ...)  (same)
-- Not needed for hiSwara MVP but useful for tree structures


-- ============================================================
-- SECTION 11 — QUICK DEBUG QUERIES (Use During Development)
-- ============================================================

-- Table sizes and row counts:
SELECT relname, n_live_tup AS rows
FROM pg_stat_user_tables
ORDER BY relname;

-- Check all tables:
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;

-- Check columns of a table:
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_name = 'chat_messages'
ORDER BY ordinal_position;

-- Check all indexes:
SELECT tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename;

-- Check all foreign keys:
SELECT
  tc.table_name       AS child_table,
  kcu.column_name     AS child_column,
  ccu.table_name      AS parent_table,
  ccu.column_name     AS parent_column,
  rc.delete_rule      AS on_delete
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
  AND tc.table_schema = kcu.table_schema
JOIN information_schema.referential_constraints rc
  ON tc.constraint_name = rc.constraint_name
JOIN information_schema.constraint_column_usage ccu
  ON rc.unique_constraint_name = ccu.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY'
ORDER BY tc.table_name;

-- Active connections to the DB:
SELECT pid, usename, application_name, state, query_start
FROM pg_stat_activity
WHERE datname = 'hiswara';

-- Kill a stuck connection (if needed):
-- SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE pid = 12345;


-- ============================================================
-- SECTION 12 — INTERVIEW CHEATSHEET SUMMARY
-- ============================================================

-- ┌─────────────────────────────────────────────────────────────────┐
-- │ PROBLEM                 │ TECHNIQUE                             │
-- ├─────────────────────────┼───────────────────────────────────────┤
-- │ Nth highest value       │ DENSE_RANK() OVER (ORDER BY DESC)     │
-- │ Duplicates list         │ GROUP BY + HAVING COUNT(*) > 1        │
-- │ Delete duplicates       │ CTE with ROW_NUMBER WHERE rn > 1      │
-- │ Latest per group        │ ROW_NUMBER OVER (PARTITION BY ORDER)  │
-- │ Running total           │ SUM() OVER (PARTITION BY ORDER BY)    │
-- │ Not in another table    │ NOT EXISTS or LEFT JOIN + IS NULL      │
-- │ Users who did A not B   │ EXISTS + NOT EXISTS                   │
-- │ Top N per group         │ ROW_NUMBER OVER PARTITION WHERE rn<=N │
-- │ Pivot rows→columns      │ CASE WHEN inside SUM/COUNT            │
-- │ Consecutive days        │ Date - ROW_NUMBER = same value trick  │
-- │ Percentage of total     │ col / SUM() OVER ()                   │
-- │ Fill in missing dates   │ GENERATE_SERIES (PgSQL) + LEFT JOIN   │
-- │ Compare prev/next row   │ LAG() / LEAD() OVER (ORDER BY)        │
-- │ Conditional count       │ COUNT(*) FILTER (WHERE) [PgSQL]       │
-- │                         │ SUM(CASE WHEN...THEN 1 ELSE 0) [both] │
-- │ Upsert                  │ ON CONFLICT DO UPDATE (PgSQL)         │
-- │                         │ ON DUPLICATE KEY UPDATE (MySQL)       │
-- │ Atomic multi-step       │ BEGIN; ... COMMIT; (transaction)      │
-- │ Avoid division by zero  │ col / NULLIF(denominator, 0)         │
-- └─────────────────────────┴───────────────────────────────────────┘

-- ============================================================
-- END OF PRACTICAL APPROACH FILE
-- ============================================================
