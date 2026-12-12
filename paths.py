"""Emplacements des donnees (base SQLite, affiches, config.json).

Sans variable d'environnement, tout reste a la racine du projet comme avant :
cinetrack.db, config.json et static/posters/.
Avec LB_DATA_DIR (ex. /app/data en Docker), tout est regroupe dans ce dossier :
LB_DATA_DIR/cinetrack.db, LB_DATA_DIR/config.json, LB_DATA_DIR/posters/.
"""
import os

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.getenv("LB_DATA_DIR", "")

if DATA_DIR:
    DB_PATH = os.path.join(DATA_DIR, "cinetrack.db")
    CONFIG_PATH = os.path.join(DATA_DIR, "config.json")
    POSTERS_DIR = os.path.join(DATA_DIR, "posters")
    os.makedirs(DATA_DIR, exist_ok=True)
else:
    DB_PATH = os.path.join(BASE_DIR, "cinetrack.db")
    CONFIG_PATH = os.path.join(BASE_DIR, "config.json")
    POSTERS_DIR = os.path.join(BASE_DIR, "static", "posters")
