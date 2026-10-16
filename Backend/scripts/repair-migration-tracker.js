// Narrow recovery for a fresh database with an orphaned migrations table.
// Default is read-only; --apply must be explicitly authorized by the owner.
import mysql from "mysql2/promise";
import { databaseConfig } from "../src/config/database.js";

let connection;
try {
  connection = await mysql.createConnection({ ...databaseConfig, connectTimeout: 10000 });
  const [tables] = await connection.query("SELECT TABLE_NAME FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE()");
  if (tables.length !== 1 || tables[0].TABLE_NAME !== "migrations") {
    throw new Error("Recovery refused: the database must contain only the broken migrations table. Restore existing application databases from a backup instead.");
  }
  let broken = false;
  try { await connection.query("SELECT name FROM migrations LIMIT 1"); }
  catch (error) {
    if (error.errno !== 1932) throw error;
    broken = true;
  }
  if (!broken) throw new Error("Recovery refused: the migrations table is readable.");
  console.log(`Confirmed: ${databaseConfig.database} contains only an unreadable migrations table (MariaDB error 1932).`);
  if (process.argv.slice(2).includes("--apply")) {
    await connection.query("DROP TABLE migrations");
    await connection.query(`CREATE TABLE migrations (
      id INT AUTO_INCREMENT PRIMARY KEY,
      name VARCHAR(255) NOT NULL,
      executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    console.log("Recreated the broken tracker. Run npm run migrate to initialize the application tables.");
  } else {
    console.log("Read-only check complete. No tables changed. Explicit --apply is required to recreate this tracker.");
  }
} catch (error) {
  console.error(`Tracker recovery failed: ${error.sqlMessage || error.message}`);
  process.exitCode = 1;
} finally {
  if (connection) await connection.end();
}
