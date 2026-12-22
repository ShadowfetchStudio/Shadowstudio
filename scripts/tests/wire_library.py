"""A small private Wire library with the schema the app creates."""
import json
import os
from pathlib import Path
import sqlite3
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "Resources"))
import recovery  # noqa: E402

SCHEMA = """
CREATE TABLE stories(id TEXT PRIMARY KEY, payload TEXT NOT NULL, updated REAL NOT NULL);
CREATE TABLE members(url TEXT PRIMARY KEY, story_id TEXT NOT NULL);
CREATE TABLE events(seq INTEGER PRIMARY KEY AUTOINCREMENT, story_id TEXT NOT NULL, payload TEXT NOT NULL);
CREATE TABLE consumers(name TEXT PRIMARY KEY, cursor INTEGER NOT NULL DEFAULT 0, offered INTEGER NOT NULL DEFAULT 0);
CREATE TABLE identity_aliases(alias TEXT PRIMARY KEY, story_id TEXT NOT NULL);
CREATE TABLE migrations(name TEXT PRIMARY KEY);
CREATE TABLE editorial(story_id TEXT PRIMARY KEY,payload TEXT NOT NULL);
CREATE TABLE library_preferences(kind TEXT NOT NULL,name TEXT NOT NULL,payload TEXT NOT NULL,PRIMARY KEY(kind,name));
CREATE TABLE consumer_meta(name TEXT PRIMARY KEY,generation INTEGER NOT NULL DEFAULT 0,last_ack REAL,
  lease_token TEXT NOT NULL DEFAULT '',lease_worker TEXT NOT NULL DEFAULT '',lease_until REAL NOT NULL DEFAULT 0);
CREATE TABLE journal_retention(id INTEGER PRIMARY KEY CHECK(id=1),payload TEXT NOT NULL);
CREATE TABLE watch_clock(id INTEGER PRIMARY KEY CHECK(id=1),value INTEGER NOT NULL);
CREATE TABLE watch_alerts(name TEXT PRIMARY KEY,payload TEXT NOT NULL);
CREATE TABLE watch_matches(alert TEXT NOT NULL,story_id TEXT NOT NULL,seq INTEGER NOT NULL,revision INTEGER NOT NULL,
  subscription_version INTEGER NOT NULL,seen_seq INTEGER NOT NULL DEFAULT 0,PRIMARY KEY(alert,story_id));
CREATE TABLE group_repairs(id TEXT PRIMARY KEY,request TEXT NOT NULL,result TEXT NOT NULL,created REAL NOT NULL);
CREATE TABLE reader_story_state(story_id TEXT PRIMARY KEY,read_at REAL,read_revision INTEGER,followed_at REAL,follow_seen_seq INTEGER);
CREATE TABLE reader_catalog(story_id TEXT PRIMARY KEY,sort_at REAL NOT NULL,source TEXT NOT NULL,desk TEXT NOT NULL,
  revision INTEGER NOT NULL,event_seq INTEGER NOT NULL,names TEXT NOT NULL,desks TEXT NOT NULL,terms TEXT NOT NULL);
CREATE TABLE reader_dirty(story_id TEXT PRIMARY KEY);
"""


def make(home, story, revisions=5):
    home = Path(home)
    home.mkdir(parents=True, mode=0o700)
    path = home / "stories.sqlite"
    with sqlite3.connect(path) as db:
        db.executescript(SCHEMA)
        for _, _, sql in recovery.READER_TRIGGERS:
            db.execute(sql)
        db.executemany("INSERT INTO migrations VALUES (?)", [("canonical-v2",), ("reader-v1",)])
        payload = dict(id=story, headline=story, revision=revisions, event_seq=revisions)
        db.execute("INSERT INTO stories VALUES (?,?,?)", (story, json.dumps(payload), 1.0))
        for number in range(1, revisions + 1):
            event = dict(revision=number, updated_at=f"2026-01-0{number}T00:00:00Z", change="updated")
            db.execute("INSERT INTO events(story_id,payload) VALUES (?,?)", (story, json.dumps(event)))
        db.execute("INSERT INTO consumers VALUES ('reader',?,?)", (revisions, revisions))
        db.execute("INSERT INTO reader_catalog VALUES (?,1,'Example','ai',?,?,'[]','[]','')", (story, revisions, revisions))
        db.execute("DELETE FROM reader_dirty")
    db.close()
    os.chmod(path, 0o600)
    return home


def stories(home):
    db = sqlite3.connect(f"file:{Path(home) / 'stories.sqlite'}?mode=ro", uri=True)
    try:
        return [row[0] for row in db.execute("SELECT id FROM stories")]
    finally:
        db.close()


def events(home):
    db = sqlite3.connect(f"file:{Path(home) / 'stories.sqlite'}?mode=ro", uri=True)
    try:
        return [row[0] for row in db.execute("SELECT seq FROM events ORDER BY seq")]
    finally:
        db.close()
