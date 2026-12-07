-- ============================================================
-- hiSwara — All PostgreSQL Queries (Day 4 to Day 6 + Advanced)
-- File: upcoming_queries_after_day3.sql
-- Purpose: Every query you will write from Day 4 onwards
--          With MySQL comparison side-by-side for learning
-- ============================================================
-- Active Connection: 127.0.0.1@5432@hiswara
-- ============================================================


-- ============================================================
-- EXTENDED QUICK REFERENCE: PostgreSQL vs MySQL (Day 4+)
-- (Day 1-3 basics are in upcoming_queries_session.sql)
-- ============================================================

-- 11. CASE-INSENSITIVE SEARCH
--     MySQL  : LIKE is case-insensitive by default
--              SELECT * FROM t WHERE col LIKE 'hello';    -- finds Hello, HELLO
--     PgSQL  : LIKE is case-SENSITIVE
--              SELECT * FROM t WHERE col LIKE 'hello';    -- only finds 'hello'
--              SELECT * FROM t WHERE col ILIKE 'hello';   -- finds Hello, HELLO
--              SELECT * FROM t WHERE LOWER(col) = LOWER($1); -- exact + case-insensitive

-- 12. DATE FUNCTIONS
--     MySQL  : CURDATE()           PgSQL: CURRENT_DATE
--     MySQL  : NOW()               PgSQL: NOW()  (same)
--     MySQL  : DATE_FORMAT(d, '%Y-%m')     PgSQL: TO_CHAR(d, 'YYYY-MM')
--     MySQL  : DATE_ADD(d, INTERVAL 7 DAY) PgSQL: d + INTERVAL '7 days'
--     MySQL  : DATEDIFF(d1, d2)            PgSQL: (d1::date - d2::date)
--     MySQL  : YEAR(d), MONTH(d), DAY(d)   PgSQL: EXTRACT(YEAR FROM d), etc.

-- 13. NULL HANDLING
--     MySQL  : IFNULL(col, 'default')      PgSQL: COALESCE(col, 'default')
--     MySQL  : NULLIF(a, b)               PgSQL: NULLIF(a, b)  (same)
--     Both   : IS NULL, IS NOT NULL (identical)

-- 14. STRING FUNCTIONS
--     MySQL  : CONCAT(a, b)                PgSQL: a || b  or  CONCAT(a, b)
--     MySQL  : SUBSTRING(s, 1, 5)          PgSQL: SUBSTRING(s FROM 1 FOR 5)
--     MySQL  : LENGTH(s)                   PgSQL: LENGTH(s)  (same, counts bytes)
--              CHAR_LENGTH(s)              PgSQL: LENGTH(s)  (counts characters)
--     MySQL  : LOWER(s), UPPER(s)          PgSQL: LOWER(s), UPPER(s)  (same)
--     MySQL  : TRIM(s)                     PgSQL: TRIM(s)  (same)
--     MySQL  : REPLACE(s, 'a', 'b')        PgSQL: REPLACE(s, 'a', 'b')  (same)

-- 15. CONDITIONAL EXPRESSION
--     MySQL  : IF(cond, true_val, false_val)      PgSQL: CASE WHEN cond THEN val ELSE val END
--     Both   : CASE WHEN ... THEN ... ELSE ... END (identical)

-- 16. UPSERT
--     MySQL  : INSERT ... ON DUPLICATE KEY UPDATE col = val
--     PgSQL  : INSERT ... ON CONFLICT (col) DO UPDATE SET col = EXCLUDED.col
--              EXCLUDED = the row that was attempted to be inserted

-- 17. COUNTING / AGGREGATES
--     Both   : COUNT(*), COUNT(col), SUM(col), AVG(col), MIN(col), MAX(col) — identical
--     Both   : GROUP BY, HAVING — identical

-- 18. JOIN TYPES
--     Both   : INNER JOIN, LEFT JOIN, RIGHT JOIN, FULL OUTER JOIN — identical syntax
--     PgSQL  : Also supports CROSS JOIN, NATURAL JOIN (rarely used)

-- 19. WINDOW FUNCTIONS
--     MySQL 8+ : ROW_NUMBER() OVER (PARTITION BY col ORDER BY col)
--     PgSQL    : ROW_NUMBER() OVER (PARTITION BY col ORDER BY col)  (same)
--     PgSQL has more window functions: LEAD(), LAG(), NTILE(), etc. (MySQL 8+ also added these)

-- 20. CTE (Common Table Expression — WITH clause)
--     MySQL 8+ : WITH cte AS (SELECT...) SELECT * FROM cte;
--     PgSQL    : WITH cte AS (SELECT...) SELECT * FROM cte;  (same)
--     PgSQL also supports RECURSIVE CTEs more completely

-- 21. TRANSACTION
--     MySQL  : START TRANSACTION; ... COMMIT; or ROLLBACK;
--     PgSQL  : BEGIN; ... COMMIT; or ROLLBACK;  (START TRANSACTION also works)

-- 22. INDEX CREATION
--     MySQL  : CREATE INDEX idx_name ON table(col);
--     PgSQL  : CREATE INDEX idx_name ON table(col);  (same)
--     PgSQL also: CREATE INDEX CONCURRENTLY  (no table lock — safe on live DB)

-- ============================================================


-- ============================================================
-- DAY 4 — TRANSLATOR FEATURE
-- ============================================================


-- ─────────────────────────────────────────
-- DAY 4 / STEP 1A — Create Translations Table
-- ─────────────────────────────────────────
-- Why: Stores the Marathi ↔ English phrase library.
--      All users share this table — it's a lookup/reference table.
--      Seeded manually in MVP 1, replaced by LLM generation in MVP 2.
--
-- MySQL equivalent:
-- CREATE TABLE translations (
--   id INT AUTO_INCREMENT PRIMARY KEY,
--   marathi_text TEXT NOT NULL,
--   english_text TEXT NOT NULL,
--   category VARCHAR(50) DEFAULT 'general',
--   created_at DATETIME DEFAULT CURRENT_TIMESTAMP
-- );
--
-- PostgreSQL: TEXT vs VARCHAR:
--   TEXT      = unlimited length string (no max needed)
--   VARCHAR(n) = limited to n characters
--   For phrases we use TEXT — no reason to limit it

