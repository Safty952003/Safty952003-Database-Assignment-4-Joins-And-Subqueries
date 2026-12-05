# Task 20 — Developer A vs. Developer B

## 1. Same result?
Rows returned by A: `419,597` Rows returned by B: `419,597` How I proved they are identical: Both queries returned the exact same row count (`419,597` rows), and we can verify zero differing rows in either direction using `EXCEPT` (`Query A EXCEPT Query B` and `Query B EXCEPT Query A`, each returning `0` rows).

## 2. Actual execution plans
![Developer A plan](screenshots/01-dev-a-actual-plan.png)
![Developer B plan](screenshots/02-dev-b-actual-plan.png)

## 3. Operators (every operator: what it does, why SQL Server chose it)
Both Developer A (`INNER JOIN` + `DISTINCT`) and Developer B (`WHERE EXISTS`) produce the same execution plan structure in SQL Server 2022 (`16.0`):

- **Index Scan (NonClustered)** on `[identity].[StudentProfiles].[UQ_Studen...]`
  - **Logical Operation:** `Index Scan` | **Physical Operation:** `Index Scan`
  - **What it does:** Reads student rows (`Id`, `StudentNumber`) from the nonclustered unique index on `StudentProfiles`.
  - **Why SQL Server chose it:** Most students have enrollments, so scanning the covering/unique index is more efficient than doing individual seeks for every row.
- **Index Scan (NonClustered)** on `[delivery].[Enrollments].[UQ_Enrollment...]`
  - **Logical Operation:** `Index Scan` | **Physical Operation:** `Index Scan`
  - **What it does:** Reads enrollment rows (`2,038,870` rows) to match against `StudentProfiles`.
  - **Why SQL Server chose it:** The query needs to check enrollment existence across a large table (`~2.04M` rows), making an index scan suitable for the hash-based branch of the adaptive join.
- **Index Seek (NonClustered)** on `[delivery].[Enrollments].[IX_Enrollment...]`
  - **Logical Operation:** `Index Seek` | **Physical Operation:** `Index Seek`
  - **What it does:** Serves as the alternative index-seek input branch inside the `Adaptive Join` (`0` rows executed in this run).
  - **Why SQL Server chose it:** `Adaptive Join` keeps both a hash-join scan option and a nested-loops seek option available until runtime row estimates are evaluated.
- **Adaptive Join**
  - **Logical Operation:** `Left Semi Join` | **Physical Operation:** `Adaptive Join`
  - **What it does:** Joins `StudentProfiles` with `Enrollments` using semi-join logic and outputs `419,597` distinct qualifying students.
  - **Why SQL Server chose it:** Both `SELECT DISTINCT ... INNER JOIN` and `WHERE EXISTS` express finding students with at least one enrollment, allowing the optimizer to use a semi-join and adapt the join strategy at execution time.
- **Sort**
  - **Logical Operation:** `Sort` | **Physical Operation:** `Sort`
  - **What it does:** Orders the `419,597` output rows by `s.StudentNumber, s.Id`.
  - **Why SQL Server chose it:** The upstream operators do not deliver data pre-sorted in `(StudentNumber, Id)` order.
- **Parallelism (Gather Streams)**
  - **Logical Operation:** `Gather Streams` | **Physical Operation:** `Gather Streams`
  - **What it does:** Merges parallel worker streams back into a single stream before the final `SELECT`.
  - **Why SQL Server chose it:** Parallel execution reduces execution time across multi-row scan, join, and sort operations.
- **SELECT**
  - **Logical Operation:** `Compute Scalar` / `Select` | **Physical Operation:** `Select`
  - **What it does:** Projects and returns the final `419,597` rows (`Id`, `StudentNumber`) to the client.
  - **Why SQL Server chose it:** Required root operator to return query results.

## 4. Duplicate enrollments (where each plan removes them)
- Neither query leaves duplicate students in the final result, and in this execution plan **SQL Server optimizes both queries into a `Left Semi Join` inside the `Adaptive Join` operator** (before `Sort`).
- Because the `Left Semi Join` only checks whether a matching enrollment exists for a student rather than multiplying rows by every enrollment and running a separate `Aggregate` or `Distinct Sort`, duplicate enrollments are prevented right at the `Adaptive Join (Left Semi Join)` step before `Sort`.

