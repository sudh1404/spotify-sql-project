
SELECT
    a.artist_name,
    COUNT(*)                        AS chart_appearances,
    COUNT(DISTINCT c.country)       AS countries_charting_in,
    ROUND(AVG(c.rank), 1)           AS avg_chart_rank
FROM charts c
JOIN artists a ON c.artist_id = a.artist_id
GROUP BY a.artist_name
ORDER BY chart_appearances DESC
LIMIT 15;


SELECT
    a.artist_name,
    COUNT(DISTINCT c.country)   AS countries_charting_in,
    COUNT(*)                    AS total_chart_entries,
    MIN(c.rank)                 AS best_rank_globally
FROM charts c
JOIN artists a ON c.artist_id = a.artist_id
GROUP BY a.artist_name
HAVING COUNT(DISTINCT c.country) >= 3
ORDER BY countries_charting_in DESC, best_rank_globally ASC;


SELECT
    a.artist_name,
    t.track_name,
    c.country,
    c.rank,
    (
        SELECT ROUND(AVG(c2.rank), 1)
        FROM charts c2
        JOIN tracks t2 ON c2.track_id = t2.track_id
        JOIN artists a2 ON t2.artist_id = a2.artist_id
        WHERE a2.artist_id = a.artist_id
    )                           AS artist_avg_rank
FROM charts c
JOIN tracks t  ON c.track_id  = t.track_id
JOIN artists a ON c.artist_id = a.artist_id
WHERE c.rank < (
    SELECT AVG(c2.rank)
    FROM charts c2
    JOIN artists a2 ON c2.artist_id = a2.artist_id
    WHERE a2.artist_id = a.artist_id
)
ORDER BY a.artist_name, c.rank;

SELECT
    t.track_name,
    a.artist_name,
    c.country,
    c.rank,
    CASE
        WHEN c.rank <= 5   THEN 'S-Tier (Top 5)'
        WHEN c.rank <= 10  THEN 'A-Tier (Top 10)'
        WHEN c.rank <= 25  THEN 'B-Tier (Top 25)'
        ELSE                    'C-Tier (Top 50)'
    END                         AS tier,
    CASE
        WHEN t.explicit = TRUE THEN 'Explicit'
        ELSE 'Clean'
    END                         AS content_rating
FROM charts c
JOIN tracks t  ON c.track_id  = t.track_id
JOIN artists a ON c.artist_id = a.artist_id
ORDER BY c.country, c.rank;


WITH track_country_count AS (
    
    SELECT
        track_id,
        COUNT(DISTINCT country)  AS num_countries
    FROM charts
    GROUP BY track_id
),
exclusive_tracks AS (

    SELECT track_id
    FROM track_country_count
    WHERE num_countries = 1
),
country_exclusives AS (

    SELECT
        c.country,
        COUNT(*)                 AS exclusive_track_count
    FROM charts c
    JOIN exclusive_tracks e ON c.track_id = e.track_id
    GROUP BY c.country
)

SELECT
    country,
    exclusive_track_count
FROM country_exclusives
ORDER BY exclusive_track_count DESC;


WITH artist_country_tracks AS (
    SELECT
        a.artist_name,
        c.country,
        COUNT(DISTINCT c.track_id)  AS tracks_charting
    FROM charts c
    JOIN artists a ON c.artist_id = a.artist_id
    GROUP BY a.artist_name, c.country
)
SELECT
    country,
    artist_name,
    tracks_charting,
    RANK() OVER (
        PARTITION BY country          
        ORDER BY tracks_charting DESC 
    )                               AS rank_in_country
FROM artist_country_tracks
ORDER BY country, rank_in_country;


WITH track_popularity AS (
    SELECT DISTINCT
        t.track_name,
        a.artist_name,
        t.popularity,
        NTILE(4) OVER (
            ORDER BY t.popularity DESC
        )                           AS popularity_quartile
    FROM tracks t
    JOIN artists a ON t.artist_id = a.artist_id
)
SELECT
    track_name,
    artist_name,
    popularity,
    CASE popularity_quartile
        WHEN 1 THEN 'Elite (Top 25%)'
        WHEN 2 THEN 'Strong (25–50%)'
        WHEN 3 THEN 'Mid (50–75%)'
        WHEN 4 THEN 'Low (Bottom 25%)'
    END                             AS popularity_tier
FROM track_popularity
ORDER BY popularity DESC;


WITH ranked_tracks AS (
    SELECT
        a.artist_name,
        t.track_name,
        c.country,
        c.rank,
        ROW_NUMBER() OVER (
            PARTITION BY a.artist_id  
            ORDER BY c.rank ASC       
        )                             AS rn
    FROM charts c
    JOIN tracks t  ON c.track_id  = t.track_id
    JOIN artists a ON c.artist_id = a.artist_id
)
SELECT
    artist_name,
    track_name,
    country,
    rank                            AS best_chart_position
FROM ranked_tracks
WHERE rn = 1                        
ORDER BY best_chart_position ASC;


WITH artist_reach AS (
    SELECT
        a.artist_id,
        a.artist_name,
        COUNT(DISTINCT c.country)       AS countries_reached,
        COUNT(DISTINCT c.track_id)      AS unique_tracks_charting
    FROM charts c
    JOIN artists a ON c.artist_id = a.artist_id
    GROUP BY a.artist_id, a.artist_name
),
artist_rank_stats AS (
    SELECT
        a.artist_id,
        ROUND(AVG(c.rank), 1)           AS avg_rank,
        MIN(c.rank)                     AS peak_rank,
        MAX(t.popularity)               AS max_popularity
    FROM charts c
    JOIN artists a ON c.artist_id = a.artist_id
    JOIN tracks t  ON c.track_id  = t.track_id
    GROUP BY a.artist_id
)
SELECT
    r.artist_name,
    r.countries_reached,
    r.unique_tracks_charting,
    s.avg_rank,
    s.peak_rank,
    s.max_popularity,
    ROUND(
        (r.countries_reached * 10)
        + (s.max_popularity)
        - (s.avg_rank * 0.5)
    , 1)                                AS artist_power_score
FROM artist_reach r
JOIN artist_rank_stats s ON r.artist_id = s.artist_id
ORDER BY artist_power_score DESC
LIMIT 20;


WITH explicit_stats AS (
    SELECT
        t.explicit,
        COUNT(*)                        AS total_chart_entries,
        ROUND(AVG(c.rank), 2)           AS avg_rank,
        ROUND(AVG(t.popularity), 2)     AS avg_popularity,
        COUNT(DISTINCT a.artist_id)     AS unique_artists,
        COUNT(DISTINCT c.country)       AS countries_represented
    FROM charts c
    JOIN tracks t  ON c.track_id  = t.track_id
    JOIN artists a ON c.artist_id = a.artist_id
    GROUP BY t.explicit
)
SELECT
    CASE WHEN explicit THEN 'Explicit' ELSE 'Clean' END  AS content_type,
    total_chart_entries,
    avg_rank,
    avg_popularity,
    unique_artists,
    countries_represented,

    CASE
        WHEN avg_rank < (SELECT AVG(avg_rank) FROM explicit_stats)
        THEN 'Charts Higher Than Average'
        ELSE 'Charts Lower Than Average'
    END                                 AS vs_overall_average
FROM explicit_stats
ORDER BY avg_rank ASC;

