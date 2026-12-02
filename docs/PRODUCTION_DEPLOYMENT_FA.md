# راهنمای استقرار تولید جنوبیکس (Production Deployment)

> نسخه v1.5.0 — سناریوی پیشنهادی: VPS لینوکسی با Docker Compose + Caddy

## ۱. آماده‌سازی سرور

- Ubuntu 22.04+ یا مشابه، ۲ هسته / ۴GB RAM به بالا
- Docker + Compose v2
- DNS دامنه به IP سرور اشاره کند
- پورت‌های 80 و 443 باز باشند

## ۲. پیکربندی

سریع‌ترین مسیر — نصاب خودکار (دامنه و secretها را می‌پرسد/تولید می‌کند، migration و مدیر اول را هم انجام می‌دهد):

```bash
cd jonubix
cp .env.production.example .env
bash scripts/install-vps.sh
```

مسیر دستی (اگر خواستید همه‌چیز را خودتان کنترل کنید):

```bash
cp .env.production.example .env
```

فایل `.env` را با مقادیر واقعی پر کنید — **هرگز commit نشود**:

```dotenv
DOMAIN="your-domain.com"
POSTGRES_PASSWORD="<openssl rand -hex 32>"
DATABASE_URL="postgresql://jonubix:<رمزقوی>@db:5432/jonubix"
SESSION_SECRET="<openssl rand -hex 32>"
APP_URL="https://your-domain.com"
NEXT_PUBLIC_SITE_URL="https://your-domain.com"
TRUST_PROXY_HEADERS=true        # فقط پشت Caddy/Nginx معتبر
STORAGE_PROVIDER=s3             # تولید: S3 سازگار (لیارا/آروان/MinIO/B2)
S3_ENDPOINT=... S3_BUCKET=... S3_ACCESS_KEY_ID=... S3_SECRET_ACCESS_KEY=...
NOTIFICATIONS_MODE=live         # پس از تنظیم SMTP
ADMIN_BOOTSTRAP_EMAIL="you@your-domain.com"
ADMIN_BOOTSTRAP_PASSWORD="<رمز قوی حداقل ۱۲ نویسه>"
```

نکته: storage محلی (`public/uploads`) با volume دائمی `jonubix_uploads` روی VPS پشتیبانی می‌شود؛ برای چند سرور یا میزبانی مدیریت‌شده S3 سازگار بهتر است.

## ۳. راه‌اندازی

```bash
docker compose -f docker-compose.production.yml up -d --build
```

این فرمان: پایگاه داده + Redis → مایگریشن → وب → ورکر را با وابستگی و healthcheck صحیح بالا می‌آورد.

## ۴. HTTPS با Caddy (خودکار)

`deploy/Caddyfile` آماده است:

```bash
sudo apt install caddy
sudo cp deploy/Caddyfile /etc/caddy/Caddyfile
# دامنه را در فایل جایگزین کنید
sudo systemctl reload caddy
```

Caddy به‌طور خودکار گواهی Let's Encrypt می‌گیرد و تمدید می‌کند. نیازی به certbot نیست.

> **هشدار:** پس از فعال‌شدن HTTPS، مقدار `APP_URL` حتماً `https://` باشد تا کوکی سشن درست کار کند.

## ۵. پشت بارگذار متوازن (اختیاری)

- healthcheck: `GET /api/health` (سبک) و `GET /api/health?deep=1` (با بررسی storage/queue)
- چند نمونه‌ی وب می‌توانند روی یک پایگاه داده اجرا شوند (قفل‌ها و rate-limit امن‌اند)

## ۶. نگهداری

### پشتیبان‌گیری خودکار (cron)

```cron
# هر شب ساعت ۳:۰۰ پشتیبان دیتابیس + رسانه‌ها
0 3 * * * cd /opt/jonubix && bash scripts/backup.sh >> backups/backup.log 2>&1
```

**قانون:** پشتیبان فقط روی همان سرور ماندن کافی نیست — حداقل هفته‌ای یک‌بار یک کپی را به مقصد دوم (S3، سرور دیگر) منتقل کنید.

### چرخش لاگ

Docker به‌صورت پیش‌فرض json-file می‌نویسد؛ برای محدودسازی در `/etc/docker/daemon.json`:

```json
{ "log-driver": "json-file", "log-opts": { "max-size": "10m", "max-file": "3" } }
```

### امنیت

- پورت PostgreSQL/Redis هرگز عمومی نشود (در compose تولید، پورت منتشر نشده‌اند)
- رمزهای `.env` فقط روی سرور؛ هرگز در ایمیج یا git
- `SESSION_SECRET` ≥ ۳۲ نویسه تصادفی
- به‌روزرسانی‌های امنیتی OS را فعال کنید

## ۷. به‌روزرسانی

`bash scripts/update.sh` — پشتیبان → مایگریشن → راه‌اندازی → بررسی سلامت → (در صورت خطا) بازگشت کد. جزئیات: `docs/UPDATE_AND_ROLLBACK_FA.md`


## نمونه Reverse Proxy با HTTPS

فایل `deploy/Caddyfile.production.example` را با دامنه واقعی جایگزین کنید. رکورد DNS باید به VPS اشاره کند و پورت‌های ورودی 80 و 443 باز باشند. برنامه در Compose فقط روی `127.0.0.1:3000` منتشر می‌شود؛ Caddy روی میزبان به آن reverse proxy می‌کند. قبل از فعال‌کردن دامنه، `APP_URL` و `NEXT_PUBLIC_SITE_URL` را در `.env` با همان آدرس HTTPS تنظیم کنید.


## نصب خودکار روی VPS

در نسخه 1.4.1 از `bash scripts/install-vps.sh` استفاده کنید. این اسکریپت مدیر اولیه را bootstrap می‌کند، secrets تصادفی می‌سازد، migration را اجرا می‌کند و web/worker را راه می‌اندازد. دامنه و HTTPS خودکار نصب نمی‌شوند؛ Caddy را روی میزبان با فایل `deploy/Caddyfile.production.example` تنظیم کنید.

روش‌های ارسال و پرداخت نمونه در Production فعال نیستند. مالک باید پس از ورود به پنل، نرخ ارسال واقعی و روش پرداخت واقعی را پیکربندی و فعال کند.
