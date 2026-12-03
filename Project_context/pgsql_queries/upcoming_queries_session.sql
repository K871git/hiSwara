-- ============================================================
-- hiSwara — All PostgreSQL Queries (Day 1 to Day 3)
-- With MySQL differences for easy understanding
-- ============================================================
-- Active Connection: 127.0.0.1@5432@hiswara
-- ============================================================


-- ============================================================
-- QUICK REFERENCE: PostgreSQL vs MySQL KEY DIFFERENCES
-- ============================================================

-- 1. AUTO INCREMENT
--    MySQL  : INT AUTO_INCREMENT PRIMARY KEY
--    PgSQL  : SERIAL PRIMARY KEY  (or BIGSERIAL for large tables)

-- 2. STRING VALUES IN DEFAULT
--    MySQL  : DEFAULT "marathi"   (double quotes allowed)
--    PgSQL  : DEFAULT 'marathi'   (MUST use single quotes only)
--             Double quotes = column/table name reference in PgSQL

-- 3. CURRENT TIMESTAMP
--    MySQL  : DEFAULT CURRENT_TIMESTAMP
--    PgSQL  : DEFAULT NOW()  or  DEFAULT CURRENT_TIMESTAMP (both work)

-- 4. SHOW TABLES
--    MySQL  : SHOW TABLES;
--    PgSQL  : \dt   (in psql terminal)
--             or SELECT table_name FROM information_schema.tables
--             WHERE table_schema = 'public';

-- 5. SHOW DATABASES
--    MySQL  : SHOW DATABASES;
--    PgSQL  : \l   (in psql terminal)
--             or SELECT datname FROM pg_database;

-- 6. CURRENT DATABASE
--    MySQL  : SELECT DATABASE();
--    PgSQL  : SELECT current_database();

-- 7. COLUMN INFO
--    MySQL  : DESCRIBE users;
--    PgSQL  : \d users   (psql) or use information_schema

-- 8. STRING CONCAT
--    MySQL  : CONCAT(first, ' ', last)
--    PgSQL  : first || ' ' || last   (pipe operator)

-- 9. LIMIT/OFFSET
--    MySQL  : LIMIT 10 OFFSET 5
--    PgSQL  : LIMIT 10 OFFSET 5   (same — no difference here)

-- 10. ON CONFLICT (upsert)
--    MySQL  : ON DUPLICATE KEY UPDATE ...
--    PgSQL  : ON CONFLICT (column) DO NOTHING
--             ON CONFLICT (column) DO UPDATE SET col = value

-- ============================================================


-- ============================================================
-- DAY 1 — DATABASE SETUP
-- ============================================================

-- Create the hiSwara database
-- MySQL  : CREATE DATABASE hiswara;  (same)
-- PgSQL  :
CREATE DATABASE hiswara;

-- Connect to it (pgAdmin does this automatically when you select it)
-- psql terminal: \c hiswara


-- ============================================================
-- DAY 2 — USERS TABLE (Authentication)
-- ============================================================

-- Create users table
-- MySQL equivalent:
-- CREATE TABLE users (
--   id INT AUTO_INCREMENT PRIMARY KEY,
--   name VARCHAR(100) NOT NULL,
--   email VARCHAR(255) UNIQUE NOT NULL,
--   password_hash VARCHAR(255) NOT NULL,
--   native_language VARCHAR(50) DEFAULT 'marathi',
--   created_at DATETIME DEFAULT CURRENT_TIMESTAMP
-- );

-- PostgreSQL version:
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(255) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  native_language VARCHAR(50) DEFAULT 'marathi',
  created_at TIMESTAMP DEFAULT NOW()
);

-- NOTE: If you made a typo (password_had), fix with ALTER:
ALTER TABLE users RENAME COLUMN password_had TO password_hash;


-- ============================================================
-- DAY 2 — USEFUL INSPECTION QUERIES
-- ============================================================

-- Check current database
SELECT current_database();

-- List all tables in public schema
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;

-- Check all columns in users table
-- MySQL : DESCRIBE users;
-- PgSQL :
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_name = 'users'
ORDER BY ordinal_position;

-- Check all users (after register/login testing)
SELECT id, name, email, native_language, created_at FROM users;

-- Delete a test user (if needed during testing)
DELETE FROM users WHERE email = 'test@hiswara.com';

-- Check current timestamp
SELECT NOW();


-- ============================================================
-- DAY 3 — VOCABULARY TABLE
-- ============================================================

-- Stores daily English words for all users
-- MySQL equivalent:
-- CREATE TABLE vocabulary (
--   id INT AUTO_INCREMENT PRIMARY KEY,
--   word VARCHAR(100) NOT NULL,
--   marathi_meaning VARCHAR(255) NOT NULL,
--   example_sentence TEXT NOT NULL,
--   pronunciation_hint VARCHAR(255),
--   date DATE UNIQUE NOT NULL,
--   created_at DATETIME DEFAULT CURRENT_TIMESTAMP
-- );

