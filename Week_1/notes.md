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

