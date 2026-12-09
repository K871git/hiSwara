-- Active: 1796118256746@@127.0.0.1@5432@shop_db@public
CREATE DATABASE shop_db;
select current_database();

-- insert category
INSERT INTO category (name) VALUES ('Electronics');
INSERT INTO category (name) VALUES ('Clothing');
INSERT INTO category (name) VALUES ('Books');
-- update category set name='E-commerce' where id=2;
SELECT * from category;

-- ==================
-- insert products

INSERT into
    public.products (name, price, category_id)
VALUES ('iPhone', 999.99, 1),
    ('Samsung TV', 599.99, 1),
    ('Levi Jeans', 49.99, 2),
    ('T-Shirt', 19.99, 2),
    ('Sherlock Holmes', 20.99, 3),
    ('Automic Habbits', 10.99, 3);

SELECT * from public.products;

-- insert into customers
INSERT INTO customers (name, email) VALUES
    ('Kishor', 'kishor@test.com'),
    ('Rahul', 'rahul@test.com'),
    ('Priya', 'priya@test.com');

SELECT * from public.customers;

-- ==================
-- after insert get the Id of the row
-- in mysql getting last_insert_id(); after the insert


insert INTO public.orders (customer_id,total) VALUES
(1,999.99) RETURNING id,customer_id,status,created_at; 

INSERT INTO orders (customer_id, total)
VALUES (1, 1049.98)
RETURNING id


INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
    (1, 1, 1, 999.99),
    (1, 5, 1, 49.99);

SELECT * from public.orders;


-- ============================== Information schema
select table_name
from information_schema.tables
where
    table_schema = 'public'
    and table_type = 'BASE TABLE';