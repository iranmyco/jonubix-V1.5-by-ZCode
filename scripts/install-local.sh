#!/usr/bin/env bash
# JONUBIX — safe first-run installer (Linux / macOS).
# Preserves existing .env and persistent Docker volumes.
set -euo pipefail
cd "$(dirname "$0")/.."
COMPOSE=(docker compose -f docker-compose.local.yml)

say()  { printf '\n\033[1;35m▶ %s\033[0m\n' "$1"; }
ok()   { printf '\033[1;32m✔\033[0m %s\n' "$1"; }
warn() { printf '\033[1;33m⚠ %s\033[0m\n' "$1"; }
die()  { printf '\n\033[1;31m✗ %s\033[0m\n' "$1" >&2; exit 1; }
set_env() { node scripts/set-env.mjs "$1" "$2"; }
env_value() {
  awk -F= -v key="$1" '$1 == key { value=$0; sub(/^[^=]*=/, "", value); gsub(/^"|"$/, "", value) } END { print value }' .env
}

say "۱/۹ بررسی Docker"
command -v docker >/dev/null 2>&1 || die "Docker نصب نیست — https://docs.docker.com/get-docker/"
docker info >/dev/null 2>&1 || die "Docker اجرا نیست؛ ابتدا Docker Desktop/daemon را اجرا کنید."
docker compose version >/dev/null 2>&1 || die "Docker Compose v2 لازم است."
command -v node >/dev/null 2>&1 || die "برای تولید تنظیمات امن، Node.js لازم است."
ok "Docker و Compose آماده‌اند."

say "۲/۹ آماده‌سازی .env"
if [ ! -f .env ]; then
  cp .env.example .env
  chmod 600 .env 2>/dev/null || true
fi

# Preserve an existing database password. If upgrading a legacy local volume
# created with the old documented fallback, preserve it instead of breaking DB access.
LOCAL_DB_PASSWORD="$(env_value LOCAL_DB_PASSWORD)"
if [ -z "$LOCAL_DB_PASSWORD" ]; then
  if docker volume inspect jonubix-local_jonubix_local_pgdata >/dev/null 2>&1; then
    LOCAL_DB_PASSWORD="jonubix_local"
    warn "دیتابیس محلی قدیمی پیدا شد؛ رمز قبلی آن حفظ شد. پس از بکاپ، برای چرخش رمز برنامه‌ریزی کنید."
  else
    LOCAL_DB_PASSWORD="$(node -e 'process.stdout.write(require("node:crypto").randomBytes(32).toString("hex"))')"
  fi
  set_env LOCAL_DB_PASSWORD "$LOCAL_DB_PASSWORD"
fi

SESSION_SECRET="$(env_value SESSION_SECRET)"
if [ "${#SESSION_SECRET}" -lt 32 ]; then
  SESSION_SECRET="$(node -e 'process.stdout.write(require("node:crypto").randomBytes(32).toString("hex"))')"
  set_env SESSION_SECRET "$SESSION_SECRET"
fi
set_env DEMO_MODE "false"
set_env NEXT_PUBLIC_DEMO_MODE "false"
set_env WHOLESALE_ENABLED "false"
set_env NOTIFICATIONS_MODE "log"
PORT="${LOCAL_WEB_PORT:-$(env_value LOCAL_WEB_PORT)}"
PORT="${PORT:-3000}"
if [ -z "$(env_value APP_URL)" ]; then set_env APP_URL "http://localhost:${PORT}"; fi
if [ -z "$(env_value NEXT_PUBLIC_SITE_URL)" ]; then set_env NEXT_PUBLIC_SITE_URL "http://localhost:${PORT}"; fi
chmod 600 .env 2>/dev/null || true
ok ".env آماده شد؛ secretها در خروجی چاپ نمی‌شوند."

say "۳/۹ ساخت ایمیج‌ها"
"${COMPOSE[@]}" build

say "۴/۹ راه‌اندازی دیتابیس و Redis"
"${COMPOSE[@]}" up -d db redis
for i in $(seq 1 60); do
  if "${COMPOSE[@]}" ps db | grep -q "healthy"; then break; fi
  sleep 2
