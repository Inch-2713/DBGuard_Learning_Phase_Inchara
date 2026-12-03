# Part 1: Summary – Database Transactions and Lock Scheduling

ACID stands for Atomicity, Consistency, Isolation, and Durability. These properties ensure that database transactions are executed correctly. Atomicity means that either all operations of a transaction are completed or none of them are. Consistency ensures that the database remains valid after a transaction. Isolation prevents concurrently executing transactions from interfering with each other, and Durability ensures that committed changes are saved permanently. When multiple transactions try to access the same data, databases use locks to control access. Shared locks allow multiple transactions to read the same data, whereas exclusive locks allow only one transaction to modify it. If a transaction requests a lock that is already held by another transaction, it must wait until the lock is released. The database uses locking protocols such as Strict Two-Phase Locking (Strict 2PL) to maintain correctness.

When multiple transactions are waiting for the same lock, a scheduling policy determines which transaction gets the lock next. FIFO (First In, First Out) follows the arrival order, meaning the transaction that starts waiting first is prioritiesed first. However, FIFO does not consider how many other transactions are blocked by a particular transaction. CATS (Contention-Aware Transaction Scheduling) improves upon FIFO by assigning scheduling weights based on the number of other transactions a waiting transaction is blocking. It prioritizes the transaction whose progress can unblock the largest number of other transactions. This helps reduce the overall blocking impact and can improve throughput, especially when there is high contention in the database.

---

# Concept Notes

## Transactions

- **Transaction** – a single logical unit of work performed by a database
- **ACID properties**
  - **Atomicity** – All or nothing
  - **Consistency** – Database remains valid
  - **Isolation** – Transactions don't interfere
  - **Durability** – Changes are permanent
- **Commit** – Save the changes
- **Rollback** – Undo the changes

## Transaction States

- **Active** – Transaction is executing
- **Partially committed** – Final statement is executed
- **Committed** – Changes are saved permanently
- **Failed** – Transaction cannot continue
- **Aborted** – Changes are rolled back
- **Terminated** – Transaction has left the system

## Locking

**Locking** – a mechanism used in a DBMS to control access to data when multiple transactions try to access or modify it simultaneously.

- **Shared lock (S-Lock)** – used when a transaction wants to read data
  - Multiple transactions can hold an S-Lock on the same data
  - They can all read the data
  - Nobody can modify the data
- **Exclusive lock (X-Lock)** – used when a transaction wants to modify data
  - Only one transaction can hold an X-Lock
  - No other transaction can read or modify the data
  - Prevents other transactions from accessing the data until the lock is released

### Lock Compatibility

| Existing lock / Requested lock → | S              | X              |
| -------------------------------- | -------------- | -------------- |
| **S**                            | Compatible     | Not Compatible |
| **X**                            | Not Compatible | Not Compatible |

## Two-Phase Locking (2PL)

- **Growing phase** – can acquire locks, can upgrade an S-Lock to an X-Lock, cannot release locks
- **Shrinking phase** – can release locks, can downgrade an X-Lock to an S-Lock, cannot acquire new locks

### Strict Two-Phase Locking (Strict 2PL)

- A transaction must hold all its X-Locks until it commits or aborts
- This prevents dirty reads

## Conflict Serializability

- Two operations conflict if they belong to different transactions, operate on the same data, and at least one of them is a write operation
- **Serial schedule** – Transactions execute one after another
- **Concurrent schedule** – Transactions execute in an interleaved manner
- Cycle shouldn't exist

## Deadlocks

**Deadlock** – two or more transactions are waiting for each other to release locks and none of them can proceed.

Conditions for a deadlock:

- **Mutual exclusion** – At least one resource must be held in a non-shareable manner
- **Hold and wait** – A transaction holds one resource while waiting to acquire another resource
- **No preemption** – A resource cannot be forcibly taken away from a transaction. It must be released voluntarily or through transaction abort/recovery
- **Circular wait** – A circular chain of transactions exists, where each transaction waits for a resource held by the next transaction

Detection and recovery:

- **Wait-for graph** – a directed graph used by the DBMS to detect deadlocks; it shows which transaction is waiting for which other transaction
- **Deadlock recovery** – The DBMS needs to break the cycle so that at least one transaction can continue. The most common technique is Transaction Rollback (Victim Selection)

