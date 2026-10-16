// Local integration check: requires permission to create a temporary database.
// It never runs against or resets DB_NAME.
import assert from "node:assert/strict";
import fs from "node:fs";
import { randomBytes } from "node:crypto";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import mysql from "mysql2/promise";
import { databaseConfig } from "../src/config/database.js";

const database = `medishop_migration_check_${randomBytes(8).toString("hex")}`;
const connection = await mysql.createConnection({ ...databaseConfig, database: undefined });
let created = false;
try {
  await connection.query(`CREATE DATABASE \`${database}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`);
  created = true;
  const runner = fileURLToPath(new URL("../src/database/migrate.js", import.meta.url));
  const env = {
    ...process.env,
    NODE_ENV: "production",
    DOTENV_CONFIG_PATH: ".env.example",
    DB_HOST: databaseConfig.host,
    DB_PORT: String(databaseConfig.port),
    DB_USER: databaseConfig.user,
    DB_PASSWORD: databaseConfig.password,
    DB_NAME: database,
    JWT_SECRET: "", CLIENT_ID: "", CLIENT_SECRET: "", SMTP_HOST: "", SMTP_USER: "", SMTP_PASS: "", MAIL_FROM: "",
  };
  // Starting from outside Backend also verifies that paths do not depend on cwd.
  const cwd = fileURLToPath(new URL("../../", import.meta.url));
  for (const command of ["migrate", "migrate", "status"]) {
    const result = spawnSync(process.execPath, [runner, command], { env, cwd, encoding: "utf8" });
    assert.equal(result.status, 0, result.stderr || result.error?.message);
    if (command === "migrate") console.log(result.stdout.trim());
    else assert.doesNotMatch(result.stdout, /^Pending /m);
  }
  await connection.query(`USE \`${database}\``);
  const files = fs.readdirSync(new URL("../src/database/migrations/", import.meta.url)).filter((file) => file.endsWith(".sql") && !file.startsWith("."));
  const [[history]] = await connection.query("SELECT COUNT(*) AS total, COUNT(DISTINCT name) AS distinct_total FROM migrations");
  assert.equal(history.total, files.length);
  assert.equal(history.distinct_total, files.length);
  const [columns] = await connection.query("SHOW COLUMNS FROM products");
  for (const name of ["reserved_quantity", "avg_cost", "discount_type", "specifications", "video_url", "is_returnable"]) {
    assert.ok(columns.some((column) => column.Field === name), `Missing product field ${name}`);
  }
  const [indexes] = await connection.query("SHOW INDEX FROM carts");
  assert.ok(indexes.some((index) => index.Key_name === "uniq_carts_user" && index.Non_unique === 0));
  const [[cms]] = await connection.query("SELECT COUNT(*) AS total FROM cms_sections");
  assert.ok(cms.total > 0);
  console.log(`Verified ${files.length} migrations, unchanged rerun, production DB-only settings, CMS data and final product/cart schema.`);
} finally {
  // This name is generated above and is never sourced from user configuration.
  if (created && /^medishop_migration_check_[a-f0-9]{16}$/.test(database)) {
    await connection.query(`DROP DATABASE \`${database}\``);
  }
  await connection.end();
}