CREATE TABLE translations (
  id SERIAL PRIMARY KEY,
  marathi_text TEXT NOT NULL,
  english_text TEXT NOT NULL,
  category VARCHAR(50) DEFAULT 'general',
  created_at TIMESTAMP DEFAULT NOW()
);


-- ─────────────────────────────────────────
-- DAY 4 / STEP 1B — Create User Translations Table (History)
-- ─────────────────────────────────────────
-- Why: Logs every translation a user performs.
--      Gives us history, analytics, and "recent searches" feature.
--      translation_id = NULL is allowed (ON DELETE SET NULL)
--      so history is preserved even if the source phrase is deleted.
--
-- MySQL equivalent:
-- CREATE TABLE user_translations (
--   id INT AUTO_INCREMENT PRIMARY KEY,
--   user_id INT,
--   translation_id INT,
--   query_text TEXT NOT NULL,
--   result_text TEXT NOT NULL,
--   direction VARCHAR(10) NOT NULL,
--   created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
--   FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
--   FOREIGN KEY (translation_id) REFERENCES translations(id) ON DELETE SET NULL
-- );
--
-- ON DELETE SET NULL vs CASCADE:
--   CASCADE   = delete parent row → child rows auto-deleted
--   SET NULL  = delete parent row → child's FK column set to NULL (row kept)
-- Here: if a translation is deleted from library → user's history row stays,
--       translation_id becomes NULL — history preserved, library link removed

CREATE TABLE user_translations (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  translation_id INTEGER REFERENCES translations(id) ON DELETE SET NULL,
  query_text TEXT NOT NULL,       -- what user typed
  result_text TEXT NOT NULL,      -- what was returned
  direction VARCHAR(10) NOT NULL, -- 'mr-en' or 'en-mr'
  created_at TIMESTAMP DEFAULT NOW()
);


-- ─────────────────────────────────────────
-- DAY 4 / STEP 2 — Seed Translations Data
-- ─────────────────────────────────────────
-- Why: MVP 1 uses a static phrase library.
--      Categorized so we can filter by topic later.
-- Note: single quotes ONLY — double quotes = identifier in PgSQL

INSERT INTO translations (marathi_text, english_text, category) VALUES
-- Greetings
('नमस्कार',                   'Hello / Good morning',                  'greeting'),
('धन्यवाद',                   'Thank you',                             'greeting'),
('कृपया',                     'Please',                                'greeting'),
('माफ करा',                   'Excuse me / Sorry',                     'greeting'),
('होय',                       'Yes',                                   'greeting'),
('नाही',                      'No',                                    'greeting'),
('ठीक आहे',                   'It is okay / Alright',                  'greeting'),
('भेटू पुन्हा',                'See you again',                         'greeting');

INSERT INTO translations (marathi_text, english_text, category) VALUES
-- Daily life
('मला भूक लागली आहे',         'I am hungry',                           'daily'),
('मला तहान लागली आहे',        'I am thirsty',                          'daily'),
('पाणी द्या',                 'Please give me water',                  'daily'),
('मला मदत करा',               'Please help me',                        'daily'),
('किती किंमत आहे',            'How much does it cost',                 'daily'),
('दुकान कुठे आहे',            'Where is the shop',                     'daily'),
('मी घरी जातो',               'I am going home',                       'daily');

INSERT INTO translations (marathi_text, english_text, category) VALUES
-- Learning English
('मला इंग्रजी शिकायचे आहे',   'I want to learn English',               'learning'),
('पुन्हा सांगा',               'Please say it again',                   'learning'),
('मला समजले',                 'I understood',                          'learning'),
('मला समजले नाही',            'I did not understand',                  'learning'),
('हळू बोला',                  'Please speak slowly',                   'learning'),
('हे इंग्रजीत काय आहे',       'What is this in English',               'learning'),
('मी चुकीचे बोललो का',        'Did I say it wrong',                    'learning');

INSERT INTO translations (marathi_text, english_text, category) VALUES
-- Work / Office
('बैठक',                      'Meeting',                               'work'),
('काम',                       'Work / Task',                           'work'),
('वेळ',                       'Time',                                  'work'),
('अहवाल',                     'Report',                                'work'),
('संगणक',                     'Computer',                              'work'),
('ईमेल',                      'Email',                                 'work'),
('मला उशीर झाला',             'I am late',                             'work');

INSERT INTO translations (marathi_text, english_text, category) VALUES
-- Vocabulary words (linked with Day 3)
('आत्मविश्वास',               'Confidence',                            'vocabulary'),
('संधी',                      'Opportunity',                           'vocabulary'),
('समर्पण',                    'Dedication',                            'vocabulary'),
('यश',                        'Achievement',                           'vocabulary'),
('संवाद',                     'Communication',                         'vocabulary');


-- ─────────────────────────────────────────
-- DAY 4 / CONTROLLER — Case-Insensitive Search (ILIKE)
-- ─────────────────────────────────────────
-- Why: Users may type with different capitalization.
--      "Confidence" and "confidence" should both find the same row.
--
-- LOWER(marathi_text) = LOWER($1) → exact match, case-insensitive
-- $1 = user's input (parameterized — safe from injection)
--
-- MySQL equivalent:
--   SELECT * FROM translations WHERE marathi_text = 'नमस्कार';
--   MySQL LIKE/= is case-insensitive by default (utf8_general_ci collation)
--
-- PostgreSQL case-insensitive options:
--   ILIKE   = case-insensitive LIKE (% wildcards allowed)
--   LOWER() = convert to lowercase before comparing

