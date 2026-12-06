# MLH Global Hack Week: Open Source Week — Tiger Cloud Submissions

Ready-to-submit English descriptions, verified live metrics, repository links, and screenshot references for all three Tiger Cloud (TimescaleDB) challenges in **MLH Global Hack Week: Open Source Week**.

- **Event URL:** https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges
- **GitHub Repository:** https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud

---

## Challenge 1

1. **Challenge Name:** Set up a Tiger Cloud service and create your first Hypertable
2. **Project Title:** Tiger Cloud IoT Telemetry Hypertable (`sensors` & `sensor_data`)
3. **Project Description — English:** Provisioned a Tiger Cloud Free Tier PostgreSQL 18.7 / TimescaleDB 2.32.2 service and built a time-series telemetry schema pairing a relational `sensors` metadata table with a daily-partitioned `sensor_data` hypertable. Verified automatic time-based chunk creation, composite per-sensor indexing, idempotent re-execution, and time-ordered joined queries directly against the live cloud database.
4. **Technologies Used:** Tiger Cloud (TimescaleDB 2.32.2, `timescaledb_toolkit 1.29.0`), PostgreSQL 18.7, SQL, Python (`psycopg`), Git & GitHub
5. **Implementation Summary:**
   - Enabled the `timescaledb` extension on a live Tiger Cloud Free Tier service (`tsdb`, `sslmode=require`).
   - Created `public.sensors (id, type, location)` and `public.sensor_data (time, sensor_id, temperature, humidity, cpu)` in [`challenge-01-hypertable/setup.sql`](challenge-01-hypertable/setup.sql), converting `sensor_data` into a hypertable via `by_range('time', INTERVAL '1 day')`.
   - Added composite index `idx_sensor_data_sensor_time (sensor_id, time DESC)` alongside TimescaleDB's automatic `sensor_data_time_idx ("time" DESC)`.
   - Seeded idempotent sample data across 4 sensors spanning 2 days (`8` initial rows) and verified metadata, dimensions, chunks, and joined `SELECT` outputs via [`challenge-01-hypertable/verify.sql`](challenge-01-hypertable/verify.sql).
6. **What I Learned:**
   - How TimescaleDB automatically partitions a PostgreSQL table into time-bounded chunks (`_hyper_1_1_chunk` and `_hyper_1_2_chunk` for 2 consecutive days) once converted into a hypertable with a 1-day interval.
   - How to inspect live hypertable state using `timescaledb_information.hypertables`, `timescaledb_information.dimensions`, and `timescaledb_information.chunks`.
   - How pairing a relational metadata table (`sensors`) with a composite `(sensor_id, time DESC)` index on a hypertable keeps schema design clean and ready for downstream IoT analytics and continuous aggregates.
7. **Official Challenge URL:** https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416c-114d-6ce3-b83a-67b8111ce369
8. **Official Submission URL:** https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416c-114d-6ce3-b83a-67b8111ce369/submissions/new
9. **GitHub Repository URL:** https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud
10. **Direct GitHub Folder URL:** https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/tree/main/challenge-01-hypertable
11. **Screenshot URLs:**
    - https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/blob/main/screenshots/01-hypertable-created.png
    - https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/blob/main/screenshots/02-hypertable-query-result.png
12. **Absolute Local Screenshot Paths:**
    - `C:\Users\Admin\.gemini\antigravity\scratch\mlh-open-source-week-tiger-cloud\screenshots\01-hypertable-created.png`
    - `C:\Users\Admin\.gemini\antigravity\scratch\mlh-open-source-week-tiger-cloud\screenshots\02-hypertable-query-result.png`
