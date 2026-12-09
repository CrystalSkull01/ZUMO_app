# Working with the database

How to create and change tables in the Zumo database. Read this before you
add or change anything in `backend/src/main/resources/db/migration/`.

## How it works

- The database is PostgreSQL on Neon. The whole team shares one database.
- **Flyway** builds the tables. Every change to the database is a SQL file
  (a *migration*) in `backend/src/main/resources/db/migration/`.
- When the backend starts, Flyway runs every migration file that hasn't run
  yet, in version order, and records it in the `flyway_schema_history`
  table. A file that has run is never run again.
- **Hibernate** only checks the tables (`ddl-auto=validate`). It never
  creates or changes them.

---

## 1. Create a table

You only need a SQL file. Java files are only needed when the backend has
to read or save the table's rows (see step 2).

### 1.1 Name the file

```
V<yyyyMMdd>_<n>__short_description.sql
```

| Part | Meaning |
|---|---|
| `V` | Capital V |
| `20261210` | Today's date |
| `_1` | Counter for that day: `_1`, `_2`, `_3`… |
| `__` | **Two** underscores |
| `create_animals` | Short description: letters, numbers and `_` only |
| `.sql` | File type |

Example: `V20261210_1__create_animals.sql`

Before you pick a number, run `git pull` and look at the folder so you don't
reuse a version someone else already took. If two people work on the same
day, agree on who uses which number.

### 1.2 Write the SQL

```sql
CREATE TABLE animals (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    species     VARCHAR(100) NOT NULL,
    description TEXT,
    created_at  TIMESTAMP    NOT NULL DEFAULT NOW()
);
```

Conventions:

- Table names in plural `snake_case`: `animals`, `animal_categories`.
- Column names in `snake_case`: `created_at`, `image_url`.
- Every table has `id SERIAL PRIMARY KEY`.
- One table per file keeps changes easy to review.

A table that points to another table uses a foreign key:

```sql
CREATE TABLE species (
    id   SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE animals (
    id         SERIAL PRIMARY KEY,
    name       VARCHAR(100) NOT NULL,
    species_id INTEGER      NOT NULL REFERENCES species (id)
);
```

The table being pointed to (`species`) must be created first: in the same
file above it, or in a file with a lower version.

### 1.3 Run it

```bash
cd backend
.\mvnw.cmd spring-boot:run      # Windows
./mvnw spring-boot:run          # macOS / Linux / Git Bash
```

The log should show:

```
Migrating schema "public" to version "20261210.1 - create animals"
Successfully applied 1 migration
Started BackendApplication
```

The database is shared, so **tell the team before you run a new
migration**. Running it changes the database for everyone.

### 1.4 Check it (optional)

In the Neon console, open **Tables**. You should see the new table, and one
new row in `flyway_schema_history`.

---

## 2. Use the table from Java (when you need it)

Only needed when the backend has to read or save the table's rows. Put the
files in one package per feature, e.g. `lk.zumo.backend.animal`.

### 2.1 Entity: `Animal.java`

It must match the table **exactly**, or the backend won't start.

```java
package lk.zumo.backend.animal;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "animals")
public class Animal {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @Column(nullable = false, length = 100)
    private String name;

    @Column(nullable = false, length = 100)
    private String species;

    @Column(columnDefinition = "TEXT")
    private String description;

    @Column(name = "created_at", nullable = false, insertable = false, updatable = false)
    private LocalDateTime createdAt;   // filled in by the database

    public Integer getId() { return id; }
    public String getName() { return name; }
    public String getSpecies() { return species; }
    public String getDescription() { return description; }
    public LocalDateTime getCreatedAt() { return createdAt; }
}
```

How SQL types map to Java:

| SQL | Java |
|---|---|
| `SERIAL` | `Integer` + `@GeneratedValue(strategy = GenerationType.IDENTITY)` |
| `INTEGER` | `Integer` |
| `VARCHAR(n)` | `String` |
| `TEXT` | `String` + `@Column(columnDefinition = "TEXT")` |
| `BOOLEAN` | `Boolean` |
| `DOUBLE PRECISION` | `Double` |
| `TIMESTAMP` | `LocalDateTime` |
| `DATE` | `LocalDate` |
| `snake_case` column | camelCase field + `@Column(name = "snake_case")` |

