import heapq

# (sim_time, event_id, event_type, txn_id, item), deliberately out of order.
# event_id is unique, so it breaks ties between events with equal sim_time.
EVENTS = [
    (5.0, 4, "LOCK_REQ", "T2", "A"),
    (1.0, 1, "ARRIVE",   "T1", None),
    (9.0, 6, "COMMIT",   "T1", "A"),
    (3.0, 3, "ARRIVE",   "T2", None),
    (2.0, 2, "LOCK_REQ", "T1", "A"),
    (5.0, 5, "ARRIVE",   "T3", None),
]

def run_events(events):
    queue = []
    for event in events:
        heapq.heappush(queue, event)

    current_time = 0.0
    while queue:
        sim_time, event_id, event_type, txn_id, item = heapq.heappop(queue)
        current_time = sim_time  # jump straight to the event, no sleeping
        print(f"t={current_time:4.1f}  #{event_id}  {event_type:8}  {txn_id}  item={item or '-'}")

def has_cycle(graph: dict[str, list[str]]) -> bool:
    visiting = set()  # nodes on the current DFS path (recursion stack)
    visited = set()   # nodes fully explored, known to be cycle-free

    def dfs(node):
        if node in visiting:
            return True   # back edge: we returned to our own path
        if node in visited:
            return False
        visiting.add(node)
        for neighbour in graph.get(node, []):
            if dfs(neighbour):
                return True
        visiting.remove(node)
        visited.add(node)
        return False

    return any(dfs(node) for node in graph)

if __name__ == "__main__":
    print("--- Event trace ---")
    run_events(EVENTS)

    print("\n--- Wait-For Graph cycle check ---")
    acyclic = {"T1": ["T2"], "T2": ["T3"], "T3": []}
    deadlock = {"T1": ["T2"], "T2": ["T3"], "T3": ["T1"]}
    print("Acyclic graph has cycle: ", has_cycle(acyclic))
    print("Deadlock graph has cycle:", has_cycle(deadlock))