## Isolation

**Isolation** – ensures that concurrently executing transactions do not interfere with each other in ways that produce incorrect results.

### Concurrency Problems

- **Dirty read** – one transaction reads data that another transaction has modified but NOT yet committed
- **Non-repeatable read** – a transaction reads the same row twice but gets different values because another transaction modified and committed that row in between
- **Phantom read** – a transaction executes the same query twice but gets a different set of rows because another transaction inserted, deleted, or modified rows that satisfy the query condition

### Isolation Levels

- **Read Committed** – ensures that a transaction can only read committed data
- **Repeatable Read** – ensures that if a transaction reads a particular row, subsequent reads of that same row return the same value during that transaction

## Scheduling

- **FIFO scheduling** – FIFO stands for First In First Out
- **Contention** – occurs when multiple transactions compete for the same database resource, such as a lock
- **Blocking** – happens when one transaction cannot proceed because another transaction is holding a lock it needs
- **CATS scheduling weights** – CATS stands for Contention-Aware Transaction Scheduling. It prioritizes the transaction whose progress can unblock the largest number of other transactions

### FIFO vs CATS

| Feature                      | FIFO                   | CATS                               |
| ---------------------------- | ---------------------- | ---------------------------------- |
| Priority based on            | Arrival time           | Blocking weight                    |
| Main objective               | Maintain arrival order | Reduce blocking impact             |
| Considers dependencies?      | No                     | Yes                                |
| Complexity                   | Simple                 | More complex                       |
| Fairness                     | Arrival-order fairness | May favour high-weight transaction |
| Performance under contention | Can be inefficient     | Can improve throughput             |

---

# Part 2: SQLite – Transactions and Atomicity

## Comparison of Both Experiments: Transactions vs. No Transactions

**Experiment 1 – With a transaction:** In this experiment, a transaction was used to perform the database operations. When a failure occurred, the transaction was rolled back, which means all the changes made during that transaction were undone. The database returned to its original state, ensuring that no incomplete or partial changes were saved.

![Experiment 1: rollback restores balances](screenshots/SQLite_exp_1.png)

**Experiment 2 – Without a transaction:** In this experiment, the operations were performed without a transaction. When a failure occurred, the changes made before the failure remained in the database, while the remaining operations were not completed. This resulted in a partially updated database, which could lead to inconsistent data.

![Experiment 2: failure without a transaction](screenshots/SQLite_exp_2.png)

## Why Transactions Are Necessary for Atomicity

Transactions are necessary to maintain **atomicity**, one of the ACID properties. Atomicity ensures that a transaction is treated as a single unit of work: either all operations are completed successfully (`COMMIT`), or none of them are applied (`ROLLBACK`). This prevents partial updates and helps maintain database consistency even when failures occur.

---

# Part 3: PostgreSQL Lock Investigation – Observations

## Setup

![Setup](screenshots/setup.png)

---

## 1. Setting Up the Two Sessions

![Session 1: BEGIN and UPDATE without commit (PID 54)](screenshots/ses_1_update.png)

**Observation:**
- Session 1 has backend PID 54.
- `UPDATE 1` confirms the row for `item_id = 1` was modified.
- The prompt `postgres=*#` shows the transaction is still open (uncommitted), so Session 1 is holding a lock on that row.

![Session 2: UPDATE hangs while waiting (PID 61)](screenshots/ses_2_waiting.png)

**Observation:**
- Session 2 has backend PID 61.
- The `UPDATE` does not return (no `UPDATE 1`, the cursor just hangs). Session 2 is blocked, waiting for Session 1 to finish its transaction.

---

## 2. Investigating the Blocking (Third Session)

### 2.1 pg_stat_activity

![pg_stat_activity output showing states and wait events](screenshots/pg_stat_activity.png)

**Observation:**
- PID 54 is `idle in transaction` with wait event `Client / ClientRead`. It ran its `UPDATE` and is waiting for the client to send the next command. It is not blocked by anyone (`{}`).
- PID 61 is `active` with wait event `Lock / transactionid`, meaning it is stuck waiting for another transaction to finish.
- `blocked_by = {54}` shows PID 61 is blocked by PID 54.

### 2.2 pg_blocking_pids()

