import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import { executeStatement, splitSql } from "./migration-sql.js";

test("SQL splitting preserves JSON, escaped quotes and ENUM commas", () => {
  const sql = `-- ignored ;\nINSERT INTO cms_sections VALUES ('{"title":"It''s care; daily","url":"https://example.com/a;b"}');
    /* ignored ; */ ALTER TABLE products MODIFY kind ENUM('a,b', 'c'), ADD COLUMN price DECIMAL(10, 2);`;
  const statements = splitSql(sql);
  assert.equal(statements.length, 2);
  assert.match(statements[0], /It''s care; daily/);
  assert.equal(splitSql(statements[1].replace(/^ALTER TABLE products /, ""), ",").length, 2);
});

test("conditional ALTER skips existing fields while retaining MODIFY and foreign keys", async () => {
  const executed = [];
  const connection = { async query(sql, args) {
    if (args) return [args[1] === "old_column" ? [{ exists: 1 }] : []];
    executed.push(sql);
    return [[]];
  } };
  await executeStatement(connection, `ALTER TABLE payments
    MODIFY status ENUM('pending','paid') NOT NULL,
    ADD COLUMN IF NOT EXISTS old_column INT,
    ADD COLUMN IF NOT EXISTS new_column DECIMAL(12,2),
    ADD KEY IF NOT EXISTS idx_new (new_column),
    ADD CONSTRAINT fk_new FOREIGN KEY (new_column) REFERENCES other(id)`);
  assert.equal(executed.length, 1);
  assert.doesNotMatch(executed[0], /IF NOT EXISTS|old_column/);
  assert.match(executed[0], /MODIFY status/);
  assert.match(executed[0], /ADD COLUMN new_column DECIMAL\(12,2\)/);
  assert.match(executed[0], /ADD KEY idx_new/);
  assert.match(executed[0], /ADD CONSTRAINT fk_new/);
});

test("conditional index drop runs only when the index exists", async () => {
  for (const exists of [false, true]) {
    const executed = [];
    const connection = { async query(sql, args) {
      if (args) return [exists ? [{}] : []];
      executed.push(sql);
      return [[]];
    } };
    await executeStatement(connection, "ALTER TABLE `carts` DROP INDEX IF EXISTS `user_id`");
    assert.deepEqual(executed, exists ? ["ALTER TABLE `carts` DROP INDEX `user_id`"] : []);
  }
});

test("database failures are propagated instead of treating failed statements as applied", async () => {
  const failure = new Error("Invalid foreign key");
  await assert.rejects(executeStatement({ query: async () => { throw failure; } }, "ALTER TABLE products ADD COLUMN test INT"), (error) => error === failure);
});

test("every repository migration can be split without damaging SQL literals", () => {
  const directory = new URL("./migrations/", import.meta.url);
  for (const file of fs.readdirSync(directory).filter((name) => name.endsWith(".sql") && !name.startsWith("."))) {
    const statements = splitSql(fs.readFileSync(new URL(file, directory), "utf8"));
    assert.ok(statements.length > 0, file);
  }
});
