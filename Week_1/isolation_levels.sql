-- =====================================================================
-- isolation_levels.sql : Isolation-level experiments (Task 3, Step 6)
-- Needs TWO psql sessions (Session 1 and Session 2).
-- Compare READ COMMITTED (PostgreSQL's default) with REPEATABLE READ.
-- Re-run setup.sql before each experiment so you start from clean data
-- (item 1 = 100, item 2 = 80, ..., 5 items total).
-- =====================================================================


-- =====================================================================
-- EXPERIMENT A: Deadlock under both isolation levels
-- Run Part A1 with READ COMMITTED, then reset (setup.sql) and
-- run Part A2 with REPEATABLE READ.
-- =====================================================================

-- ---------- A1: READ COMMITTED ----------

-- [1] SESSION 1
BEGIN ISOLATION LEVEL READ COMMITTED;
UPDATE inventory SET stock = 10 WHERE item_id = 1;

-- [2] SESSION 2
BEGIN ISOLATION LEVEL READ COMMITTED;
UPDATE inventory SET stock = 20 WHERE item_id = 2;

-- [3] SESSION 1  (waits for Session 2)
UPDATE inventory SET stock = 10 WHERE item_id = 2;

-- [4] SESSION 2  (closes the cycle -> deadlock detected)
UPDATE inventory SET stock = 20 WHERE item_id = 1;

-- [5] Run ROLLBACK in the aborted session, COMMIT in the survivor.
--     Record: which session was aborted? what is the exact error?
ROLLBACK;
-- COMMIT;  (in the surviving session)

-- ---------- A2: REPEATABLE READ (run setup.sql first) ----------

-- [1] SESSION 1
BEGIN ISOLATION LEVEL REPEATABLE READ;
UPDATE inventory SET stock = 10 WHERE item_id = 1;

-- [2] SESSION 2
BEGIN ISOLATION LEVEL REPEATABLE READ;
UPDATE inventory SET stock = 20 WHERE item_id = 2;

-- [3] SESSION 1
UPDATE inventory SET stock = 10 WHERE item_id = 2;

-- [4] SESSION 2
UPDATE inventory SET stock = 20 WHERE item_id = 1;

-- [5] Clean up as before. Compare with A1.
--     Note: the deadlock error is the same, because deadlocks come from
--     circular lock waits, not from the isolation level.
ROLLBACK;
-- COMMIT;  (in the surviving session)


-- =====================================================================
-- EXPERIMENT B: Non-repeatable read
-- Same row is read twice in one transaction and returns different values.
-- Run B1 (READ COMMITTED), reset, then B2 (REPEATABLE READ).
-- =====================================================================

-- ---------- B1: READ COMMITTED ----------

-- [1] SESSION 1
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT stock FROM inventory WHERE item_id = 1;      -- first read: 100

-- [2] SESSION 2  (autocommit; change is committed right away)
UPDATE inventory SET stock = 50 WHERE item_id = 1;

-- [3] SESSION 1
SELECT stock FROM inventory WHERE item_id = 1;      -- second read
-- Expected: 50  -> NON-REPEATABLE READ (value changed inside one transaction)
COMMIT;

-- ---------- B2: REPEATABLE READ (run setup.sql first) ----------

-- [1] SESSION 1
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT stock FROM inventory WHERE item_id = 1;      -- first read: 100

-- [2] SESSION 2
UPDATE inventory SET stock = 50 WHERE item_id = 1;

-- [3] SESSION 1
SELECT stock FROM inventory WHERE item_id = 1;      -- second read
-- Expected: 100 -> the transaction keeps using its original snapshot
COMMIT;
SELECT stock FROM inventory WHERE item_id = 1;      -- after COMMIT: 50


-- =====================================================================
-- EXPERIMENT C: Phantom read
-- The same range query returns a different SET of rows.
-- Run C1 (READ COMMITTED), reset, then C2 (REPEATABLE READ).
-- =====================================================================

-- ---------- C1: READ COMMITTED ----------

-- [1] SESSION 1
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT * FROM inventory WHERE stock BETWEEN 50 AND 150 ORDER BY item_id;
-- Expected rows: items 1, 2, 3 (stock 100, 80, 60)

-- [2] SESSION 2  (autocommit insert of a new matching row)
INSERT INTO inventory (item_id, item_name, stock) VALUES (6, 'Speaker', 75);

-- [3] SESSION 1
SELECT * FROM inventory WHERE stock BETWEEN 50 AND 150 ORDER BY item_id;
-- Expected: item 6 now appears -> PHANTOM READ
COMMIT;

-- ---------- C2: REPEATABLE READ (run setup.sql first) ----------

-- [1] SESSION 1
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT * FROM inventory WHERE stock BETWEEN 50 AND 150 ORDER BY item_id;

-- [2] SESSION 2
INSERT INTO inventory (item_id, item_name, stock) VALUES (6, 'Speaker', 75);

-- [3] SESSION 1
SELECT * FROM inventory WHERE stock BETWEEN 50 AND 150 ORDER BY item_id;
-- Expected: item 6 does NOT appear. PostgreSQL's REPEATABLE READ uses
-- snapshot isolation, so it also prevents phantoms (stricter than the
-- SQL standard requires).
COMMIT;
SELECT * FROM inventory WHERE stock BETWEEN 50 AND 150 ORDER BY item_id;  -- now shows item 6


-- =====================================================================
-- EXPERIMENT D (extra): Update conflict under REPEATABLE READ
-- Shows how REPEATABLE READ handles writing to a row that changed
-- after the snapshot was taken. (Run setup.sql first.)
-- =====================================================================

-- [1] SESSION 1
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT stock FROM inventory WHERE item_id = 1;      -- snapshot taken: 100

-- [2] SESSION 2  (autocommit)
UPDATE inventory SET stock = stock - 10 WHERE item_id = 1;

-- [3] SESSION 1
UPDATE inventory SET stock = stock - 5 WHERE item_id = 1;
-- Expected: ERROR: could not serialize access due to concurrent update
ROLLBACK;

-- Repeat the same steps with READ COMMITTED: S1's update succeeds
-- and works on the latest committed value (90 -> 85).
-- Compare the two behaviours in notes.md.


-- =====================================================================
-- Summary table to fill in notes.md (observed results)
--
--  Anomaly / Behaviour     | READ COMMITTED | REPEATABLE READ
--  ------------------------+----------------+----------------
--  Dirty read              | not possible   | not possible
--  Non-repeatable read     |                |
--  Phantom read            |                |
--  Deadlock                |                |
--  Update conflict (Exp D) |                |
-- =====================================================================
