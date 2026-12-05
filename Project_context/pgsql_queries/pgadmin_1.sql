-- ============================================================
-- hiSwara — pgAdmin Session Queries (Real queries you ran)
-- File: pgadmin_1.sql
-- Purpose: Day 1 & Day 2 actual queries + explanations
-- ============================================================
-- Active Connection: 127.0.0.1@5432@hiswara
-- ============================================================


-- ============================================================
-- ⚠️ COMMENT SYNTAX NOTE (Important!)
-- ============================================================
-- PostgreSQL uses  --  for single-line comments
-- MySQL also uses  --  AND  #  (both work)
-- PostgreSQL does NOT support  #  as a comment — it will error
--
-- WRONG in PostgreSQL:  # this is a comment
-- CORRECT in PostgreSQL: -- this is a comment
-- ============================================================


-- ============================================================
-- DAY 1 / STEP 1 — Create the Database
-- ============================================================
-- Why: hiSwara needs its own isolated database to store all tables.
--      You run this once — never again.
--      After this, connect to hiswara DB before running any other queries.
--
-- MySQL equivalent:    CREATE DATABASE hiswara;        (identical syntax)
-- PostgreSQL:          CREATE DATABASE hiswara;        (same)
--
-- Difference: In PostgreSQL you cannot run CREATE DATABASE inside a transaction.
--             In MySQL you can. Practically it doesn't matter here.

CREATE DATABASE hiswara;

-- After creating: in pgAdmin, expand Databases → right-click hiswara → "Connect"
-- In psql terminal: \c hiswara


-- ============================================================
-- DAY 2 / STEP 3 — Create the Users Table
-- ============================================================
-- Why: We need somewhere to store registered user accounts.
--      Every register API call inserts one row here.
--      Login reads from here to verify email + password_hash.
--
-- Columns explained:
--   id              → auto-incrementing primary key
--   name            → user's display name (shown on Home screen: "नमस्कार, Kishor")
--   email           → unique — no two accounts with same email
--   password_hash   → bcrypt hashed password — NEVER store plain text
--   native_language → default 'marathi' — used by AI tutor in MVP 2
--   created_at      → timestamp of registration
--
-- ⚠️ NOTE: Original query had a typo — 'password_had' instead of 'password_hash'
--          That typo is intentionally kept here as historical record.
--          It was fixed below using ALTER TABLE RENAME COLUMN.
--
-- MySQL equivalent:
-- CREATE TABLE users (
--   id INT AUTO_INCREMENT PRIMARY KEY,       ← MySQL uses AUTO_INCREMENT
--   name VARCHAR(100) NOT NULL,
--   email VARCHAR(255) UNIQUE NOT NULL,
--   password_hash VARCHAR(255) NOT NULL,
--   native_language VARCHAR(50) DEFAULT 'marathi',
--   created_at DATETIME DEFAULT CURRENT_TIMESTAMP  ← MySQL uses DATETIME
-- );
--
-- PostgreSQL differences:
--   SERIAL         → replaces AUTO_INCREMENT (auto-incrementing integer)
--   TIMESTAMP      → replaces DATETIME
--   DEFAULT NOW()  → replaces DEFAULT CURRENT_TIMESTAMP (both work in PgSQL)
--   DEFAULT 'marathi' → single quotes ONLY — double quotes = column/table name in PgSQL

CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    password_had VARCHAR(255) NOT NULL,       -- ⚠️ typo: should be password_hash — fixed below
    native_language VARCHAR(50) DEFAULT 'marathi',
    created_at TIMESTAMP DEFAULT NOW()
);


-- ============================================================
-- DAY 2 / DEBUG — Check Current Timestamp
-- ============================================================
-- Why: Quick sanity check that the DB connection is live.
--      Also useful to verify server timezone (affects date queries in Day 3).
--
-- MySQL equivalent:    SELECT NOW();      (identical)
-- PostgreSQL:          SELECT NOW();      (identical)
--
-- Returns something like: 2026-12-02 10:30:45.123456+05:30

SELECT NOW();


