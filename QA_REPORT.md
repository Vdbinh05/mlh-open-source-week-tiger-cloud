# QA Verification & Security Audit Report

**Event:** MLH Global Hack Week: Open Source Week — Tiger Cloud Challenges  
**Repository:** https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud (Visibility: **PUBLIC**)  
**Audited Commit:** `1ebc562` (`main`)  
**Target Service:** Tiger Cloud Free Tier (`k8w86stqlj`, PostgreSQL `18.7`, TimescaleDB `2.32.2`, `timescaledb_toolkit 1.29.0`, database `tsdb`, `sslmode=require`)  
**Overall QA Verdict:** **PASS — All 3 Challenges Verified, Zero Leaked Secrets, Public Links Live**

---

## 1. Official MLH Requirements & Policy Alignment

All challenge criteria, guide references, submission endpoints, and AI disclosure expectations were fetched directly from the official MLH pages:

| # | Official Challenge | Official Criteria & Guide Alignment | Submission Format | AI Disclosure | Status |
|---|---|---|---|---|---|
| 1 | [Set up a Tiger Cloud service and create your first Hypertable](https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416c-114d-6ce3-b83a-67b8111ce369) | Free Tier service provisioned; `sensors` + `sensor_data` hypertable (`1 day` chunks) created; sample rows inserted & queried; aligned with official guide | Screenshot and/or link to hypertable | Included in `README.md` & `SUBMISSION.md` | **PASS** |
| 2 | [Simulate an IoT sensor dataset for testing and development with Tiger Cloud](https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416f-cd63-7101-baef-3475c23d479a) | Relational `sensors` (8 devices) + `sensor_data` hypertable (`69,128` rows, 30 days @ 5-min intervals via `generate_series`), `time_bucket` + `last()` JOIN queries | Screenshot and/or link to Tiger Cloud service | Included in `README.md` & `SUBMISSION.md` | **PASS** |
| 3 | [Accelerate Dashboards with Continuous Aggregates](https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416e-1960-5d23-6659-5c8f8cec5b7e) | Continuous Aggregate `sensor_data_hourly` (`time_bucket('1 hour', time)`, `materialized_only = false`), refresh policy active, parity & speedup verified | Screenshot and/or link of hypertable/CAGG | Included in `README.md` & `SUBMISSION.md` | **PASS** |

---

## 2. Independent Live Database Verification (Tiger Cloud)

All three challenges were independently verified directly against the live Tiger Cloud Free Tier service using read-only inspection queries (credentials loaded exclusively from local gitignored `.env`, never printed or stored in repo files):

### Challenge 1 — Hypertable Setup (`challenge-01-hypertable/`)
- **Server Verified:** `PostgreSQL 18.7 (Ubuntu 18.7-1.pgdg22.04+5) on aarch64-unknown-linux-gnu`, `timescaledb 2.32.2`, `timescaledb_toolkit 1.29.0`.
- **Hypertable Metadata:** `public.sensor_data` confirmed in `timescaledb_information.hypertables` (`num_dimensions = 1`, `time_interval = 1 day`, `compression_enabled = false`).
- **Initial Seed Verification:** Confirmed `4` rows in `public.sensors`, `8` initial seed rows in `public.sensor_data`, and `2` automatic daily chunks (`2026-12-05..07`) prior to Challenge 2 dataset expansion.
- **Files Audited:** `setup.sql`, `verify.sql`, `README.md` — clean, idempotent, zero secrets.

### Challenge 2 — Simulated IoT Dataset (`challenge-02-iot-dataset/`)
- **Row & Chunk Verification:** Independently confirmed `69,128` rows in `public.sensor_data` (`8,641` rows per sensor across `8` sensors in `public.sensors`) partitioned across `31` daily chunks (`2026-11-06` to `2026-12-07`).
- **Analytics & Data Quality:** Verified `time_bucket` JOIN `sensors` queries across all 4 locations (`ceiling`, `floor`, `outdoor`, `server_room`), realistic per-zone temperature/humidity/CPU bounds (`8.02`–`38.36 °C`, `28.01`–`85.43%`, `0.2661`–`0.9900`), `0` NULLs, `0` out-of-range values, and `0` duplicates.
- **Files Audited:** `generate_data.sql`, `analysis.sql`, `README.md` — clean, zero secrets.

