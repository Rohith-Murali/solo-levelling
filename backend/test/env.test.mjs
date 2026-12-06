import assert from "node:assert/strict";
import test from "node:test";
import { loadConfig } from "../dist/config/env.js";

test("loads validated settings and splits the CORS allowlist", () => {
  const config = loadConfig({
    MONGODB_URI: "mongodb://127.0.0.1:27017/solo_levelling",
    JWT_SECRET: "a".repeat(32),
    PORT: "3100",
    CORS_ORIGINS: "https://app.example, https://admin.example",
  });

  assert.equal(config.PORT, 3100);
  assert.deepEqual(config.corsOrigins, ["https://app.example", "https://admin.example"]);
});

test("allows an empty CORS allowlist in production for native clients", () => {
  const config = loadConfig({
    NODE_ENV: "production",
    MONGODB_URI: "mongodb://127.0.0.1:27017/solo_levelling",
    JWT_SECRET: "a".repeat(32),
  });

  assert.deepEqual(config.corsOrigins, []);
});

test("rejects invalid environment configuration without exposing values", () => {
  assert.throws(
    () => loadConfig({ PORT: "not-a-port" }),
    (error) => {
      assert.match(error.message, /Invalid environment configuration: .*PORT.*MONGODB_URI.*JWT_SECRET/);
      assert.doesNotMatch(error.message, /not-a-port/);
      return true;
    },
  );
});

test("requires HTTPS origins when production CORS origins are configured", () => {
  assert.throws(() => loadConfig({
    NODE_ENV: "production",
    MONGODB_URI: "mongodb://127.0.0.1:27017/solo_levelling",
    JWT_SECRET: "a".repeat(32),
    CORS_ORIGINS: "http://app.example",
  }), /CORS_ORIGINS.*HTTPS/);
});

test("rejects production CORS values that are not origins", () => {
  assert.throws(() => loadConfig({
    NODE_ENV: "production",
    MONGODB_URI: "mongodb://127.0.0.1:27017/solo_levelling",
    JWT_SECRET: "a".repeat(32),
    CORS_ORIGINS: "https://app.example/path",
  }), /CORS_ORIGINS.*without a path/);
});
