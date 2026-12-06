# Challenge 1 — Set up a Tiger Cloud Service and Create Your First Hypertable

> **Event:** MLH Global Hack Week: Open Source Week
> **Official Challenge URL:** https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416c-114d-6ce3-b83a-67b8111ce369
> **Official Guide:** https://www.tigerdata.com/docs/build/how-to/your-first-hypertable
> **Status:** Completed & Verified on Live Tiger Cloud Free Tier Service

## Overview

This directory provisions the foundational PostgreSQL + TimescaleDB schema on a **Tiger Cloud Free Tier** service shared cleanly across Challenges 1, 2, and 3:

- **`sensors`** — Relational metadata table describing each IoT device:
  - `id INTEGER PRIMARY KEY`
  - `type VARCHAR(50) NOT NULL`
  - `location VARCHAR(50) NOT NULL`
- **`sensor_data`** — TimescaleDB **hypertable** partitioned by `time` into **1-day chunks** (`by_range('time', INTERVAL '1 day')`), storing time-series sensor telemetry:
  - `time TIMESTAMPTZ NOT NULL`
  - `sensor_id INTEGER NOT NULL REFERENCES sensors (id)`
  - `temperature DOUBLE PRECISION NOT NULL`
  - `humidity DOUBLE PRECISION NOT NULL`
  - `cpu DOUBLE PRECISION NOT NULL`
- **Indexes:**
  - `sensor_data_time_idx` on `("time" DESC)` (created automatically by TimescaleDB)
  - `idx_sensor_data_sensor_time` on `(sensor_id, "time" DESC)` for fast per-sensor range lookups

## Files

- [`setup.sql`](./setup.sql) — Enables `timescaledb`, creates `sensors` and `sensor_data`, converts `sensor_data` into a 1-day hypertable, adds `idx_sensor_data_sensor_time`, and inserts idempotent initial seed rows spanning 2 days to demonstrate automatic time-chunk partitioning.
- [`verify.sql`](./verify.sql) — Checks PostgreSQL/TimescaleDB versions, `timescaledb_information.hypertables`, `timescaledb_information.dimensions`, `timescaledb_information.chunks`, sensor metadata, and joined time-ordered `SELECT` output.

## How to Run

1. Copy `.env.example` to `.env` in the repository root and set your Tiger Cloud Free Tier connection details (`.env` is gitignored and never committed).
2. Execute [`setup.sql`](./setup.sql) and [`verify.sql`](./verify.sql) using Tiger Cloud SQL Editor, `psql`, or Python (`psycopg`):

```bash
psql "$DATABASE_URL" -f challenge-01-hypertable/setup.sql
psql "$DATABASE_URL" -f challenge-01-hypertable/verify.sql
```

## Live Verification Results (Sanitized)

Executed against a live **Tiger Cloud Free Tier** PostgreSQL/TimescaleDB service (database `tsdb`, `sslmode=require`, zero credentials stored in repo):

- **PostgreSQL Version:** `PostgreSQL 18.7 (Ubuntu 18.7-1.pgdg22.04+5) on aarch64-unknown-linux-gnu`
- **TimescaleDB Extension:** `timescaledb 2.32.2` (with `timescaledb_toolkit 1.29.0`)
- **Idempotency Check:** Re-running `setup.sql` completed without errors and kept exact seed row count (`8` rows).

### `timescaledb_information.hypertables`

| hypertable_schema | hypertable_name | num_dimensions | num_chunks | compression_enabled |
| --- | --- | ---: | ---: | --- |
| `public` | `sensor_data` | 1 | 2 | `false` |

### `timescaledb_information.dimensions`

| hypertable_name | dimension_number | column_name | column_type | time_interval |
| --- | ---: | --- | --- | --- |
| `sensor_data` | 1 | `time` | `timestamp with time zone` | `1 day` |

### `timescaledb_information.chunks` (Automatic Daily Partitioning)

| chunk_schema | chunk_name | range_start | range_end |
| --- | --- | --- | --- |
| `_timescaledb_internal` | `_hyper_1_2_chunk` | `2026-12-06 00:00:00+00:00` | `2026-12-07 00:00:00+00:00` |
| `_timescaledb_internal` | `_hyper_1_1_chunk` | `2026-12-05 00:00:00+00:00` | `2026-12-06 00:00:00+00:00` |

### Initial Seed Query Result (`sensor_data` JOIN `sensors`)

| time (UTC) | sensor_id | type | location | temperature | humidity | cpu |
| --- | ---: | --- | --- | ---: | ---: | ---: |
| `2026-12-06 16:01:19.598292+00:00` | 4 | `b` | `ceiling` | 24.6 | 43.2 | 0.58 |
| `2026-12-06 15:31:19.598292+00:00` | 3 | `b` | `floor` | 22.0 | 46.8 | 0.53 |
| `2026-12-06 15:01:19.598292+00:00` | 2 | `a` | `ceiling` | 24.3 | 44.1 | 0.39 |
| `2026-12-06 14:01:19.598292+00:00` | 1 | `a` | `floor` | 22.1 | 45.0 | 0.36 |
| `2026-12-05 16:01:19.598292+00:00` | 3 | `b` | `floor` | 21.9 | 47.6 | 0.51 |
| `2026-12-05 16:01:19.598292+00:00` | 4 | `b` | `ceiling` | 24.1 | 43.9 | 0.55 |
| `2026-12-05 15:01:19.598292+00:00` | 2 | `a` | `ceiling` | 23.8 | 44.5 | 0.37 |
| `2026-12-05 14:01:19.598292+00:00` | 1 | `a` | `floor` | 21.4 | 48.2 | 0.34 |

## Screenshots

- [`../screenshots/01-hypertable-created.png`](../screenshots/01-hypertable-created.png) — Hypertable creation & `timescaledb_information.hypertables` verification
- [`../screenshots/02-hypertable-query-result.png`](../screenshots/02-hypertable-query-result.png) — Time-ordered hypertable query & chunk verification output

## AI Assistance Disclosure

In accordance with MLH Global Hack Week policies, AI coding assistance (Google Antigravity) was used to draft SQL scripts, verification helpers, and documentation. The Tiger Cloud Free Tier account, service provisioning, credential configuration, and final review were performed by the participant, and all SQL queries were executed and verified directly against the live Tiger Cloud database.
