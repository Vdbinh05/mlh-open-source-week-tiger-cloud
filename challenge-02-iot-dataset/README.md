# Challenge 2: Simulate an IoT Sensor Dataset with Tiger Cloud

**Official MLH Challenge:** [Simulate an IoT sensor dataset for testing and development with Tiger Cloud](https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416f-cd63-7101-baef-3475c23d479a)  
**Official Submission Form:** [Submit Challenge 2](https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416f-cd63-7101-baef-3475c23d479a/submissions/new)  
**Official Tiger Data Guide:** [Simulate an IoT sensor dataset](https://www.tigerdata.com/docs/learn/tutorials/simulate-iot-sensor-data)

---

## Overview

This directory contains the SQL scripts used to simulate a realistic multi-sensor IoT time-series dataset inside Tiger Cloud (PostgreSQL 18.7 + TimescaleDB 2.32.2) and execute both the official Tiger Data guide queries and comprehensive data-quality/anomaly analytics.

### Files

- [`generate_data.sql`](./generate_data.sql) — Populates relational metadata (`sensors`) and generates 30 days of 5-minute time-series readings (`sensor_data`) using PostgreSQL `generate_series()`, modeling per-location baselines, 24-hour diurnal cycles, 7-day ambient drift, bell-curve noise, and sparse (~0.5%) thermal/CPU load spikes.
- [`analysis.sql`](./analysis.sql) — Runs the official Tiger Data time-series queries (`time_bucket('30 minutes', time)`, `last(temperature, time)`, metadata `JOIN sensors`) alongside dataset overview metrics, per-sensor statistics, NULL/range/duplicate data quality checks, 3-sigma anomaly detection, and hypertable chunk inspection.

---

## Dataset Design

- **Metadata table (`sensors`):** `id INTEGER PRIMARY KEY`, `type VARCHAR(50) NOT NULL`, `location VARCHAR(50) NOT NULL` — 8 sensors spanning types (`a`, `b`) and physical zones (`floor`, `ceiling`, `server_room`, `outdoor`).
- **Hypertable (`sensor_data`):** `time TIMESTAMPTZ NOT NULL`, `sensor_id INTEGER NOT NULL REFERENCES sensors(id)`, `temperature DOUBLE PRECISION NOT NULL`, `humidity DOUBLE PRECISION NOT NULL`, `cpu DOUBLE PRECISION NOT NULL` — partitioned by `time` (`by_range('time', INTERVAL '1 day')`) with composite index `idx_sensor_data_sensor_time (sensor_id, time DESC)`.
- **Volume & Granularity:** 30 days at 5-minute intervals across 8 sensors (`69,128` rows across `31` daily chunks), providing multi-chunk time-series data for both Challenge 2 analytics and Challenge 3 continuous aggregates (`sensor_data_hourly`).

---

## How to Run

Configure your Tiger Cloud connection variables in the repository root `.env` file (copied from `.env.example`; never commit `.env`), then execute with `psql` or Python `psycopg`:

```bash
set -a && source ../.env && set +a
psql "$DATABASE_URL" -f generate_data.sql
psql "$DATABASE_URL" -f analysis.sql
```

---

## Verified Live Execution Results (Tiger Cloud Free Tier)

Executed against Tiger Cloud Free Tier service `k8w86stqlj` (PostgreSQL `18.7`, TimescaleDB `2.32.2`, database `tsdb`, `sslmode=require`):
- `generate_data.sql` execution time: `5.47s`
- `analysis.sql` execution time (10 analytical & quality queries): `2.41s`

### 1. Dataset Overview & Hypertable Partitioning

| Metric | Verified Value |
| --- | --- |
| Total rows (`sensor_data`) | `69,128` |
| Distinct sensors (`sensors`) | `8` (`8,641` readings per sensor) |
| Earliest reading (`MIN(time)`) | `2026-11-06 16:02:00+00:00` |
| Latest reading (`MAX(time)`) | `2026-12-06 16:02:00+00:00` |
| Covered time span | `30 days, 0:00:00` |
| Daily hypertable chunks created | `31` (`_hyper_1_3_chunk` .. `_hyper_1_33_chunk`, `2026-11-06` to `2026-12-07`) |

### 2. Overall Summary Statistics

| Metric | Min | Avg | p50 | p95 | Max | StdDev |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Temperature (°C) | `8.02` | `22.46` | `23.50` | `28.10` | `38.36` | `4.71` |
| Humidity (%) | `28.01` | `48.65` | — | — | `85.43` | — |
| CPU Utilization (0–1) | `0.2661` | `0.4812` | — | — | `0.9900` | — |

### 3. Per-Sensor Breakdown (Joined with `sensors` Metadata)

| Sensor ID | Type | Location | Readings | Min Temp (°C) | Avg Temp (°C) | Max Temp (°C) | Avg Humidity (%) | Avg CPU | 3σ Temp Anomalies |
| ---: | :---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | `a` | `floor` | `8,641` | `16.59` | `21.57` | `35.03` | `47.92` | `0.3949` | `20` |
| 2 | `a` | `ceiling` | `8,641` | `18.38` | `24.08` | `37.97` | `43.93` | `0.3959` | `15` |
| 3 | `b` | `floor` | `8,641` | `16.41` | `21.59` | `34.70` | `47.88` | `0.5661` | `26` |
| 4 | `b` | `ceiling` | `8,641` | `18.31` | `24.08` | `38.36` | `43.87` | `0.5669` | `18` |
| 5 | `a` | `server_room` | `8,641` | `23.20` | `26.58` | `38.32` | `37.90` | `0.3962` | `44` |
| 6 | `b` | `server_room` | `8,641` | `23.24` | `26.58` | `37.96` | `37.91` | `0.5667` | `37` |
| 7 | `a` | `outdoor` | `8,641` | `8.02` | `17.60` | `36.02` | `64.89` | `0.3964` | `6` |
| 8 | `b` | `outdoor` | `8,641` | `8.09` | `17.59` | `34.79` | `64.88` | `0.5666` | `4` |

### 4. Sample Official Guide Query Output (`time_bucket('30 minutes', time)` JOIN `sensors`)

| Location | 30-Min Bucket (`period`) | Avg Temp (°C) | Last Temp (°C) | Avg Humidity (%) | Avg CPU |
| --- | --- | ---: | ---: | ---: | ---: |
| `ceiling` | `2026-12-06 16:00:00+00:00` | `27.79` | `27.76` | `35.64` | `0.5574` |
| `floor` | `2026-12-06 16:00:00+00:00` | `24.02` | `23.71` | `42.08` | `0.5413` |
| `outdoor` | `2026-12-06 16:00:00+00:00` | `24.13` | `24.28` | `49.68` | `0.5500` |
| `server_room` | `2026-12-06 16:00:00+00:00` | `27.65` | `27.84` | `35.89` | `0.5600` |

### 5. Data Quality Checks

- **NULL values across all columns (`time`, `sensor_id`, `temperature`, `humidity`, `cpu`):** `0`
- **Out-of-range values (`temp < -40 or > 100`, `humidity < 0 or > 100`, `cpu < 0 or > 1`):** `0`
- **Duplicate `(time, sensor_id)` pairs:** `0`

---

## AI Assistance Disclosure

AI coding assistance (Google Antigravity) was used to draft the SQL simulation/analysis scripts and documentation. All database accounts, Tiger Cloud provisioning decisions, and final submissions are owned by the human participant, and all SQL queries were genuinely executed and verified against the live Tiger Cloud Free Tier service.
