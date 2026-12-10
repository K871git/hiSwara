-- finding all tables in schema

-- pgsql queries parameters are case sensitive
select TABLE_NAME
from information_schema.tables
where
    table_schema = 'public'
    and table_type = 'BASE TABLE';

-- SELECT
select * from products where price > 50 ORDER BY price DESC LIMIT 3;

select name, price from products ORDER BY id LIMIT 3 OFFSET 3;

-- pgsql support this
select name, price, category_id
from products
ORDER BY id
FETCH FIRST
    3 ROWS ONLY
OFFSET
    3;

-- standerd SQL way
select name, price, category_id
from products
ORDER BY id
OFFSET
    3 ROWS
FETCH FIRST
    3 ROWS ONLY;

select DISTINCT
    customer_id
FROM orders
where
    created_at >= now() - INTERVAL '10 days';

-- column alias
select
    'Order #' || id || '-' || status AS order_label,
    total
from orders
ORDER BY id;

SELECT concat('Order #', id, '-', status) as order_status, total
from orders
ORDER BY id;

select concat('I', ' am', ' Improving');

-- =====================
-- UPDATE

SELECT * from orders where id = 6;
-- initial status was cancelled
update orders set status = 'delivered' where id = 6;

-- multiple update
select * from products where name LIKE 'iP%';

update products set name = 'iPhone 17', price = 899.99 where id = 1;

-- update with return
select * from orders where id = 5;

UPDATE orders
SET
    status = 'cancelled'
where
    id = 5
RETURNING
    id,
    customer_id,
    status,
    total;

-- update with subquery
select name, price, ((price) - (price * 0.30)) as "30%_off"
from products
where
    category_id = (
        SELECT id
        from category
        where
            name = 'Books'
    );

update products
set
    price = price * 0.90
where
    category_id = (
        select id
        from category
        where
            name = 'Books'
    );

-- for join in update, postgres uses the FROM ..WHERE syntax
UPDATE orders
SET
    total = total + 10
FROM customers
WHERE
    orders.customer_id = customers.id
    AND orders.status = 'pending';

SELECT * from orders;

-- DELETE
-- DELETE FROM orders
-- WHERE id = 6
-- RETURNING id, customer_id, status, total;

select oi.order_id, oi.quantity, oi.unit_price, o.status, o.total
from order_items oi
    JOIN orders o ON oi.order_id = o.id;

select * from order_items where order_id IN (select id from orders);