CREATE TABLE lost_child_reports (
    report_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    child_name VARCHAR(150) NOT NULL,
    age INTEGER NOT NULL CHECK (age BETWEEN 0 AND 17),
    gender VARCHAR(20),
    last_seen_location VARCHAR(255) NOT NULL,
    additional_information TEXT,
    reported_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    resolved_at TIMESTAMPTZ,

    CONSTRAINT valid_report_status
        CHECK (status IN ('PENDING', 'INVESTIGATING', 'RESOLVED'))
);