import "./env-file.js";

// Database commands do not need the server's SMTP, OAuth or JWT settings.
export const databaseConfig = {
  host: process.env.DB_HOST || "127.0.0.1",
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || "root",
  password: process.env.DB_PASSWORD || "",
  database: process.env.DB_NAME || "zeescent_medishop",
};
