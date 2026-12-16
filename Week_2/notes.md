# Part 1: Concept Notes

- **Lock table**: central data structure maintained by the database's lock manager. It keeps track of:
  - Which data items are locked
  - Which transactions currently hold those locks
  - Which type of lock they hold
  - Which transactions are waiting for a lock
- **Cascading rollbacks**: happens when one transaction fails, forcing other transactions that depend on it to also roll back (Strict 2PL prevents this).
- **Thread**: the smallest unit of execution within a process. Threads share the same process memory (they access the same variables).
- **Race condition**: occurs when multiple threads access shared data concurrently and the final result depends on the order or timing of their execution.
- **Critical section**: the portion of code that accesses shared data and must not be executed concurrently by conflicting threads.
- **Synchronization**: the process of coordinating multiple threads so they can safely access shared data. Synchronization mechanisms provided by Python: `threading.Lock()`, `threading.Condition()`, etc.
- **Writer starvation**: occurs when a transaction requesting an exclusive lock (X lock) has to wait indefinitely because other transactions keep getting shared locks (S locks) on the same item.

## Python `threading.Lock()`

A Lock allows only one thread at a time to enter a protected section of code.

```python
import threading

lock = threading.Lock()
lock.acquire()
# Critical section
lock.release()
```

- `acquire()`: obtains the lock
- `release()`: releases the lock
- `threading.Thread()`: creates a new thread
- `start()`: starts the thread
- `join()`: waits for the thread to finish

## Python `threading.Condition()`

A Condition is a synchronization mechanism that allows threads to wait until a particular condition becomes true.

```python
import threading

condition = threading.Condition()
with condition:
    condition.wait()
```

- `wait()`: releases the underlying lock and makes the thread wait
- `notify()`: wakes up one waiting thread
- `notify_all()`: wakes up all waiting threads

---

# Part 2: Summary: 2PL, Cascading Rollbacks, and Python Condition

Basic Two-Phase Locking (2PL) divides a transaction into two phases: during the **growing phase**, it can acquire locks but cannot release any; during the **shrinking phase**, it can release locks but cannot acquire new ones. Strict 2PL follows this rule and adds that a transaction must keep its exclusive (write) locks until it commits or aborts. This prevents other transactions from reading data written by a transaction that has not yet finished.

Releasing a write lock before the transaction commits can cause a **cascading rollback**. Another transaction might read that uncommitted value and continue its own work using it. If the first transaction later aborts, the value it wrote is rolled back, so the second transaction's work is now based on invalid data and may also need to be rolled back.

In Python, `threading.Condition` lets a thread wait until some condition becomes true. Calling `wait()` releases the condition's underlying lock and puts the thread to sleep; another thread can change the shared state and call `notify()` (or `notify_all()`) to wake the waiting thread(s). The awakened thread reacquires the lock and should check the condition again, usually in a `while` loop.

---

# Part 3: Design of the Lock Manager (`lock_manager.py`)
- `lock_table[item] = {mode, owners, queue, cond}` guarded by one plain `threading.Lock`. Since `Lock` is not re-entrant, `acquire_lock` cannot call `release_all_locks` (which takes the lock) while already holding it. So the real work lives in `_release_all_locked()` (caller must hold the mutex), and `release_all_locks()` is a thin wrapper that takes the mutex and calls it.
- **S** granted if the item is unlocked or already held in S. **X** granted only if completely unlocked (or if the requester is the sole owner, which allows an S to X upgrade).
- **Release** happens only through `release_all_locks(txn_id)`, called at commit/abort. That is what makes it Strict 2PL.
- **Deadlock trap:** each wait has a 2s deadline. On timeout the txn is removed from the queue, all its locks are released, and "Deadlock detected & resolved" is printed.

# Part 4: Simulation output (`test_simulation.py`)

![Terminal output](screenshots/terminal_output.png)

## Scenario 1: successful schedule

T1 and T2 share an S lock on A; T3 takes X on a different item B. Nobody blocks.
![Scenario 1](screenshots/scenario_1.png)

## Scenario 2: forced deadlock

![Scenario 2](screenshots/scenario_2.png)

**Who was aborted?** T1. It started waiting first (at 38.668), so its 2s timeout expired first (40.681). It released its lock on A, which woke T2; T2 was granted A in the same millisecond, finished its work, and committed at 40.884. **T2 proceeded** because the cycle was broken. (I staggered T2's start by 0.1s on purpose; with identical timing both could time out together and both abort.)

**Why the wait was 2.013s and not exactly 2.000s:** T1 waited from 38.668 to 40.681, about 13 ms over the 2s timeout. A timeout is a *minimum* wait, not an exact one. The OS only wakes a sleeping thread on its next timer tick (on Windows the default tick is about 15.6 ms), the woken thread must then be scheduled onto a CPU and re-acquire the mutex, and the 2s deadline is measured from just before the thread queued up, so a few extra milliseconds are normal.

## Transaction schedule table (deadlock)
| Clock time | Rel. time (s) | T1 | T2 | Lock table state |
|---|---|---|---|---|
| 38.165 | 0.0 | X(A) granted | | A: X by T1 |
| 38.268 | 0.1 | | X(B) granted | A: X by T1, B: X by T2 |
| 38.668 | 0.5 | requests X(B), blocked (queue B=[T1]) | | T1 waits for T2 |
| 38.769 | 0.6 | | requests X(A), blocked (queue A=[T2]) | T2 waits for T1 → cycle |
| 38.769 – 40.681 | 0.6 – 2.5 | waiting | waiting | system frozen |
| 40.681 | 2.5 | timeout, releases A, aborts | | A free |
| 40.681 | 2.5 | | X(A) granted | A: X by T2, B: X by T2 |
| 40.884 | 2.7 | | commit, releases A and B | all free |

Wait-for graph: T1 → T2 (T1 wants B held by T2) and T2 → T1 (T2 wants A held by T1). A cycle in this graph means deadlock.

## Scenario 3: writer starvation

![Scenario 3](screenshots/scenario_3.png)

### Observations on writer starvation
A simple lock manager might keep granting shared locks as long as the item is already locked in S mode. So, if new readers keep coming in, the shared lock is never fully released, and a writer waiting for an exclusive lock might end up waiting forever. This is called writer starvation.

In my implementation, I avoid this using a FIFO wait queue. A new request is granted immediately only if the queue is empty. If someone is already waiting, the new request has to join the queue, and only the transaction at the front gets the lock when it becomes compatible.

For example, in Scenario 3, T1 was holding S(A) when T2 requested X(A). T2 had to wait. Then T3 requested S(A). Although its request was compatible with T1's lock, it couldn't get the lock immediately because T2 was already in the queue. T3 had to wait until T2 got its exclusive lock and finished.

This way, new readers cannot keep jumping ahead of a waiting writer, so the writer doesn't starve.

The trade-off is that strict FIFO can slightly reduce read concurrency because even compatible readers may have to wait behind a writer. Other ways to handle this include giving writers priority or increasing a transaction's priority the longer it waits (aging).


