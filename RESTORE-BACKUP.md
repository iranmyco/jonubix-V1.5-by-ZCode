# RESTORE — بازسازی کامل پروژه از این مخزن

> وضعیت این مخزن: **اسکلت پروژه (v1.5.0)** — پیکربندی‌ها، Docker/Caddy، قالب‌های env، مستندات نصب و اسکریپت پوش.
> کد کامل (src/، prisma/، tests/، e2e/ و public/ با تصاویر) با اسکریپت زیر به این مخزن اضافه می‌شود.

## بازیابی کامل (مسیر توصیه‌شده)

1. بسته‌ی کامل را از پوشه‌ی **JONUBIX-Backups** در Google Drive دانلود کنید: `jonubix-v1.5.0-release.zip`
2. باز کنید: `unzip jonubix-v1.5.0-release.zip -d jonubix`
3. اسکریپت موجود در همین مخزن را اجرا کنید (روی پوشه‌ی باز‌شده):

```bash
bash push-to-github.sh jonubix
```

4. تمام — سورس کامل (۷۵۷ فایل، شامل تصاویر و فونت) در شاخه `main` ثبت می‌شود و تاریخچه‌ی گیت مال شماست.

## نصب و اجرا پس از clone کامل

```bash
git clone https://github.com/iranmyco/jonubix.git
cd jonubix && bun install
cp .env.example .env        # DATABASE_URL و SESSION_SECRET را پر کنید
bash scripts/install-bare.sh --demo   # لوکال سریع با داده‌ی نمونه
# یا برای آنلاین:
bash scripts/install-vps.sh
```

## امنیت

- فایل‌های `.env` واقعی هرگز کامیت نمی‌شوند (در `.gitignore` هستند).
- قالب‌های `.env.example` و `.env.production.example` فقط placeholder دارند و امن‌اند.
- اگر گیت‌هاب هنگام push «رمز» خواست، باید **Personal Access Token** بدهید، نه پسورد اکانت.

## جایگاه این پشتیبان

| محل | محتوا | کاربرد |
|---|---|---|
| Google Drive (JONUBIX-Backups) | zip/tar.gz نسخه ۱.۵.۰ + sha256 + راهنماها | پشتیبان بسته‌بندی‌شده، مستقل از گیت |
| GitHub (این مخزن) | تاریخچه گیت سورس کامل | سینک روزمره بین اپ‌ها و دستگاه‌ها |
