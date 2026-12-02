import sqlite3


# Step 1: Set up the database

def setup_database(conn):
    """(Re)create the tables and insert two accounts with starting balances."""
    conn.execute("DROP TABLE IF EXISTS accounts")
    conn.execute("DROP TABLE IF EXISTS transfers")

    conn.execute("""
        CREATE TABLE accounts (
            account_id INTEGER PRIMARY KEY,
            name       TEXT NOT NULL,
            balance    INTEGER NOT NULL CHECK (balance >= 0)
        )
    """)

    # Optional: record of successful transfers
    conn.execute("""
        CREATE TABLE transfers (
            transfer_id INTEGER PRIMARY KEY AUTOINCREMENT,
            sender      INTEGER NOT NULL,
            receiver    INTEGER NOT NULL,
            amount      INTEGER NOT NULL,
            created_at  TEXT DEFAULT CURRENT_TIMESTAMP
        )
    """)

    conn.execute("INSERT INTO accounts (account_id, name, balance) VALUES (1, 'Alice', 1000)")
    conn.execute("INSERT INTO accounts (account_id, name, balance) VALUES (2, 'Bob',    500)")


def show_balances(conn, label):
    rows = conn.execute("SELECT account_id, name, balance FROM accounts ORDER BY account_id").fetchall()
    print(f"  [{label}]")
    for account_id, name, balance in rows:
        print(f"     account {account_id} ({name}): {balance}")
    print(f"     total money in system: {sum(r[2] for r in rows)}")


# Step 2 and 3: Transfer WITH a transaction

def transfer_funds(conn, sender, receiver, amount, fail_midway=False):
    """
    Move `amount` from sender to receiver inside ONE transaction.

    1. BEGIN
    2. Deduct from sender
    3. (optional simulated crash)
    4. Credit receiver
    5. Log the transfer
    6. COMMIT   (or ROLLBACK if anything went wrong)
    """
    try:
        conn.execute("BEGIN")

        conn.execute(
            "UPDATE accounts SET balance = balance - ? WHERE account_id = ?",
            (amount, sender),
        )

        if fail_midway:
            # Simulated failure AFTER the debit but BEFORE the credit
            raise RuntimeError("Simulated crash after debit, before credit!")

        conn.execute(
            "UPDATE accounts SET balance = balance + ? WHERE account_id = ?",
            (amount, receiver),
        )

        conn.execute(
            "INSERT INTO transfers (sender, receiver, amount) VALUES (?, ?, ?)",
            (sender, receiver, amount),
        )

        conn.execute("COMMIT")
        print(f"  Transfer of {amount} from {sender} to {receiver}: COMMITTED")

    except Exception as e:
        print(f"  Error caught: {e}")
        # Undo everything since BEGIN (only if a transaction is open)
        if conn.in_transaction:
            conn.execute("ROLLBACK")
            print("  ROLLBACK executed")
        return False

    return True


# Step 4: Transfer WITHOUT a transaction (autocommit)

def transfer_funds_no_transaction(conn, sender, receiver, amount, fail_midway=False):
    """
    Same logic, but there is NO BEGIN. With autocommit mode
    (isolation_level=None) each UPDATE is committed the instant it runs,
    so there is nothing to roll back.
    """
    try:
        conn.execute(
            "UPDATE accounts SET balance = balance - ? WHERE account_id = ?",
            (amount, sender),
        )
        print("  Debit executed and committed immediately (autocommit)")

        if fail_midway:
            raise RuntimeError("Simulated crash after debit, before credit!")

        conn.execute(
            "UPDATE accounts SET balance = balance + ? WHERE account_id = ?",
            (amount, receiver),
        )
        print("  Credit executed and committed immediately (autocommit)")

    except Exception as e:
        print(f"  Error caught: {e}")
        print("  Nothing to roll back: the debit was already committed on its own")
        return False

    return True


# Run the experiments

def main():
    # isolation_level=None -> autocommit mode; we issue BEGIN/COMMIT/ROLLBACK manually
    conn = sqlite3.connect(":memory:", isolation_level=None)

    # ---- Experiment 0: normal, successful transfer ----
    print("\n=== Experiment 0: successful transfer (with transaction) ===")
    setup_database(conn)
    show_balances(conn, "before")
    transfer_funds(conn, sender=1, receiver=2, amount=200)
    show_balances(conn, "after")
    print("  transfers log:", conn.execute("SELECT sender, receiver, amount FROM transfers").fetchall())

    # ---- Experiment 1: failure WITH a transaction ----
    print("\n=== Experiment 1: failure mid-transfer WITH a transaction ===")
    setup_database(conn)
    show_balances(conn, "before")
    transfer_funds(conn, sender=1, receiver=2, amount=200, fail_midway=True)
    show_balances(conn, "after rollback")
    print("  transfers log:", conn.execute("SELECT sender, receiver, amount FROM transfers").fetchall())
    print("  -> Expect: balances unchanged (Alice 1000, Bob 500). Atomicity preserved.")

    # ---- Experiment 2: failure WITHOUT a transaction ----
    print("\n=== Experiment 2: failure mid-transfer WITHOUT a transaction (autocommit) ===")
    setup_database(conn)
    show_balances(conn, "before")
    transfer_funds_no_transaction(conn, sender=1, receiver=2, amount=200, fail_midway=True)
    show_balances(conn, "after failure")
    print("  -> Expect: Alice lost 200, Bob gained nothing. 200 has vanished. Atomicity violated.")

    # ---- Extra: CHECK constraint ----
    print("\n=== Extra: CHECK(balance >= 0) blocks an overdraft ===")
    setup_database(conn)
    show_balances(conn, "before")
    transfer_funds(conn, sender=2, receiver=1, amount=9999)   # Bob only has 500
    show_balances(conn, "after")
    print("  -> Expect: constraint error, rollback, balances unchanged.")

    conn.close()


if __name__ == "__main__":
    main()