13. **Verification Results:**
    - Live Tiger Cloud Free Tier verified: PostgreSQL `18.7`, TimescaleDB `2.32.2`, `timescaledb_toolkit 1.29.0`.
    - `timescaledb_information.hypertables`: `public.sensor_data`, `num_dimensions = 1`, `num_chunks = 2` (on initial 2-day seed), `compression_enabled = false`.
    - `timescaledb_information.dimensions`: `time` (`timestamp with time zone`), `time_interval = 1 day`.
    - `timescaledb_information.chunks`: `_hyper_1_1_chunk` (`2026-12-05..06`) and `_hyper_1_2_chunk` (`2026-12-06..07`).
    - Idempotent re-run of `setup.sql` passed with `0` errors and exact `4` sensors / `8` seed readings verified via joined time-ordered `SELECT`.
14. **Completion Status:** Completed & Verified
15. **AI Assistance Disclosure:** In accordance with MLH policy, AI coding and workflow assistance (Google Antigravity) was used to help draft SQL scripts, verification helpers, and documentation. The Tiger Cloud account, service authentication, credential management, and final submission belong to the human participant, and all SQL scripts and screenshots were genuinely executed and verified on the live Tiger Cloud Free Tier service.

---

## Challenge 2

1. **Challenge Name:** Simulate an IoT sensor dataset for testing and development with Tiger Cloud
2. **Project Title:** 30-Day Multi-Zone IoT Sensor Telemetry Simulation & Time-Series Analytics
3. **Project Description — English:** Generated a realistic 30-day, 5-minute-interval IoT telemetry dataset (`69,128` readings across 8 sensors spanning 4 locations) inside the live Tiger Cloud `sensor_data` hypertable using PostgreSQL `generate_series()`. Validated data quality (zero NULLs, out-of-range values, or duplicates) and ran TimescaleDB `time_bucket()` + `last()` analytical queries joined with `sensors` metadata as well as 3-sigma thermal anomaly detection.
4. **Technologies Used:** Tiger Cloud (TimescaleDB 2.32.2), PostgreSQL 18.7 (`generate_series`, window & statistical functions), SQL (`time_bucket`, `last`), Python (`psycopg`), Git & GitHub
5. **Implementation Summary:**
   - Populated `sensors` with 8 devices (types `a` and `b` across `floor`, `ceiling`, `server_room`, and `outdoor`) in [`challenge-02-iot-dataset/generate_data.sql`](challenge-02-iot-dataset/generate_data.sql).
   - Generated 30 days of 5-minute sensor telemetry (`8,641` rows per sensor = `69,128` rows total) modeling per-location baselines, 24-hour diurnal cycles, 7-day drift, bell-curve noise, and sparse (~0.5%) thermal/CPU spikes (`5.47s` execution time).
   - Executed 10 analytical and validation queries in [`challenge-02-iot-dataset/analysis.sql`](challenge-02-iot-dataset/analysis.sql) (`2.41s` total), covering the official Tiger Data `time_bucket('30 minutes', time)` + `last(temperature, time)` JOIN queries, summary percentiles, per-sensor breakdowns, data quality checks, 3-sigma spike detection, and hypertable chunk inspection.
6. **What I Learned:**
   - How PostgreSQL `generate_series()` combined with trigonometric diurnal terms and bounded noise can produce realistic multi-sensor time-series data directly inside Tiger Cloud in seconds (`5.47s` for `69,128` rows).
   - How inserting 30 days of timestamps into a 1-day hypertable automatically expands partitioning across `31` daily chunks without manual partition management.
   - How TimescaleDB hyperfunctions (`time_bucket`, `last`) integrate cleanly with standard PostgreSQL relational joins (`sensor_data JOIN sensors`) and statistical outlier queries.
7. **Official Challenge URL:** https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416f-cd63-7101-baef-3475c23d479a
8. **Official Submission URL:** https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416f-cd63-7101-baef-3475c23d479a/submissions/new
9. **GitHub Repository URL:** https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud
10. **Direct GitHub Folder URL:** https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/tree/main/challenge-02-iot-dataset
11. **Screenshot URLs:**
    - https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/blob/main/screenshots/03-iot-dataset.png
    - https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/blob/main/screenshots/04-iot-query-result.png
