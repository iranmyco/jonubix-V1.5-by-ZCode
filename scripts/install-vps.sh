#!/usr/bin/env bash
# JONUBIX — first production VPS installer (Linux + Docker Compose v2).
# Does not configure DNS or install Caddy; it prepares the application stack.
set -euo pipefail
cd "$(dirname "$0")/.."
COMPOSE=(docker compose -f docker-compose.production.yml)
say(){ printf "\n\033[1;35m▶ %s\033[0m\n" "$1"; }
ok(){ printf "\033[1;32m✔\033[0m %s\n" "$1"; }
die(){ printf "\n\033[1;31m✗ %s\033[0m\n" "$1" >&2; exit 1; }
set_env(){ node scripts/set-env.mjs "$1" "$2"; }
env_value(){ awk -F= -v key="$1" '$1 == key { value=$0; sub(/^[^=]*=/, "", value); gsub(/^"|"$/, "", value) } END { print value }' .env; }

command -v docker >/dev/null 2>&1 || die "Docker نصب نیست."
docker info >/dev/null 2>&1 || die "Docker daemon اجرا نیست."
docker compose version >/dev/null 2>&1 || die "Docker Compose v2 لازم است."
command -v node >/dev/null 2>&1 || die "Node.js برای نوشتن امن .env لازم است."
command -v openssl >/dev/null 2>&1 || die "openssl برای تولید secret لازم است."
command -v curl >/dev/null 2>&1 || die "curl برای Health Check لازم است."

if [ ! -f .env ]; then cp .env.production.example .env; chmod 600 .env; fi

say "۱/۸ تنظیم دامنه و secretها"
DOMAIN="$(env_value DOMAIN)"
if [ -z "$DOMAIN" ]; then read -r -p "دامنه اصلی (مثلاً shop.example.com): " DOMAIN; fi
[[ "$DOMAIN" =~ ^[A-Za-z0-9.-]+$ ]] || die "دامنه معتبر نیست."
POSTGRES_PASSWORD="$(env_value POSTGRES_PASSWORD)"
if [ -z "$POSTGRES_PASSWORD" ] || [[ "$POSTGRES_PASSWORD" == REPLACE_* ]]; then
  EXISTING_DB_VOLUME="$(docker volume ls -q --filter name=jonubix_pgdata | head -n 1)"
  [ -z "$EXISTING_DB_VOLUME" ] || die "حجم دیتابیس قبلی پیدا شد اما POSTGRES_PASSWORD در .env موجود نیست؛ رمز قبلی را بازیابی کنید. رمز جدید روی volume قبلی کار نمی‌کند."
  POSTGRES_PASSWORD="$(openssl rand -hex 32)"
fi
SESSION_SECRET="$(env_value SESSION_SECRET)"
if [ -z "$SESSION_SECRET" ] || [[ "$SESSION_SECRET" == REPLACE_* ]] || [ "${#SESSION_SECRET}" -lt 32 ]; then SESSION_SECRET="$(openssl rand -hex 32)"; fi
set_env DOMAIN "$DOMAIN"
set_env POSTGRES_USER "jonubix"
set_env POSTGRES_DB "jonubix"
set_env POSTGRES_PASSWORD "$POSTGRES_PASSWORD"
set_env DATABASE_URL "postgresql://jonubix:${POSTGRES_PASSWORD}@db:5432/jonubix"
set_env SESSION_SECRET "$SESSION_SECRET"
set_env APP_URL "https://${DOMAIN}"
set_env NEXT_PUBLIC_SITE_URL "https://${DOMAIN}"
set_env DEMO_MODE "false"
set_env NEXT_PUBLIC_DEMO_MODE "false"
set_env WHOLESALE_ENABLED "false"
if [ -z "$(env_value NOTIFICATIONS_MODE)" ]; then set_env NOTIFICATIONS_MODE "log"; fi
if [ -z "$(env_value STORAGE_PROVIDER)" ]; then set_env STORAGE_PROVIDER "local"; fi
chmod 600 .env

