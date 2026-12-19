# Part 1: Concept Notes

## 1. Discrete-Event Simulation (DES)
- **Simulation**: imitates the behaviour of a real-world system using a program.
- **DES**: a simulation in which the system changes only when a specific event occurs. Time is just a variable, which saves real time.
- **Why it is better for benchmarking**: to compare FIFO and CATS, both policies should get the same workload. With real threads and `time.sleep()`, OS scheduling and execution time can differ slightly between runs.
- **Event**: something that happens at a particular simulated time.
- **Priority queue**: a data structure where elements are removed according to priority rather than insertion order.
- **Heap**: a binary-tree-based data structure that efficiently keeps the smallest element at the top. In Python, `heapq` uses `heappush()` and `heappop()`.

## 2. Wait-For Graphs (WFG) and Deadlock Detection
- **Deadlock**: two or more transactions wait for each other to release locks, and none of them can proceed.
- **Wait-For Graph**: a directed graph used by a DBMS to detect deadlocks. Each node is a transaction, and an edge `T1 -> T2` means T1 is waiting for T2.
- **A cycle in the WFG indicates a deadlock.**
- **Depth-First Search (DFS)**: a graph traversal algorithm that explores one path as deeply as possible before backtracking.
- **Better than a timeout**: a timeout does not necessarily mean a deadlock, since a transaction may just be slow.

## 3. CATS (Contention-Aware Transaction Scheduling)
- **FIFO**: First In, First Out.
- **CATS**: prioritises the waiting transaction that blocks the largest number of other transactions, directly or indirectly.
- **CATS priority**:
  - `w(T)` = number of transactions transitively blocked by T
  - the transaction with the largest `w(T)` is served first (ties: arrival order)

## 4. PCA Reconstruction Error (Anomaly Detection)
- **Anomaly**: something that behaves unusually compared to normal behaviour.
- **PCA (Principal Component Analysis)**: a dimensionality-reduction technique that finds the most important directions of variation in the data.
- **Principal components**: new directions (features) built from combinations of the original features.
  - PC1 captures the maximum possible variance.
  - PC2 captures the maximum remaining variance while being perpendicular to PC1.
  - PC3 captures the next maximum remaining variance.
- **How it detects anomalies**: PCA is trained on normal observations. An observation that follows the learned patterns is reconstructed reasonably well. One that behaves very differently is reconstructed poorly, which gives a high reconstruction error.
- **Why train only on "calm" traffic**: we don't want PCA to learn the abnormal observations too. For example, if a dataset has 40 normal and 10 abnormal rows, the abnormal rows could influence the principal components.

## 5. Multi-Armed Bandits and RL Basics
- **Reinforcement Learning (RL)**: an agent learns by interacting with an environment, taking actions and receiving rewards or penalties.
- **Basic components of RL**:
  - **Agent**: the learner or decision-maker.
  - **Environment**: the system the agent interacts with.
  - **State**: the current situation of the environment.
  - **Action**: a decision made by the agent.
  - **Reward**: feedback received after an action.
  - **Policy**: the strategy the agent uses to choose actions.
- **Multi-Armed Bandit (MAB)**: a simplified RL problem where an agent chooses among several actions, each giving a reward from an unknown distribution. The goal is to maximise total reward over time.
- **Arms**: each available action is an arm.
  - Each arm has an unknown average reward.
  - The agent tries different arms to find which gives the highest reward.
  - It gradually learns which arm is better from the rewards received.
- **Exploration vs exploitation**:
  - **Exploration**: trying different actions to gather information, even if they may not be the best.
  - **Exploitation**: choosing the action with the highest estimated average reward.
  - The agent must balance both to maximise long-term reward.
- **Epsilon-greedy algorithm**: a strategy used to balance exploration and exploitation.
  - Epsilon (ε) is the probability of exploration.
  - With probability ε, the agent chooses a random action (exploration).
  - With probability 1 − ε, the agent chooses the action with the highest estimated reward (exploitation).
  - A higher epsilon means more exploration, and a lower epsilon means more exploitation.
  - If ε = 0, the agent never explores and always exploits.
- **Estimated average reward**: the agent keeps an estimate of the average reward received from each arm.

  $$
  Q(a) = \frac{\text{Total reward from arm } a}{\text{Number of times arm } a \text{ was selected}}
  $$

  - Whenever an arm is selected, its estimated average reward is updated using the new reward.
  - The agent uses these estimates to decide which arm currently looks best.

---

# Part 2: Summary

## CATS paper (Sections 1-3): FIFO vs contention-aware scheduling
When several transactions wait for the same lock, FIFO grants it to whoever arrived first and ignores how many other transactions are stuck behind each waiter. Under high contention, waits form long chains, so a transaction blocking many others may sit behind one blocking nobody. CATS gives each waiting transaction a weight equal to the size of its dependency set, meaning the transactions that directly or transitively wait on it, and serves the largest weight first. The paper calls this LDSF (Largest-Dependency-Set-First). Shared locks are handled separately because several readers can be granted together.

## Simulated time vs real threads
Week 2 used real threads and `time.sleep()`, so results depend on the OS scheduler and machine load, and every simulated wait costs real time. A `heapq` event loop jumps straight to the next event. With fixed inputs, seeds and tie-breaking, every run is identical, so a difference between two policies comes from the policies and not from timing noise.

## PCA reconstruction error and bandits
Reconstruction error measures how much of a row is lost when it is compressed to the main directions learned from calm data and rebuilt. A large error means the row does not fit the calm pattern. In bandits, exploitation picks the best-known action, while exploration tries others in case an estimate is wrong. Too little exploration can lock in a bad choice; too much wastes steps.

---

# Part 3: Toy Event Queue & Wait-For Graph

**1. If you run `toy_wfg_des.py` multiple times, does the event order ever change? Why does this matter when comparing scheduling policies later?**

No, the event order stays the same every time we run the program. The events are predefined with fixed timestamps and event IDs, and a min-heap processes them in chronological order. If two events share the same timestamp (events 4 and 5 are both at t=5.0), the unique `event_id` breaks the tie, so the order is still deterministic. I ran the script three times and got identical output as seen below.

![Multiple runs](screenshots/multiple_runs.png)

This matters because when comparing scheduling policies like FIFO and CATS, both must receive the exact same workload. If the event order changed between runs, any difference in results could come from the randomness and not from the policies, so the comparison would be unfair.

**2. How does a Wait-For Graph detect deadlocks without needing Week 2's 2-second timeout?**

A Wait-For Graph shows which transaction is waiting for which other transaction. An edge `T1 -> T2` means T1 is waiting for a lock held by T2. We use DFS to check whether there is a cycle in the graph. If we reach a transaction that is already in our current DFS path, there is circular waiting, so a deadlock exists. Nobody in the cycle can proceed.

This lets us detect deadlocks immediately, as soon as the waiting edge is added, without waiting for an arbitrary timeout. A timeout can also abort a transaction that is only slow and not deadlocked. However, detecting a deadlock and resolving it are two different things: after detection, the system still has to pick a victim transaction and abort it.