"""PodGuard demo API - small Flask app used to exercise the container platform."""
import os
import psycopg2
from flask import Flask, jsonify, request

app = Flask(__name__)


def get_conn():
    return psycopg2.connect(
        host=os.environ.get("DB_HOST", "podguard-db"),
        dbname=os.environ.get("DB_NAME", "podguard"),
        user=os.environ.get("DB_USER", "podguard"),
        password=os.environ["DB_PASSWORD"],
        connect_timeout=3,
    )


def init_db():
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(
            "CREATE TABLE IF NOT EXISTS notes ("
            "id SERIAL PRIMARY KEY, text TEXT NOT NULL, "
            "created_at TIMESTAMP DEFAULT now())"
        )


@app.get("/api/health")
def health():
    try:
        with get_conn() as conn, conn.cursor() as cur:
            cur.execute("SELECT 1")
        return jsonify(status="ok", database="up")
    except Exception as exc:  # health endpoint must never crash
        return jsonify(status="degraded", database="down", error=str(exc)), 503


@app.get("/api/notes")
def list_notes():
    init_db()
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("SELECT id, text, created_at FROM notes ORDER BY id DESC LIMIT 20")
        rows = [{"id": r[0], "text": r[1], "created_at": r[2].isoformat()} for r in cur.fetchall()]
    return jsonify(rows)


@app.post("/api/notes")
def add_note():
    text = (request.get_json(silent=True) or {}).get("text", "").strip()
    if not text:
        return jsonify(error="text is required"), 400
    init_db()
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute("INSERT INTO notes (text) VALUES (%s) RETURNING id", (text[:500],))
        new_id = cur.fetchone()[0]
    return jsonify(id=new_id, text=text[:500]), 201