### Challenge 3 — Continuous Aggregates (`challenge-03-continuous-aggregates/`)
- **CAGG & Policy Metadata:** Independently confirmed `public.sensor_data_hourly` on `public.sensor_data` in `timescaledb_information.continuous_aggregates` with `materialized_only = false` (real-time aggregation active), backed by `_materialized_hypertable_3` (`4` chunks), and active policy Job `1002` (`Refresh Continuous Aggregate Policy [1002]`, `schedule_interval = 01:00:00`, `start_offset = 30 days`, `end_offset = 1 hour`).
- **Parity Verification:** Confirmed exact row-count parity (`raw_rows = 69,128` == `SUM(reading_count) = 69,128` across `5,768` hourly buckets; `0` missing buckets and `0` metric mismatches).
- **Independent Performance Benchmark (`EXPLAIN ANALYZE`):**
  - Raw hypertable (`sensor_data`, full 30-day hourly aggregation): `51.795 ms` execution (`0.933 ms` planning) in QA capture (`31.075 ms` single / `47.723 ms` 3-run warm avg in `verify.sql`).
  - Continuous aggregate (`sensor_data_hourly`): `4.430 ms` execution (`0.564 ms` planning) in QA capture (`4.461 ms` single / `4.488 ms` 3-run warm avg in `verify.sql`).
  - **Verified Speedup:** **`11.69x` faster** in independent QA capture (**`6.97x`–`10.63x` faster**, `84.5%` fewer shared buffer hits, `89.1%` less execution memory in `verify.sql`).
- **Files Audited:** `create_aggregate.sql`, `verify.sql`, `README.md` — clean, zero secrets.

---

## 3. Screenshot Evidence Verification

All 6 required screenshots were generated from real SQL queries executed live against Tiger Cloud service `k8w86stqlj`, rendered cleanly via headless Google Chrome (no fake or AI-generated images), visually inspected for legibility/completeness, and verified free of credentials:

| File | Size (Bytes) | Visual QA | Public Raw Image URL |
|---|---:|---|---|
| `screenshots/01-hypertable-created.png` | `137,827` | PASS (zero clipping, zero secrets) | HTTP `200` (`image/png`) |
| `screenshots/02-hypertable-query-result.png` | `124,969` | PASS (zero clipping, zero secrets) | HTTP `200` (`image/png`) |
| `screenshots/03-iot-dataset.png` | `132,876` | PASS (zero clipping, zero secrets) | HTTP `200` (`image/png`) |
| `screenshots/04-iot-query-result.png` | `143,489` | PASS (zero clipping, zero secrets) | HTTP `200` (`image/png`) |
| `screenshots/05-continuous-aggregate-created.png` | `121,740` | PASS (zero clipping, zero secrets) | HTTP `200` (`image/png`) |
| `screenshots/06-aggregate-query-result.png` | `131,314` | PASS (zero clipping, zero secrets) | HTTP `200` (`image/png`) |

> **Note on Tiger Cloud Web Console UI:** Because `https://console.cloud.tigerdata.com` requires interactive browser login, automated QA captured live SQL execution results directly from Tiger Cloud without accessing or storing browser sessions. If you also want an optional Tiger Cloud Web Console screenshot when submitting on MLH, sign in to `https://console.cloud.tigerdata.com` -> open service `k8w86stqlj` -> open **Explorer** (Hypertables / Continuous Aggregates) or **SQL Editor** (making sure no passwords or connection strings are visible).

---

## 4. Repository Cleanliness & Secret Scan Audit

- **Tracked Files Audited (`git ls-files`):** `20` files (plus `QA_REPORT.md` upon final commit).
- **`.env` Protection:**
  - `.env` in tracked files: **`false`**
  - `.env` in full git history (`git log --all --name-only`): **`false`**
  - `.env` matched by `.gitignore` (`git check-ignore .env`): **`true`**
- **Secret Scan Results (Tracked Files & Full Git Patch History):**
  - Literal checks against local `.env` (`PGHOST`, `PGPASSWORD`, `DATABASE_URL`): **`0` hits**
  - Regex checks (PostgreSQL URIs with credentials, AWS keys, GitHub PATs, private keys): **`0` findings**
- **Result:** **CLEAN (0 leaked secrets)**

---

## 5. Live Public GitHub URL Verification (Unauthenticated HTTP GET)

All **18/18** public GitHub links returned **HTTP `200`** without authentication:

- Repository: `https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud` — **200 OK**
- Challenge 1 Folder: `https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/tree/main/challenge-01-hypertable` — **200 OK**
- Challenge 2 Folder: `https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/tree/main/challenge-02-iot-dataset` — **200 OK**
- Challenge 3 Folder: `https://github.com/Vdbinh05/mlh-open-source-week-tiger-cloud/tree/main/challenge-03-continuous-aggregates` — **200 OK**
- Root `README.md` & `SUBMISSION.md`: **200 OK** (2/2)
- GitHub Blob Screenshot URLs (`01`..`06`): **200 OK** (6/6)
- GitHub Raw Screenshot URLs (`raw.githubusercontent.com`, `image/png`, `01`..`06`): **200 OK** (6/6, exact byte match with local files)

---

## 6. Submission Readiness Checklist (`SUBMISSION.md`)

- [x] All 15 required sections populated for Challenge 1, Challenge 2, and Challenge 3 in natural, factual English.
- [x] Official MLH challenge URLs and submission form URLs verified and included.
- [x] Public GitHub repository URL, direct folder URLs, GitHub screenshot URLs, and absolute local screenshot paths verified.
- [x] AI assistance disclosure included transparently across `README.md`, challenge READMEs, and `SUBMISSION.md`.
- [x] Zero credentials, passwords, tokens, or real connection strings anywhere in git history or files.