-- Marathi → English (direction = 'mr-en')
-- MySQL  : WHERE marathi_text = 'नमस्कार'  (case-insensitive by default)
-- PgSQL  :
SELECT id, english_text AS translation, category
FROM translations
WHERE LOWER(marathi_text) = LOWER('नमस्कार')
LIMIT 1;

-- English → Marathi (direction = 'en-mr')
SELECT id, marathi_text AS translation, category
FROM translations
WHERE LOWER(english_text) = LOWER('Confidence')
LIMIT 1;

-- Partial search (if you want fuzzy matching — not in MVP 1 but useful later)
-- MySQL  : WHERE marathi_text LIKE '%नमस्कार%'
-- PgSQL  : WHERE marathi_text ILIKE '%नमस्कार%'
SELECT id, marathi_text, english_text, category
FROM translations
WHERE english_text ILIKE '%confidence%';


-- ─────────────────────────────────────────
-- DAY 4 / CONTROLLER — Insert to History
-- ─────────────────────────────────────────
-- Why: Every translation a user performs is saved for history/analytics.
--      RETURNING id lets us get the new row's id without a second query.
--
-- MySQL equivalent:
--   INSERT INTO user_translations (...) VALUES (...);
--   Then: SELECT LAST_INSERT_ID();  ← separate query for new id
--
-- PostgreSQL RETURNING:
--   INSERT INTO ... RETURNING id;  ← returns new row data in same query
--   More efficient — one round trip to DB instead of two

INSERT INTO user_translations (user_id, translation_id, query_text, result_text, direction)
VALUES (1, 1, 'नमस्कार', 'Hello / Good morning', 'mr-en')
RETURNING id, created_at;


-- ─────────────────────────────────────────
-- DAY 4 / CONTROLLER — Get User Translation History
-- ─────────────────────────────────────────
-- Why: History screen shows user's past translations.
--      LEFT JOIN used because translation_id can be NULL (phrase deleted).
--      INNER JOIN would exclude those rows — we don't want that.
--
-- MySQL equivalent (identical syntax):
-- SELECT ut.*, t.category FROM user_translations ut
-- LEFT JOIN translations t ON ut.translation_id = t.id
-- WHERE ut.user_id = 1 ORDER BY ut.created_at DESC LIMIT 50;

SELECT
  ut.id,
  ut.query_text,
  ut.result_text,
  ut.direction,
  ut.created_at,
  COALESCE(t.category, 'unknown') AS category  -- COALESCE: use 'unknown' if category is NULL
FROM user_translations ut
LEFT JOIN translations t ON ut.translation_id = t.id
WHERE ut.user_id = 1
ORDER BY ut.created_at DESC
LIMIT 50;

-- COALESCE explained:
-- MySQL  : IFNULL(t.category, 'unknown')
-- PgSQL  : COALESCE(t.category, 'unknown')  ← returns first non-NULL value
-- COALESCE can take multiple args: COALESCE(a, b, c) → first non-null of a, b, c


-- ─────────────────────────────────────────
-- DAY 4 / DEBUG — Inspect Translation Data
-- ─────────────────────────────────────────

-- Count by category:
SELECT category, COUNT(*) AS total
FROM translations
GROUP BY category
ORDER BY total DESC;

-- View all translations:
SELECT id, marathi_text, english_text, category FROM translations ORDER BY category, id;

-- Check a user's translation history:
SELECT * FROM user_translations WHERE user_id = 1 ORDER BY created_at DESC;

-- Find specific translation:
SELECT * FROM translations WHERE marathi_text ILIKE '%नमस्कार%';

-- How many translations total:
SELECT COUNT(*) AS total_phrases FROM translations;


-- ============================================================
-- DAY 5 — AI CHAT TUTOR FEATURE
-- ============================================================


-- ─────────────────────────────────────────
-- DAY 5 / STEP 1A — Create Chat Sessions Table
-- ─────────────────────────────────────────
-- Why: One user can have multiple chat sessions (like separate conversations).
--      Each session has a topic/title and groups related messages together.
--      updated_at tracks when the last message was sent (for sorting recent chats).
--
-- MySQL equivalent:
-- CREATE TABLE chat_sessions (
--   id INT AUTO_INCREMENT PRIMARY KEY,
--   user_id INT NOT NULL,
--   title VARCHAR(255) DEFAULT 'Chat Session',
--   created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
--   updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
--   FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
-- );
--
-- MySQL has ON UPDATE CURRENT_TIMESTAMP — automatically updates the column when row changes.
-- PostgreSQL does NOT have this built-in → we update it manually in the controller.
-- Or use a TRIGGER (advanced — not in MVP 1).

CREATE TABLE chat_sessions (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  title VARCHAR(255) DEFAULT 'Chat Session',
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()   -- updated manually in controller (no auto-update in PgSQL)
);


-- ─────────────────────────────────────────
-- DAY 5 / STEP 1B — Create Chat Messages Table
-- ─────────────────────────────────────────
-- Why: Each row = one message in a chat session.
--      role = 'user' or 'assistant' — matches the LLM API format (Claude/GPT use same pattern).
--      In MVP 1: 'assistant' messages are scripted responses.
--      In MVP 2: 'assistant' messages come from Claude/LLM API.
--
-- MySQL equivalent:
-- CREATE TABLE chat_messages (
--   id INT AUTO_INCREMENT PRIMARY KEY,
--   session_id INT NOT NULL,
--   role VARCHAR(10) NOT NULL,
--   content TEXT NOT NULL,
--   created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
--   FOREIGN KEY (session_id) REFERENCES chat_sessions(id) ON DELETE CASCADE
-- );
--
-- CHECK constraint:
--   MySQL  : CHECK (role IN ('user', 'assistant'))  -- ignored in old MySQL, works in MySQL 8+
--   PgSQL  : CHECK (role IN ('user', 'assistant'))  -- always enforced
-- CHECK prevents invalid role values at the DB level — safety net.

