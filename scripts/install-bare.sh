#!/usr/bin/env bash
# JONUBIX — نصاب اجرای لوکال بدون Docker (Bun + PostgreSQL تعبیه‌شده).
# همان مسیری که روی سیستم توسعه صدها بار اجرا و تأیید شده است.
# استفاده:  bash scripts/install-bare.sh [--demo]
#   --demo  دادهٔ نمایشی (نمونه‌محصول و …) هم ساخته می‌شود.
set -euo pipefail
cd "$(dirname "$0")/.."

DEMO=0
[ "${1:-}" = "--demo" ] && DEMO=1

say()  { printf '\n\033[36m▶ %s\033[0m\n' "$1"; }
ok()   { printf '\033[32m✔\033[0m %s\n' "$1"; }
warn() { printf '\033[33m⚠ %s\033[0m\n' "$1"; }
die()  { printf '\n\033[31m✗ %s\033[0m\n' "$1" >&2; exit 1; }
set_env() { node scripts/set-env.mjs "$1" "$2"; }
env_value() {
  awk -F= -v key="$1" '$1 == key { value=$0; sub(/^[^=]*=/, "", value); gsub(/^"|"$/, "", value) } END { print value }' .env 2>/dev/null || true
}

say "۱/۷ بررسی پیش‌نیازها"
command -v bun >/dev/null 2>&1 || die "Bun نصب نیست — https://bun.sh (curl -fsSL https://bun.sh/install | bash)"
command -v node >/dev/null 2>&1 || die "Node.js لازم است (برای تولید secret)."
command -v openssl >/dev/null 2>&1 || die "openssl لازم است."
ok "Bun $(bun --version) آماده است."

say "۲/۷ نصب وابستگی‌ها"
bun install
ok "وابستگی‌ها نصب شدند."

say "۳/۷ پایگاه‌دادهٔ لوکال"
if [ -n "${DATABASE_URL:-}" ] && [ "${JONUBIX_EXTERNAL_DB:-0}" = "1" ]; then
  ok "از DATABASE_URL بیرونی استفاده می‌شود."
else
  bash scripts/pg-start.sh
  export DATABASE_URL="postgresql://jonubix@127.0.0.1:5432/jonubix"
  ok "PostgreSQL تعبیه‌شده روی 127.0.0.1:5432 اجرا شد."
fi

say "۴/۷ ساخت جداول (migrationها)"
bunx prisma migrate deploy
bunx prisma generate
ok "اسکیما اعمال شد."

say "۵/۷ آماده‌سازی .env"
if [ ! -f .env ]; then cp .env.example .env; fi
if [ -z "$(env_value SESSION_SECRET)" ]; then
  set_env SESSION_SECRET "$(openssl rand -hex 32)"
fi
if [ -z "$(env_value DATABASE_URL)" ]; then
  set_env DATABASE_URL "$DATABASE_URL"
fi
PORT=3000
if [ -z "$(env_value APP_URL)" ]; then set_env APP_URL "http://localhost:${PORT}"; fi
if [ -z "$(env_value NEXT_PUBLIC_SITE_URL)" ]; then set_env NEXT_PUBLIC_SITE_URL "http://localhost:${PORT}"; fi
set_env DEMO_MODE "false"
set_env NEXT_PUBLIC_DEMO_MODE "false"
set_env NOTIFICATIONS_MODE "log"
chmod 600 .env 2>/dev/null || true
ok ".env آماده شد (secretها چاپ نمی‌شوند)."

say "۶/۷ مدیر اولیه"
ADMIN_EMAIL="$(env_value ADMIN_BOOTSTRAP_EMAIL)"
if [ -z "$ADMIN_EMAIL" ]; then
  read -r -p "ایمیل مدیر (فروشندهٔ اصلی) را وارد کنید: " ADMIN_EMAIL
  [[ "$ADMIN_EMAIL" =~ ^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$ ]] || die "ایمیل معتبر نیست."
  set_env ADMIN_BOOTSTRAP_EMAIL "$ADMIN_EMAIL"
fi
ADMIN_PASSWORD="$(env_value ADMIN_BOOTSTRAP_PASSWORD)"
ADMIN_PASSWORD_TO_SHOW=""
if ! bun run prisma/verify-admin.ts >/dev/null 2>&1; then
  if [ "${#ADMIN_PASSWORD}" -lt 12 ]; then
    ADMIN_PASSWORD="$(openssl rand -base64 18 | tr -d '/+=' | head -c 20)"
    ADMIN_PASSWORD="${ADMIN_PASSWORD}a1"  # تضمین حرف+رقم
    ADMIN_PASSWORD_TO_SHOW="$ADMIN_PASSWORD"
  fi
  REQUIRE_ADMIN_BOOTSTRAP=true ADMIN_BOOTSTRAP_PASSWORD="$ADMIN_PASSWORD" \
    ADMIN_BOOTSTRAP_EMAIL="$ADMIN_EMAIL" bun run prisma/seed.ts
  bun run prisma/verify-admin.ts || die "ساخت مدیر ناموفق بود."
  # رمز متنی نباید در .env بماند
  set_env ADMIN_BOOTSTRAP_PASSWORD ""
else
  ok "مدیر فعال از قبل وجود دارد."
  set_env ADMIN_BOOTSTRAP_PASSWORD ""
fi
if [ -n "$ADMIN_PASSWORD_TO_SHOW" ]; then
  printf '\n\033[32mرمز اولیهٔ مدیر (فقط همین بار نمایش داده می‌شود):\n  %s\033[0m\n' "$ADMIN_PASSWORD_TO_SHOW"
  warn "این رمز را در محل امن ذخیره کنید و پس از ورود از پنل حساب تغییرش دهید."
fi

say "۷/۷ دادهٔ نمایشی و بیلد"
if [ "$DEMO" = "1" ]; then
  warn "حالت DEMO دادهٔ نمونهٔ محدود می‌سازد (محصولات نمونه را بعداً در پنل ویرایش/حذف کنید)."
  DEMO_MODE=true bun run db:seed
else
  ok "بدون دادهٔ نمایشی — محصولات را خودتان در /admin می‌سازید."
fi
DATABASE_URL="$(env_value DATABASE_URL)" bun run build
ok "بیلد تولیدی آماده است."
printf '\n\033[36mاجرا:\033[0m\n'
echo "  bun run start      → فروشگاه روی http://localhost:3000"
echo "  bun run worker     → کارگر پس‌زمینه (ترمینال دوم؛ انقضای رزرو، ایمیل، پاک‌سازی)"
echo "  ورود مدیر: /admin  ·  بازیابی رمز: /auth/forgot-password"
