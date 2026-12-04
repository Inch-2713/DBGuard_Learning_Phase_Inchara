# DBGuard_Learning_Phase_Inchara

Learning-stage work for **DBGuard**, focused on how databases handle multiple transactions running at the same time while keeping data consistent. The goal is to move beyond definitions and observe real behaviour: atomicity, locking, blocked transactions, deadlocks and isolation levels.

## Repository Structure

```
DBGuard_Learning_Phase_[YourName]/
├── README.md
└── Week_1/
    ├── notes.md               # Concept notes, summary, observations, screenshots
    ├── transactions.py        # SQLite atomicity experiment (rollback vs autocommit)
    ├── setup.sql              # PostgreSQL table creation and sample data
    ├── locking.sql            # Locking and blocking experiments
    ├── deadlock.sql           # Deadlock experiment
    └── isolation_levels.sql   # Read Committed vs Repeatable Read experiments
```

## Week 1: Transactions, Locks and Deadlocks

| Part  | Task | Status |
|-------|------|--------|
|   1   | Concept notes (ACID, transaction states, 2PL, deadlocks, isolation levels) | Done |
|   2   | Summary: ACID, lock scheduling, CATS vs FIFO | Done |
|   3   | SQLite: transactions and atomicity (`transactions.py`) | Done |
|   4   | PostgreSQL: blocking and lock investigation (`locking.sql`) | Done |
|   5   | PostgreSQL: deadlock and transaction schedule (`deadlock.sql`) | Done |
|   6   | PostgreSQL: isolation levels (`isolation_levels.sql`) | Done |


