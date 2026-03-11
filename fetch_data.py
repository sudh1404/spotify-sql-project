import requests
import psycopg2
import pandas as pd
import os
from dotenv import load_dotenv
import time

load_dotenv()

API_KEY = os.getenv("LASTFM_API_KEY")
BASE    = "https://ws.audioscrobbler.com/2.0/"

conn = psycopg2.connect(
    dbname="spotify_charts",
    user="postgres",
    password=os.getenv("DB_PASSWORD"),
    host="localhost",
    port="5432"
)
cur = conn.cursor()


COUNTRIES = [
    "india", "united states", "united kingdom",
    "brazil", "south korea", "japan"
]

GENRES = [
    "pop", "hip-hop", "rock", "indie",
    "bollywood", "k-pop", "latin", "electronic"
]

def insert_artist(name, listeners=0, playcount=0):
    cur.execute("""
        INSERT INTO artists (artist_name)
        VALUES (%s)
        ON CONFLICT (artist_name)
        DO UPDATE SET artist_name = EXCLUDED.artist_name
        RETURNING artist_id
    """, (name,))
    return cur.fetchone()[0]

def insert_track(name, artist_id, playcount=0):
    cur.execute("""
        INSERT INTO tracks (track_name, artist_id, popularity)
        VALUES (%s, %s, %s)
        ON CONFLICT DO NOTHING
        RETURNING track_id
    """, (name, artist_id, min(playcount // 10000, 100)))
    result = cur.fetchone()
    if result:
        return result[0]
    cur.execute("""
        SELECT track_id FROM tracks
        WHERE track_name = %s AND artist_id = %s
    """, (name, artist_id))
    row = cur.fetchone()
    return row[0] if row else None

def insert_chart(track_id, artist_id, rank, country, streams):
    cur.execute("""
        INSERT INTO charts
            (track_id, artist_id, rank, country, chart_date, streams)
        VALUES (%s, %s, %s, %s, CURRENT_DATE, %s)
        ON CONFLICT DO NOTHING
    """, (track_id, artist_id, rank, country, streams))

def fetch_country_charts(country):
    print(f"\n  Fetching top tracks → {country}...")
    params = {
        "method":  "geo.gettoptracks",
        "country": country,
        "api_key": API_KEY,
        "format":  "json",
        "limit":   50
    }
    r = requests.get(BASE, params=params)
    data = r.json()

    if "error" in data:
        print(f"    Skipping {country}: {data['message']}")
        return 0

    tracks = data.get("tracks", {}).get("track", [])
    loaded = 0
    for rank, t in enumerate(tracks, start=1):
        name       = t.get("name", "")
        artist     = t.get("artist", {}).get("name", "")
        playcount  = int(t.get("playcount", 0))
        if not name or not artist:
            continue

        artist_id = insert_artist(artist)
        track_id  = insert_track(name, artist_id, playcount)
        if track_id:
            insert_chart(track_id, artist_id, rank, country, playcount)
            print(f"    #{rank:<3} {artist} — {name}  ({playcount:,} plays)")
            loaded += 1
        time.sleep(0.05)

    conn.commit()
    print(f"    ✓ {loaded} tracks loaded for {country}")
    return loaded

def fetch_genre_charts(genre):
    print(f"\n  Fetching top tracks → genre:{genre}...")
    params = {
        "method":  "tag.gettoptracks",
        "tag":     genre,
        "api_key": API_KEY,
        "format":  "json",
        "limit":   50
    }
    r = requests.get(BASE, params=params)
    data = r.json()

    if "error" in data:
        print(f"    Skipping {genre}: {data['message']}")
        return 0

    tracks = data.get("tracks", {}).get("track", [])
    loaded = 0
    for rank, t in enumerate(tracks, start=1):
        name   = t.get("name", "")
        artist = t.get("artist", {}).get("name", "")
        if not name or not artist:
            continue

        artist_id = insert_artist(artist)
        track_id  = insert_track(name, artist_id, rank * 1000)
        if track_id:
            insert_chart(track_id, artist_id, rank, f"genre:{genre}", rank * 5000)
            print(f"    #{rank:<3} {artist} — {name}")
            loaded += 1
        time.sleep(0.05)

    conn.commit()
    print(f"    ✓ {loaded} tracks loaded for genre:{genre}")
    return loaded

if __name__ == "__main__":
    total = 0

    print("=" * 55)
    print("  LAST.FM CHARTS → POSTGRESQL")
    print("=" * 55)

    print("\n[ COUNTRY CHARTS ]")
    for country in COUNTRIES:
        total += fetch_country_charts(country)

    print("\n[ GENRE CHARTS ]")
    for genre in GENRES:
        total += fetch_genre_charts(genre)

    print(f"\n{'─'*55}")
    print(f"Total tracks loaded: {total}")

    
    cur.execute("""
        SELECT c.chart_date, c.country, c.rank,
               t.track_name, a.artist_name,
               t.popularity, c.streams
        FROM charts c
        JOIN tracks t  ON c.track_id  = t.track_id
        JOIN artists a ON c.artist_id = a.artist_id
        ORDER BY c.country, c.rank
    """)
    rows = cur.fetchall()
    cols = ["chart_date","country","rank","track_name","artist_name","popularity","streams"]
    pd.DataFrame(rows, columns=cols).to_csv("data/charts.csv", index=False)
    print(f"✓ CSV saved → data/charts.csv  ({len(rows)} rows)")

    cur.close()
    conn.close()
    print("\nAll done! Run your queries now.")