12. **Absolute Local Screenshot Paths:**
    - `C:\Users\Admin\.gemini\antigravity\scratch\mlh-open-source-week-tiger-cloud\screenshots\03-iot-dataset.png`
    - `C:\Users\Admin\.gemini\antigravity\scratch\mlh-open-source-week-tiger-cloud\screenshots\04-iot-query-result.png`
13. **Verification Results:**
    - Dataset volume: `69,128` rows across `8` sensors (`8,641`/sensor), spanning `2026-11-06 16:02:00+00` to `2026-12-06 16:02:00+00` (`30 days`) across `31` daily chunks (`_hyper_1_3_chunk`..`_hyper_1_33_chunk`).
    - Summary metrics: temperature `8.02`–`38.36 °C` (avg `22.46 °C`, p50 `23.50 °C`, p95 `28.10 °C`, stddev `4.71 °C`), humidity `28.01`–`85.43%` (avg `48.65%`), CPU `0.2661`–`0.9900` (avg `0.4812`).
    - Data quality: `0` NULLs, `0` out-of-range rows, `0` duplicate `(time, sensor_id)` pairs; `170` 3-sigma thermal anomalies detected (`4`–`44` per sensor).
    - Official guide `time_bucket('30 minutes', time)` + `last(temperature, time)` JOIN `sensors` queries executed and independently QA-verified.
14. **Completion Status:** Completed & Verified
15. **AI Assistance Disclosure:** In accordance with MLH policy, AI coding and workflow assistance (Google Antigravity) was used to help draft the SQL data generation/analysis scripts and documentation. The Tiger Cloud account, service decisions, and final submission belong to the human participant, and all dataset loads, queries, and screenshots were genuinely executed and verified on the live Tiger Cloud Free Tier service.

---

## Challenge 3

1. **Challenge Name:** Accelerate Dashboards with Continuous Aggregates
2. **Project Title:** Real-Time Hourly IoT Dashboard Acceleration with `sensor_data_hourly` Continuous Aggregate
3. **Project Description — English:** Built and benchmarked a TimescaleDB Continuous Aggregate (`public.sensor_data_hourly`) over the 30-day `sensor_data` hypertable with real-time aggregation enabled (`materialized_only = false`) and an automated hourly refresh policy (`Job 1002`). Proved 100% numeric parity across all `5,768` hourly buckets and measured a `6.97x`–`10.63x` speedup with `84.5%` fewer shared buffer hits and `89.1%` lower execution memory via `EXPLAIN (ANALYZE, BUFFERS)`.
4. **Technologies Used:** Tiger Cloud (TimescaleDB 2.32.2 Continuous Aggregates & Background Jobs), PostgreSQL 18.7 (`EXPLAIN (ANALYZE, BUFFERS)`, window functions), SQL, Python (`psycopg`), Git & GitHub
5. **Implementation Summary:**
   - Created `public.sensor_data_hourly` in [`challenge-03-continuous-aggregates/create_aggregate.sql`](challenge-03-continuous-aggregates/create_aggregate.sql) using `WITH (timescaledb.continuous, timescaledb.materialized_only = false)` and `time_bucket('1 hour', time)` grouped by `(bucket, sensor_id)`, pre-computing `reading_count` and `avg`/`min`/`max` for `temperature`, `humidity`, and `cpu`.
   - Materialized all historical buckets with `CALL refresh_continuous_aggregate('sensor_data_hourly', NULL, NULL)` (`672.89 ms`) and attached an automated hourly policy via `add_continuous_aggregate_policy` (`start_offset => INTERVAL '30 days'`, `end_offset => INTERVAL '1 hour'`, `schedule_interval => INTERVAL '1 hour'`, Job ID `1002`; total script wall time `1.49 s`).
   - Verified metadata, active refresh job, `sensors`-joined dashboard query with rolling 24-hour reading totals, full-dataset parity check, and `EXPLAIN (ANALYZE, BUFFERS)` benchmarks in [`challenge-03-continuous-aggregates/verify.sql`](challenge-03-continuous-aggregates/verify.sql).
