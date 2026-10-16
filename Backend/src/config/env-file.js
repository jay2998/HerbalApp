import dotenv from "dotenv";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

export const backendRoot = fileURLToPath(new URL("../../", import.meta.url));
const productionPath = path.join(backendRoot, ".env.production");
const defaultPath = process.env.NODE_ENV === "production" && fs.existsSync(productionPath)
  ? productionPath
  : path.join(backendRoot, ".env");

// Hosting-provided variables take precedence over files. Explicit paths are
// resolved from the backend directory, even when the command starts elsewhere.
dotenv.config({
  path: process.env.DOTENV_CONFIG_PATH
    ? path.resolve(backendRoot, process.env.DOTENV_CONFIG_PATH)
    : defaultPath,
});
