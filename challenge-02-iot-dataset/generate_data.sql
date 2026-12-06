-- ============================================================================
-- MLH Global Hack Week: Open Source Week — Challenge 2
-- Simulate an IoT Sensor Dataset for Testing and Development with Tiger Cloud
-- Official Guide: https://www.tigerdata.com/docs/learn/tutorials/simulate-iot-sensor-data
-- ============================================================================

BEGIN;

-- 1. Ensure relational sensor metadata table exists (matches unified schema)
CREATE TABLE IF NOT EXISTS sensors (
    id       INTEGER PRIMARY KEY,
    type     VARCHAR(50) NOT NULL,
    location VARCHAR(50) NOT NULL
);

-- 2. Ensure sensor_data hypertable and index exist (idempotent with Challenge 1)
CREATE TABLE IF NOT EXISTS sensor_data (
    time        TIMESTAMPTZ      NOT NULL,
    sensor_id   INTEGER          NOT NULL REFERENCES sensors (id),
    temperature DOUBLE PRECISION NOT NULL,
    humidity    DOUBLE PRECISION NOT NULL,
    cpu         DOUBLE PRECISION NOT NULL
);

SELECT create_hypertable(
    'sensor_data',
    by_range('time', INTERVAL '1 day'),
    if_not_exists => TRUE
);

CREATE INDEX IF NOT EXISTS idx_sensor_data_sensor_time
    ON sensor_data (sensor_id, time DESC);

-- 3. Populate relational sensor metadata (idempotent)
--    IDs 1-4 match the official Tiger Data tutorial ('a'/'b' x 'floor'/'ceiling');
--    IDs 5-8 extend coverage across additional realistic facility zones.
INSERT INTO sensors (id, type, location)
VALUES
    (1, 'a', 'floor'),
    (2, 'a', 'ceiling'),
    (3, 'b', 'floor'),
    (4, 'b', 'ceiling'),
    (5, 'a', 'server_room'),
    (6, 'b', 'server_room'),
    (7, 'a', 'outdoor'),
    (8, 'b', 'outdoor')
ON CONFLICT (id) DO NOTHING;

-- 4. Clear any prior simulated readings for a clean, reproducible load
TRUNCATE TABLE sensor_data;

-- 5. Generate and insert 30 days of 5-minute IoT readings across all 8 sensors
--    30 days @ 5-min intervals = 8,641 timestamps x 8 sensors = 69,128 rows.
--    Models:
--      * Per-location baseline temperature, humidity, and CPU utilization
--      * Realistic 24-hour diurnal cycle (temperature peaks ~15:00 UTC;
--        humidity moves inversely with temperature)
--      * Subtle 7-day ambient drift
--      * Bounded bell-curve-like random noise (sum of 3 uniform randoms)
--      * Occasional realistic thermal/CPU load spikes (~0.5% of readings)
INSERT INTO sensor_data (time, sensor_id, temperature, humidity, cpu)
WITH params AS (
    SELECT
        date_trunc('minute', now()) - INTERVAL '30 days' AS start_time,
        date_trunc('minute', now())                      AS end_time
),
sensor_profiles AS (
    SELECT
        s.id AS sensor_id,
        CASE s.location
            WHEN 'floor'       THEN 21.5
            WHEN 'ceiling'     THEN 24.0
            WHEN 'server_room' THEN 26.5
            WHEN 'outdoor'     THEN 17.5
            ELSE 22.0
        END AS base_temp,
        CASE s.location
            WHEN 'floor'       THEN 3.0
            WHEN 'ceiling'     THEN 3.8
            WHEN 'server_room' THEN 1.2
            WHEN 'outdoor'     THEN 7.5
            ELSE 3.0
        END AS temp_amp,
        CASE s.location
            WHEN 'floor'       THEN 48.0
            WHEN 'ceiling'     THEN 44.0
            WHEN 'server_room' THEN 38.0
            WHEN 'outdoor'     THEN 65.0
            ELSE 50.0
        END AS base_humidity,
        CASE s.type
            WHEN 'a' THEN 0.35
            WHEN 'b' THEN 0.52
            ELSE 0.40
        END AS base_cpu
    FROM sensors s
),
series AS (
    SELECT
        g.ts                                                    AS time,
        sp.sensor_id,
        sp.base_temp,
        sp.temp_amp,
        sp.base_humidity,
        sp.base_cpu,
        -- Diurnal phase: peaks around 15:00 UTC, troughs around 03:00 UTC
        sin(2.0 * pi() * ((EXTRACT(EPOCH FROM g.ts) / 86400.0) - 0.375)) AS diurnal,
        -- Gentle 7-day weather/ambient drift
        sin(2.0 * pi() * (EXTRACT(EPOCH FROM g.ts) / (7.0 * 86400.0)))   AS weekly_drift,
        -- Approximate zero-mean noise in [-1.5, 1.5]
        (random() + random() + random() - 1.5)                            AS temp_noise,
        (random() + random() + random() - 1.5)                            AS hum_noise,
        (random() + random() + random() - 1.5)                            AS cpu_noise,
        -- Sparse anomaly trigger (~0.5% chance)
        CASE WHEN random() < 0.005 THEN 1.0 ELSE 0.0 END                 AS spike_flag
    FROM params p
    CROSS JOIN generate_series(p.start_time, p.end_time, INTERVAL '5 minutes') AS g(ts)
    CROSS JOIN sensor_profiles sp
)
SELECT
    time,
    sensor_id,
    ROUND((
        base_temp
        + temp_amp * diurnal
        + 1.1 * weekly_drift
        + 0.75 * temp_noise
        + spike_flag * (6.0 + random() * 4.0)
    )::numeric, 2)::double precision AS temperature,
    ROUND(LEAST(98.0, GREATEST(15.0, (
        base_humidity
        - (temp_amp * 2.1) * diurnal
        - 2.0 * weekly_drift
        + 2.2 * hum_noise
        - spike_flag * 5.0
    )))::numeric, 2)::double precision AS humidity,
    ROUND(LEAST(0.99, GREATEST(0.02, (
        base_cpu
        + 0.14 * GREATEST(0.0, diurnal)
        + 0.06 * cpu_noise
        + spike_flag * (0.25 + random() * 0.15)
    )))::numeric, 4)::double precision AS cpu
FROM series
ORDER BY time, sensor_id;

COMMIT;

-- 6. Quick post-load verification
SELECT * FROM sensors ORDER BY id;

SELECT
    COUNT(*)                        AS total_rows,
    COUNT(DISTINCT sensor_id)       AS distinct_sensors,
    MIN(time)                       AS earliest_reading,
    MAX(time)                       AS latest_reading,
    MAX(time) - MIN(time)           AS time_span
FROM sensor_data;