6. **What I Learned:**
   - How TimescaleDB Continuous Aggregates store pre-computed rollups in an internal materialization hypertable (`_materialized_hypertable_3`, `4` chunks vs. `31` raw chunks) while `materialized_only = false` seamlessly blends materialized buckets with real-time incoming data.
   - That DDL like `CREATE MATERIALIZED VIEW ... WITH (timescaledb.continuous)` and `CALL refresh_continuous_aggregate(...)` must execute outside explicit `BEGIN`/`COMMIT` transaction blocks.
   - How dramatically Continuous Aggregates cut dashboard query cost on real cloud workloads: reducing shared buffer reads from `600` to `93` pages (`-84.5%`), execution memory from `10,652 kB` to `1,163 kB` (`-89.1%`), and 3-run warm average latency from `47.723 ms` to `4.488 ms` (`10.63x` faster) with zero accuracy loss.
7. **Official Challenge URL:** https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416e-1960-5d23-6659-5c8f8cec5b7e
8. **Official Submission URL:** https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416e-1960-5d23-6659-5c8f8cec5b7e/submissions/new
9. **GitHub Repository URL:** https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud
10. **Direct GitHub Folder URL:** https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/tree/main/challenge-03-continuous-aggregates
11. **Screenshot URLs:**
    - https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/blob/main/screenshots/05-continuous-aggregate-created.png
    - https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/blob/main/screenshots/06-aggregate-query-result.png
12. **Absolute Local Screenshot Paths:**
    - `C:\Users\Admin\.gemini\antigravity\scratch\mlh-open-source-week-tiger-cloud\screenshots\05-continuous-aggregate-created.png`
    - `C:\Users\Admin\.gemini\antigravity\scratch\mlh-open-source-week-tiger-cloud\screenshots\06-aggregate-query-result.png`
13. **Verification Results:**
    - Metadata: `public.sensor_data_hourly` on `public.sensor_data`, `materialized_only = false`, materialization hypertable `_materialized_hypertable_3` (`4` chunks), refresh policy Job `1002` (`policy_refresh_continuous_aggregate`, `scheduled = true`, `schedule_interval = 01:00:00`).
    - Coverage: `5,768` hourly buckets (`721` hours x `8` sensors), `69,128` readings aggregated (`2026-11-06 16:00:00+00`..`2026-12-06 16:00:00+00`), avg temp `22.46 °C`, avg humidity `48.64%`, avg CPU `0.4813`.
    - Parity Check: `missing_bucket_count = 0`, `mismatched_metric_count = 0` across all `5,768` buckets (**100% parity**).
    - Benchmark (`EXPLAIN (ANALYZE, BUFFERS)`): Raw `sensor_data` `31.075 ms` single / `47.723 ms` 3-run warm avg (`600` buffer hits, `10,652 kB` exec memory) vs. `sensor_data_hourly` `4.461 ms` single / `4.488 ms` 3-run warm avg (`93` buffer hits, `1,163 kB` exec memory) -> **`6.97x`–`10.63x` faster** (`11.69x` faster in independent QA capture: `51.795 ms` raw vs. `4.430 ms` CAGG), **`84.5%` fewer buffer hits**, **`89.1%` less memory**.
14. **Completion Status:** Completed & Verified
15. **AI Assistance Disclosure:** In accordance with MLH policy, AI coding and workflow assistance (Google Antigravity) was used to help draft the Continuous Aggregate SQL, verification/benchmark queries, and documentation. The Tiger Cloud account, service decisions, and final submission belong to the human participant, and all SQL commands, parity validations, `EXPLAIN (ANALYZE, BUFFERS)` benchmarks, and screenshots were genuinely executed and verified on the live Tiger Cloud Free Tier service.
