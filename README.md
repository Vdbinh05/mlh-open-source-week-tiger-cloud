# MLH Global Hack Week: Open Source Week — Tiger Cloud Challenges

Complete, live-verified SQL implementations, analytical queries, performance benchmarks, and verification evidence for all three **Tiger Cloud (TimescaleDB)** challenges in **MLH Global Hack Week: Open Source Week**.

- **Event Page:** https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges
- **Repository:** https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud
- **Target Database:** Tiger Cloud Free Tier — PostgreSQL `18.7` + TimescaleDB `2.32.2` (`timescaledb_toolkit 1.29.0`, `sslmode=require`)

## Challenges Overview

| # | Official Challenge Name | Folder | Key Verified Results | Status |
|---|---|---|---|---|
| 1 | [Set up a Tiger Cloud service and create your first Hypertable](https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416c-114d-6ce3-b83a-67b8111ce369) | [`challenge-01-hypertable/`](challenge-01-hypertable/) | `sensors` + `sensor_data` hypertable (`1 day` chunks, `idx_sensor_data_sensor_time`), idempotent seed (`4` sensors, `8` readings, `2` daily chunks) | Completed & Verified |
| 2 | [Simulate an IoT sensor dataset for testing and development with Tiger Cloud](https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416f-cd63-7101-baef-3475c23d479a) | [`challenge-02-iot-dataset/`](challenge-02-iot-dataset/) | `69,128` simulated rows (`8` sensors x `30 days` @ 5m, `31` daily chunks), `0` NULL/range/duplicate errors, `170` 3σ spikes, `time_bucket('30 minutes')` + `last()` JOIN queries | Completed & Verified |
| 3 | [Accelerate Dashboards with Continuous Aggregates](https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416e-1960-5d23-6659-5c8f8cec5b7e) | [`challenge-03-continuous-aggregates/`](challenge-03-continuous-aggregates/) | `sensor_data_hourly` CAGG (`5,768` hourly buckets, hourly policy Job `1002`), **100% numeric parity** (`0` mismatches), **6.97x–10.63x faster** (`84.5%` fewer buffer hits, `89.1%` less memory) | Completed & Verified |

## Unified Schema Architecture

All three challenges share one clean, cohesive Tiger Cloud Free Tier database:

1. **`public.sensors`** (relational metadata): `id INTEGER PRIMARY KEY`, `type VARCHAR(50) NOT NULL`, `location VARCHAR(50) NOT NULL`
2. **`public.sensor_data`** (TimescaleDB hypertable, `by_range('time', INTERVAL '1 day')`): `time TIMESTAMPTZ NOT NULL`, `sensor_id INTEGER NOT NULL REFERENCES sensors(id)`, `temperature DOUBLE PRECISION NOT NULL`, `humidity DOUBLE PRECISION NOT NULL`, `cpu DOUBLE PRECISION NOT NULL`, indexed by `sensor_data_time_idx ("time" DESC)` and `idx_sensor_data_sensor_time (sensor_id, "time" DESC)`
3. **`public.sensor_data_hourly`** (TimescaleDB Continuous Aggregate, `materialized_only = false`): hourly `time_bucket('1 hour', time)` rollups grouped by `(bucket, sensor_id)` computing `reading_count` and `avg`/`min`/`max` for `temperature`, `humidity`, and `cpu`, backed by automatic hourly refresh policy (`Job 1002`)

## Repository Structure

```text
mlh-open-source-week-tiger-cloud/
├── .env.example                           # Safe environment variable template (no secrets)
├── .gitignore                             # Excludes .env, credentials, archives, caches
├── README.md                              # Project overview & quickstart
├── SUBMISSION.md                          # Complete 15-section MLH submission details
├── QA_REPORT.md                           # Independent verification & secret-scan audit
├── SWARM_STATUS.md                        # Execution tracking log
├── challenge-01-hypertable/
│   ├── setup.sql                          # Hypertable schema, index & idempotent seed
│   ├── verify.sql                         # Hypertable metadata, chunks & query checks
│   └── README.md                          # Challenge 1 documentation & verified output
├── challenge-02-iot-dataset/
│   ├── generate_data.sql                  # 30-day multi-sensor IoT dataset generator
│   ├── analysis.sql                       # time_bucket/last JOIN analytics & QA checks
│   └── README.md                          # Challenge 2 documentation & verified output
├── challenge-03-continuous-aggregates/
│   ├── create_aggregate.sql               # sensor_data_hourly CAGG & refresh policy
│   ├── verify.sql                         # Parity check, dashboard query & benchmarks
│   └── README.md                          # Challenge 3 documentation & verified output
└── screenshots/
    ├── 01-hypertable-created.png          # Challenge 1: Hypertable & chunk metadata
    ├── 02-hypertable-query-result.png     # Challenge 1: Time-ordered JOIN query result
    ├── 03-iot-dataset.png                 # Challenge 2: 69,128-row IoT dataset summary
    ├── 04-iot-query-result.png            # Challenge 2: time_bucket & anomaly analytics
    ├── 05-continuous-aggregate-created.png# Challenge 3: CAGG metadata & refresh policy
    └── 06-aggregate-query-result.png      # Challenge 3: Parity & EXPLAIN ANALYZE benchmark
```

## Quickstart

1. Provision a Free Tier Tiger Cloud (TimescaleDB) service at [console.cloud.tigerdata.com](https://console.cloud.tigerdata.com).
2. Copy `.env.example` to `.env` and fill in your credentials (`.env` is gitignored and must never be committed):
   ```bash
   cp .env.example .env
   ```
3. Execute the SQL scripts in order via `psql`, Tiger Cloud SQL Editor, or Python (`psycopg`):
   ```bash
   # Challenge 1: Schema & Hypertable
   psql "$DATABASE_URL" -f challenge-01-hypertable/setup.sql
   psql "$DATABASE_URL" -f challenge-01-hypertable/verify.sql

   # Challenge 2: Simulated IoT Dataset (69,128 rows) & Analytics
   psql "$DATABASE_URL" -f challenge-02-iot-dataset/generate_data.sql
   psql "$DATABASE_URL" -f challenge-02-iot-dataset/analysis.sql

   # Challenge 3: Continuous Aggregate & Benchmarks
   psql "$DATABASE_URL" -f challenge-03-continuous-aggregates/create_aggregate.sql
   psql "$DATABASE_URL" -f challenge-03-continuous-aggregates/verify.sql
   ```

## Verification & Submission

- **MLH Submission Copy (all 15 sections per challenge):** [`SUBMISSION.md`](SUBMISSION.md)
- **Independent QA Audit & Secret Scan:** [`QA_REPORT.md`](QA_REPORT.md)

## AI Assistance Disclosure

In accordance with MLH Global Hack Week policies, AI coding and workflow assistance (Google Antigravity) was used to help draft SQL scripts, verification routines, documentation, and packaging. All Tiger Cloud accounts, authentication, provisioning decisions, and final submissions belong to the human participant, and every SQL script, query output, benchmark, and screenshot in this repository was genuinely executed and independently verified against a live Tiger Cloud Free Tier service.