-- PostgreSQL version:
CREATE TABLE vocabulary (
  id SERIAL PRIMARY KEY,
  word VARCHAR(100) NOT NULL,
  marathi_meaning VARCHAR(255) NOT NULL,
  example_sentence TEXT NOT NULL,
  pronunciation_hint VARCHAR(255),
  date DATE UNIQUE NOT NULL,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Why DATE UNIQUE: only one word per day globally


-- ============================================================
-- DAY 3 — USER VOCABULARY TABLE (Many-to-Many)
-- ============================================================

-- Tracks which words each user has learned
-- MySQL equivalent:
-- CREATE TABLE user_vocabulary (
--   id INT AUTO_INCREMENT PRIMARY KEY,
--   user_id INT,
--   vocabulary_id INT,
--   learned_at DATETIME DEFAULT CURRENT_TIMESTAMP,
--   UNIQUE KEY unique_user_word (user_id, vocabulary_id),
--   FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
--   FOREIGN KEY (vocabulary_id) REFERENCES vocabulary(id) ON DELETE CASCADE
-- );

-- PostgreSQL version:
CREATE TABLE user_vocabulary (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  vocabulary_id INTEGER REFERENCES vocabulary(id) ON DELETE CASCADE,
  learned_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(user_id, vocabulary_id)
);

-- Why ON DELETE CASCADE:
-- If a user is deleted → their learned words records auto delete too
-- If a vocabulary word is deleted → learned records auto delete too

-- Why UNIQUE(user_id, vocabulary_id):
-- Prevents same user from marking same word twice
-- MySQL uses: UNIQUE KEY name (col1, col2)
-- PgSQL uses: UNIQUE(col1, col2)  — cleaner syntax


-- ============================================================
-- DAY 3 — SEED VOCABULARY DATA
-- ============================================================

-- Insert 5 words for 5 days
-- NOTE: Use single quotes ONLY — double quotes will error in PgSQL

INSERT INTO vocabulary (word, marathi_meaning, example_sentence, pronunciation_hint, date) VALUES
('Confidence',    'आत्मविश्वास', 'Speak with confidence in every situation.',         'kon-fi-dens',         '2026-12-02'),
('Opportunity',   'संधी',        'Every day brings a new opportunity to learn.',      'op-or-too-ni-tee',    '2026-12-03'),
('Dedication',    'समर्पण',      'Success comes with dedication and hard work.',      'ded-i-kay-shun',      '2026-12-04'),
('Achievement',   'यश',          'Your achievement inspires everyone around you.',    'a-cheev-ment',        '2026-12-05'),
('Communication', 'संवाद',       'Good communication is the key to success.',         'ko-myoo-ni-kay-shun', '2026-12-06');


-- ============================================================
-- DAY 3 — VOCABULARY INSPECTION QUERIES
-- ============================================================

-- View all vocabulary words
SELECT * FROM vocabulary ORDER BY date;

-- Get today's word
-- MySQL  : WHERE date = CURDATE()
-- PgSQL  : WHERE date = CURRENT_DATE
SELECT * FROM vocabulary WHERE date = CURRENT_DATE;

-- Check what a user has learned
SELECT
  v.word,
  v.marathi_meaning,
  uv.learned_at
FROM vocabulary v
JOIN user_vocabulary uv ON v.id = uv.vocabulary_id
WHERE uv.user_id = 1
ORDER BY uv.learned_at DESC;

-- Count how many words a user has learned
SELECT COUNT(*) as total_learned
FROM user_vocabulary
WHERE user_id = 1;

-- Check if specific user learned today's word
SELECT uv.id
FROM user_vocabulary uv
JOIN vocabulary v ON v.id = uv.vocabulary_id
WHERE uv.user_id = 1
AND v.date = CURRENT_DATE;

-- ON CONFLICT example (used in markLearned controller)
-- MySQL  : INSERT IGNORE INTO ... or ON DUPLICATE KEY UPDATE
-- PgSQL  :
INSERT INTO user_vocabulary (user_id, vocabulary_id)
VALUES (1, 1)
ON CONFLICT (user_id, vocabulary_id) DO NOTHING;


-- ============================================================
-- GENERAL UTILITY QUERIES (useful during development)
-- ============================================================

-- List all tables with row counts
SELECT
  relname AS table_name,
  n_live_tup AS row_count
FROM pg_stat_user_tables
ORDER BY table_name;

-- Drop a table if you need to recreate (careful!)
-- MySQL  : DROP TABLE IF EXISTS tablename;
-- PgSQL  : same syntax
DROP TABLE IF EXISTS user_vocabulary;
DROP TABLE IF EXISTS vocabulary;
DROP TABLE IF EXISTS users;

-- Drop in correct order (foreign key constraints)
-- Always drop child tables before parent tables
-- user_vocabulary → before → vocabulary and users

-- Reset auto increment (if you dropped and recreated)
-- MySQL  : ALTER TABLE users AUTO_INCREMENT = 1;
-- PgSQL  : SERIAL resets automatically when table is recreated
--          or manually: ALTER SEQUENCE users_id_seq RESTART WITH 1;

-- ============================================================
-- END OF SESSION QUERIES
-- ============================================================
