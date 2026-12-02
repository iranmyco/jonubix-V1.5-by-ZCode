import type { Config } from "tailwindcss";

/**
 * JONUBIX — Tailwind v4 (CSS-first config).
 * All design tokens live in src/app/globals.css (@theme inline).
 * This file only preserves content globs for legacy tooling.
 */
const config: Config = {
  content: [
    "./src/pages/**/*.{js,ts,jsx,tsx,mdx}",
    "./src/components/**/*.{js,ts,jsx,tsx,mdx}",
    "./src/app/**/*.{js,ts,jsx,tsx,mdx}",
  ],
};
export default config;
