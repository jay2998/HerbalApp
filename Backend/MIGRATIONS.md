# Medishop database migrations

The backend defaults to `zeescent_medishop`. Set `DB_HOST`, `DB_PORT`, `DB_USER`,
`DB_PASSWORD` and `DB_NAME` in `Backend/.env` for local development. Existing
environment variables take precedence over values in the file.

From the backend directory:

```sh
npm run migrate:status
npm run migrate
```

The database must already exist. The runner connects directly to it, applies
SQL files in filename order, and records completed filenames in `migrations`.
Existing filenames are unchanged, including files sharing a numeric prefix.
Repeated successful runs skip completed migrations. Only one runner can apply
migrations to the same database at a time.

## cPanel

Create the database in cPanel, create its database user, and assign that user
all privileges on this database. Set `DB_NAME` and `DB_USER` to the exact names
shown by cPanel, including account prefixes when present.

Set database environment variables in the hosting panel, or in
`Backend/.env.production`. Then, from the backend directory:

```sh
NODE_ENV=production npm run migrate:status
NODE_ENV=production npm run migrate
```

Migrations need database settings only. Starting the application still uses its
existing production validation for authentication, email, OAuth and URLs.
Environment files and migration files resolve from the backend location,
independent of the terminal's current directory. To select another environment
file, set `DOTENV_CONFIG_PATH` to an absolute path or a path relative to Backend.

The runner translates conditional column/index ALTER clauses using database
metadata before execution. This accommodates the syntax differences in
[MySQL ALTER TABLE](https://dev.mysql.com/doc/refman/8.0/en/alter-table.html) and
[MariaDB ALTER TABLE](https://mariadb.com/docs/server/reference/sql-statements/data-definition/alter/alter-table).

## Verification and recovery

```sh
npm test
node scripts/verify-migrations.js
```

The integration check requires local CREATE/DROP DATABASE permissions. It
creates a randomly named test database, applies all 38 migrations, reruns them,
checks the final schema and CMS seed data, then removes only that test database.
It does not reset or migrate the configured application database. The suite
has passed on local MariaDB 10.4.32; a hosted MySQL server has not been tested.

Schema statements can commit before a later statement fails. A failed file is
not recorded as applied. Inspect the reported filename and statement before
retrying; do not delete migration history on a populated database. The legacy
`drop_cms.js`, `add_sort.js` and `seed_cms.js` scripts are not migration steps.

MariaDB error 1932 (`Table ... doesn't exist in engine`) means the table metadata
is damaged. Renaming the database in `.env` does not repair it. Restore a
populated database from a valid backup. For a fresh database containing only
an unreadable `migrations` tracker, this read-only check verifies that condition:

```sh
node scripts/repair-migration-tracker.js
```

Only after the database owner approves recreating that broken table:

```sh
node scripts/repair-migration-tracker.js --apply
npm run migrate
```

The repair refuses to run if any application tables exist or the tracker is
readable. Migration `006_seed_admin_user.sql` retains its existing administrator
seed; change that account's credentials before putting a fresh database online.
