# Zumo – Dehiwala Zoo visitor app

Zumo is a visitor app for Dehiwala Zoo. It shows a map of the zoo with
enclosures, food, toilets and other places, and the visitor's live location.

| Folder | What it is | Tech |
|---|---|---|
| `backend/` | REST API that serves the map locations | Java 21, Spring Boot 4.2, Maven, Flyway |
| `mobile/` | The visitor app | Flutter / Dart |
| `landing-page/` | Marketing website | HTML, CSS, JS |
| `map-data/` | Zoo map layers you can edit in QGIS | GeoJSON |
| `tools/` | Script that turns a GPS walk into map data | Python |

How the parts fit together:

```
Flutter app  --HTTP-->  Spring Boot API (port 8080)  --JDBC-->  PostgreSQL (Neon)
```

---

## Quick commands

### Backend

Paste these from the **main project folder** (the one with this README).
Each command is one line that goes into `backend/` and runs.

#### Windows (PowerShell)

Start the backend:
```powershell
cd backend; .\mvnw.cmd spring-boot:run
```

Start the backend in **dev mode** (⚠️ wipes the database and rebuilds it from the SQL files, see 4.4):
```powershell
cd backend; .\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=dev"
```

Run the tests:
```powershell
cd backend; .\mvnw.cmd test
```

Build a jar:
```powershell
cd backend; .\mvnw.cmd clean package
```

Check the API is running (in a second window, while the backend runs):
```powershell
curl.exe http://localhost:8080/api/map/locations
```

#### macOS / Linux / Git Bash

Start the backend:
```bash
cd backend && ./mvnw spring-boot:run
```

Start the backend in **dev mode** (⚠️ wipes the database and rebuilds it from the SQL files, see 4.4):
```bash
cd backend && ./mvnw spring-boot:run -Dspring-boot.run.profiles=dev
```

Run the tests:
```bash
cd backend && ./mvnw test
```

Build a jar:
```bash
cd backend && ./mvnw clean package
```

Check the API is running (in a second window, while the backend runs):
```bash
curl http://localhost:8080/api/map/locations
```

### Mobile app (run these from the `mobile/` folder)

Go to the mobile folder:
```powershell
cd mobile
```

Download packages:
```powershell
flutter pub get
```

Run the app:
```powershell
flutter run
```

Run the tests:
```powershell
flutter test
```

Check the code:
```powershell
flutter analyze
```

### Git

Get the latest `develop`:
```powershell
git checkout develop
git pull
```

Start a new feature branch (change `my-feature`):
```powershell
git checkout -b feature/my-feature
```

See what changed:
```powershell
git status
```

Save your changes (change the message):
```powershell
git add .
git commit -m "Short description of the change"
```

Push your branch:
```powershell
git push -u origin HEAD
```

---

## 1. Install the tools

Install these once on your computer:

