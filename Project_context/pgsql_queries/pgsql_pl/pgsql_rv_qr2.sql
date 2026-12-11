-- like is case sensitive
select * from products where name like '%phone%';

select * from products where name ILIKE '%phone%';

select * from products where upper(name) LIKE '%PHONE%';

select name
from products
WHERE
    id not IN (
        select product_id
        from order_items
        where
            price < 100
    );

select total
from orders
where
    created_at BETWEEN '2026-12-05' AND '2026-12-10';

select * from orders where total BETWEEN 50 AND 100;

-- order with no customer
select * from orders WHERE customer_id IS NULL;

select * from orders WHERE customer_id IS NOT NULL;

-- COALESC returns first non null value
SELECT COALESCE(NULL, NULL, 100);

SELECT p.name, COALESCE(c.name, 'Uncategorized') AS category_name
from products p
    left JOIN category c on p.category_id = c.id;

-- PHASE 3 