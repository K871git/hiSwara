-- JOINS

select p.name, p.price
from products p
    INNER JOIN category c on c.id = p.category_id;

select p.name, p.price, c.name
from products p
    left JOIN category c on p.category_id = c.id;

select p.name as product, p.price as price, COALESCE(c.name, 'No Category')
from products p
    left JOIN category c on p.category_id = c.id
ORDER BY c.name, p.name;

-- RIGHT JOIN
SELECT COALESCE(p.name, 'Product Not Found') as product, COALESCE(p.price, 0.0) as price, c.name as Category
from products p
    right JOIN category c on p.category_id = c.id
ORDER BY p.name, c.name;

select c.name as category, p.name as product
from products p
    right JOIN category c on p.category_id = c.id;

-- pgsql FULL OUTER JOIN SUPPORT

select c.name, p.name, p.price
from products p
    FULL OUTER JOIN category c on p.category_id = c.id;

-- self join to find products sharing same category

select
    p1.name as product1,
    p2.name as product2,
    c.name as Category
from
    products p1
    -- join on same table to find same product 
    JOIN products p2 on p1.category_id = p2.category_id
    AND p1.id != p2.id
    JOIN category c on p1.category_id = c.id;

SELECT c.name as Customer, p.name as Product
from customers c
    CROSS JOIN products p
ORDER BY c.name, p.name;

-- GROUP BY

select c.name, sum(o.total) as Total_revenue
from customers c
    JOIN orders o on c.id = o.customer_id
GROUP BY
    c.id,
    c.name
ORDER BY Total_revenue DESC;

SELECT
    c.name as Customer,
    count(o.id) as Total_orders,
    round(avg(o.total), 2) as Avg_price,
    min(o.total) as cheapest_order,
    max(o.total) as expansive_order
from orders o
    LEFT JOIN customers c on o.customer_id = c.id
GROUP BY
    c.id,
    c.name
ORDER BY Total_orders, Avg_price DESC;

SELECT MIN(name), category_id, COUNT(*) AS product_count
FROM products
GROUP BY
    category_id;

select c.name, count(o.id) AS order_count
from customers c
    JOIN orders o on c.id = o.customer_id
GROUP BY
    c.id,
    c.name
HAVING
    count(o.id) > 1;

select p.name, SUM(oi.quantity) as Total_sold, count(DISTINCT o.customer_id) as unique_buyers
from
    products p
    join order_items oi on p.id = oi.product_id
    JOIN orders o on o.id = oi.order_id
GROUP BY
    p.id,
    p.name
ORDER BY Total_sold LIMIT 3;

select COLUMN_NAME
from information_schema.columns
WHERE
    table_name = 'order_items';

select * from products;

select * from products where id = 4;

select * from orders where id = 2;