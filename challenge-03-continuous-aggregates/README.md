# Challenge 3: Accelerate Dashboards with Continuous Aggregates

**Event:** MLH Global Hack Week: Open Source Week  
**Official Challenge URL:** <https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416e-1960-5d23-6659-5c8f8cec5b7e>  
**Official Submission URL:** <https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416e-1960-5d23-6659-5c8f8cec5b7e/submissions/new>  
**Official References:**
- [Tiger Data Continuous Aggregates Guide](https://www.tigerdata.com/docs/learn#continuous-aggregates-caggs)
- [Tiger Data Chunks & Time Buckets Guide](https://www.tigerdata.com/docs/learn#chunks-and-time-buckets)

**Verification Status:** Verified live on Tiger Cloud Free Tier (`k8w86stqlj`, PostgreSQL `18.7`, TimescaleDB `2.32.2`, `timescaledb_toolkit 1.29.0`).

## Overview

TimescaleDB Continuous Aggregates (CAGGs) are incrementally materialized views purpose-built for time-series analytics. Instead of scanning and re-aggregating raw sensor readings on every dashboard load, TimescaleDB pre-computes hourly rollups into a materialization hypertable in the background and seamlessly combines materialized buckets with any recent unmaterialized rows via real-time aggregation (`materialized_only = false`).

## Files

| File | Description |
| --- | --- |
| [`create_aggregate.sql`](./create_aggregate.sql) | Creates `sensor_data_hourly` on hypertable `sensor_data` using `time_bucket('1 hour', time)` with `timescaledb.materialized_only = false`, materializes all historical buckets via `CALL refresh_continuous_aggregate(...)`, and registers an hourly `add_continuous_aggregate_policy(...)` job. |
| [`verify.sql`](./verify.sql) | Verifies `timescaledb_information.continuous_aggregates` and `timescaledb_information.jobs`, summarizes materialized buckets, runs a dashboard query joining `sensors` with rolling 24-hour reading totals, validates 100% numeric parity against `sensor_data`, and benchmarks raw vs. CAGG queries using `EXPLAIN (ANALYZE, BUFFERS)`. |

## Continuous Aggregate Design

- **View Name:** `public.sensor_data_hourly`
- **Source Hypertable:** `public.sensor_data` (`69,128` simulated IoT rows across `8` sensors, `30` days, `31` daily chunks)
- **Materialization Hypertable:** `_timescaledb_internal._materialized_hypertable_3` (`4` chunks)
- **Bucket Interval:** `1 hour` via `time_bucket('1 hour', time)` grouped by `(bucket, sensor_id)`
- **Pre-Computed Metrics:**
  - `reading_count` (`COUNT(*)`)
  - `avg_temperature`, `min_temperature`, `max_temperature`
  - `avg_humidity`, `min_humidity`, `max_humidity`
  - `avg_cpu`, `min_cpu`, `max_cpu`
- **Real-Time Aggregation:** Explicitly enabled (`timescaledb.materialized_only = false`)
- **Automatic Refresh Policy:** Job `1002` (`policy_refresh_continuous_aggregate`), `schedule_interval = 1 hour`, `start_offset = 30 days`, `end_offset = 1 hour`, `scheduled = true`

## How to Run

Execute against a Tiger Cloud PostgreSQL/TimescaleDB service (using local gitignored `.env` credentials or the Tiger Cloud SQL Editor):

```bash
psql "$DATABASE_URL" -f challenge-03-continuous-aggregates/create_aggregate.sql
psql "$DATABASE_URL" -f challenge-03-continuous-aggregates/verify.sql
```

*(Note: `CREATE MATERIALIZED VIEW ... WITH (timescaledb.continuous)` and `CALL refresh_continuous_aggregate(...)` must run outside an explicit `BEGIN`/`COMMIT` transaction block.)*

## Live Verification Results (Tiger Cloud)

### 1. Creation & Materialization (`create_aggregate.sql` — 1.49 s total)

| Step | Statement | Execution Time |
| --- | --- | --- |
| 1 | `DROP MATERIALIZED VIEW IF EXISTS sensor_data_hourly CASCADE` | `279.80 ms` |
| 2 | `CREATE MATERIALIZED VIEW sensor_data_hourly WITH (timescaledb.continuous, timescaledb.materialized_only = false) ... WITH NO DATA` | `259.16 ms` |
| 3 | `CALL refresh_continuous_aggregate('sensor_data_hourly', NULL, NULL)` | `672.89 ms` |
| 4 | `SELECT add_continuous_aggregate_policy('sensor_data_hourly', ...)` | `274.02 ms` (Job ID `1002`) |

### 2. Continuous Aggregate Metadata & Policy Verification

**`timescaledb_information.continuous_aggregates`:**

| view_schema | view_name | hypertable_name | materialized_only | compression_enabled | materialization_hypertable_name |
| --- | --- | --- | --- | --- | --- |
| `public` | `sensor_data_hourly` | `sensor_data` | `false` | `false` | `_materialized_hypertable_3` |

**`timescaledb_information.jobs`:**

| job_id | application_name | proc_name | hypertable_name | schedule_interval | scheduled | config |
| --- | --- | --- | --- | --- | --- | --- |
| `1002` | `Refresh Continuous Aggregate Policy [1002]` | `policy_refresh_continuous_aggregate` | `sensor_data_hourly` | `01:00:00` | `true` | `{"start_offset": "30 days", "end_offset": "01:00:00", "mat_hypertable_id": 3}` |

### 3. Materialized Bucket Summary & Sample Dashboard Output

| Metric | Verified Value |
| --- | --- |
| `total_hourly_buckets` | `5,768` (`721` hourly buckets x `8` sensors) |
| `distinct_sensors` | `8` |
| `total_readings_aggregated` | `69,128` |
| `earliest_bucket` | `2026-11-06 16:00:00+00` |
| `latest_bucket` | `2026-12-06 16:00:00+00` |
| `overall_avg_temp_c` | `22.46 °C` (min `8.02 °C`, max `38.36 °C`) |
| `overall_avg_humidity_pct` | `48.64%` |
| `overall_avg_cpu` | `0.4813` |

Sample rows from the enriched dashboard query (`sensor_data_hourly JOIN sensors` with 24-hour rolling reading totals):

| bucket (UTC) | sensor_id | sensor_type | sensor_location | reading_count | avg_temp_c | min_temp_c | max_temp_c | avg_humidity_pct | avg_cpu | rolling_24h_readings |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `2026-12-06 16:00:00+00` | `1` | `a` | `floor` | `1` | `23.71` | `23.71` | `23.71` | `40.91` | `0.4845` | `277` |
| `2026-12-06 16:00:00+00` | `2` | `a` | `ceiling` | `1` | `27.76` | `27.76` | `27.76` | `36.46` | `0.4636` | `277` |
| `2026-12-06 16:00:00+00` | `5` | `a` | `server_room` | `1` | `27.84` | `27.84` | `27.84` | `36.29` | `0.4489` | `277` |
| `2026-12-06 16:00:00+00` | `7` | `a` | `outdoor` | `1` | `23.97` | `23.97` | `23.97` | `50.48` | `0.4423` | `277` |
| `2026-12-06 15:00:00+00` | `1` | `a` | `floor` | `12` | `24.23` | `23.73` | `24.81` | `41.64` | `0.4866` | `288` |
| `2026-12-06 15:00:00+00` | `5` | `a` | `server_room` | `12` | `27.57` | `27.04` | `28.43` | `35.55` | `0.4769` | `288` |
| `2026-12-06 15:00:00+00` | `7` | `a` | `outdoor` | `12` | `25.42` | `24.09` | `31.99` | `49.46` | `0.5115` | `288` |

### 4. Output Consistency / Result Parity Check

Full outer join across all `5,768` hourly buckets comparing `reading_count` and `avg`/`min`/`max` for `temperature`, `humidity`, and `cpu` between a direct aggregation on `sensor_data` and `sensor_data_hourly` (tolerance `1e-6`):

| missing_bucket_count | mismatched_metric_count | total_compared_buckets | Status |
| --- | --- | --- | --- |
| `0` | `0` | `5,768` | **100% Parity Verified** |

### 5. Performance Benchmark (`EXPLAIN (ANALYZE, BUFFERS)`)

Comparing the full 30-day hourly aggregation across `69,128` rows (`5,768` output rows, ordered by `bucket DESC, sensor_id ASC`):

| Metric | Raw Hypertable (`sensor_data`) | Continuous Aggregate (`sensor_data_hourly`) | Improvement |
| --- | --- | --- | --- |
| Single `verify.sql` Execution Time | `31.075 ms` | `4.461 ms` | **6.97x faster** |
| 3-Run Warm Avg Execution Time | `47.723 ms` (`[74.703, 38.316, 30.151]`) | `4.488 ms` (`[4.420, 4.416, 4.628]`) | **10.63x faster** |
| Planning Time (3-run avg) | `0.798 ms` | `0.451 ms` | **1.77x faster** |
| Shared Buffer Hits | `600` pages (`31` raw chunks) | `93` pages (`4` materialized chunks) | **84.5% fewer buffers** |
| Execution Memory (`allocated_by_exec`) | `10,652 kB` | `1,163 kB` | **89.1% less memory** |

## AI Assistance Disclosure

AI coding assistance was used to draft SQL scripts, verification queries, and documentation for this challenge. All Tiger Cloud execution, metadata inspection, parity validation, and `EXPLAIN (ANALYZE, BUFFERS)` benchmarks were run directly against the live Tiger Cloud service and verified against official MLH requirements.
