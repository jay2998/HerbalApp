import fs from "node:fs";
import { createHash } from "node:crypto";
import mysql from "mysql2/promise";
import { databaseConfig } from "../config/database.js";
import { executeStatement, splitSql } from "./migration-sql.js";

const migrationsDir = new URL("./migrations/", import.meta.url);
const command = process.argv[2] || "migrate";

async function runMigrations() {
  let connection;
  let locked = false;
  let currentFile;
  let statementNumber;
  const lockName = `medishop:migrate:${createHash("sha256").update(databaseConfig.database).digest("hex").slice(0, 40)}`;
  try {
    if (!["migrate", "status"].includes(command)) throw new Error("Usage: node src/database/migrate.js [migrate|status]");
    if (process.env.NODE_ENV === "production") {
      const missing = ["DB_HOST", "DB_USER", "DB_NAME"].filter((name) => !process.env[name]);
      if (missing.length) throw new Error(`Missing database settings: ${missing.join(", ")}`);
    }
    // cPanel creates the database and assigns its user beforehand. Connecting
    // directly avoids requiring server-wide CREATE DATABASE permission.
    connection = await mysql.createConnection({ ...databaseConfig, connectTimeout: 10000 });
    console.log(`Database: ${databaseConfig.database}`);
    if (command === "migrate") {
      const [[lock]] = await connection.query("SELECT GET_LOCK(?, 0) AS acquired", [lockName]);
      if (Number(lock.acquired) !== 1) throw new Error("Another migration process is running. Try again after it finishes.");
      locked = true;
      await connection.query(`CREATE TABLE IF NOT EXISTS migrations (
        id INT AUTO_INCREMENT PRIMARY KEY,
        name VARCHAR(255) NOT NULL,
        executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )`);
    }
    let executed = [];
    try {
      [executed] = await connection.query("SELECT name FROM migrations");
    } catch (error) {
      if (!(command === "status" && error.code === "ER_NO_SUCH_TABLE")) throw error;
    }
    const executedNames = new Set(executed.map((entry) => entry.name));
    const files = fs.readdirSync(migrationsDir).filter((file) => file.endsWith(".sql") && !file.startsWith(".")).sort();
    let applied = 0;
    for (const file of files) {
      if (command === "status") {
        console.log(`${executedNames.has(file) ? "Applied" : "Pending"}  ${file}`);
        continue;
      }
      if (executedNames.has(file)) continue;
      currentFile = file;
      statementNumber = undefined;
      console.log(`Executing migration: ${file}`);
      const statements = splitSql(fs.readFileSync(new URL(file, migrationsDir), "utf8"));
      for (let i = 0; i < statements.length; i++) {
        statementNumber = i + 1;
        await executeStatement(connection, statements[i]);
      }
      await connection.query("INSERT INTO migrations (name) VALUES (?)", [file]);
      applied++;
      currentFile = undefined;
    }
    if (command === "migrate") console.log(`All migrations applied successfully! ${applied} new, ${files.length - applied} already applied.`);
  } catch (error) {
    const location = currentFile ? ` in ${currentFile}${statementNumber ? ` (statement ${statementNumber})` : ""}` : "";
    // Avoid dumping mysql2's error.sql, which can contain seeded credentials.
    console.error(`Migration failed${location}: ${error.code || error.errno || "ERROR"}: ${error.sqlMessage || error.message}`);
    if (error.errno === 1932) console.error("The local table metadata is damaged. Restore the table from a backup or explicitly recreate the broken migration tracker for a fresh database; changing DB_NAME cannot repair it.");
    if (error.code === "ER_BAD_DB_ERROR") console.error("Create the database first and set DB_NAME to its exact name (including any cPanel account prefix).");
    if (error.code === "ER_ACCESS_DENIED_ERROR" || error.code === "ER_DBACCESS_DENIED_ERROR") console.error("Check DB_USER/DB_PASSWORD and assign that user privileges on this database in cPanel.");
    if (currentFile) console.error("This file was not marked applied. MySQL/MariaDB schema changes may already be committed; inspect the reported statement before retrying.");
    process.exitCode = 1;
  } finally {
    if (connection) {
      try { if (locked) await connection.query("SELECT RELEASE_LOCK(?)", [lockName]); }
      finally { await connection.end(); }
    }
  }
}

await runMigrations();
