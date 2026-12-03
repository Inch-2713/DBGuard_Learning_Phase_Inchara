-- =====================================================================
-- deadlock.sql : Deadlock experiment (Task 3, Steps 4 and 5)
-- Needs TWO psql sessions (Session 1 and Session 2).
-- Run setup.sql first so item 1 and item 2 are in a clean state.
-- Execute the steps in numeric order, noting the time/order of each.
-- =====================================================================

-- [1] SESSION 1: begin and lock item 1
BEGIN;
UPDATE inventory
SET stock = stock - 1
WHERE item_id = 1;

-- [2] SESSION 2: begin and lock item 2
BEGIN;
UPDATE inventory
SET stock = stock - 1
WHERE item_id = 2;

-- Both transactions now hold a lock on a DIFFERENT row. No problem yet.

-- [3] SESSION 1: request item 2 (held by Session 2)
--     Expected: HANGS (waiting for Session 2)
UPDATE inventory
SET stock = stock - 1
WHERE item_id = 2;

-- [4] SESSION 2: request item 1 (held by Session 1)
--     This closes the cycle:  S1 -> waits for S2 -> waits for S1
--     Expected: after about 1 second (deadlock_timeout) PostgreSQL
--     detects the cycle and aborts ONE of the two transactions with:
--
--       ERROR:  deadlock detected
--       DETAIL: Process <pid_a> waits for ShareLock on transaction <xid_b>;
--               blocked by process <pid_b>.
--               Process <pid_b> waits for ShareLock on transaction <xid_a>;
--               blocked by process <pid_a>.
--       HINT:   See server log for query details.
--       CONTEXT: while updating tuple (0,x) in relation "inventory"
--
--     COPY THE EXACT MESSAGE YOU SEE and take a screenshot.
UPDATE inventory
SET stock = stock - 1
WHERE item_id = 1;

-- [5] Identify the victim. The session that received "ERROR: deadlock detected"
--     was aborted. Its transaction is now in a failed state, so run:
--       ROLLBACK;
--     in THAT session. The OTHER session's UPDATE will complete immediately.

-- [6] In the surviving session, finish up:
COMMIT;

-- [7] Check the final result (any session).
--     Only the surviving transaction's changes should be visible.
SELECT * FROM inventory WHERE item_id IN (1, 2) ORDER BY item_id;


-- =====================================================================
-- Useful extras
-- =====================================================================

-- Check how long PostgreSQL waits before running deadlock detection
SHOW deadlock_timeout;

-- View the server log to see the full deadlock report (run in a normal shell):
--   docker logs pg-db --tail 30

-- Optional: during step [3]/[4], before the deadlock is detected, run this
-- in a third session to see the circular wait:
SELECT pid,
       pg_blocking_pids(pid) AS blocked_by,
       left(query, 50)       AS query
FROM pg_stat_activity
WHERE cardinality(pg_blocking_pids(pid)) > 0;


-- =====================================================================
-- STEP 5: Transaction schedule (fill in with what YOU observed)
-- Put the final table in notes.md. Template:
--
--  Time | Session 1                        | Session 2
--  -----+----------------------------------+---------------------------------
--   1   | BEGIN                            |
--   2   | UPDATE item 1 (lock acquired)    |
--   3   |                                  | BEGIN
--   4   |                                  | UPDATE item 2 (lock acquired)
--   5   | UPDATE item 2 (WAIT)             |
--   6   |                                  | UPDATE item 1 (WAIT) -> cycle
--   7   | (deadlock detected after ~1s)    | (one session aborted: ERROR)
--   8   | ROLLBACK / continues + COMMIT    | continues + COMMIT / ROLLBACK
--
-- Replace the last rows with the real outcome from your run.
-- =====================================================================
