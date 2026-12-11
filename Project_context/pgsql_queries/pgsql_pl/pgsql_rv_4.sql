/*
BEGIN;
UPDATE orders SET status = 'processing' WHERE id = 2;
COMMIT;
*/
-- The savepoint is exactly for this — catch the failure, recover, retry correctly.

BEGIN;

INSERT INTO
    order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
VALUES (1, 1, -5, 99.99);

COMMIT;

SELECT * from order_items;