## 5. Seek / Scan / Sort / Aggregate (which ones, on which table)
- **Index Seek:** Present on `delivery.Enrollments` (`[IX_Enrollment...]`) as the unselected nested-loops branch inside `Adaptive Join` (`0` rows).
- **Index Scan:** Present on `identity.StudentProfiles` (`[UQ_Studen...]`) and on `delivery.Enrollments` (`[UQ_Enrollment...]`).
- **Table Scan:** None.
- **Sort:** Present after `Adaptive Join` to order rows by `s.StudentNumber, s.Id`.
- **Aggregate:** No explicit `Stream Aggregate` or `Hash Aggregate` operator appears in the plan because deduplication is handled via `Left Semi Join`.

## 6. STATISTICS IO and TIME
![Developer A statistics](screenshots/03-dev-a-statistics-io-time.png)
![Developer B statistics](screenshots/04-dev-b-statistics-io-time.png)

Recorded measurements across the 5 alternating runs:
- **Logical reads (consistent per execution):** `Enrollments` = `17,919` (`Scan count 13`), `StudentProfiles` = `2,343` (`Scan count 13`), `Worktable` = `0`.
- **Physical reads:** Typically `1` on `Enrollments` and `3` on `StudentProfiles` (`0` in Run 1 B; `1,669` on `Enrollments` in Run 3 A).
- **Developer A CPU times:** `358 ms`, `374 ms`, `403 ms`, `388 ms`, `525 ms` (Average: `409.6 ms`).
- **Developer B CPU times:** `591 ms`, `450 ms`, `434 ms`, `433 ms`, `452 ms` (Average: `472.0 ms`).

## 7. Five runs after warm-up
| Run | Order | A elapsed (ms) | B elapsed (ms) |
|-----|--------|----------------|----------------|
| 1 | A → B | 2010 | 1778 |
| 2 | B → A | 1989 | 2002 |
| 3 | A → B | 7019 | 2033 |
| 4 | B → A | 2041 | 2025 |
| 5 | A → B | 2011 | 2028 |
| Avg | | 3014.0 | 1973.2 |

## 8. Comparison
| Metric | Developer A | Developer B |
|---------------------------|-------------|-------------|
| Returned rows | 419,597 | 419,597 |
| Logical reads | 20,262 total (17,919 Enrollments + 2,343 StudentProfiles) | 20,262 total (17,919 Enrollments + 2,343 StudentProfiles) |
| Physical reads | 1–1,672 total (1–1,669 Enrollments + 3 StudentProfiles) | 0–4 total (0–1 Enrollments + 0–3 StudentProfiles) |
| Average CPU time (ms) | 409.6 ms | 472.0 ms |
| Average elapsed time (ms) | 3014.0 ms | 1973.2 ms |
| Main logical operators | Left Semi Join, Index Scan, Index Seek, Sort, Gather Streams | Left Semi Join, Index Scan, Index Seek, Sort, Gather Streams |
| Main physical operators | Adaptive Join, Index Scan, Index Seek, Sort, Gather Streams | Adaptive Join, Index Scan, Index Seek, Sort, Gather Streams |
| Estimated subtree cost | Check SSMS Plan Properties (`Estimated Subtree Cost` — identical `Left Semi Join` plan) | Check SSMS Plan Properties (`Estimated Subtree Cost` — identical `Left Semi Join` plan) |
| Final conclusion | Slower average elapsed time (3014.0 ms) due to Run 3 disk I/O spike (7019 ms) | Faster average elapsed time (1973.2 ms) with consistent ~2.0s runs |

## 9. Conclusion
- **Which one is faster, and why?** **Developer B (`WHERE EXISTS`)** is faster in average elapsed time (`1,973.2 ms` vs. `3,014.0 ms` for Developer A, a difference of `1,040.8 ms`). Both queries share the exact same logical reads (`17,919` on `Enrollments` and `2,343` on `StudentProfiles`) and `Adaptive Join (Left Semi Join)` execution plan shape, while Developer A experienced a `7,019 ms` elapsed spike in Run 3 alongside `1,669` physical reads on `Enrollments`.
- **Could it flip if the data grows or the indexes change?** **Yes.** If indexes change—such as adding a covering or pre-sorted index matching `(StudentNumber, Id)`—SQL Server could eliminate the `Sort` operator or choose a different join physical operator (`Merge` or `Nested Loops`). Likewise, as data grows or enrollment skew and table statistics change, row estimates and memory/disk pressure can shift how `Adaptive Join` behaves and alter relative runtime performance.