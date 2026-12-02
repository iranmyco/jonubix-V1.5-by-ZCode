# نصب JONUBIX v1.4.2

راهنمای کامل نصب برای چهار محیط: Docker VPS، هاست Node مدیریت‌شده، هاست اشتراکی سازگار و توسعه محلی.

---

## شروع سریع تک‌فروشنده (کاتالوگ محدود، بدون ورود مو‌به‌مو اطلاعات)

اگر فروشنده‌ی تنها هستید و نمی‌خواهید همه‌چیز را از صفر وارد کنید:

1. `.env` را از `.env.example` بسازید و فقط دو مقدار الزامی را پر کنید: `DATABASE_URL` و `SESSION_SECRET` (با `openssl rand -hex 32`). مقدار `ADMIN_BOOTSTRAP_EMAIL` و `ADMIN_BOOTSTRAP_PASSWORD` (حداقل ۱۲ نویسه) را هم بگذارید — فقط بار اول استفاده می‌شوند.
2. `DEMO_MODE=true` بگذارید و `bun run db:seed` اجرا کنید: یک کاتالوگ کامل نمونه (محصولات، دسته‌ها، برندها، بنر، وبلاگ، تنظیمات) به‌عنوان نقطه‌ی شروع ساخته می‌شود.
3. در پنل ادمین (`/admin`) محصولات نمونه را ویرایش کنید (نام/قیمت/موجودی) یا غیرضروری‌ها را ARCHIVE کنید — نیازی به حذف نیست.
4. در بخش «ارسال و پرداخت» یک افزونه‌ی ارسال (مثلاً flat-rate) و پرداخت کارت‌به‌کارت دستی را فعال کنید؛ تا آن موقع checkout درست کار نمی‌کند (`shippingConfigured=false`).
5. سفارش‌های `PENDING_REVIEW` که ۷۲ ساعت تأیید نشوند به‌صورت خودکار لغو و موجودی‌شان آزاد می‌شود (`ORDER_AUTO_CANCEL_HOURS`).
6. **قبل از فروش عمومی**: `DEMO_MODE=false` کنید — محصولات دمو از فروش حذف می‌شوند ولی در پنل می‌مانند؛ رمز ادمین را با `POST /api/auth/change-password` عوض کنید؛ `APP_URL` را روی `https://` بگذارید.

---

## پیش‌نیازها

| ابزار | نسخه | برای |
|---|---|---|
| Bun | ≥ 1.2 | اجرای اپ و وابستگی‌ها |
| PostgreSQL | ≥ 14 (توصیه 16) | پایگاه داده |
| Redis (اختیاری) | ≥ 6 | rate-limit توزیع‌شده |
| Docker + Compose (اختیاری) | — | اجرای کانتینری |

## الف) توسعه محلی (سریع‌ترین مسیر)

```bash
# 1) دیتابیس توسعه (و اختیاری: redis و mailpit)
docker compose up -d            # یا --profile full

# 2) راه‌اندازی راهنما (env + install + migrate)
bash scripts/setup.sh           # برای داده نمونه: SEED_DEMO=1 bash scripts/setup.sh

# 3) اجرا
bun run dev                     # → http://localhost:3000
bun run worker                  # پنل دیگر: کارهای پس‌زمینه + زمان‌بند
```

نصب دستی گام‌به‌گام (بدون اسکریپت):

```bash
cp .env.example .env            # DATABASE_URL و SESSION_SECRET را پر کنید
bun install
bunx prisma migrate deploy
bunx prisma generate
bun run dev
```

## ب) Docker VPS (پروفایل A — توصیه‌شده)

```bash
cp .env.production.example .env   # مقادیر واقعی را وارد کنید
docker compose -f docker-compose.production.yml up -d --build
curl -f http://localhost:3000/api/health?deep=1
```

سرویس‌ها: `web` (standalone، non-root) + `worker` (کار/زمان‌بند) + `migrate` (یک‌بار در هر up، `prisma migrate deploy`) + `db` + `redis`.

## ج) هاست Node مدیریت‌شده (پروفایل B)

1. PostgreSQL و Redis مدیریت‌شده تهیه کنید و `DATABASE_URL` / `REDIS_URL` را بگیرید.
2. `STORAGE_PROVIDER=s3` و مقادیر S3 را تنظیم کنید (فایل سیستم کانتینر ماندگار نیست).
3. بیلد و اجرا: `bun install && bun run build && bun run start`
4. Worker جدا: `bun run worker` (اگر پلتفرم پردازش پس‌زمینه ندارد، «محدودیت‌ها» را ببینید).
5. مایگریشن: `bunx prisma migrate deploy` به‌عنوان مرحله release.

## د) هاست اشتراکی سازگار (پروفایل C)

حداقل الزامات: **پردازش Node.js ماندگار + PostgreSQL کاربر-ساخته + امکان اجرای دستور build**.
بدون این‌ها اپ کامل اجرا نمی‌شود. بدون worker/Redis این قابلیت‌ها افت می‌کنند:
- انتشار زمان‌بندی‌شده و اعلان‌ها فقط به‌صورت lazy/صف معلق
- rate-limit به‌جای Redis از PostgreSQL استفاده می‌کند (کندتر ولی درست)
**هاست فقط-استاتیک پشتیبانی نمی‌شود** — اپ به SSR، API routes و PostgreSQL وابسته است.

## پس از نصب — چک‌لیست تأیید

- [ ] `curl localhost:3000/api/health?deep=1` → `{"ok":true}`
- [ ] ورود ادمین با `ADMIN_BOOTSTRAP_EMAIL/PASSWORD`
- [ ] تب «عملیات و زیرساخت» → صف کارها و worker ضربان دارد (پس از `bun run worker`)
- [ ] یک آپلود رسانه → در کتابخانه رسانه ظاهر می‌شود
- [ ] ثبت سفارش آزمایشی → در سفارش‌ها + صف اعلان

## عیب‌یابی

| مشکل | راه‌حل |
|---|---|
| `DATABASE_URL must start with postgresql://` | مقدار `file:...` قدیمی را در .env جایگزین کنید |
| پورت 5432 اشغال | سرویس postgres محلی را خاموش یا پورت compose را تغییر دهید |
| ادمین لاگین نمی‌شود | `ADMIN_BOOTSTRAP_PASSWORD` را ست و `bun run db:seed` را اجرا کنید (idempotent) |
| خطای `P1003` دیتابیس نیست | `docker compose up -d` یا دیتابیس را بسازید |