![pg_blocking_pids output: PID 61 blocked by PID 54](screenshots/pg_blocking_pids.png)

**Observation:**
- Only one row is returned: waiting PID 61 is blocked by PID 54.
- The waiting query is Session 2's `UPDATE inventory SET stock = stock - 1 WHERE item_id = 1;`.

### 2.3 pg_locks

![pg_locks output showing granted and ungranted locks](screenshots/pg_locks.png)

**Observation:**
- Both sessions hold `RowExclusiveLock` on the `inventory` table and `inventory_pkey` index. This is the normal table-level lock taken by `UPDATE`, and these locks **do not conflict** with each other.
- Each transaction holds an `ExclusiveLock` on its own transaction ID (PID 54 → 699, PID 61 → 700). Every transaction does this.
- PID 61 holds a `tuple` `ExclusiveLock` on `inventory`, meaning it is first in the queue for the row that PID 54 already modified.
- The key row: PID 61 is requesting a `ShareLock` on `transactionid 699` with `granted = f`. This is the lock it is waiting for. Transaction 699 belongs to PID 54, which holds the `ExclusiveLock` on it, so PID 61 can only proceed when PID 54 commits or rolls back.

### 2.4 Waiting query vs. blocking query

![Waiting query joined with blocking query and state](screenshots/waiting_vs_blocking.png)

**Observation:**
- Waiting: PID 61 running `UPDATE inventory SET stock = stock - 1 WHERE item_id = 1;`
- Blocking: PID 54, state `idle in transaction`, whose last query was the same `UPDATE` on `item_id = 1`.
- The blocker is not running anything. It only holds its lock because the transaction was never committed.

---

## 3. Releasing the Lock

![Session 1: COMMIT executed (PID 54)](screenshots/ses_1_commit.png)

**Observation:**
- PID 54 issues `COMMIT`, which ends transaction 699 and releases its locks (the prompt returns to `postgres=#`).

![Session 2: UPDATE completes after Session 1 commits (PID 61)](screenshots/ses_2_update.png)

**Observation:**
- As soon as Session 1 committed, Session 2's `UPDATE` finished and returned `UPDATE 1`.
- Session 2's transaction is still open (`postgres=*#`) until it also commits.

![Final data after both commits: stock = 98](screenshots/after_commit.png)

**Observation:**
- After Session 2 commits, `item_id = 1` (Keyboard) shows stock = 98.
- Both decrements were applied one after the other. Neither update was lost.

---

## Summary of Findings

| Item | Result |
|------|--------|
| Process IDs of both sessions | Session 1 = 54, Session 2 = 61 |
| Which transaction is waiting | PID 61 (transaction 700), `active`, wait event `Lock / transactionid` |
| Which transaction is blocking it | PID 54 (transaction 699), `idle in transaction` |
| Types of locks involved | `RowExclusiveLock` (relation: `inventory`, `inventory_pkey`), `ExclusiveLock` (`transactionid`, `virtualxid`, `tuple`), and the ungranted `ShareLock` on `transactionid 699` |

## Explanation

When Session 1 ran `UPDATE` on `item_id = 1` inside a transaction, it modified the row and took an exclusive lock on its own transaction ID (699). Session 2 tried to update the same row, and PostgreSQL saw that the row had been changed by a still-uncommitted transaction. Session 2 therefore had to wait for transaction 699 to finish, which it does by requesting a `ShareLock` on that transaction ID. That request stayed ungranted (`granted = f`) until Session 1 committed.

`pg_stat_activity` showed who was waiting and the wait event, `pg_blocking_pids()` identified which process was the blocker, and `pg_locks` showed which locks were involved. 

---

# Part 4: PostgreSQL Deadlock Analysis
---

## Setup

![Setup](screenshots/setup.png)

---

## 1. Exact Deadlock Error Message

The error was returned to Session 2 (PID 61) on its second `UPDATE`:

![Session 2: BEGIN, UPDATEs and deadlock error (PID 61)](screenshots/deadlock_error.png)

---

## 2. Which Transaction Was Aborted?

Session 2 – PID 61, transaction 710 was aborted.

Evidence from the screenshot:

