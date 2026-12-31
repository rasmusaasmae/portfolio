# -----------------------------
# Base image
# -----------------------------
FROM oven/bun:1.5.0 AS base

WORKDIR /app

ENV NEXT_TELEMETRY_DISABLED=1

# -----------------------------
# Dependencies stage
# -----------------------------
FROM base AS deps

COPY package.json bun.lock* ./

RUN bun install --no-save --frozen-lockfile --ignore-scripts

# -----------------------------
# Builder stage
# -----------------------------
FROM base AS builder

COPY --from=deps /app/node_modules ./node_modules
COPY . .

RUN bun run build

# -----------------------------
# Production runner stage
# -----------------------------
FROM oven/bun:1.5.0-slim AS runner

WORKDIR /app

RUN groupadd --system --gid 1001 nodejs && \
    useradd --system --uid 1001 --no-log-init -g nodejs nextjs

COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static
COPY --from=builder --chown=nextjs:nodejs /app/public ./public

ENV NODE_ENV=production \
    PORT=3000 \
    HOSTNAME="0.0.0.0"

USER nextjs

EXPOSE 3000

CMD ["bun", "./server.js"]

HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
  CMD ["bun", "-e", "const r = await fetch(`http://127.0.0.1:${process.env.PORT}/api/health`); process.exit(r.ok ? 0 : 1)"]
