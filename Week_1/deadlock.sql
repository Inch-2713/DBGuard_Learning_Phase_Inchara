SELECT pg_backend_pid() AS my_pid;

-- SESSION 1: begin and lock item 1
BEGIN;
UPDATE inventory
SET stock = stock - 1
WHERE item_id = 1;

-- SESSION 2: begin and lock item 2
BEGIN;
UPDATE inventory
SET stock = stock - 1
WHERE item_id = 2;

-- Both transactions now hold a lock on a DIFFERENT row. No problem yet.

-- SESSION 1: request item 2 (held by Session 2)
-- Expected: HANGS (waiting for Session 2)
UPDATE inventory
SET stock = stock - 1
WHERE item_id = 2;

-- SESSION 2: request item 1 (held by Session 1)
-- This closes the cycle:  S1 -> waits for S2 -> waits for S1
UPDATE inventory
SET stock = stock - 1
WHERE item_id = 1;

-- Victim is the session in which error message appeared
ROLLBACK;
--     in THAT session. The OTHER session's UPDATE will complete immediately.

-- In the surviving session, finish up:
COMMIT;

-- Check the final result 
-- Only the surviving transaction's changes should be visible.
SELECT * FROM inventory WHERE item_id IN (1, 2) ORDER BY item_id;



