# DBGuard_Learning_Phase_Inchara

Learning-stage work for **DBGuard**, focused on how databases handle multiple transactions running at the same time while keeping data consistent. The goal is to move beyond definitions and observe real behaviour: atomicity, locking, blocked transactions, deadlocks and isolation levels, and then to build the concurrency machinery (a lock manager) from scratch.

## Repository Structure

```
DBGuard_Learning_Phase_Inchara/
├── README.md
├── Week_1/
│   ├── notes.md               # Concept notes and summary
│   ├── transactions.py        # SQLite transactions and atomicity
│   ├── locking.sql            # Blocking and lock investigation
│   ├── deadlock.sql           # Deadlock and transaction schedule
│   └── isolation_levels.sql   # Isolation levels
├── Week_2/
│   ├── notes.md               # Concept notes, summary, logs, schedule table, observations
│   ├── lock_manager.py        # Custom Strict 2PL Lock Manager (threading)
│   ├── test_simulation.py     # Multithreaded simulation: success, deadlock, starvation
│   └── screenshots/           # Terminal output of the simulations
└── Week_3/
    ├── notes.md               # CATS summary, concept notes, reflection answers
    ├── toy_wfg_des.py         # heapq event queue and Wait-For Graph cycle detection
    ├── ml_basics.py           # PCA reconstruction error and epsilon-greedy bandit
    └── screenshots/           # Terminal output of the scripts
```

## Week 1: Transactions, Locks and Deadlocks

| Part | Task | Status |
|------|------|--------|
| 1 | Concept notes (ACID, transaction states, 2PL, deadlocks, isolation levels) | Done |
| 2 | Summary: ACID, lock scheduling, CATS vs FIFO | Done |
| 3 | SQLite: transactions and atomicity (`transactions.py`) | Done |
| 4 | PostgreSQL: blocking and lock investigation (`locking.sql`) | Done |
| 5 | PostgreSQL: deadlock and transaction schedule (`deadlock.sql`) | Done |
| 6 | PostgreSQL: isolation levels (`isolation_levels.sql`) | Done |

## Week 2: Building a Strict 2PL Lock Manager in Python

| Part | Task | Status |
|------|------|--------|
| 1 | Concept notes (lock table, S vs X locks, Strict 2PL, threads, race conditions, `Lock`, `Condition`) | Done |
| 2 | Summary: Basic vs Strict 2PL, cascading rollbacks, `threading.Condition` | Done |
| 3 | Lock Manager: lock table, `acquire_lock`, `release_all_locks`, timeout deadlock trap (`lock_manager.py`) | Done |
| 4 | Multithreaded simulation: successful schedule, forced deadlock, starvation check (`test_simulation.py`) | Done |

## Week 3: Contention-Aware Scheduling and ML Basics

| Part | Task | Status |
|------|------|--------|
| 1 | Concept notes (DES, Wait-For Graph, CATS, PCA anomaly detection, bandits) | In progress |
| 2 | Summary: CATS vs FIFO, simulated time vs threads, PCA error, exploration vs exploitation | Not started |
| 3 | Mini `heapq` event queue and DFS cycle detection (`toy_wfg_des.py`) | Not started |
| 4 | Toy PCA reconstruction error and epsilon-greedy bandit (`ml_basics.py`) | Not started |

