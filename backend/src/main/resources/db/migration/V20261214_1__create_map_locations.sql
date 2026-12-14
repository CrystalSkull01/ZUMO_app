-- Places shown as pins on the zoo map in the mobile app.
CREATE TABLE map_locations (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(100)     NOT NULL,
    type        VARCHAR(20)      NOT NULL
                CHECK (type IN ('ENCLOSURE', 'ENTRANCE', 'EXIT', 'FOOD',
                                'TOILET', 'WATER', 'REST_AREA', 'LANDMARK')),
    latitude    DOUBLE PRECISION NOT NULL,
    longitude   DOUBLE PRECISION NOT NULL,
    description TEXT,
    image_url   VARCHAR(255),
    verified    BOOLEAN          NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMP        NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMP        NOT NULL DEFAULT NOW()
);
