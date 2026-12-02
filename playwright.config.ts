import { defineConfig, devices } from "@playwright/test";

/**
 * JONUBIX — Playwright E2E configuration.
 *
 * - Runs against a PRODUCTION BUILD on a DEDICATED test database
 *   (jonubix_e2e) — never development or production customer data.
 * - Deterministic fixtures come from prisma/seed.ts (same seed used by
 *   local demo installs; run against the e2e DB only).
 * - Screenshots are captured on failure for visual QA; functional
 *   assertions never rely on screenshots alone.
 */

const PORT = Number(process.env.E2E_PORT ?? 3100);
const baseURL = process.env.E2E_BASE_URL ?? `http://localhost:${PORT}`;
const dbUrl =
  process.env.E2E_DATABASE_URL ?? "postgresql://jonubix@127.0.0.1:5432/jonubix_e2e";

export default defineConfig({
  testDir: "./e2e",
  /* .e2e.ts keeps these OUT of `bun test` (unit runner) globs */
  testMatch: "**/*.e2e.ts",
  globalSetup: "./e2e/global-setup.ts",
  timeout: 60_000,
  expect: { timeout: 10_000 },
  fullyParallel: false, // shared fixture DB → sequential for determinism
  workers: 1,
  retries: process.env.CI ? 1 : 0,
  reporter: [
    ["list"],
    ["html", { outputFolder: "e2e-report", open: "never" }],
  ],
  use: {
    baseURL,
    trace: "retain-on-failure",
    screenshot: "only-on-failure",
    video: "retain-on-failure",
    locale: "fa-IR",
    timezoneId: "Asia/Tehran",
  },
  projects: [
    { name: "chromium", use: { ...devices["Desktop Chrome"] } },
  ],
  outputDir: "e2e-results",
  webServer: {
    command: `DATABASE_URL="${dbUrl}" APP_URL="${baseURL}" DEMO_MODE=true E2E_MODE=true WHOLESALE_ENABLED=true NOTIFICATIONS_MODE=log PORT=${PORT} bun .next/standalone/server.js`,
    url: `http://localhost:${PORT}/api/health`,
    reuseExistingServer: !process.env.CI,
    timeout: 120_000,
    stdout: "ignore",
    stderr: "pipe",
    env: {
      DATABASE_URL: dbUrl,
      APP_URL: baseURL,
      DEMO_MODE: "true",
      E2E_MODE: "true",
      WHOLESALE_ENABLED: "true",
      NOTIFICATIONS_MODE: "log",
      PORT: String(PORT),
    },
  },
});
