# JONUBIX — multi-stage production Dockerfile.
#
# Targets:
#   app     → minimal Next.js standalone runtime (web)
#   worker  → background worker + scheduler runtime (also runs migrations)
#
# Build:  docker build --target app -t jonubix-app .
#         docker build --target worker -t jonubix-worker .
#
# Principles:
#  - standalone output, no dev dependencies in runtime images
#  - non-root runtime user, fixed permissions
#  - no secrets baked into layers (everything via environment)
#  - HEALTHCHECK against /api/health

# ---------------------------------------------------------------- deps ----
FROM oven/bun:1.2-slim AS deps
WORKDIR /app
COPY package.json bun.lock ./
RUN bun install --frozen-lockfile --production=false

# ------------------------------------------------------------- builder ----
FROM oven/bun:1.2-slim AS builder
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
COPY --from=deps /app/node_modules ./node_modules
COPY . .
# prisma client generation needs no DB connection
RUN bun run db:generate
# DATABASE_URL is only validated at runtime; a placeholder keeps build hermetic
ENV DATABASE_URL="postgresql://placeholder:placeholder@localhost:5432/placeholder"
ENV SESSION_SECRET="build-time-placeholder-secret-with-at-least-32-characters"
RUN bun run build

# ----------------------------------------------------------------- app ----
FROM oven/bun:1.2-slim AS app
WORKDIR /app
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    PORT=3000 \
    HOSTNAME=0.0.0.0
RUN groupadd -r jonubix && useradd -r -g jonubix jonubix

# standalone server + static assets + public files
COPY --from=builder --chown=jonubix:jonubix /app/.next/standalone ./
COPY --from=builder --chown=jonubix:jonubix /app/.next/static ./.next/static
COPY --from=builder --chown=jonubix:jonubix /app/public ./public
RUN mkdir -p /app/public/uploads && chown -R jonubix:jonubix /app/public/uploads

# prisma engines + client for runtime DB access (small subset)
COPY --from=builder --chown=jonubix:jonubix /app/node_modules/.prisma ./node_modules/.prisma
COPY --from=builder --chown=jonubix:jonubix /app/node_modules/@prisma ./node_modules/@prisma

USER jonubix
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD bun -e "fetch('http://127.0.0.1:3000/api/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["bun", "server.js"]

# -------------------------------------------------------------- worker ----
FROM oven/bun:1.2-slim AS worker
WORKDIR /app
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1
RUN groupadd -r jonubix && useradd -r -g jonubix jonubix

# worker runs TypeScript directly with bun → needs source + full deps
COPY --from=deps /app/node_modules ./node_modules
COPY --chown=jonubix:jonubix package.json bun.lock tsconfig.json ./
COPY --chown=jonubix:jonubix prisma ./prisma
COPY --chown=jonubix:jonubix src ./src

RUN bun run db:generate

USER jonubix
# WORKER_ROLE=worker|scheduler|both (default both)
ENV WORKER_ROLE=both
CMD ["bun", "run", "src/worker/main.ts"]