CREATE TABLE chat_messages (
  id SERIAL PRIMARY KEY,
  session_id INTEGER REFERENCES chat_sessions(id) ON DELETE CASCADE,
  role VARCHAR(10) NOT NULL CHECK (role IN ('user', 'assistant')),
  content TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT NOW()
);


-- ─────────────────────────────────────────
-- DAY 5 / CONTROLLER — Start New Chat Session
-- ─────────────────────────────────────────
-- Why: Before sending a message, a session must exist.
--      RETURNING id gives us the new session id in the same query.
--
-- MySQL equivalent:
--   INSERT INTO chat_sessions (user_id, title) VALUES (1, 'Practice Session');
--   SELECT LAST_INSERT_ID();  ← second query needed
--
-- PgSQL — cleaner with RETURNING:
INSERT INTO chat_sessions (user_id, title)
VALUES (1, 'Practice Session')
RETURNING id, created_at;


-- ─────────────────────────────────────────
-- DAY 5 / CONTROLLER — Save a Message
-- ─────────────────────────────────────────
-- Why: Every message (from user AND assistant) is stored.
--      This lets us rebuild full conversation history.
--      Also updates session's updated_at so "recent chats" sort works.
--
-- Step 1: Insert the message
INSERT INTO chat_messages (session_id, role, content)
VALUES (1, 'user', 'How do I say good morning in English?')
RETURNING id, created_at;

-- Step 2: Update session's updated_at
-- MySQL  : AUTO-updated with ON UPDATE CURRENT_TIMESTAMP
-- PgSQL  : Must do manually
UPDATE chat_sessions
SET updated_at = NOW()
WHERE id = 1;


-- ─────────────────────────────────────────
-- DAY 5 / CONTROLLER — Get All Messages in a Session
-- ─────────────────────────────────────────
-- Why: When user opens a chat, load all previous messages.
--      ORDER BY created_at ASC = oldest first (chronological order).
--
-- MySQL equivalent (identical):
-- SELECT * FROM chat_messages WHERE session_id = 1 ORDER BY created_at ASC;

SELECT id, role, content, created_at
FROM chat_messages
WHERE session_id = 1
ORDER BY created_at ASC;


-- ─────────────────────────────────────────
-- DAY 5 / CONTROLLER — Get User's Chat Sessions (Recent first)
-- ─────────────────────────────────────────
-- Why: Session list screen shows all conversations.
--      COUNT(m.id) shows how many messages in each session.
--      updated_at DESC = most recently active session first.

-- MySQL equivalent (identical syntax):
-- SELECT s.*, COUNT(m.id) AS message_count
-- FROM chat_sessions s
-- LEFT JOIN chat_messages m ON s.id = m.session_id
-- WHERE s.user_id = 1
-- GROUP BY s.id ORDER BY s.updated_at DESC;

SELECT
  s.id,
  s.title,
  s.created_at,
  s.updated_at,
  COUNT(m.id) AS message_count   -- count messages per session
FROM chat_sessions s
LEFT JOIN chat_messages m ON s.id = m.session_id
WHERE s.user_id = 1
GROUP BY s.id, s.title, s.created_at, s.updated_at
ORDER BY s.updated_at DESC;

-- GROUP BY difference:
--   MySQL  : GROUP BY s.id  ← MySQL allows grouping by PK and selecting non-aggregated cols
--   PgSQL  : GROUP BY s.id, s.title, s.created_at, s.updated_at
--            All non-aggregated SELECT columns MUST be in GROUP BY
--            This is stricter SQL standard compliance


-- ─────────────────────────────────────────
-- DAY 5 / CONTROLLER — Get Last N Messages (for LLM context window)
-- ─────────────────────────────────────────
-- Why: When calling LLM in MVP 2, we send recent message history as context.
--      We don't send ALL messages — just the last 10 to stay within token limits.
--      Subquery trick: ORDER inside to get last 10, then re-order for display.
--
-- MySQL equivalent (identical):
-- SELECT * FROM (SELECT * FROM chat_messages WHERE session_id = 1
--               ORDER BY created_at DESC LIMIT 10) AS recent
-- ORDER BY created_at ASC;

SELECT * FROM (
  SELECT id, role, content, created_at
  FROM chat_messages
  WHERE session_id = 1
  ORDER BY created_at DESC
  LIMIT 10          -- get last 10 messages
) AS recent_messages
ORDER BY created_at ASC;  -- re-sort oldest first for display


-- ─────────────────────────────────────────
-- DAY 5 / DEBUG — Inspect Chat Data
-- ─────────────────────────────────────────

-- All sessions for a user:
SELECT * FROM chat_sessions WHERE user_id = 1 ORDER BY updated_at DESC;

-- All messages in a session:
SELECT * FROM chat_messages WHERE session_id = 1 ORDER BY created_at;

-- Count messages per role in a session:
SELECT role, COUNT(*) AS count FROM chat_messages WHERE session_id = 1 GROUP BY role;

-- Delete a session and all its messages (CASCADE handles messages):
-- DELETE FROM chat_sessions WHERE id = 1;


-- ============================================================
-- DAY 6 — PROGRESS & ANALYTICS
-- ============================================================


-- ─────────────────────────────────────────
-- DAY 6 / OPTIONAL — Create User Progress Table
-- ─────────────────────────────────────────
-- Why: Caches computed stats so we don't recalculate every page load.
--      current_streak = consecutive days the user has been active.
--      longest_streak = highest streak ever achieved.
--      UPSERT pattern: insert first time, update on future loads.
--
-- MySQL equivalent:
-- CREATE TABLE user_progress (
--   id INT AUTO_INCREMENT PRIMARY KEY,
--   user_id INT UNIQUE NOT NULL,
--   words_learned INT DEFAULT 0,
--   translations_done INT DEFAULT 0,
--   chat_messages_sent INT DEFAULT 0,
--   current_streak INT DEFAULT 0,
--   longest_streak INT DEFAULT 0,
--   last_active_date DATE,
--   updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
--   FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
-- );

