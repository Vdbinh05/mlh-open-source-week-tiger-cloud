-- ============================================================================
-- MLH Global Hack Week: Open Source Week — Challenge 1
-- Set up a Tiger Cloud Service and Create Your First Hypertable
-- Official Challenge URL:
--   https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416c-114d-6ce3-b83a-67b8111ce369
-- Official Tiger Data Guide:
--   https://www.tigerdata.com/docs/build/how-to/your-first-hypertable
--
-- Unified schema supporting Challenges 1, 2, and 3 on a single Tiger Cloud
-- Free Tier service:
--   - sensors     : Relational IoT sensor metadata table
--   - sensor_data : TimescaleDB hypertable partitioned by `time` (1-day chunks)
-- ============================================================================

-- 1. Ensure TimescaleDB extension is enabled
CREATE EXTENSION IF NOT EXISTS timescaledb;

-- 2. Create relational sensor metadata table
CREATE TABLE IF NOT EXISTS sensors (
    id       INTEGER     PRIMARY KEY,
    type     VARCHAR(50) NOT NULL,
    location VARCHAR(50) NOT NULL
);

-- 3. Create time-series table for IoT sensor readings
CREATE TABLE IF NOT EXISTS sensor_data (
    time        TIMESTAMPTZ      NOT NULL,
    sensor_id   INTEGER          NOT NULL REFERENCES sensors (id),
    temperature DOUBLE PRECISION NOT NULL,
    humidity    DOUBLE PRECISION NOT NULL,
    cpu         DOUBLE PRECISION NOT NULL
);

-- 4. Convert sensor_data into a TimescaleDB hypertable (1-day time chunks)
SELECT create_hypertable(
    'sensor_data',
    by_range('time', INTERVAL '1 day'),
    if_not_exists => TRUE
);

-- 5. Create composite index for fast per-sensor time-ordered queries
CREATE INDEX IF NOT EXISTS idx_sensor_data_sensor_time
    ON sensor_data (sensor_id, time DESC);

-- 6. Seed initial sensor metadata (idempotent; Challenge 2 extends this set)
INSERT INTO sensors (id, type, location)
VALUES
    (1, 'a', 'floor'),
    (2, 'a', 'ceiling'),
    (3, 'b', 'floor'),
    (4, 'b', 'ceiling')
ON CONFLICT (id) DO NOTHING;

-- 7. Insert initial sample readings spanning 2 days to demonstrate automatic
--    hypertable chunk partitioning (only when sensor_data is empty so re-runs
--    remain idempotent and never overwrite Challenge 2's full dataset)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM sensor_data LIMIT 1) THEN
        INSERT INTO sensor_data (time, sensor_id, temperature, humidity, cpu)
        VALUES
            (NOW() - INTERVAL '1 day 2 hours', 1, 21.4, 48.2, 0.34),
            (NOW() - INTERVAL '1 day 1 hour',  2, 23.8, 44.5, 0.37),
            (NOW() - INTERVAL '1 day',         3, 21.9, 47.6, 0.51),
            (NOW() - INTERVAL '1 day',         4, 24.1, 43.9, 0.55),
            (NOW() - INTERVAL '2 hours',       1, 22.1, 45.0, 0.36),
            (NOW() - INTERVAL '1 hour',        2, 24.3, 44.1, 0.39),
            (NOW() - INTERVAL '30 minutes',    3, 22.0, 46.8, 0.53),
            (NOW(),                            4, 24.6, 43.2, 0.58);
    END IF;
END
$$;
