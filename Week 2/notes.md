# Concept Notes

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

# Summary: 2PL, Cascading Rollbacks, and Python Condition

Basic Two-Phase Locking (2PL) divides a transaction into two phases: during the **growing phase**, it can acquire locks but cannot release any; during the **shrinking phase**, it can release locks but cannot acquire new ones. Strict 2PL follows this rule and adds that a transaction must keep its exclusive (write) locks until it commits or aborts. This prevents other transactions from reading data written by a transaction that has not yet finished.

Releasing a write lock before the transaction commits can cause a **cascading rollback**. Another transaction might read that uncommitted value and continue its own work using it. If the first transaction later aborts, the value it wrote is rolled back, so the second transaction's work is now based on invalid data and may also need to be rolled back.

In Python, `threading.Condition` lets a thread wait until some condition becomes true. Calling `wait()` releases the condition's underlying lock and puts the thread to sleep; another thread can change the shared state and call `notify()` (or `notify_all()`) to wake the waiting thread(s). The awakened thread reacquires the lock and should check the condition again, usually in a `while` loop.