| Tool | Needed for | Check it works |
|---|---|---|
| [Git](https://git-scm.com/downloads) | Getting the code | `git --version` |
| [JDK 21](https://adoptium.net/) | Running the backend | `java -version` (must say 21) |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | Running the mobile app | `flutter doctor` |
| Android Studio (with an emulator) or a real phone | Running the app | `flutter devices` |
| A [Neon](https://neon.tech) account **or** a local PostgreSQL | The database | – |
| Python 3 (optional) | Only for `tools/` | `python --version` |

You don't need to install Maven. The project comes with the Maven Wrapper
(`mvnw` / `mvnw.cmd`), which downloads Maven for you.

---

## 2. Get the code with Git

### 2.1 First-time Git setup (once per computer)

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
```

### 2.2 Clone the repository

```bash
git clone https://github.com/CrystalSkull01/Dehiwala-zoo_APP.git
cd Dehiwala-zoo_APP
```

If GitHub asks for a password, use a **Personal Access Token**, not your
account password (GitHub → Settings → Developer settings → Personal access
tokens). The easiest option is to install the [GitHub CLI](https://cli.github.com/)
and run `gh auth login` once.

### 2.3 Branches

| Branch | Purpose |
|---|---|
| `main` | Stable, released code |
| `develop` | Where finished features are merged and tested together |
| `feature/<name>` | One branch per new feature or fix |

### 2.4 Daily workflow

```bash
# 1. Start from the latest develop
git checkout develop
git pull

# 2. Create a branch for your work
git checkout -b feature/my-new-feature

# 3. Work, then save your changes
git status                 # see what changed
git add <files>            # stage the files you want
git commit -m "Short description of the change"

# 4. Push your branch to GitHub
git push -u origin feature/my-new-feature
```

5. On GitHub, open a **Pull Request** from your branch into `develop`.
6. After review, merge it. Later, `develop` is merged into `main` for a release.

> **Never commit secrets.** `.env` files and the `.neon` folder are already in
> `.gitignore`. Check with `git status` before every commit that no `.env`
> file is listed.

---

## 3. Set up the database

The backend needs a PostgreSQL database. Use **Neon** (cloud, recommended for
the team) or a **local PostgreSQL**.

You don't need to create any tables yourself. When the backend starts,
**Flyway** runs the SQL files in
`backend/src/main/resources/db/migration/`. They create the `map_locations`
table and fill it with the surveyed zoo locations.

### Option A – Neon (cloud Postgres)

1. Sign in at <https://console.neon.tech>. Create a project, or open the
   team's project if someone gave you access.
2. Click **Connect**. Choose your database and role, and **turn off
   "Connection pooling"** so you get the *direct* connection. Flyway
   migrations work best over a direct connection.
3. Neon shows a connection string like this:

   ```
   postgresql://neondb_owner:AbC123xyz@ep-cool-name-123456.ap-southeast-1.aws.neon.tech/neondb?sslmode=require
   ```

4. Split it into the three values the backend needs:

   | Setting | Value from the example |
   |---|---|
   | `DB_URL` | `jdbc:postgresql://ep-cool-name-123456.ap-southeast-1.aws.neon.tech/neondb?sslmode=require` |
   | `DB_USERNAME` | `neondb_owner` |
   | `DB_PASSWORD` | `AbC123xyz` |

   `DB_URL` starts with `jdbc:postgresql://` followed by the host and
   database name. The username and password are **not** included in it.

### Option B – Local PostgreSQL

1. Install PostgreSQL. You can also run it with Docker:

   ```bash
   docker run --name zumo-db -e POSTGRES_PASSWORD=postgres -p 5432:5432 -d postgres:16
   ```

2. Create the database:

   ```bash
   psql -U postgres -h localhost -c "CREATE DATABASE zumo;"
   ```

3. Your values are:

   ```
   DB_URL=jdbc:postgresql://localhost:5432/zumo
   DB_USERNAME=postgres
   DB_PASSWORD=postgres
   ```

### 3.1 Create the `.env` file

The backend reads the database settings from `backend/.env`. Copy the
example file and fill in your values:

```bash
cd backend
cp .env.example .env          # Windows PowerShell: Copy-Item .env.example .env
```

Then edit `backend/.env`:

```
DB_URL=jdbc:postgresql://<host>/<database>?sslmode=require
DB_USERNAME=<username>
DB_PASSWORD=<password>
```

`.env` is ignored by Git, so your password stays on your computer.
Instead of a file, you can also set `DB_URL`, `DB_USERNAME` and `DB_PASSWORD`
as environment variables.

---

## 4. Run the backend

The backend only finds `.env` when it is started **from the `backend/`
folder**.

```bash
cd backend

# macOS / Linux / Git Bash
./mvnw spring-boot:run

# Windows PowerShell or CMD
.\mvnw.cmd spring-boot:run
```

The first run downloads Maven and the project's libraries, which takes a few
minutes. When you see `Started BackendApplication`, the API is running on
**http://localhost:8080**.

### 4.1 Check that it works

Open these in a browser, or use `curl`:

| URL | Returns |
|---|---|
| <http://localhost:8080/api/map/locations> | All map locations (JSON) |
| <http://localhost:8080/api/map/locations?type=FOOD> | Only one type. Types: `ENCLOSURE`, `ENTRANCE`, `EXIT`, `FOOD`, `TOILET`, `WATER`, `REST_AREA`, `LANDMARK` |
| <http://localhost:8080/api/map/locations/1> | One location by id (404 if not found) |

### 4.2 Other backend commands

```bash
./mvnw test              # run the tests
./mvnw clean package     # build a runnable jar in target/
java -jar target/backend-0.0.1-SNAPSHOT.jar   # run the jar (from backend/)
```

### 4.3 Changing the database

Never edit an existing migration file. Add a **new** file in
`backend/src/main/resources/db/migration/`, named like this:

```
V<yyyyMMdd>_<n>__short_description.sql
e.g. V20261210_1__create_animals.sql
```

Flyway runs it the next time the backend starts. The backend uses
`ddl-auto=validate`, so the Java `@Entity` classes must match the tables
exactly. If they don't, the app refuses to start.

### 4.4 Dev mode (edit SQL files and rebuild the database)

While you're developing, you can edit existing SQL files and see the change
right away. Dev mode **deletes everything in the database** on every
startup and runs all the SQL files again.

⚠️ Only use dev mode with a **local or test database**. Never use it with the
live database.

Start in dev mode (from `backend/`):
```powershell
.\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=dev"
```

Leave dev mode by starting normally. Nothing is wiped:
```powershell
.\mvnw.cmd spring-boot:run
```

If a SQL file has already run on the live database or a teammate's, don't
edit it. Their backend will refuse to start. Put the change in a new file
(see 4.3).

---

## 5. Run the mobile app

Start the backend first (step 4), then:

```bash
cd mobile
flutter pub get
flutter run
```

How the app finds the backend:

| Where the app runs | What to do |
|---|---|
| Android emulator | Nothing. The default `http://10.0.2.2:8080` points to your computer. |
| Real phone (same Wi-Fi as your computer) | Find your computer's IP (`ipconfig` on Windows, `ifconfig` on macOS/Linux), then run `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080` with your own IP |
| iOS simulator | `flutter run --dart-define=API_BASE_URL=http://localhost:8080` |

Allow location access when the app asks, so it can show where you are.
Plain `http` only works in debug builds. Release builds need `https`.

Checks and tests:

```bash
flutter analyze
flutter test
```

More details are in [`mobile/README.md`](mobile/README.md).

---

## 6. Landing page

No build step is needed. Open `landing-page/index.html` in a browser, or use
the VS Code **Live Server** extension. See
[`landing-page/README.md`](landing-page/README.md).

---

## 7. Updating the zoo map data (optional)

1. Record a walk of the zoo in the **OsmAnd** app and export it as a `.osf` file.
2. Run the converter from the repository root:

   ```bash
   python tools/osmand_to_zoo_map.py path/to/export.osf
   ```

   It writes `mobile/assets/zoo_map.json`, a new SQL migration with the
   locations, and the GeoJSON files in `map-data/` (only if they don't
   exist yet).

3. To fine-tune places or paths, open the `map-data/*.geojson` files in
   QGIS. See [`map-data/README.md`](map-data/README.md).

---

## 8. Troubleshooting

| Problem | Fix |
|---|---|
| `java -version` doesn't show 21 | Install JDK 21 and set `JAVA_HOME` to it |
| Backend fails with `password authentication failed` | Check `DB_USERNAME` / `DB_PASSWORD` in `backend/.env` |
| Backend fails with `Connection refused` to `localhost:5432` | `.env` wasn't found, or local Postgres isn't running. Start the backend from inside `backend/` |
| Backend fails with `Schema-validation: missing table / wrong column type` | An entity doesn't match the database. Add a migration (see 4.3) |
| Neon connection hangs or SSL error | Make sure `DB_URL` ends with `?sslmode=require` |
| Flyway errors on Neon | Use the **direct** (non-pooled) connection string |
| App shows no pins | Backend not running, or wrong `API_BASE_URL` for your device (see step 5) |
| Real phone can't reach the backend | Phone and computer must be on the same Wi-Fi, and your firewall must allow port 8080 |
| `git push` is rejected | Run `git pull` first, fix any conflicts, then push again |
