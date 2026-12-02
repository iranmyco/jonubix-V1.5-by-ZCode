# راهنمای نصب جنوبیکس (JONUBIX Installation Guide)

> نسخه v1.5.0 — سه مسیر نصب: لوکال بدون Docker (Bun)، لوکال با Docker، و استقرار آنلاین روی VPS

## راه اول (سریع‌ترین، بدون Docker): نصب با Bun روی سیستم خودتان

این همان مسیری است که در توسعه فعال استفاده می‌شود؛ نیازی به Docker ندارد و از PostgreSQL تعبیه‌شده (باینری محلی، فقط 127.0.0.1) بهره می‌گیرد.

### پیش‌نیازها
- Bun ≥ 1.2 (`curl -fsSL https://bun.sh/install | bash`)
- Node.js (برای تولید secretها) و openssl
- حدود ۱ گیگابایت فضای آزاد

### نصب با یک فرمان

```bash
cd jonubix
bash scripts/install-bare.sh          # نصب تمیز بدون دادهٔ نمایشی
# یا با دادهٔ نمایشی (کاتالوگ نمونهٔ محدود که بعداً در پنل ویرایش می‌کنید):
bash scripts/install-bare.sh --demo
```

نصاب به‌ترتیب این کارها را انجام می‌دهد (هر مرحله قابل مشاهده است):
1. بررسی Bun/Node/openssl
2. `bun install`
3. اجرای PostgreSQL تعبیه‌شده (`scripts/pg-start.sh` — فقط روی 127.0.0.1)
4. `prisma migrate deploy` + `prisma generate`
5. ساخت/تکمیل `.env` با `SESSION_SECRET` تصادفی
6. پرسیدن ایمیل شما و ساختن **مدیر اول با رمز تصادفی** (فقط یک‌بار چاپ می‌شود — آن را ذخیره کنید)
7. (اختیاری) seed دادهٔ نمایشی + بیلد تولیدی

### اجرا پس از نصب

```bash
bun run start      # فروشگاه روی http://localhost:3000  (پنل: /admin)
bun run worker     # ترمینال دوم: کارهای پس‌زمینه (لغو خودکار سفارش، ایمیل، پاک‌سازی)
```

## راه دوم: نصب محلی با Docker

### پیش‌نیازها
- Docker و Docker Compose v2 ([نصب](https://docs.docker.com/get-docker/)) — ویندوز، مک و لینوکس
- حدود ۲ گیگابایت فضای آزاد

### مراحل (ویندوز)

```powershell
# ۱. فایل ZIP را استخراج کنید و وارد پوشه شوید
cd jonubix-v1.4.0-release

# ۲. نصب‌کننده را اجرا کنید
powershell -ExecutionPolicy Bypass -File scripts\install-local.ps1
```

### مراحل (macOS / Linux)

```bash
cd jonubix-v1.4.0-release
bash scripts/install-local.sh
```

نصب‌کننده به‌طور خودکار:
1. Docker را بررسی می‌کند
2. فایل `.env` می‌سازد و رمز امن محلی تولید می‌کند (فایل موجود را بازنویسی نمی‌کند)
3. ایمیج‌ها را می‌سازد
4. پایگاه داده و Redis را بالا می‌آورد
5. مایگریشن‌ها را اعمال می‌کند
6. وب و ورکر پس‌زمینه را اجرا می‌کند
7. سلامت را بررسی و آدرس را چاپ می‌کند

**نتیجه:** `http://localhost:3000` (فروشگاه) و `http://localhost:3000/admin` (پنل مدیریت)

### داده‌ی نمونه (اختیاری)

```bash
JONUBIX_DEMO_SEED=1 bash scripts/install-local.sh      # macOS/Linux
$env:JONUBIX_DEMO_SEED="1"; powershell ... install-local.ps1   # Windows
```

### مدیریت روزمره

| کار | macOS/Linux | Windows |
|-----|-------------|---------|
| اجرا | `bash scripts/start.sh` | `scripts\start.ps1` |
| توقف | `bash scripts/stop.sh` | `scripts\stop.ps1` |
| سلامت | `bash scripts/health.sh` | `scripts\health.ps1` |
| پشتیبان | `bash scripts/backup.sh` | `scripts\backup.ps1` |
| بازگردانی | `bash scripts/restore.sh فایل` | `scripts\restore.ps1 -File فایل` |
| به‌روزرسانی | `bash scripts/update.sh` | `scripts\update.ps1` |
| عیبیابی پیکربندی | `bun run doctor` | `bun run doctor` |

> توقف (`stop`) هرگز داده‌ها را حذف نمی‌کند. بازنشانی کامل تخریبی فقط با
> `scripts/reset-local.sh` و با تأیید صریح انجام می‌شود.

## راه دوم: اجرای توسعه‌ی محلی (بدون Docker)

```bash
bun install                 # https://bun.sh
cp .env.example .env        # SESSION_SECRET را با openssl rand -hex 32 پر کنید
bash scripts/pg-start.sh    # پایگاه داده‌ی embedded (یا PostgreSQL خودتان)
bunx prisma migrate deploy
bun run db:seed             # مدیر اول: ADMIN_BOOTSTRAP_* در .env
bun run dev                 # http://localhost:3000
bun run worker              # در ترمینال دوم (اختیاری برای توسعه)
```

جزئیات بیشتر: `docs/LOCAL_DEVELOPMENT_GUIDE_FA.md`

## راه سوم: استقرار آنلاین (VPS)

سریع‌ترین مسیر — روی سرور با Docker و دامنه:

```bash
cd jonubix
cp .env.production.example .env
bash scripts/install-vps.sh     # دامنه و secretها را می‌پرسد/تولید می‌کند و کل استک را بالا می‌آورد
```

سپس دامنه را به IP سرور متصل کنید و Caddy را با `deploy/Caddyfile.production.example` برای HTTPS خودکار تنظیم کنید.
راهنمای کامل (شامل بکاپ خودکار، چرخش لاگ، به‌روزرسانی):
`docs/PRODUCTION_DEPLOYMENT_FA.md`

## میزبانی‌های مدیریت‌شده

جدول سازگاری: `docs/HOSTING_COMPATIBILITY_FA.md`

## سوالات پرتکرار نصب

- **پورت ۳۰۰۰ اشغال است؟** در `.env` مقدار `LOCAL_WEB_PORT` را تغییر دهید (مثلاً `LOCAL_WEB_PORT=3001`) و `scripts/start.sh` را اجرا کنید.
- **فراموشی رمز مدیر یا مشتری؟** از صفحهٔ ورود لینک «فراموشی رمز عبور؟» (`/auth/forgot-password`) استفاده کنید. بدون SMTP، لینک بازیابی در لاگ سرور چاپ می‌شود (`bun run start` → `server.log` یا `docker compose -f docker-compose.local.yml logs web`). لینک ۱۵ دقیقه اعتبار دارد و یک‌بارمصرف است.
- **پرداخت واقعی فعال است؟** خیر. حالت پیش‌فرض آفلاین (پرداخت در محل + کارت‌به‌کارت) است. فعال‌سازی درگاه نیازمند پیکربندی صریح است (`.env` → `PAYMENT_PROVIDER`).
- **عوض کردن رمز بعد از ورود؟** از `/account` (بخش امنیت) — همهٔ نشست‌های دستگاه‌های دیگر بسته می‌شوند.