say "۲/۸ ساخت ایمیج‌ها"
"${COMPOSE[@]}" build

say "۳/۸ راه‌اندازی PostgreSQL و Redis"
"${COMPOSE[@]}" up -d db redis
for i in $(seq 1 60); do
  if "${COMPOSE[@]}" ps db | grep -q healthy; then break; fi
  sleep 2
done
"${COMPOSE[@]}" ps db | grep -q healthy || die "PostgreSQL سالم نشد؛ لاگ db را بررسی کنید."

say "۴/۸ Migration"
"${COMPOSE[@]}" up migrate

say "۵/۸ ایجاد یا بررسی مدیر اولیه"
ADMIN_PASSWORD_TO_SHOW=""
if ! "${COMPOSE[@]}" --profile bootstrap run --rm bootstrap bun run prisma/verify-admin.ts >/dev/null 2>&1; then
  ADMIN_EMAIL="$(env_value ADMIN_BOOTSTRAP_EMAIL)"
  if [ -z "$ADMIN_EMAIL" ]; then
    read -r -p "ایمیل مدیر اولیه: " ADMIN_EMAIL
    [[ "$ADMIN_EMAIL" =~ ^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$ ]] || die "ایمیل مدیر معتبر نیست."
    set_env ADMIN_BOOTSTRAP_EMAIL "$ADMIN_EMAIL"
  fi
  ADMIN_PASSWORD="$(env_value ADMIN_BOOTSTRAP_PASSWORD)"
  if [ "${#ADMIN_PASSWORD}" -lt 12 ]; then
    ADMIN_PASSWORD="$(openssl rand -hex 24)"
    set_env ADMIN_BOOTSTRAP_PASSWORD "$ADMIN_PASSWORD"
    ADMIN_PASSWORD_TO_SHOW="$ADMIN_PASSWORD"
  fi
  "${COMPOSE[@]}" --profile bootstrap run --rm bootstrap
  "${COMPOSE[@]}" --profile bootstrap run --rm bootstrap bun run prisma/verify-admin.ts
  set_env ADMIN_BOOTSTRAP_PASSWORD ""
else
  EXISTING_ADMIN_PASSWORD="$(env_value ADMIN_BOOTSTRAP_PASSWORD)"
  if [ -n "$EXISTING_ADMIN_PASSWORD" ]; then ADMIN_PASSWORD_TO_SHOW="$EXISTING_ADMIN_PASSWORD"; set_env ADMIN_BOOTSTRAP_PASSWORD ""; fi
  "${COMPOSE[@]}" --profile bootstrap run --rm bootstrap
fi
if [ -n "$ADMIN_PASSWORD_TO_SHOW" ]; then
  printf '\n\033[1;33mرمز اولیه مدیر (فقط همین بار نمایش داده می‌شود):\n%s\033[0m\n' "$ADMIN_PASSWORD_TO_SHOW"
  echo "رمز را در محل امن ذخیره و پس از ورود تغییر دهید."
fi

say "۶/۸ راه‌اندازی برنامه"
"${COMPOSE[@]}" up -d web worker

say "۷/۸ بررسی سلامت داخلی"
for i in $(seq 1 60); do
  if curl -fsS --max-time 4 http://127.0.0.1:3000/api/health >/dev/null 2>&1; then break; fi
  sleep 2
done
curl -fsS --max-time 4 http://127.0.0.1:3000/api/health >/dev/null 2>&1 || die "برنامه سالم نشد؛ لاگ web/worker را بررسی کنید."
ok "برنامه سالم است؛ فقط روی loopback در دسترس است."

say "۸/۸ مرحله دامنه و HTTPS"
echo "دامنه را به IP این VPS متصل کنید و پورت‌های 80 و 443 را باز کنید."
echo "نمونه Caddy: deploy/Caddyfile.production.example را با دامنه ${DOMAIN} تنظیم و روی میزبان اجرا کنید."
echo "پس از راه‌اندازی Caddy، سایت از https://${DOMAIN} در دسترس خواهد بود."
echo "برای بکاپ: bash scripts/backup-vps.sh"
