import threading
import time
from lock_manager import LockManager


def txn(lm, tid, steps, start_delay=0.0):
    # steps - (item, mode, pause)
    time.sleep(start_delay)
    for item, mode, pause in steps:
        if not lm.acquire_lock(tid, item, mode):
            return                      # aborted - locks already released by lock manager
        time.sleep(pause)
    lm._log(f"T{tid} COMMIT")
    lm.release_all_locks(tid)


def run(threads):
    for t in threads: t.start()
    for t in threads: t.join()


def scenario_1():
    print("\n===== SCENARIO 1: Successful schedule =====")
    lm = LockManager(timeout=2)
    run([
        threading.Thread(target=txn, args=(lm, 1, [('A', 'S', 0.5)])),
        threading.Thread(target=txn, args=(lm, 2, [('A', 'S', 0.5)], 0.1)),  
        threading.Thread(target=txn, args=(lm, 3, [('B', 'X', 0.5)], 0.2)),
        # 0.5 pause afteracquired lock, 0.2 delay before starting transaction
    ])


def scenario_2():
    print("\n===== SCENARIO 2: Forced deadlock =====")
    lm = LockManager(timeout=2)
    run([
        threading.Thread(target=txn, args=(lm, 1, [('A', 'X', 0.5), ('B', 'X', 0.2)])),
        threading.Thread(target=txn, args=(lm, 2, [('B', 'X', 0.5), ('A', 'X', 0.2)], 0.1)),
    ])


def scenario_3():
    print("\n===== SCENARIO 3: Writer starvation check =====")
    lm = LockManager(timeout=5)
    run([
        threading.Thread(target=txn, args=(lm, 1, [('A', 'S', 1.0)])),        # reader holds S
        threading.Thread(target=txn, args=(lm, 2, [('A', 'X', 0.3)], 0.2)),   # writer must wait
        threading.Thread(target=txn, args=(lm, 3, [('A', 'S', 0.3)], 0.4)),   # late reader: must queue behind writer
    ])


if __name__ == "__main__":
    scenario_1()
    scenario_2()
    scenario_3()