-- ============================================================
-- DAY 2 / DEBUG — List All Tables in the Database
-- ============================================================
-- Why: After CREATE TABLE, verify the table was actually created.
--      information_schema is a special built-in schema in both MySQL and PostgreSQL
--      that holds metadata (info about your tables, columns, etc.)
--
-- ⚠️ BUG IN ORIGINAL QUERY: WHERE table_schema = 'hiswara'
--      In PostgreSQL, your tables live in the 'public' schema by default.
--      'hiswara' is the DATABASE name, not the schema name.
--      Schema = namespace inside a database (PostgreSQL has schemas; MySQL doesn't)
--      Fix: WHERE table_schema = 'public'
--
-- MySQL equivalent:
--      SHOW TABLES;
--      -- or --
--      SELECT table_name FROM information_schema.tables
--      WHERE table_schema = 'hiswara';   ← MySQL: table_schema = database name
--
-- PostgreSQL difference:
--      MySQL: table_schema = database name (e.g. 'hiswara')
--      PostgreSQL: table_schema = schema name (almost always 'public')

-- ❌ Original (wrong — returns empty result):
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'hiswara'
ORDER BY table_schema, table_name;

-- ✅ Correct version for PostgreSQL:
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;


-- ============================================================
-- DAY 2 / DEBUG — Find Which Database You Are Connected To
-- ============================================================
-- Why: When you have multiple databases (hiswara, postgres, template1 etc.),
--      it's easy to run queries in the wrong one.
--      This confirms you're inside 'hiswara'.
--
-- MySQL equivalent:    SELECT DATABASE();         ← MySQL uses DATABASE()
-- PostgreSQL:          SELECT current_database(); ← PgSQL uses current_database()
--
-- Key difference: MySQL = DATABASE(), PostgreSQL = current_database()

SELECT current_database();


-- ============================================================
-- DAY 2 / DEBUG — List All Column Names in the Users Table
-- ============================================================
-- Why: Verify the users table has the correct columns after CREATE TABLE.
--      Useful when you forget what columns exist or want to check data types.
--
-- MySQL equivalent:
--      DESCRIBE users;
--      -- or --
--      SHOW COLUMNS FROM users;
--
-- PostgreSQL: no DESCRIBE command — use information_schema or \d in psql
--
-- Extended version (shows data type + nullable + default):
-- SELECT column_name, data_type, is_nullable, column_default
-- FROM information_schema.columns
-- WHERE table_name = 'users'
-- ORDER BY ordinal_position;

SELECT column_name
FROM information_schema.columns
WHERE table_name = 'users';


-- ============================================================
-- DAY 2 / HOTFIX — Rename Typo Column
-- ============================================================
-- Why: CREATE TABLE used 'password_had' instead of 'password_hash'.
--      The authController.ts queries `password_hash` from the DB.
--      If column name doesn't match, the login logic breaks silently.
--      Fix without dropping and recreating the table: ALTER TABLE RENAME COLUMN.
--
-- MySQL equivalent:
--      ALTER TABLE users CHANGE password_had password_hash VARCHAR(255) NOT NULL;
--      ← MySQL CHANGE requires repeating the full column definition
--
-- PostgreSQL:
--      ALTER TABLE users RENAME COLUMN password_had TO password_hash;
--      ← PostgreSQL RENAME COLUMN is cleaner — no need to repeat data type
--
-- Key difference:
--      MySQL:      CHANGE old_name new_name data_type  (must specify type again)
--      PostgreSQL: RENAME COLUMN old_name TO new_name  (type stays, only name changes)

ALTER TABLE users RENAME COLUMN password_had TO password_hash;

-- Verify the rename worked:
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'users'
ORDER BY ordinal_position;


-- ============================================================
-- DAY 2 / DEBUG — View All Users
-- ============================================================
-- Why: After testing register API in Postman, verify the row was actually inserted.
--      Check that password_hash is a bcrypt string (starts with $2b$)
--      and NOT the plain text password.
--
-- MySQL equivalent:    SELECT * FROM users;    (identical)
-- PostgreSQL:          SELECT * FROM users;    (identical)
--
-- Pro tip: avoid SELECT * in production code — select only needed columns:
-- SELECT id, name, email, native_language, created_at FROM users;

SELECT * FROM users;

-- Safer version (avoids showing password_hash in logs):
-- SELECT id, name, email, native_language, created_at FROM users;


-- ============================================================
-- DAY 2 / UTILITY — Clear All Users (for testing)
-- ============================================================
-- Why: During development you register many test accounts.
--      TRUNCATE deletes all rows and resets the SERIAL counter back to 1.
--      Useful when you want a clean slate without dropping the table.
--
-- MySQL equivalent:    TRUNCATE TABLE users;    (MySQL requires TABLE keyword)
-- PostgreSQL:          TRUNCATE users;          (TABLE keyword is optional)
--
-- Key difference:
--      MySQL:      TRUNCATE TABLE users;
--      PostgreSQL: TRUNCATE users;  or  TRUNCATE TABLE users;  (both work)
--
-- ⚠️ WARNING: TRUNCATE is irreversible — all rows gone instantly.
--             Use DELETE FROM users WHERE email = '...' for single row removal.
--
-- DELETE vs TRUNCATE:
--      DELETE FROM users;   → deletes rows one by one, can be rolled back, slow
--      TRUNCATE users;      → drops all rows instantly, resets sequence, cannot rollback easily

-- TRUNCATE users;   ← commented out intentionally — run manually only when needed

-- Single row delete (safer during testing):
-- DELETE FROM users WHERE email = 'test@hiswara.com';
