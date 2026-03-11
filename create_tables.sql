CREATE TABLE IF NOT EXISTS artists (
    artist_id     SERIAL PRIMARY KEY,
    artist_name   VARCHAR(255) UNIQUE NOT NULL
);

CREATE TABLE IF NOT EXISTS tracks (
    track_id      SERIAL PRIMARY KEY,
    track_name    VARCHAR(255) NOT NULL,
    artist_id     INT REFERENCES artists(artist_id),
    duration_ms   INT,
    explicit      BOOLEAN,
    popularity    INT
);

CREATE TABLE IF NOT EXISTS charts (
    chart_id      SERIAL PRIMARY KEY,
    track_id      INT REFERENCES tracks(track_id),
    artist_id     INT REFERENCES artists(artist_id),
    rank          INT NOT NULL,
    streams       BIGINT,
    country       VARCHAR(10),
    chart_date    DATE NOT NULL,
    peak_rank     INT,
    weeks_on_chart INT
);