# Movie Database (Letterboxd-Perso)

**Application web locale de tri, notation fine et archivage cinématographique, connectée à TMDb et exportable vers Obsidian.**

![Python](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)
![SQLite](https://img.shields.io/badge/SQLite-3-003B57?logo=sqlite&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-ES6+-F7DF1E?logo=javascript&logoColor=black)
![TMDb](https://img.shields.io/badge/TMDb_API-v3%2Fv4-01B4E4?logo=themoviedatabase&logoColor=white)

---

![Aperçu de Movie Database](docs/assets/demo.gif)

*Démonstration de l'interface en octobre 2026 : navigation temporelle (Semaine, Mois, Année), notation fine (étoiles et cœurs), suivi de possession et carrousels horizontaux.*

---

## Architecture

Movie Database fonctionne selon une architecture légère client-serveur en local. Le backend Python (`server.py`) expose une API REST ultra-rapide connectée à une base de données relationnelle locale SQLite (`cinetrack.db`) couvrant l'ensemble des sorties cinéma françaises de 1960 à 2026 (44 758 films répertoriés). Le frontend est une application à page unique (Single Page Application) en Vanilla JavaScript et CSS, garantissant un affichage réactif à zéro latence avec navigation par période optimisée (sélecteurs directs sans étapes intermédiaires) et cache mémoire LRU strictement borné (3 entrées maximum).

```mermaid
flowchart LR
  subgraph Navigateur["Frontend (Client Web)"]
    ui[Interface SPA index.html]
    engine[Moteur reactif app.js]
    ui --> engine
  end

  subgraph Serveur["Backend Local"]
    srv[Serveur HTTP server.py :8080]
    db[Gestionnaire database.py]
    tmdb[Client tmdb_client.py]
    obs[Exportateur obsidian_export.py]
    srv --> db
    srv --> tmdb
    srv --> obs
  end

  subgraph Persistance["Stockage Local"]
    sqlite[(Base SQLite cinetrack.db)]
    db --> sqlite
  end

  engine -->|Requetes REST JSON| srv
  tmdb -->|Metadonnees et affiches| api[API The Movie Database]
  obs -->|Fiches Markdown| vault[Coffre Obsidian]
```

> Détails complets des composants et flux : [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

---

## Documentation

L'ensemble de la documentation technique et fonctionnelle est centralisé dans le dossier `docs/` :

| Document | Contenu |
|---|---|
| [docs/CADRAGE.md](docs/CADRAGE.md) | Objectifs, périmètre V1, hypothèses et décisions produit (POURQUOI) |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Composants, flux Mermaid, schéma SQLite, sécurité et décisions techniques (COMMENT) |

---

## Démarrage

### Prérequis
- Python 3.10 ou supérieur (recommandé : 3.12)
- Une clé d'API personnelle The Movie Database (gratuite sur themoviedb.org)

### Installation
```bash
git clone git@github.com-perso:floSa/Letterboxd-Perso.git
cd Letterboxd-Perso

# Creation de l'environnement virtuel
python -m venv .venv
.\.venv\Scripts\activate  # Sous Windows (source .venv/bin/activate sous Linux/macOS)

# Installation des dependances minimales
pip install -r requirements.txt
```

### Configuration
Copier le fichier d'exemple et renseigner votre clé TMDb :
```bash
cp config.example.json config.json
```

Éditer `config.json` :
```json
{
  "tmdb_api_key": "VOTRE_CLE_OU_JETON_TMDB"
}
```

### Lancement
- **Sous Windows** : double-cliquer sur `lancer_app.bat` ou lancer la commande suivante :
```bash
python server.py
```
- L'application est immédiatement accessible à l'adresse suivante : `http://localhost:8080`.

### Avec Docker
Même lancement sur le PC et sur un serveur : un seul service compose, `app`, qui écoute dans le conteneur sur le port `8013`. Les données ne sont jamais dans l'image : elles vivent dans le volume `/app/data` (`cinetrack.db`, `posters/`, `config.json`).

```bash
# Premiere fois : y mettre la base existante (arreter server.py avant, pour copier aussi le -wal)
mkdir -p data && cp cinetrack.db* data/
# Facultatif : cle TMDb et reglages
cp .env.example .env

docker compose up -d --build     # http://127.0.0.1:8013
docker compose ps                # etat (healthy)
docker compose logs -f app
docker compose down
```

| Variable | Défaut | Rôle |
|---|---|---|
| `LB_BIND` | `127.0.0.1` | Adresse de l'hôte sur laquelle le port est publié |
| `LB_PORT` | `8013` | Port publié sur l'hôte |
| `LB_DATA` | `./data` | Dossier de l'hôte monté sur `/app/data` |
| `TMDB_API_KEY` | *(vide)* | Clé v3 ou jeton v4 TMDb (sinon `config.json` dans le dossier de données) |

Hors Docker, les mêmes réglages existent pour `server.py` : `LB_DATA_DIR` (dossier unique des données ; sans elle, tout reste à la racine comme avant), `LB_LISTEN_HOST` (`127.0.0.1`) et `LB_LISTEN_PORT` (`8080`). Santé : `GET /api/stats`.

---

## Gestion des affiches (Cache local & Hors-ligne)

Par défaut, l'application est prête à l'emploi et affiche les affiches de films en ligne via le CDN officiel The Movie Database (`https://image.tmdb.org/t/p/w342/...`).

Pour utiliser l'application **100 % hors-ligne** sans aucune dépendance à Internet, deux méthodes sont disponibles pour intégrer les affiches HD (`w342`) dans le dossier local `static/posters/` :

### Méthode 1 : Téléchargement automatique via l'API The Movie Database
Le script `download_posters.py` télécharge et classe automatiquement les affiches dans `static/posters/` avec gestion multi-threadée et reprise sur interruption :
```bash
# Télécharger toutes les affiches de la base (1960 à 2026)
python download_posters.py --all

# Télécharger uniquement les années récentes (2024 à 2026)
python download_posters.py --recent

# Télécharger une année précise (ex: 2026 ou 1965)
python download_posters.py 2026
```

### Méthode 2 : Utilisation de l'archive hors-ligne (posters_offline.zip)
Si vous disposez de l'archive `posters_offline.zip` (~1,25 Go contenant l'ensemble des ~28 000 affiches) :
1. Placez le fichier `posters_offline.zip` directement à la racine du projet `Letterboxd-Perso/`.
2. Décompressez automatiquement l'archive vers le dossier `static/posters/` :
```bash
python archive_posters.py --unzip
```
*(Méthode alternative manuelle : vous pouvez également extraire directement le contenu du fichier zip dans le dossier `static/posters/`).*

Pour compacter ou archiver à tout moment le dossier `static/posters/` afin de libérer de l'espace ou le transférer :
```bash
python archive_posters.py --zip
```

Dès que les fichiers images sont présents dans `static/posters/`, le serveur les sert en priorité locale avec zéro latence.

---

## Configuration

| Paramètre | Fichier | Valeur par défaut | Rôle |
|---|---|---|---|
| `tmdb_api_key` | `config.json` | `""` | Jeton ou clé API v3/v4 pour interroger TMDb |
| `port` | `server.py` | `8080` | Port d'écoute du serveur HTTP local |
| `db_path` | `database.py` | `cinetrack.db` | Chemin du fichier de base de données relationnelle SQLite |
| `obsidian_vault_path` | `index.html` / UI | `C:\Users\flori\Documents\Obsidian\Films` | Dossier par défaut pour l'export des fiches Markdown |

---

## API et Endpoints

| Méthode | Route | Rôle |
|---|---|---|
| `GET` | `/api/movies?week_date=YYYY-MM-DD` | Liste des sorties d'une semaine (mercredi au mardi) avec tri des reprises |
| `GET` | `/api/movies-month?year=YYYY&month=MM` | Sorties du mois découpées par blocs hebdomadaires |
| `GET` | `/api/movies-year?year=YYYY&page=N` | Grille des films de l'année avec pagination |
| `GET` | `/api/stats` | Compteurs globaux (films répertoriés, vus, conservés, rejetés) |
| `GET` | `/api/watchlist` | Films de la sélection avec filtres (genre, envie min, possession, dates) |
| `GET` | `/api/watched` | Historique des films vus avec filtres et options de tri |
| `GET` | `/api/search` | Recherche d'un film dans la base locale (titre, saga, réalisateur) |
| `GET` | `/api/sync-status` | Progression de la tâche de synchronisation en arrière-plan |
| `POST` | `/api/rate` | Enregistrement d'une note de visionnage ou de priorité d'envie |
| `POST` | `/api/owned` | Bascule de l'état possédé en bibliothèque (0 ou 1) |
| `POST` | `/api/dismiss` | Élimination d'un film des listes de découverte |
| `POST` | `/api/restore` | Restauration d'un film précédemment rejeté |
| `POST` | `/api/clean-noise` | Élimination en masse des films sans affiche, courts ou factices |
| `POST` | `/api/sync` | Lancement de la synchronisation des sorties avec TMDb |
| `POST` | `/api/export-obsidian` | Génération des fiches Markdown et de l'index Dataview |

---

## Structure du projet

```text
Letterboxd-Perso/
├── docs/
│   ├── CADRAGE.md             # Cadrage fonctionnel, perimetre et decisions produit
│   └── ARCHITECTURE.md        # Architecture detaillee, flux et persistance
├── static/
│   ├── index.html             # Structure SPA (Sorties, Selection, Vus, Obsidian)
│   ├── style.css              # Design system sombre, composants et filtres fixes
│   └── app.js                 # Controleur frontend, cache et notation vectorielle
├── server.py                  # Serveur HTTP standard et routeur d'API REST
├── database.py                # Modele SQLite, indexation et regles anti-bruit
├── tmdb_client.py             # Client de decouverte et metadonnees TMDb
├── download_posters.py        # Telechargement local des affiches TMDb (mode hors-ligne)
├── archive_posters.py         # Compression et decompression de posters_offline.zip
├── obsidian_export.py         # Generateur de notes Markdown avec YAML frontmatter
├── cinetrack.db               # Base de donnees locale relationnelle SQLite
├── posters_offline.zip        # Archive locale compressees des affiches w342 (ignoree par Git)
├── config.example.json        # Modele de configuration sans secrets
├── config.json                # Configuration locale avec cle API (ignore par Git)
├── requirements.txt           # Dependances Python minimales (requests)
├── lancer_app.bat             # Script de lancement direct sous Windows
└── README.md                  # Vue d'ensemble du projet
```

---

## Licences et composants

| Composant | Rôle | Licence |
|---|---|---|
| Python standard library | Socle applicatif, serveur HTTP, SQLite | Python Software Foundation License |
| requests | Client HTTP pour l'API TMDb | Apache 2.0 |
| SQLite 3 | Moteur de base de données relationnelle locale | Public Domain |
| The Movie Database (TMDb) | Source de données et affiches cinématographiques | TMDb Terms of Use (usage personnel non commercial) |
| Code de Letterboxd-Perso | Code source du projet | MIT |
