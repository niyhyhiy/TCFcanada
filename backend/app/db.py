from __future__ import annotations

import os
from contextlib import contextmanager
from typing import Generator

import psycopg2
from dotenv import load_dotenv


load_dotenv()


def get_database_url() -> str:
    url = os.getenv("DATABASE_URL", "").strip()
    if not url:
        raise RuntimeError("DATABASE_URL is missing. Set it in backend/.env")
    return url


@contextmanager
def get_connection() -> Generator:
    conn = psycopg2.connect(get_database_url())
    try:
        yield conn
    finally:
        conn.close()