CREATE TABLE user_progress (
  id SERIAL PRIMARY KEY,
  user_id INTEGER UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  words_learned INTEGER DEFAULT 0,
  translations_done INTEGER DEFAULT 0,
  chat_messages_sent INTEGER DEFAULT 0,
  current_streak INTEGER DEFAULT 0,
  longest_streak INTEGER DEFAULT 0,
  last_active_date DATE,
  updated_at TIMESTAMP DEFAULT NOW()
);


-- ─────────────────────────────────────────
-- DAY 6 / CONTROLLER — Compute Stats Live (no cache table needed)
-- ─────────────────────────────────────────
-- Why: Instead of maintaining a cache table, compute fresh from source tables.
--      Simpler for MVP. Use cache table only if performance becomes an issue.
--
-- This shows powerful SQL you'll use in analytics: subqueries + aggregation.

-- Full stats for one user (single query):
-- MySQL equivalent (identical):
-- SELECT
--   (SELECT COUNT(*) FROM user_vocabulary WHERE user_id = 1) AS words_learned,
--   (SELECT COUNT(*) FROM user_translations WHERE user_id = 1) AS translations_done,
--   (SELECT COUNT(*) FROM chat_messages cm
--    JOIN chat_sessions cs ON cm.session_id = cs.id
--    WHERE cs.user_id = 1 AND cm.role = 'user') AS chat_messages_sent;

SELECT
  (SELECT COUNT(*) FROM user_vocabulary WHERE user_id = 1)       AS words_learned,
  (SELECT COUNT(*) FROM user_translations WHERE user_id = 1)     AS translations_done,
  (SELECT COUNT(*)
   FROM chat_messages cm
   JOIN chat_sessions cs ON cm.session_id = cs.id
   WHERE cs.user_id = 1 AND cm.role = 'user')                    AS chat_messages_sent;


-- ─────────────────────────────────────────
-- DAY 6 / CONTROLLER — Weekly Activity (Last 7 Days)
-- ─────────────────────────────────────────
-- Why: Progress chart on the Home screen — shows daily activity for last week.
--      DATE_TRUNC (PgSQL) groups timestamps by day.
--      MySQL uses DATE() function instead.
--
-- MySQL equivalent:
--   SELECT DATE(learned_at) AS day, COUNT(*) AS count
--   FROM user_vocabulary WHERE user_id = 1
--   AND learned_at >= NOW() - INTERVAL 7 DAY
--   GROUP BY DATE(learned_at) ORDER BY day;
--
-- PgSQL uses DATE_TRUNC or ::date cast:
--   DATE_TRUNC('day', ts) = truncates timestamp to start of day
--   ts::date              = casts timestamp to date type

-- Words learned per day (last 7 days):
-- MySQL  : DATE(learned_at), INTERVAL 7 DAY
-- PgSQL  :
SELECT
  learned_at::date AS day,                          -- cast timestamp to date (YYYY-MM-DD)
  COUNT(*) AS words_learned
FROM user_vocabulary
WHERE user_id = 1
  AND learned_at >= NOW() - INTERVAL '7 days'       -- PgSQL: INTERVAL '7 days' (with quotes+s)
GROUP BY learned_at::date                           -- MySQL: DATE(learned_at)
ORDER BY day;

-- INTERVAL syntax difference:
--   MySQL  : INTERVAL 7 DAY      (no quotes, no 's')
--   PgSQL  : INTERVAL '7 days'   (with quotes and plural)
--   PgSQL  : INTERVAL '1 month', INTERVAL '2 hours', INTERVAL '30 minutes'


-- Translations per day (last 7 days):
SELECT
  created_at::date AS day,
  COUNT(*) AS translations
FROM user_translations
WHERE user_id = 1
  AND created_at >= NOW() - INTERVAL '7 days'
GROUP BY created_at::date
ORDER BY day;


-- ─────────────────────────────────────────
-- DAY 6 / CONTROLLER — Streak Calculation
-- ─────────────────────────────────────────
-- Why: Streak = consecutive days with at least one activity.
--      This query gets all distinct active dates for a user.
--      App logic (Node.js) then counts consecutive days.
--
-- MySQL equivalent (identical):
-- SELECT DISTINCT DATE(learned_at) AS active_date FROM user_vocabulary
-- WHERE user_id = 1 ORDER BY active_date DESC;

-- Get all days user has been active (learned a word OR did a translation):
-- UNION combines results from two queries, removes duplicates
-- MySQL  : UNION (same syntax)
-- PgSQL  : UNION (same syntax)
SELECT DISTINCT active_date
FROM (
  SELECT learned_at::date AS active_date FROM user_vocabulary WHERE user_id = 1
  UNION
  SELECT created_at::date AS active_date FROM user_translations WHERE user_id = 1
) AS all_activity
ORDER BY active_date DESC;

-- UNION vs UNION ALL:
--   UNION     = combines + removes duplicate rows (slower)
--   UNION ALL = combines, keeps duplicates (faster — no dedup needed)
-- Here we use UNION because same day appears in both tables — we want it once.


-- ─────────────────────────────────────────
-- DAY 6 / CONTROLLER — UPSERT user_progress
-- ─────────────────────────────────────────
-- Why: First visit → INSERT new row. Return visit → UPDATE existing row.
--      Instead of checking first then inserting/updating (2 queries),
--      use UPSERT — handle both cases in 1 query.
--
-- MySQL equivalent:
--   INSERT INTO user_progress (user_id, words_learned, updated_at)
--   VALUES (1, 5, NOW())
--   ON DUPLICATE KEY UPDATE words_learned = VALUES(words_learned), updated_at = NOW();
--
-- PgSQL uses EXCLUDED table (the row that was attempted to be inserted):
--   ON CONFLICT (user_id) DO UPDATE SET col = EXCLUDED.col
--   EXCLUDED.words_learned = the value from the attempted INSERT

