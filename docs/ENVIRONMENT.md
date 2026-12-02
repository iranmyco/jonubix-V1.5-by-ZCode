# پیکربندی محیط (Environment)

اعتبارسنجی متمرکز: `src/config/env.ts` (Zod). خطاها فارسی و در اولین استفاده پرتاب می‌شوند — `next build` روی متغیرهای اختیاری شکست نمی‌خورد.

## متغیرهای الزامی

| متغیر | توضیح |
|---|---|
| `DATABASE_URL` | باید `postgresql://` یا `postgres://` باشد |
| `SESSION_SECRET` | حداقل ۳۲ نویسه — `openssl rand -hex 32` |

## متغیرهای اختیاری (با پیش‌فرض امن)

| گروه | متغیرها | رفتار پیش‌فرض |
|---|---|---|
| اپ | `APP_URL`, `PORT` | localhost:3000 |
| Redis | `REDIS_URL`, `RATE_LIMIT_BACKEND` | خالی → rate-limit روی PostgreSQL |
| ذخیره‌سازی | `STORAGE_PROVIDER`, `STORAGE_LOCAL_DIR`, `S3_ENDPOINT/REGION/BUCKET/ACCESS_KEY_ID/SECRET_ACCESS_KEY/PUBLIC_URL/FORCE_PATH_STYLE` | local (فقط توسعه) |
| ایمیل | `SMTP_HOST/PORT/USER/PASSWORD/FROM` | خالی → حالت log |
| پیامک | `SMS_PROVIDER`, `SMS_API_KEY`, `SMS_FROM`, `SMS_GENERIC_SEND_URL` | none |
| تلگرام | `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` | خالی |
| پرداخت | `PAYMENT_PROVIDER`, `PAYMENT_MERCHANT_ID/API_KEY/CALLBACK_SECRET` | none (افلاین) |
| عملیات | `NOTIFICATIONS_MODE`, `ANALYTICS_RETENTION_DAYS`, `JOB_MAX_ATTEMPTS` | log / 540 / 5 |

## اصول امنیتی

- متغیرهای خصوصی **هرگز** به کد کلاینت نمی‌روند؛ فقط `NEXT_PUBLIC_*` عمومی است.
- فایل `.env` هرگز commit یا داخل release آرشیو نمی‌شود.
- اعتبارنامه‌های واقعی فقط در محیط اجرا (env_‌file کانتینر/داشبورد هاست).
- وضعیت یکپارچه‌سازی‌ها از `integrationStatus()` در `/api/admin/ops/health` قابل مشاهده است.
