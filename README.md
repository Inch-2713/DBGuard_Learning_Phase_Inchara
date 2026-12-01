[README.md](https://github.com/user-attachments/files/35698075/README.md)
# DBGuard_Learning_Phase_[YourName]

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

| Task | Status |
|------|--------|
| Concept notes (ACID, transaction states, 2PL, deadlocks, isolation levels) | Done |
| Summary: ACID, lock scheduling, CATS vs FIFO | Done |
| SQLite: transactions and atomicity (`transactions.py`) | In progress |
| PostgreSQL: blocking and lock investigation (`locking.sql`) | Not started |
| PostgreSQL: deadlock and transaction schedule (`deadlock.sql`) | Not started |
| PostgreSQL: isolation levels (`isolation_levels.sql`) | Not started |