INSERT INTO user_progress (user_id, words_learned, translations_done, updated_at)
VALUES (1, 5, 3, NOW())
ON CONFLICT (user_id) DO UPDATE
  SET words_learned    = EXCLUDED.words_learned,
      translations_done = EXCLUDED.translations_done,
      updated_at       = EXCLUDED.updated_at;

-- EXCLUDED explained:
--   When ON CONFLICT triggers, EXCLUDED holds the values of the row
--   that WOULD have been inserted.
--   So EXCLUDED.words_learned = 5 (the value from VALUES clause above)
--   This is cleaner than MySQL's VALUES() function.


-- ─────────────────────────────────────────
-- DAY 6 / CONTROLLER — User Profile Update
-- ─────────────────────────────────────────
-- Why: User can change their display name or native language setting.
--      RETURNING gives back the updated row without a second SELECT.
--
-- MySQL equivalent:
--   UPDATE users SET name = 'Kishor G', updated_at = NOW() WHERE id = 1;
--   Then: SELECT * FROM users WHERE id = 1;  ← second query
--
-- PgSQL — single query with RETURNING:

ALTER TABLE users ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP DEFAULT NOW();

UPDATE users
SET name = 'Kishor G', updated_at = NOW()
WHERE id = 1
RETURNING id, name, email, native_language, updated_at;

-- ADD COLUMN IF NOT EXISTS:
--   MySQL  : No IF NOT EXISTS for ADD COLUMN (MySQL 8.0.3+ added support)
--   PgSQL  : ALTER TABLE users ADD COLUMN IF NOT EXISTS col_name type;
--   Prevents error if column already exists — safe to run multiple times


-- ─────────────────────────────────────────
-- DAY 6 / ANALYTICS — Progress Dashboard Query
-- ─────────────────────────────────────────
-- Why: Single query to get everything needed for the progress screen.
--      Demonstrates CTE (WITH clause) — readable, reusable subqueries.
--
-- CTE = Common Table Expression
--   MySQL 8+   : WITH cte AS (SELECT...) SELECT * FROM cte;
--   PgSQL      : same syntax
--
-- Think of CTEs as named temporary tables that exist only for this query.
-- Like declaring a variable in SQL.

-- MySQL 8+ equivalent (identical syntax — CTEs are standard SQL):
WITH
  word_stats AS (
    SELECT COUNT(*) AS total_words
    FROM user_vocabulary
    WHERE user_id = 1
  ),
  translation_stats AS (
    SELECT COUNT(*) AS total_translations
    FROM user_translations
    WHERE user_id = 1
  ),
  chat_stats AS (
    SELECT COUNT(*) AS total_messages
    FROM chat_messages cm
    JOIN chat_sessions cs ON cm.session_id = cs.id
    WHERE cs.user_id = 1 AND cm.role = 'user'
  ),
  recent_word AS (
    SELECT v.word, uv.learned_at
    FROM user_vocabulary uv
    JOIN vocabulary v ON uv.vocabulary_id = v.id
    WHERE uv.user_id = 1
    ORDER BY uv.learned_at DESC
    LIMIT 1
  )
SELECT
  ws.total_words,
  ts.total_translations,
  cs.total_messages,
  rw.word AS last_word_learned,
  rw.learned_at AS last_active
FROM word_stats ws, translation_stats ts, chat_stats cs, recent_word rw;


-- ============================================================
-- ADVANCED CONCEPTS (Used across Day 4-6)
-- ============================================================


-- ─────────────────────────────────────────
-- CONCEPT: CASE WHEN — Conditional SQL
-- ─────────────────────────────────────────
-- MySQL equivalent (identical syntax):
-- SELECT CASE WHEN condition THEN value ELSE value END

-- Label direction for display:
-- MySQL  : IF(direction = 'mr-en', 'Marathi → English', 'English → Marathi')
-- PgSQL  : CASE WHEN ... THEN ... END (also works in MySQL)
SELECT
  query_text,
  result_text,
  CASE
    WHEN direction = 'mr-en' THEN 'Marathi → English'
    WHEN direction = 'en-mr' THEN 'English → Marathi'
    ELSE 'Unknown'
  END AS direction_label,
  created_at
FROM user_translations
WHERE user_id = 1;


-- ─────────────────────────────────────────
-- CONCEPT: EXTRACT — Get Part of a Date
-- ─────────────────────────────────────────
-- MySQL  : YEAR(col), MONTH(col), DAY(col), HOUR(col)
-- PgSQL  : EXTRACT(YEAR FROM col), EXTRACT(MONTH FROM col), etc.
-- Both   : EXTRACT works in both (SQL standard)

-- Get year and month of each translation:
-- MySQL  : YEAR(created_at), MONTH(created_at)
-- PgSQL  :
SELECT
  EXTRACT(YEAR FROM created_at)  AS year,
  EXTRACT(MONTH FROM created_at) AS month,
  EXTRACT(DAY FROM created_at)   AS day,
  COUNT(*) AS activity_count
FROM user_translations
WHERE user_id = 1
GROUP BY year, month, day
ORDER BY year, month, day;


-- ─────────────────────────────────────────
-- CONCEPT: COALESCE — Handle NULLs
-- ─────────────────────────────────────────
-- MySQL  : IFNULL(value, default)       → only 2 args
-- PgSQL  : COALESCE(val1, val2, val3)   → first non-null wins

-- Example: show 'Anonymous' if name is null:
-- MySQL  : IFNULL(name, 'Anonymous')
-- PgSQL  :
SELECT COALESCE(name, 'Anonymous') AS display_name FROM users WHERE id = 1;

-- Multiple fallbacks (PgSQL only feature — IFNULL supports only 2):
SELECT COALESCE(nickname, name, email, 'Unknown User') AS display_name FROM users WHERE id = 1;


