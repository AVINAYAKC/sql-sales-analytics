-- Star schema: three dimensions, four facts.
-- Dates are joined through dim_date, so the queries need no database-specific date functions.

CREATE TABLE dim_date (
    date_key      INTEGER     NOT NULL PRIMARY KEY,  -- yyyymmdd
    full_date     VARCHAR(10) NOT NULL,
    day_number    INTEGER     NOT NULL,              -- 1, 2, 3 ... : subtract two of these to get days between dates
    month_start   VARCHAR(10) NOT NULL,
    weekday_name  VARCHAR(10) NOT NULL,
    is_weekend    INTEGER     NOT NULL
);

CREATE TABLE dim_advisor (
    advisor_id    INTEGER     NOT NULL PRIMARY KEY,
    advisor_name  VARCHAR(50) NOT NULL,
    team_name     VARCHAR(50) NOT NULL,
    region        VARCHAR(20) NOT NULL
);

CREATE TABLE dim_product (
    product_id    INTEGER     NOT NULL PRIMARY KEY,
    product_name  VARCHAR(50) NOT NULL,
    category      VARCHAR(20) NOT NULL
);

CREATE TABLE fact_lead (
    lead_id           INTEGER     NOT NULL PRIMARY KEY,
    created_date_key  INTEGER     NOT NULL REFERENCES dim_date (date_key),
    advisor_id        INTEGER     NOT NULL REFERENCES dim_advisor (advisor_id),
    product_id        INTEGER     NOT NULL REFERENCES dim_product (product_id),
    source            VARCHAR(20) NOT NULL
);

-- One lead can have several appointments, because a rescheduled visit adds a row.
CREATE TABLE fact_appointment (
    appointment_id  INTEGER     NOT NULL PRIMARY KEY,
    lead_id         INTEGER     NOT NULL REFERENCES fact_lead (lead_id),
    date_key        INTEGER     NOT NULL REFERENCES dim_date (date_key),
    status          VARCHAR(20) NOT NULL
);

CREATE TABLE fact_booking (
    booking_id  INTEGER NOT NULL PRIMARY KEY,
    lead_id     INTEGER NOT NULL REFERENCES fact_lead (lead_id),
    date_key    INTEGER NOT NULL REFERENCES dim_date (date_key),
    premium     INTEGER NOT NULL
);

CREATE TABLE fact_target (
    advisor_id      INTEGER     NOT NULL REFERENCES dim_advisor (advisor_id),
    month_start     VARCHAR(10) NOT NULL,
    target_premium  INTEGER     NOT NULL,
    PRIMARY KEY (advisor_id, month_start)
);

CREATE INDEX ix_appointment_lead ON fact_appointment (lead_id);
CREATE INDEX ix_booking_lead ON fact_booking (lead_id);
