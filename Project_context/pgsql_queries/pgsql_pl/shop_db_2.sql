-- Active: 1796118256746@@127.0.0.1@5432@shop_db@public
CREATE DATABASE shop_db;

select current_database();

-- insert category
INSERT INTO category (name) VALUES ('Electronics');

INSERT INTO category (name) VALUES ('Clothing');

INSERT INTO category (name) VALUES ('Books');
----
INSERT INTO category (name) VALUES ('Sports');

INSERT INTO category (name) VALUES ('Home & Kitchen');

INSERT INTO category (name) VALUES ('Toys');

INSERT INTO category (name) VALUES ('Beauty');

INSERT INTO category (name) VALUES ('Automotive');

INSERT INTO category (name) VALUES ('Garden');

INSERT INTO category (name) VALUES ('Music');
-- total: 10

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
-- remeaning
INSERT INTO
    products (name, price, category_id)
VALUES (
        'Nike Running Shoes',
        89.99,
        4
    ),
    ('Coffee Maker', 49.99, 5),
    ('Lego Classic Set', 39.99, 6),
    ('Sony Headphones', 149.99, 1);
-- ids: 7, 8, 9, 10
SELECT * from public.products;

-- insert into customers
INSERT INTO
    customers (name, email)
VALUES ('Kishor', 'kishor@test.com'),
    ('Rahul', 'rahul@test.com'),
    ('Priya', 'priya@test.com');

INSERT INTO
    customers (name, email)
VALUES ('Amit', 'amit@test.com'),
    ('Sneha', 'sneha@test.com'),
    ('Rohit', 'rohit@test.com'),
    ('Meera', 'meera@test.com'),
    ('Suresh', 'suresh@test.com'),
    ('Anjali', 'anjali@test.com'),
    ('Vikram', 'vikram@test.com');
-- total: 10
SELECT * from public.customers;

-- ==================
-- after insert get the Id of the row
-- in mysql getting last_insert_id(); after the insert

INSERT INTO
    orders (customer_id, total)
VALUES (1, 1049.98)
RETURNING
    id

INSERT INTO
    orders (customer_id, total, status)
VALUES (2, 149.99, 'processing'),
    (3, 89.99, 'shipped'),
    (4, 79.98, 'delivered'),
    (5, 299.99, 'pending'),
    (6, 69.99, 'cancelled'),
    (7, 189.98, 'shipped'),
    (8, 39.99, 'delivered');

INSERT INTO
    orders (customer_id, total, status)
VALUES (9, 259.98, 'pending')
RETURNING
    id,
    customer_id,
    total;

INSERT INTO
    orders (customer_id, total, status)
VALUES (10, 179.99, 'processing')
RETURNING
    id,
    customer_id,
    total;
-- total: 10 orders
SELECT * from public.orders;

-- order_items
-- order 1: iPhone + Levi Jeans
INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (1, 1, 1, 999.99),
    (1, 3, 1, 49.99);

-- order 2: Sony Headphones
INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (2, 10, 1, 149.99);

-- order 3: Nike Shoes
INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (3, 7, 1, 89.99);

-- order 4: Lego x2
INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (4, 9, 2, 39.99);

-- order 5: Samsung TV
INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (5, 2, 1, 599.99);

-- order 6: T-Shirt x2 + Sherlock
INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (6, 4, 2, 19.99),
    (6, 5, 1, 20.99);

-- order 7: Coffee Maker + Nike + Sherlock
INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (7, 8, 1, 49.99),
    (7, 7, 1, 89.99),
    (7, 5, 2, 20.99);

-- order 8: Lego
INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (8, 9, 1, 39.99);

-- order 9: Headphones + Nike + Atomic Habits x2 — RETURNING
INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (9, 10, 1, 149.99),
    (9, 7, 1, 89.99),
    (9, 6, 2, 10.99)
RETURNING
    *;

-- order 10: Coffee Maker x2 + Atomic Habits
INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (10, 8, 2, 49.99),
    (10, 6, 1, 10.99);

select * from order_items;

-- ============================== Information schema
select table_name
from information_schema.tables
where
    table_schema = 'public'
    and table_type = 'BASE TABLE';



-- inserting the null 

INSERT INTO products (name, price, category_id) VALUES
    ('Mystery Gadget',    19.99, NULL),
    ('Unnamed Bundle',    49.99, NULL),
    ('Sample Product',     9.99, NULL),
    ('Clearance Item',     4.99, NULL),
    ('Unclassified Tool', 14.99, NULL);

INSERT INTO orders (customer_id, total, status) VALUES
    (NULL, 59.99,  'pending'),
    (NULL, 129.99, 'shipped'),
    (NULL, 24.99,  'delivered'),
    (NULL, 89.99,  'cancelled'),
    (NULL, 44.99,  'processing');
-- NULL product_id: item exists but product was removed
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
    (1, NULL, 1, 29.99),
    (2, NULL, 2, 14.99),
    (3, NULL, 1, 99.99);

-- NULL order_id: item not yet assigned to an order (draft/cart)
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
    (NULL, 3, 1, 49.99),
    (NULL, 5, 2, 20.99);