### 2.2 Repository: `AnimalRepository.java`

```java
package lk.zumo.backend.animal;

import org.springframework.data.jpa.repository.JpaRepository;

public interface AnimalRepository extends JpaRepository<Animal, Integer> {
}
```

This gives you `findAll()`, `findById()`, `save()` and `deleteById()`
without writing SQL.

### 2.3 Endpoint: `AnimalController.java`

So the mobile app can get the data:

```java
package lk.zumo.backend.animal;

import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/animals")
public class AnimalController {

    private final AnimalRepository repository;

    public AnimalController(AnimalRepository repository) {
        this.repository = repository;
    }

    @GetMapping
    public List<Animal> getAll() {
        return repository.findAll();
    }
}
```

Start the backend and open <http://localhost:8080/api/animals>. An empty
table returns `[]`.

---

## 3. Change a table

**Never edit a migration file once it has run.** Flyway saves a checksum of
every file it runs. If a file changes, the backend refuses to start for
everyone:

```
Migration checksum mismatch for migration version 20261210.1
```

Instead, add a **new** file with the change, e.g.
`V20261211_1__animals_add_image_url.sql`:

| Change | SQL |
|---|---|
| Add a column | `ALTER TABLE animals ADD COLUMN image_url VARCHAR(255);` |
| Rename a column | `ALTER TABLE animals RENAME COLUMN species TO species_name;` |
| Change a type | `ALTER TABLE animals ALTER COLUMN name TYPE VARCHAR(200);` |
| Make a column required | `ALTER TABLE animals ALTER COLUMN species SET NOT NULL;` |
| Remove a column | `ALTER TABLE animals DROP COLUMN image_url;` |
| Rename a table | `ALTER TABLE animals RENAME TO zoo_animals;` |
| Remove a table | `DROP TABLE animals;` |

If the table has an entity, update the Java class in the same commit so it
matches again.

**Exception:** a file that has never run anywhere (you haven't started the
backend with it, and nobody else has) can still be edited.

---

## 4. Add starting data

Starting data is also a migration, e.g. `V20261211_2__seed_species.sql`:

```sql
INSERT INTO species (name) VALUES
('Asian elephant'),
('Bengal tiger'),
('Brown bear');
```

It runs once, like any other migration. To change the data later, add
another file with `UPDATE` or `DELETE` statements.

---

## 5. Team rules

1. Work on a feature branch and merge into `develop` with a pull request.
2. `git pull` before adding a migration, and pick the next free version.
3. Tell the team before running a new migration on the shared database.
4. Never edit, rename or delete a migration file once it's merged.
5. Never drop tables or delete data in Neon without asking the team.
6. Commit the migration and its Java classes together.

**Recommended:** give each developer their own **Neon branch** (Neon console →
**Branches** → **Create branch**) and put its connection details in your own
`backend/.env`. You can then try migrations without affecting anyone else.

### Automatic check on pull requests

`.github/workflows/migration-check.yml` runs on every pull request and fails
it when:

- an existing migration file is edited, renamed or deleted
- a new file doesn't follow the naming rule
- two files use the same version

To run the same check on your computer before pushing:

```bash
BASE=origin/develop HEAD=HEAD bash .github/scripts/check-migrations.sh
```

---

## 6. Troubleshooting

| Error when the backend starts | Cause | Fix |
|---|---|---|
| `Migration checksum mismatch` | A migration file that has run was edited | Undo the edit (`git checkout -- <file>`, or `git revert` if it was pushed) and put the change in a new file |
| `Schema-validation: missing table [...]` | An entity has no table | Add a migration that creates the table, or check the `@Table(name = ...)` spelling |
| `Schema-validation: missing column [...]` | An entity field has no column | Add a migration with `ALTER TABLE ... ADD COLUMN`, or fix the `@Column(name = ...)` |
| `Schema-validation: wrong column type` | Java type and SQL type don't match | See the type table in 2.1 |
| `Migration ... failed` / `ERROR: syntax error` | The SQL has a mistake | Fix the file and start again. PostgreSQL undoes the whole failed file, so nothing was half-applied and the file still counts as not run |
| `Found more than one migration with version ...` | Two files share a version | Rename the newer, not-yet-run file to the next free number |
| `No migrations found` (warning) | The folder has no SQL files yet | Nothing to fix |
