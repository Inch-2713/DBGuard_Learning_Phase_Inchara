SELECT pg_backend_pid() AS my_pid;


-- EXPERIMENT A: Deadlock under both isolation levels

--  A1: READ COMMITTED 

-- SESSION 1
BEGIN ISOLATION LEVEL READ COMMITTED;
UPDATE inventory 
SET stock = 10 
WHERE item_id = 1;

-- SESSION 2
BEGIN ISOLATION LEVEL READ COMMITTED;
UPDATE inventory 
SET stock = 20 
WHERE item_id = 2;

-- SESSION 1  (waits for Session 2)
UPDATE inventory 
SET stock = 10 
WHERE item_id = 2;

-- SESSION 2  (closes the cycle -> deadlock detected)
UPDATE inventory 
SET stock = 20 
WHERE item_id = 1;

-- aborted session
ROLLBACK;
-- surviving session
COMMIT;  

-- A2: REPEATABLE READ (run setup.sql first) 

-- SESSION 1
BEGIN ISOLATION LEVEL REPEATABLE READ;
UPDATE inventory 
SET stock = 10 
WHERE item_id = 1;

-- SESSION 2
BEGIN ISOLATION LEVEL REPEATABLE READ;
UPDATE inventory 
SET stock = 20 
WHERE item_id = 2;

-- SESSION 1
UPDATE inventory 
SET stock = 10 
WHERE item_id = 2;

-- SESSION 2
UPDATE inventory SET 
stock = 20 
WHERE item_id = 1;

-- Note: the deadlock error is the same, because deadlocks come from circular lock waits, not from the isolation level.

-- aborted session
ROLLBACK;
-- surviving session
COMMIT;  


-- EXPERIMENT B: Non-repeatable read (Same row is read twice in one transaction and returns different values)

-- B1: READ COMMITTED 

-- SESSION 1
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT stock 
FROM inventory 
WHERE item_id = 1;     

-- SESSION 2  (autocommit; change is committed right away)
UPDATE inventory 
SET stock = 50 
WHERE item_id = 1;

-- SESSION 1
SELECT stock 
FROM inventory 
WHERE item_id = 1;      

COMMIT;

-- B2: REPEATABLE READ (run setup.sql first) 

-- SESSION 1
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT stock 
FROM inventory 
WHERE item_id = 1;      

-- SESSION 2
UPDATE inventory 
SET stock = 50 
WHERE item_id = 1;

-- SESSION 1
SELECT stock 
FROM inventory 
WHERE item_id = 1;     

COMMIT;

SELECT stock FROM inventory WHERE item_id = 1;      


-- EXPERIMENT C: Phantom read (The same range query returns a different SET of rows)

--  C1: READ COMMITTED 

-- SESSION 1
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT * FROM inventory WHERE stock BETWEEN 50 AND 150 ORDER BY item_id;


-- SESSION 2  (autocommit insert of a new matching row)
INSERT INTO inventory (item_id, item_name, stock) VALUES (6, 'Speaker', 75);

-- SESSION 1
SELECT * FROM inventory WHERE stock BETWEEN 50 AND 150 ORDER BY item_id;

COMMIT;

-- C2: REPEATABLE READ (run setup.sql first) 

-- SESSION 1
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT * FROM inventory WHERE stock BETWEEN 50 AND 150 ORDER BY item_id;

-- SESSION 2
INSERT INTO inventory (item_id, item_name, stock) VALUES (6, 'Speaker', 75);

-- SESSION 1
SELECT * FROM inventory WHERE stock BETWEEN 50 AND 150 ORDER BY item_id;

COMMIT;

SELECT * FROM inventory WHERE stock BETWEEN 50 AND 150 ORDER BY item_id;  




