-- Active: 1796118256746@@127.0.0.1@5432@hiswara
CREATE DATABASE hiswara;

CREATE Table users(
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) not NULL,
    email VARCHAR(255) UNIQUE not NULL,
    password_had VARCHAR(255) NOT null,
    native_language VARCHAR(50) DEFAULT 'Marathi',
    created_at TIMESTAMP DEFAULT now()
);

select now();

# using the informaction_schema to identify the tables in the schema

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'hiswara'
ORDER BY table_schema, table_name;

#find current DB
select current_database();
SELECT column_name FROM information_schema.columns WHERE table_name = 'users';
alter table users RENAME COLUMN password_had to password_hash;

select * from users;
-- TRUNCATE users;