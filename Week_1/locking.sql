-- STEP 1 (run in EVERY session): session's process ID (will be different for each session)

SELECT pg_backend_pid() AS my_pid;



-- STEP 2: Observe how locks work


-- SESSION 1: start a transaction and update item 1. Without COMMIT.
BEGIN;
UPDATE inventory
SET stock = stock - 1
WHERE item_id = 1;

-- SESSION 2: run the exact same update.
-- Expected: the query HANGS (no prompt returns) because Session 1 holds a row-level exclusive lock on item_id = 1.
BEGIN;
UPDATE inventory
SET stock = stock - 1
WHERE item_id = 1;

-- While Session 2 is hanging, Session 3 runs STEP 3 below to investigate the locks. 

-- SESSION 1: release the lock.
-- Expected: Session 2's UPDATE finishes immediately.
COMMIT;

-- SESSION 2: finish its transaction and check the result.
-- Expected: stock = 98 (100 - 1 from S1 - 1 from S2)
COMMIT;
SELECT * FROM inventory WHERE item_id = 1;



-- STEP 3: Investigate the locks (SESSION 3)


-- 3a. Who is running what, and who is waiting?
SELECT pid,
       state,
       wait_event_type,
       wait_event,
       pg_blocking_pids(pid) AS blocked_by,
       left(query, 60)       AS query
FROM pg_stat_activity
WHERE datname = current_database()
  AND pid <> pg_backend_pid()
ORDER BY pid;

-- 3b. Only the sessions that are currently blocked, and their blockers.
SELECT pid                  AS waiting_pid,
       pg_blocking_pids(pid) AS blocked_by_pid,
       query                AS waiting_query
FROM pg_stat_activity
WHERE cardinality(pg_blocking_pids(pid)) > 0;

-- 3c. All locks held or awaited.
--     granted = true  -> lock is held
--     granted = false -> session is WAITING for this lock
SELECT l.pid,
       l.locktype,
       l.mode,
       l.granted,
       l.relation::regclass AS relation,
       l.transactionid
FROM pg_locks l
WHERE l.pid <> pg_backend_pid()
ORDER BY l.pid, l.granted DESC, l.locktype;

-- 3d. Combined view: waiting vs blocking sessions side by side.
SELECT waiting.pid   AS waiting_pid,
       waiting.query AS waiting_query,
       blocker.pid   AS blocking_pid,
       blocker.query AS blocking_query,
       blocker.state AS blocking_state
FROM pg_stat_activity waiting
JOIN pg_stat_activity blocker
  ON blocker.pid = ANY (pg_blocking_pids(waiting.pid));
