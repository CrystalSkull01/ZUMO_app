# Zumo – Dehiwala Zoo visitor app

Zumo helps visitors explore Dehiwala Zoo: a map of the zoo with enclosures,
food, toilets and other places, plus the visitor's live location.

> **Current status:** the database is being designed from scratch. The
> backend runs but has no tables or API endpoints yet, so the mobile map shows
> the zoo outline, paths and your location, but no place pins.

---

## Contents

1. [Project overview](#1-project-overview)
2. [Quick start](#2-quick-start)
3. [Install the tools](#3-install-the-tools)
4. [Get the code](#4-get-the-code)
5. [Set up the database](#5-set-up-the-database)
6. [Run the backend](#6-run-the-backend)
7. [Change the database](#7-change-the-database)
8. [Run the mobile app](#8-run-the-mobile-app)
9. [Landing page](#9-landing-page)
10. [Update the zoo map data](#10-update-the-zoo-map-data)
11. [Working as a team](#11-working-as-a-team)
12. [Troubleshooting](#12-troubleshooting)

---

## 1. Project overview

| Folder | What it is | Tech |
|---|---|---|
| `backend/` | REST API | Java 21, Spring Boot 4.2, Maven, Flyway |
| `mobile/` | The visitor app | Flutter / Dart |
| `landing-page/` | Marketing website | HTML, CSS, JavaScript |
| `map-data/` | Zoo map layers, editable in QGIS | GeoJSON |
| `tools/` | Turns a GPS walk into map data | Python |

```
Flutter app  ──HTTP──▶  Spring Boot API (port 8080)  ──JDBC──▶  PostgreSQL (Neon)
```

---

## 2. Quick start

Already set up? These are the everyday commands.

| Task | Command |
|---|---|
| Run the backend (Windows) | `cd backend` then `.\mvnw.cmd spring-boot:run` |
| Run the backend (macOS / Linux / Git Bash) | `cd backend` then `./mvnw spring-boot:run` |
| Test the backend | `cd backend` then `./mvnw test` |
| Run the mobile app | `cd mobile` then `flutter run` |
| Test the mobile app | `cd mobile` then `flutter analyze` and `flutter test` |

New to the project? Follow steps 3 to 8 in order.

---

## 3. Install the tools

Install these once:

| Tool | Needed for | Check it works |
|---|---|---|
| [Git](https://git-scm.com/downloads) | Getting the code | `git --version` |
| [JDK 21](https://adoptium.net/) | The backend | `java -version` (must say 21) |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | The mobile app | `flutter doctor` |
| Android Studio with an emulator, or a real phone | Running the app | `flutter devices` |
| A [Neon](https://neon.tech) account **or** local PostgreSQL | The database | – |
| Python 3 *(optional)* | Only for `tools/` | `python --version` |

You don't need to install Maven: the project includes the Maven Wrapper
(`mvnw` / `mvnw.cmd`), which downloads it for you.

---

## 4. Get the code

**First-time Git setup** (once per computer):

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
```

**Clone the repository:**

```bash
git clone https://github.com/CrystalSkull01/ZUMO_app.git
cd ZUMO_app
git checkout develop
```

If GitHub asks for a password, use a **Personal Access Token**
(GitHub → Settings → Developer settings → Personal access tokens), or install
the [GitHub CLI](https://cli.github.com/) and run `gh auth login` once.

---

## 5. Set up the database

The backend needs PostgreSQL. Use **Neon** (cloud, recommended) or a
**local PostgreSQL**. You never create tables by hand: Flyway does it when
the backend starts (see [step 7](#7-change-the-database)).

### Option A – Neon (cloud)

1. Sign in at <https://console.neon.tech> and open the team's project
   (ask for access), or create your own.
2. Click **Connect** and **turn off "Connection pooling"** to get the
   *direct* connection, which Flyway needs.
3. Neon shows a connection string like this:

   ```
   postgresql://neondb_owner:AbC123xyz@ep-cool-name-123456.ap-southeast-1.aws.neon.tech/neondb?sslmode=require
   ```

4. Split it into three values:

   | Setting | Value from the example |
   |---|---|
   | `DB_URL` | `jdbc:postgresql://ep-cool-name-123456.ap-southeast-1.aws.neon.tech/neondb?sslmode=require` |
   | `DB_USERNAME` | `neondb_owner` |
   | `DB_PASSWORD` | `AbC123xyz` |

   `DB_URL` is `jdbc:postgresql://` + host + database name. The username and
   password are **not** part of it.

> **Tip:** create your own **Neon branch** (console → **Branches** →
> **Create branch**) and use its connection string. You get a private copy of
> the database and can experiment without affecting the team.

### Option B – Local PostgreSQL

1. Install PostgreSQL, or run it with Docker:

   ```bash
   docker run --name zumo-db -e POSTGRES_PASSWORD=postgres -p 5432:5432 -d postgres:16
   ```

2. Create the database:

   ```bash
   psql -U postgres -h localhost -c "CREATE DATABASE zumo;"
   ```

3. Your values:

   | Setting | Value |
   |---|---|
   | `DB_URL` | `jdbc:postgresql://localhost:5432/zumo` |
   | `DB_USERNAME` | `postgres` |
   | `DB_PASSWORD` | `postgres` |

### Create the `.env` file

The backend reads the database settings from `backend/.env`:

```bash
cd backend
cp .env.example .env            # Windows PowerShell: Copy-Item .env.example .env
```

Open `backend/.env` and fill in your three values:

```
DB_URL=jdbc:postgresql://<host>/<database>?sslmode=require
DB_USERNAME=<username>
DB_PASSWORD=<password>
```

`.env` is ignored by Git, so your password stays on your computer.

---

## 6. Run the backend

Always start it **from inside `backend/`**, or it won't find `.env`.

```bash
cd backend

.\mvnw.cmd spring-boot:run      # Windows PowerShell or CMD
./mvnw spring-boot:run          # macOS / Linux / Git Bash
```

The first run downloads Maven and the libraries, which takes a few minutes.
When the log shows `Started BackendApplication`, the backend is connected to
the database and running on **http://localhost:8080**.

There are no API endpoints yet, so <http://localhost:8080> shows a 404 page.

**Other commands:**

```bash
./mvnw test                                   # run the tests
./mvnw clean package                          # build a jar in target/
java -jar target/backend-0.0.1-SNAPSHOT.jar   # run the jar
```

---

## 7. Change the database

Every database change is a **SQL file** (a *migration*) in
`backend/src/main/resources/db/migration/`. Flyway runs new files when the
backend starts and records them in the `flyway_schema_history` table.

**File name:**

```
V<yyyyMMdd>_<n>__short_description.sql
e.g. V20261210_1__create_animals.sql
```

Capital `V`, the date, `_` and a counter for that day (1, 2, 3…), **two**
underscores, then a short description.

**The three rules:**

1. **Never edit, rename or delete a migration file after it has run.** To
   change a table, add a new file (e.g. `ALTER TABLE ...`). An edited file
   stops the backend from starting for everyone.
2. **Java `@Entity` classes must match their tables exactly**
   (`ddl-auto=validate`), or the backend won't start. Entities are only needed
   for tables the backend reads or writes.
3. **Tell the team before running a new migration** on the shared Neon
   database.

👉 Full step-by-step guide with examples, type mappings and fixes for common
errors: **[`backend/DATABASE.md`](backend/DATABASE.md)**

---

## 8. Run the mobile app

```bash
cd mobile
flutter pub get
flutter run
```

**How the app finds the backend:**

| Where the app runs | What to do |
|---|---|
| Android emulator | Nothing: the default `http://10.0.2.2:8080` is your computer |
| Real phone (same Wi-Fi) | `flutter run --dart-define=API_BASE_URL=http://<your-computer-ip>:8080`. Find your IP with `ipconfig` (Windows) or `ifconfig` (macOS/Linux) |
| iOS simulator | `flutter run --dart-define=API_BASE_URL=http://localhost:8080` |

- Allow location access when asked, so the app can show where you are.
- Plain `http` works only in debug builds. Release builds need `https`.

**Checks and tests:**

```bash
flutter analyze
flutter test
```

More details: [`mobile/README.md`](mobile/README.md)

---

## 9. Landing page

No build step. Open `landing-page/index.html` in a browser, or use the VS
Code **Live Server** extension.
More details: [`landing-page/README.md`](landing-page/README.md)

---

## 10. Update the zoo map data

*Optional. Only needed when the zoo layout changes.*

1. Record a walk around the zoo in the **OsmAnd** app and export it as `.osf`.
2. From the repository root, run:

   ```bash
   python tools/osmand_to_zoo_map.py path/to/export.osf
   ```

   This writes `mobile/assets/zoo_map.json` (outline and paths for the app)
   and the GeoJSON layers in `map-data/` (only if they don't exist yet).

3. To fine-tune places or paths, edit `map-data/*.geojson` in QGIS.
   See [`map-data/README.md`](map-data/README.md).

The surveyed zoo places (names, types, positions) are in
`map-data/zoo_locations.geojson`.

---

## 11. Working as a team

### Branches

| Branch | Purpose |
|---|---|
| `main` | Stable, released code. Never commit here directly. |
| `develop` | Finished features, merged and tested together |
| `feature/<name>` | One branch per task, e.g. `feature/animals-table` |

### Daily workflow

```bash
# 1. Start from the latest develop
git checkout develop
git pull

# 2. Create a branch for your task
git checkout -b feature/my-task

# 3. Work and commit in small steps
git status
git add <files>
git commit -m "Add animals table"

# 4. Push your branch
git push -u origin feature/my-task
```

5. On GitHub, open a **Pull Request** into `develop`.
6. A teammate reviews it, then it's merged.
7. When `develop` is stable, it's merged into `main` for a release.

**Bring in other people's changes** while you work:

```bash
git checkout develop
git pull
git checkout feature/my-task
git merge develop
```

### Team rules

- Pull before you start work, and before you add a migration.
- Never push directly to `main` or `develop`.
- Never commit `.env` files or the `.neon` folder. Check `git status` first.
- Run the tests before opening a pull request.
- Write clear commit messages: "Add animals table", not "update".

### Automatic checks

Every pull request runs a **migration check**
(`.github/workflows/migration-check.yml`). It fails if an existing migration
file was edited, renamed or deleted, if a new file breaks the naming rule, or
if two files share a version. Run it locally before pushing:

```bash
BASE=origin/develop HEAD=HEAD bash .github/scripts/check-migrations.sh
```

### Who changed what

```bash
git log --format="%h %an %ad %s" --date=short -- backend/src/main/resources/db/migration/
```

On GitHub, open any file and click **History** or **Blame**.

---

## 12. Troubleshooting

| Problem | Fix |
|---|---|
| `java -version` doesn't show 21 | Install JDK 21 and set `JAVA_HOME` to it |
| `password authentication failed` | Check `DB_USERNAME` and `DB_PASSWORD` in `backend/.env` |
| `Connection refused` to `localhost:5432` | `.env` wasn't found (start from inside `backend/`), or local PostgreSQL isn't running |
| Neon connection hangs or SSL error | `DB_URL` must end with `?sslmode=require` |
| `Migration checksum mismatch` | Someone edited a migration that already ran. See [`backend/DATABASE.md`](backend/DATABASE.md#6-troubleshooting) |
| `Schema-validation: ...` | An entity doesn't match its table. See [`backend/DATABASE.md`](backend/DATABASE.md#6-troubleshooting) |
| App shows no pins | Expected for now: the backend has no locations endpoint yet |
| Real phone can't reach the backend | Same Wi-Fi as your computer, and the firewall must allow port 8080 |
| `git push` is rejected | Run `git pull`, fix any conflicts, then push again |