done
"${COMPOSE[@]}" ps db | grep -q healthy || die "پایگاه داده بالا نیامد — لاگ: ${COMPOSE[*]} logs db"
ok "دیتابیس سالم است."

say "۵/۹ اعمال مایگریشن‌ها"
"${COMPOSE[@]}" up migrate

say "۶/۹ بررسی مدیر اولیه"
ADMIN_PASSWORD_TO_SHOW=""
if ! "${COMPOSE[@]}" run --rm bootstrap bun run prisma/verify-admin.ts >/dev/null 2>&1; then
  ADMIN_EMAIL="$(env_value ADMIN_BOOTSTRAP_EMAIL)"
  if [ -z "$ADMIN_EMAIL" ]; then
    read -r -p "ایمیل مدیر اولیه را وارد کنید: " ADMIN_EMAIL
    [[ "$ADMIN_EMAIL" =~ ^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$ ]] || die "ایمیل مدیر معتبر نیست."
    set_env ADMIN_BOOTSTRAP_EMAIL "$ADMIN_EMAIL"
  fi
  ADMIN_PASSWORD="$(env_value ADMIN_BOOTSTRAP_PASSWORD)"
  if [ "${#ADMIN_PASSWORD}" -lt 12 ]; then
    ADMIN_PASSWORD="$(node -e 'process.stdout.write(require("node:crypto").randomBytes(24).toString("base64url"))')"
    set_env ADMIN_BOOTSTRAP_PASSWORD "$ADMIN_PASSWORD"
    ADMIN_PASSWORD_TO_SHOW="$ADMIN_PASSWORD"
  fi
  "${COMPOSE[@]}" run --rm bootstrap
  "${COMPOSE[@]}" run --rm bootstrap bun run prisma/verify-admin.ts || die "مدیر اولیه ساخته نشد؛ لاگ سرویس bootstrap را بررسی کنید."
  # Do not leave the plaintext bootstrap password in .env after successful creation.
  set_env ADMIN_BOOTSTRAP_PASSWORD ""
else
  ok "مدیر فعال از قبل وجود دارد؛ حساب جدید ساخته نمی‌شود."
  EXISTING_ADMIN_PASSWORD="$(env_value ADMIN_BOOTSTRAP_PASSWORD)"
  if [ -n "$EXISTING_ADMIN_PASSWORD" ]; then
    ADMIN_PASSWORD_TO_SHOW="$EXISTING_ADMIN_PASSWORD"
    set_env ADMIN_BOOTSTRAP_PASSWORD ""
  fi
  "${COMPOSE[@]}" run --rm bootstrap
fi
if [ -n "$ADMIN_PASSWORD_TO_SHOW" ]; then
  printf '\n\033[1;33mرمز اولیه مدیر (فقط همین بار نمایش داده می‌شود):\n%s\033[0m\n' "$ADMIN_PASSWORD_TO_SHOW"
  echo "این رمز را در محل امن ذخیره و پس از ورود تغییر دهید."
fi

say "۷/۹ داده نمونه"
if [ "${JONUBIX_DEMO_SEED:-0}" = "1" ]; then
  warn "حالت DEMO فقط برای دیتابیس آزمایشی است؛ از آن برای فروش واقعی استفاده نکنید."
  "${COMPOSE[@]}" --profile demo run --rm seed-demo
else
  ok "داده نمایشی ایجاد نشد."
fi

say "۸/۹ راه‌اندازی وب و Worker"
"${COMPOSE[@]}" up -d web worker

say "۹/۹ بررسی سلامت"
for i in $(seq 1 60); do
  if curl -fsS --max-time 4 "http://localhost:${PORT}/api/health" >/dev/null 2>&1; then
    ok "برنامه سالم است."
    printf '\n\033[1;36mفروشگاه: http://localhost:%s\nپنل مدیریت: http://localhost:%s/admin\033[0m\n' "$PORT" "$PORT"
    echo "مدیریت: bash scripts/start.sh · bash scripts/health.sh · bash scripts/backup.sh · bash scripts/stop.sh"
    exit 0
  fi
  sleep 2
done
die "برنامه در مهلت مقرر سالم نشد — لاگ: ${COMPOSE[*]} logs web worker"
