# Music Charts SQL Analysis

Real-world SQL analysis on Last.fm's official charts across **6 countries** 
and **8 genres** — pulled live via the Last.fm API and loaded into PostgreSQL.

---

## Tech Stack

- **PostgreSQL 18** — relational database
- **Python 3** — data ingestion via Last.fm API
- **psycopg2 + pandas** — database loading and CSV export
- **Last.fm API** — live chart data (no premium needed)

---

## Database Schema

3 normalized tables — no redundant data, proper foreign key relationships:
```
artists
  artist_id   SERIAL PRIMARY KEY
  artist_name VARCHAR(255) UNIQUE

tracks
  track_id    SERIAL PRIMARY KEY
  track_name  VARCHAR(255)
  artist_id   INT → artists.artist_id
  duration_ms INT
  explicit    BOOLEAN
  popularity  INT

charts
  chart_id    SERIAL PRIMARY KEY
  track_id    INT → tracks.track_id
  artist_id   INT → artists.artist_id
  rank        INT
  streams     BIGINT
  country     VARCHAR(50)   ← countries + genre:tag format
  chart_date  DATE
```

**650 chart entries · 6 countries · 8 genres · 256 unique artists**

---

## Key Insights

### 1. BTS dominates globally — but Harry Styles dominates broadly
BTS leads all artists with **45 total chart entries** and a best rank of #1,
but their reach is only 2 charts. Harry Styles appears across **5 different 
charts** with an average rank of 11.4 — the most well-rounded global presence 
in the dataset.

### 2. True crossover artists are rare
Only 15 artists chart in both country AND genre charts simultaneously.
**Djo and Tame Impala** lead this group appearing in 5 charts total —
4 country charts + 1 genre chart each. Most artists are either country-specific
or genre-specific, not both.

### 3. Indie is the most diverse genre chart
The **genre:indie** chart has 36 unique artists across 50 tracks — a 72% 
artist diversity score. K-pop is the least diverse at 40% — fewer artists 
dominating more tracks. India's country chart is the least diverse overall 
at just 26%, with BTS alone accounting for a massive share.

### 4. A.R. Rahman punches above his weight in Bollywood
A.R. Rahman's tracks "Guzarish" (#3) and "Saathiya" (#12) both chart 
significantly above his average rank of 27 in the Bollywood chart — 
the clearest example of an artist with standout hits amid an otherwise 
lower average position.

### 5. Artist Power Score — Top 5
The power score combines chart reach, unique tracks, total streams and 
average rank into one metric:

| Rank | Artist | Charts Reached | Unique Tracks | Power Score |
|------|--------|---------------|---------------|-------------|
| 1 | BTS | 2 | 42 | 445.2 |
| 2 | Harry Styles | 5 | 13 | 200.3 |
| 3 | Kanye West | 2 | 16 | 194.0 |
| 4 | ヨルシカ | 1 | 17 | 173.1 |
| 5 | BLACKPINK | 3 | 9 | 131.3 |

BTS scores #1 primarily due to the sheer volume of unique tracks (42) 
charting across the dataset. Harry Styles scores #2 by having the widest 
geographic spread — 5 charts — despite fewer tracks.

### 6. Genre charts have higher popularity, country charts have zero stream data
Genre charts average a popularity score of **2.09** vs country charts at **0.00** 
— this reflects that Last.fm's country chart API returns raw play counts 
(loaded as streams) while genre tag charts return popularity-scored tracks. 
Genre charts feature **210 unique artists** across 8 charts vs **75 unique 
artists** across 5 country charts.

### 7. 10 artists hold the #1 spot across different charts
Bad Bunny (#1 in genre:latin), BTS (#1 in india), Fleetwood Mac (#1 in 
genre:rock), PinkPantheress (#1 in brazil, japan, uk, us), Gorillaz (#1 in 
genre:electronic), The Neighbourhood (#1 in genre:indie), Vishal-Shekhar 
(#1 in genre:bollywood), NewJeans (#1 in genre:k-pop), Bruno Mars (#1 in 
genre:pop), Kanye West (#1 in genre:hip-hop).

---

## SQL Concepts Covered

| Concept | Query | What It Does |
|---------|-------|-------------|
| `JOIN + GROUP BY + AVG` | Q1 | Artist dominance across all charts |
| `HAVING` | Q2 | Filter after grouping — crossover artists |
| `Correlated Subquery` | Q3 | Tracks beating their artist's own average |
| `CASE WHEN` | Q4 | Tier labelling — rank and stream buckets |
| `CTEs (3 layers)` | Q5 | Chart diversity score — readable layered logic |
| `RANK() OVER PARTITION BY` | Q6 | Rank artists independently per chart |
| `NTILE(4)` | Q7 | Popularity quartiles across all tracks |
| `ROW_NUMBER()` | Q8 | Best track per artist — deduplication pattern |
| `Multi-CTE pipeline` | Q9 | Artist power scorecard — composite metric |
| `CASE WHEN + subquery` | Q10 | Genre vs country chart comparison |

---

## How to Run
```bash
# 1. Clone the repo
git clone https://github.com/YOURUSERNAME/spotify-sql-project

# 2. Create a .env file with your credentials
LASTFM_API_KEY=your_key_here
DB_PASSWORD=your_postgres_password

# 3. Create the database
psql -U postgres -c "CREATE DATABASE spotify_charts;"
psql -U postgres -d spotify_charts -f create_tables.sql

# 4. Add constraints
psql -U postgres -d spotify_charts -c "
ALTER TABLE charts ADD CONSTRAINT unique_chart_entry 
UNIQUE (track_id, country, chart_date);
ALTER TABLE tracks ADD CONSTRAINT unique_track 
UNIQUE (track_name, artist_id);"

# 5. Fetch live data from Last.fm API
python fetch_data.py

# 6. Run all analysis queries
psql -U postgres -d spotify_charts -f queries.sql
```

---

## Project Structure
```
spotify-sql-project/
├── README.md            ← you are here
├── .env                 ← API key + DB password (not on GitHub)
├── .gitignore
├── create_tables.sql    ← schema definition
├── fetch_data.py        ← Last.fm API → PostgreSQL pipeline
├── queries.sql          ← 10 analysis queries
└── data/
    └── charts.csv       ← exported dataset backup
```

---

*Data pulled live from Last.fm API — March 2026*