- The error was raised in PID 61's terminal.
- The psql prompt changed from `postgres=*#` (transaction in progress) to `postgres=!#`, which means the transaction is now in an aborted state. It can only be ended with `ROLLBACK`.
- All work done by transaction 710 (`stock - 1` on item 2) is discarded.

Session 1 – PID 54, transaction 709 was not aborted. Once PID 61 was cancelled and released its lock on item 2, PID 54's pending `UPDATE` on item 2 went through and it was able to `COMMIT` successfully:

![Session 1: BEGIN, UPDATEs and COMMIT (PID 54)](screenshots/surviving_ses_commit.png)

---

## 3. Why Did PostgreSQL Have to Abort One Transaction?

A deadlock is a circular wait: each transaction holds a lock the other one needs, and neither can continue until the other finishes. Because neither will ever release its lock voluntarily (locks are held until `COMMIT` or `ROLLBACK`), the wait would last forever.

In this case:

- PID 54 (txn 709) holds the row lock on `item_id = 1` and is waiting for the row lock on `item_id = 2`.
- PID 61 (txn 710) holds the row lock on `item_id = 2` and is waiting for the row lock on `item_id = 1`.

This matches the `DETAIL` lines of the error:

- Process 61 waits for ShareLock on transaction 709; blocked by process 54.
- Process 54 waits for ShareLock on transaction 710; blocked by process 61.

PostgreSQL does not check for deadlocks on every lock request, since that would be expensive. Instead, when a session has been waiting longer than `deadlock_timeout` (default 1 second), the server looks for a cycle in the wait-for relationships.

The result is that one transaction is sacrificed so the other can make progress, instead of both hanging forever.

---

## Step 5: Trace the Deadlock Using a Transaction Schedule

| Step | Session 1 (PID 54, txn 709) | Session 2 (PID 61, txn 710) |
|------|-----------------------------|-----------------------------|
| 1 | `BEGIN;` | |
| 2 | `UPDATE inventory SET stock = stock - 1 WHERE item_id = 1;` → locks item 1 (`UPDATE 1`) | |
| 3 | | `BEGIN;` |
| 4 | | `UPDATE inventory SET stock = stock - 1 WHERE item_id = 2;` → locks item 2 (`UPDATE 1`) |
| 5 | `UPDATE inventory SET stock = stock - 1 WHERE item_id = 2;` → requests item 2, held by PID 61 → WAIT | |
| 6 | (still waiting) | `UPDATE inventory SET stock = stock - 1 WHERE item_id = 1;` → requests item 1, held by PID 54 → WAIT (circular wait formed) |
| 7 | (still waiting) | After `deadlock_timeout` (1s): `ERROR: deadlock detected`, transaction 710 aborted (prompt becomes `postgres=!#`) |
| 8 | Lock on item 2 is released, so the `UPDATE` on item 2 completes (`UPDATE 1`) | `ROLLBACK;` (required to leave the aborted state) |
| 9 | `COMMIT;` → success | |


### How this sequence leads to a deadlock

1. Session 1 locks item 1; Session 2 locks item 2. There is no conflict now, because they use different rows.
2. Session 1 then asks for item 2, which Session 2 holds, so it must wait.
3. Session 2 then asks for item 1, which Session 1 holds, so it must wait as well.
4. Now Session 1 is waiting on Session 2, and Session 2 is waiting on Session 1. This is a cycle (circular wait) and neither can ever proceed.
5. PostgreSQL's deadlock detector finds the cycle, aborts one transaction (Session 2 / PID 61) and lets the other (Session 1 / PID 54) complete.

The root cause is that the two transactions acquired locks on the same rows in opposite order (1→2 versus 2→1).

---

## Verification: Final Data State

After the deadlock was resolved, the table was queried:

![Final inventory state after deadlock resolution](screenshots/final_inventory_state.png)

Each item's stock went down by exactly 1. That reflects only the committed transaction from Session 1 (PID 54). Session 2's updates were rolled back automatically when it was aborted, so they had no effect on the data. This confirms PostgreSQL kept the data consistent.

---

## How to Prevent This Deadlock

- Always lock rows in a consistent order (e.g., ascending `item_id`) in every transaction. If both sessions had updated item 1 first and item 2 second, the second session would simply wait for the first to commit, with no cycle.
- Keep transactions short to reduce the window in which locks are held.

---