-- ─────────────────────────────────────────
-- CONCEPT: String Concatenation
-- ─────────────────────────────────────────
-- MySQL  : CONCAT(a, ' ', b)   or   a + ' ' + b (doesn't work in MySQL — use CONCAT)
-- PgSQL  : a || ' ' || b       or   CONCAT(a, ' ', b)

-- MySQL  : CONCAT(name, ' (', email, ')')
-- PgSQL  :
SELECT name || ' (' || email || ')' AS display FROM users;
-- or
SELECT CONCAT(name, ' (', email, ')') AS display FROM users;


-- ─────────────────────────────────────────
-- CONCEPT: TO_CHAR — Format Dates as Strings
-- ─────────────────────────────────────────
-- MySQL  : DATE_FORMAT(created_at, '%d %M %Y')   → "02 December 2026"
-- PgSQL  : TO_CHAR(created_at, 'DD Month YYYY')  → "02 December 2026"
-- Format codes are different:
--   MySQL  : %Y=year, %m=month num, %M=month name, %d=day
--   PgSQL  : YYYY=year, MM=month num, Month=month name, DD=day

-- MySQL  : DATE_FORMAT(created_at, '%d %M %Y')
-- PgSQL  :
SELECT TO_CHAR(created_at, 'DD Month YYYY') AS formatted_date FROM users WHERE id = 1;
SELECT TO_CHAR(created_at, 'YYYY-MM-DD HH24:MI') AS iso_format FROM users WHERE id = 1;
-- HH24 = 24-hour clock, HH12 = 12-hour clock, MI = minutes, SS = seconds


-- ─────────────────────────────────────────
-- CONCEPT: WINDOW FUNCTIONS — Row Number, Rank
-- ─────────────────────────────────────────
-- MySQL 8+   : ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)
-- PgSQL      : same syntax (available since PG 8.4 — older than MySQL 8)
--
-- Window functions perform calculation across a "window" of rows
-- without collapsing them like GROUP BY does.

-- Rank users by words learned (leaderboard):
SELECT
  u.name,
  COUNT(uv.id) AS words_learned,
  RANK() OVER (ORDER BY COUNT(uv.id) DESC) AS rank   -- rank without gaps
FROM users u
LEFT JOIN user_vocabulary uv ON u.id = uv.user_id
GROUP BY u.id, u.name
ORDER BY words_learned DESC;

-- ROW_NUMBER vs RANK vs DENSE_RANK:
--   ROW_NUMBER : 1, 2, 3, 4   → always unique, no ties
--   RANK       : 1, 2, 2, 4   → ties share rank, gap after tie
--   DENSE_RANK : 1, 2, 2, 3   → ties share rank, NO gap after tie


-- ─────────────────────────────────────────
-- CONCEPT: TRANSACTION — All or Nothing
-- ─────────────────────────────────────────
-- Why: When multiple INSERT/UPDATE statements must succeed together.
--      If any step fails → ROLLBACK undoes everything.
--      If all succeed → COMMIT makes changes permanent.
--
-- MySQL  : START TRANSACTION; ... COMMIT; or ROLLBACK;
-- PgSQL  : BEGIN; ... COMMIT; or ROLLBACK;  (START TRANSACTION also works)

-- Example: Create chat session AND first system message atomically
BEGIN;

  INSERT INTO chat_sessions (user_id, title)
  VALUES (1, 'New Practice Session');

  -- If above succeeded, session_id = lastval() (last inserted id in this session)
  INSERT INTO chat_messages (session_id, role, content)
  VALUES (lastval(), 'assistant', 'नमस्कार! मी hiSwara AI आहे. आज काय शिकायचे आहे?');

COMMIT;
-- If anything fails between BEGIN and COMMIT → ROLLBACK automatically

-- MySQL equivalent:
-- START TRANSACTION;
-- INSERT INTO chat_sessions ... ;
-- INSERT INTO chat_messages ... ;
-- COMMIT;

-- lastval() — PgSQL specific:
--   Returns the last value returned by any sequence in current session
--   MySQL equivalent: LAST_INSERT_ID()
--   Both work only within the same DB connection/session


-- ─────────────────────────────────────────
-- CONCEPT: CREATE INDEX — Speed Up Queries
-- ─────────────────────────────────────────
-- Why: Without an index, DB scans every row (slow on large tables).
--      With an index, DB jumps directly to matching rows (fast).
--      Add indexes on columns used in WHERE, JOIN ON, ORDER BY.
--
-- MySQL equivalent (identical syntax):
-- CREATE INDEX idx_user_translations_user_id ON user_translations(user_id);

-- Index all foreign key columns (most common need):
CREATE INDEX IF NOT EXISTS idx_uv_user_id    ON user_vocabulary(user_id);
CREATE INDEX IF NOT EXISTS idx_ut_user_id    ON user_translations(user_id);
CREATE INDEX IF NOT EXISTS idx_cs_user_id    ON chat_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_cm_session_id ON chat_messages(session_id);

-- Index date columns used in WHERE date ranges:
CREATE INDEX IF NOT EXISTS idx_uv_learned_at    ON user_vocabulary(learned_at);
CREATE INDEX IF NOT EXISTS idx_ut_created_at    ON user_translations(created_at);
CREATE INDEX IF NOT EXISTS idx_cm_created_at    ON chat_messages(created_at);

-- CREATE INDEX IF NOT EXISTS:
--   MySQL  : No IF NOT EXISTS for indexes (MySQL 5.7)
--            Must use: CREATE INDEX idx ON t(c) IF NOT EXISTS  — varies by version
--   PgSQL  : CREATE INDEX IF NOT EXISTS  → safe to run multiple times, no error if exists

-- CONCURRENTLY (PgSQL only — no MySQL equivalent):
-- CREATE INDEX CONCURRENTLY idx_name ON table(col);
-- Normal CREATE INDEX locks the table for writes while building.
-- CONCURRENTLY = no write lock — safe on a live production DB.
-- Takes longer but doesn't block users.


-- ─────────────────────────────────────────
-- CONCEPT: CREATE VIEW — Reusable Saved Query
-- ─────────────────────────────────────────
-- Why: A VIEW is a saved query that acts like a virtual table.
--      Instead of writing the same complex JOIN every time, name it once.
--
-- MySQL equivalent (identical syntax):
-- CREATE VIEW user_summary AS SELECT ...;

