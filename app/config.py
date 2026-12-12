"""Application configuration loaded from environment variables."""
import os
from dotenv import load_dotenv

load_dotenv()


class Config:
    DB_HOST = os.getenv("DB_HOST", "localhost")
    DB_PORT = int(os.getenv("DB_PORT", "3306"))
    DB_USER = os.getenv("DB_USER", "app")
    DB_PASS = os.getenv("DB_PASS", "app_pass")
    DB_NAME = os.getenv("DB_NAME", "airport_dispatch")
    DEBUG = os.getenv("FLASK_DEBUG", "0") == "1"
