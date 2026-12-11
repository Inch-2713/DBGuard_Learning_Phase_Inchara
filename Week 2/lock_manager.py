"""
lock_manager.py - A small Strict 2PL Lock Manager built on Python's threading.

Lock table layout:
    lock_table[item] = {
        'mode':   None | 'S' | 'X',   # current lock mode on the item
        'owners': set of txn_ids,     # transactions currently holding the lock
        'queue':  [txn_ids],          # FIFO wait queue
        'cond':   threading.Condition # threads waiting on this item sleep here
    }
"""
import threading
import time


class LockManager:
    def __init__(self, timeout=2.0):
        self.timeout = timeout
        self.mutex = threading.Lock()   #mutex - mutual exclusion lock
        # A mutex is a mechanism that ensures only one thread at a time can access a shared resource
        self.lock_table = {}

    def _entry(self, item):
        """Get (or create) the lock-table entry."""
        if item not in self.lock_table:
            self.lock_table[item] = {
                'mode': None,
                'owners': set(),
                'queue': [],
                'cond': threading.Condition(self.mutex),
            }
        return self.lock_table[item]

    def _compatible(self, e, txn_id, mode):
        """Can txn_id get `mode` on this entry right now (ignoring the queue)?"""
        if not e['owners']:
            return True  # completely unlocked
        if mode == 'S':  # (exist T1 - S, requested T2 - S (granted)) or (exist T1 - X, requested T1 - S (granted))
            return e['mode'] == 'S' or e['owners'] == {txn_id}
        return e['owners'] == {txn_id}  # Lock upgrade from S to X if the transaction is sole lock owner

    def _log(self, msg):
        now = time.time()
        print(f"[{time.strftime('%H:%M:%S', time.localtime(now))}.{int(now*1000)%1000:03d}] {msg}", flush=True)


    def acquire_lock(self, txn_id, item, mode):
        """Return True if lock granted, False if txn was aborted (timeout)."""
        assert mode in ('S', 'X')
        deadline = time.time() + self.timeout
        with self.mutex:
            e = self._entry(item)

            # Already holding a sufficient lock? (e - existing lock, mode - requested lock)
            if txn_id in e['owners'] and (e['mode'] == 'X' or mode == 'S'):
                return True

            # Fast path: compatible AND nobody is queued ahead of us (FIFO fairness)
            if self._compatible(e, txn_id, mode) and not e['queue']:
                self._grant(e, txn_id, mode)
                self._log(f"T{txn_id} GRANTED {mode}({item})")
                return True

            # Denied -> join the wait queue and sleep on the item's Condition
            e['queue'].append(txn_id)
            self._log(f"T{txn_id} WAITING for {mode}({item})  owners={sorted(e['owners'])} queue={e['queue']}")
            while True:
                # Only the head of the queue may take the lock -> prevents writer starvation
                if e['queue'][0] == txn_id and self._compatible(e, txn_id, mode):
                    e['queue'].pop(0)
                    self._grant(e, txn_id, mode)
                    self._log(f"T{txn_id} GRANTED {mode}({item}) after waiting")
                    e['cond'].notify_all()   # next S waiter in line may now also be compatible
                    return True

                remaining = deadline - time.time()
                if remaining <= 0 or not e['cond'].wait(timeout=remaining):
                    # Timeout: treat as deadlock -> abort this transaction
                    if txn_id in e['queue']:
                        e['queue'].remove(txn_id)
                    self._log(f"T{txn_id} TIMEOUT waiting for {mode}({item})")
                    self._release_all_locked(txn_id)   # mutex already held here
                    print("Deadlock detected & resolved", flush=True)
                    self._log(f"T{txn_id} ABORTED")
                    return False

    def _grant(self, e, txn_id, mode):
        e['owners'].add(txn_id)
        if mode == 'X' or e['mode'] is None:
            e['mode'] = mode


    def release_all_locks(self, txn_id):
        """Strict 2PL: called only at COMMIT/ABORT. Drops every lock txn_id holds."""
        with self.mutex:
            self._release_all_locked(txn_id)

    def _release_all_locked(self, txn_id):
        """Does the actual release. Caller MUST already hold self.mutex."""
        for item, e in self.lock_table.items():
            if txn_id in e['queue']:
                e['queue'].remove(txn_id)
            if txn_id in e['owners']:
                e['owners'].discard(txn_id)
                if not e['owners']:
                    e['mode'] = None
                self._log(f"T{txn_id} RELEASED lock on {item}")
                # wake waiters; the head of the queue will re-check and proceed
                e['cond'].notify_all()