CREATE OR REPLACE VIEW user_activity_summary AS
SELECT
  u.id,
  u.name,
  u.email,
  COUNT(DISTINCT uv.id)  AS words_learned,
  COUNT(DISTINCT ut.id)  AS translations_done,
  COUNT(DISTINCT cs.id)  AS chat_sessions
FROM users u
LEFT JOIN user_vocabulary uv    ON u.id = uv.user_id
LEFT JOIN user_translations ut  ON u.id = ut.user_id
LEFT JOIN chat_sessions cs      ON u.id = cs.user_id
GROUP BY u.id, u.name, u.email;

-- Now use it like a table:
SELECT * FROM user_activity_summary WHERE id = 1;

-- CREATE OR REPLACE VIEW:
--   MySQL  : CREATE OR REPLACE VIEW name AS ...  (same)
--   PgSQL  : CREATE OR REPLACE VIEW name AS ...  (same)
--   Updates the view definition without dropping and recreating it


-- ─────────────────────────────────────────
-- CONCEPT: CHECK CONSTRAINT — DB-Level Validation
-- ─────────────────────────────────────────
-- Why: Prevents invalid data at the DB level, regardless of app code.
--      Even if a bug in Node.js tries to insert 'admin' as a role,
--      the DB will reject it.
--
-- MySQL 8+   : CHECK (col IN ('val1', 'val2'))  — enforced
-- MySQL 5.7  : CHECK is IGNORED (parsed but not enforced!) — big gotcha
-- PgSQL      : CHECK is always enforced

-- Already in chat_messages table:
-- role VARCHAR(10) NOT NULL CHECK (role IN ('user', 'assistant'))

-- Adding a check constraint to existing table:
-- MySQL  : ALTER TABLE t ADD CONSTRAINT name CHECK (col IN ('a','b'));
-- PgSQL  : same syntax
ALTER TABLE user_translations
ADD CONSTRAINT valid_direction CHECK (direction IN ('mr-en', 'en-mr'));


-- ─────────────────────────────────────────
-- CONCEPT: FULL-TEXT SEARCH (PostgreSQL specific)
-- ─────────────────────────────────────────
-- Why: Faster and smarter than ILIKE for searching long text.
--      ILIKE does character-by-character scan.
--      Full-text search uses inverted index — much faster on large datasets.
--      Not in MVP 1 — but useful when vocabulary table grows to 10,000+ words.
--
-- MySQL has FULLTEXT INDEX — different syntax
-- PgSQL uses tsvector and tsquery — more powerful

-- Create a full-text search index on vocabulary:
CREATE INDEX IF NOT EXISTS idx_vocab_fts
  ON vocabulary USING GIN (to_tsvector('english', word || ' ' || example_sentence));

-- Search with full-text:
SELECT word, marathi_meaning
FROM vocabulary
WHERE to_tsvector('english', word || ' ' || example_sentence)
      @@ plainto_tsquery('english', 'confidence inspire');

-- MySQL FULLTEXT equivalent (completely different syntax):
-- CREATE FULLTEXT INDEX idx ON vocabulary(word, example_sentence);
-- SELECT * FROM vocabulary WHERE MATCH(word, example_sentence) AGAINST('confidence inspire');


-- ============================================================
-- GENERAL UTILITY QUERIES (Useful Throughout MVP)
-- ============================================================

-- ─────────────────────────────────────────
-- Check all tables and row counts:
-- ─────────────────────────────────────────
SELECT
  relname AS table_name,
  n_live_tup AS row_count
FROM pg_stat_user_tables
ORDER BY table_name;


-- ─────────────────────────────────────────
-- Full database inspection:
-- ─────────────────────────────────────────
-- All tables:
SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' ORDER BY table_name;

-- All columns for a table (replace 'chat_messages'):
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_name = 'chat_messages'
ORDER BY ordinal_position;

-- All indexes:
SELECT indexname, tablename, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;

-- All foreign keys:
SELECT
  tc.table_name,
  kcu.column_name,
  ccu.table_name AS referenced_table,
  ccu.column_name AS referenced_column
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage ccu ON ccu.constraint_name = tc.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY'
ORDER BY tc.table_name;


-- ─────────────────────────────────────────
-- Drop all Day 4-6 tables (for reset — in correct FK order)
-- ─────────────────────────────────────────
-- Always drop child tables before parent tables (FK constraint order)
-- MySQL  : DROP TABLE IF EXISTS tablename;  (same)
-- PgSQL  : same syntax

DROP TABLE IF EXISTS chat_messages;        -- child of chat_sessions
DROP TABLE IF EXISTS chat_sessions;        -- parent (after messages)
DROP TABLE IF EXISTS user_translations;    -- child of users + translations
DROP TABLE IF EXISTS translations;         -- parent (after user_translations)
DROP TABLE IF EXISTS user_progress;        -- child of users

-- Or use CASCADE to auto-drop dependents:
-- DROP TABLE IF EXISTS translations CASCADE;  -- drops user_translations too
-- Use carefully — CASCADE is a "are you sure?" moment

-- MySQL equivalent (same syntax — both support CASCADE):
-- DROP TABLE IF EXISTS translations CASCADE;


-- ─────────────────────────────────────────
-- Full table cleanup order (all 7 tables) for complete reset:
-- ─────────────────────────────────────────
-- DROP TABLE IF EXISTS chat_messages;
-- DROP TABLE IF EXISTS chat_sessions;
-- DROP TABLE IF EXISTS user_translations;
-- DROP TABLE IF EXISTS translations;
-- DROP TABLE IF EXISTS user_progress;
-- DROP TABLE IF EXISTS user_vocabulary;
-- DROP TABLE IF EXISTS vocabulary;
-- DROP TABLE IF EXISTS users;

-- ============================================================
-- END OF UPCOMING QUERIES (Day 4 → Day 6)
-- ============================================================
