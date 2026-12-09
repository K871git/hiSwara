-- Active: 1796118256746@@127.0.0.1@5432@shop_db@public
CREATE DATABASE shop_db;

CREATE table users (
    rule_id BIGINT genrated always as identity primary key,
)

/* Postgress Structure
A cluster can contain multiple databases.
A database can contain multiple schemas.
A schema can contain multiple table
*/

-- Schema contain the objects like Table, view, procedures, functions, sequences, types
-- view : stored sql query that gonna reuse again, only select query :
/*
create view high_salary_emp as select * from employees order by salary desc limit 5;
*/

-- MATERIALIZED VIEW : stores result of the select query, need to update when data changes
/*
create MATERIALIZED VIEW employees_city as select employee_name, city from 
employee;

if data changes then :
REFRESH MATERIALIZED VIEW employees_city;
*/

-- FUNCTION : Reusable block of SQL code that gonna perform task and return result
/*
CREATE FUNCTION add_numbers(a INT, b INT) 
RETURNS INT
LANGUAGE SQL
AS $$ 
SELECT a+b;
$$;

calling an functin :
select add_numbers(23,34);
*/

-- PROCEDURE : procedure is reusable block of SQL code used to perform operation or tasks

/*
CREATE PROCEDURE update_salary(emp_id INT)
LANGUAGE SQL
AS $$
UPDATE employee 
SET salary = salary + 5000
WHERE empid=emp_id;
$$;

calling the procedure 
CALL update_salary(126);
*/

-- SEQUENCE : is an object that auto genrate next number for table rows

/*
CREATE SEQUENCE emp_id_seq START 1 INCREMENT 1;

usage
empid INT DEFAULT nextval('emp_id_seq')

functions
nextval(), currval(), setval()
*/

-- TYPE : pgsql allow to create and store custom data-type

/*
CREATE TYPE emp_status AS ENUM(
'active', 'inactive', 'on_leave'
);

usage 
status emp_status

*/

select current_schema();

select SCHEMA_NAME
from information_schema.schemata
ORDER BY schema_name;

select current_database();

-- categories
CREATE TABLE category (
    id BIGINT GENERATED ALWAYS as IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);
-- adding the constraing for no duplicate category
-- table must not contain duplicate value when ading unique constraint
-- ALTER TABLE category ADD CONSTRAINT category_name_unique UNIQUE (name);


-- products
CREATE TABLE products (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    price NUMERIC(10, 2) NOT NULL,
    category_id BIGINT,
    CONSTRAINT fk_category_id FOREIGN KEY (category_id) REFERENCES category (id) ON DELETE set NULL
);

-- customers
CREATE TABLE customers (
    id BIGINT GENERATED ALWAYS as IDENTITY PRIMARY KEY,
    name varchar(100) NOT NULL,
    email VARCHAR(254) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- creating the custom type for the
CREATE TYPE order_status AS ENUM(
    'pending','processing','shipped','delivered','cancelled'
);

-- orders
CREATE TABLE orders (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id BIGINT,
    status order_status NOT NULL DEFAULT 'pending',
    total DECIMAL(10, 2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now(),
    CONSTRAINT fk_customer_id FOREIGN KEY (customer_id) REFERENCES customers (id) ON DELETE SET NULL
);

-- order_items
CREATE TABLE order_items (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id BIGINT,
    product_id BIGINT,
    quantity INT NOT NULL,
    unit_price NUMERIC(10, 2) NOT NULL,
    CONSTRAINT fk_order_id FOREIGN KEY (order_id) REFERENCES orders (id) on DELETE CASCADE,
    CONSTRAINT fk_product_id FOREIGN KEY (product_id) REFERENCES products (id) on delete RESTRICT,
    CONSTRAINT chk_quantity CHECK (quantity > 0),
    CONSTRAINT chk_unit_price CHECK (unit_price > 0)
);
-- ======================================= Information Schema Queries

select table_name
from information_schema.tables
WHERE
    table_schema = 'public'
    AND table_type = 'BASE TABLE'
ORDER BY table_name;