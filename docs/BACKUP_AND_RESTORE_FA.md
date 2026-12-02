# بکاپ و بازیابی — JONUBIX v1.4.0

## خلاصه

| ابزار | فرمت | پیش‌نیاز | مناسب برای |
|---|---|---|---|
| `scripts/backup.sh` | `.sql.gz` (pg_dump) | pg_dump نصب باشد | سرور/VPS با PostgreSQL کامل |
| `scripts/backup.sh` (fallback خودکار) | `.json.gz` (ابزار داخلی) | فقط Bun | نصب پرتابل/ویندوز/مک بدون pg_dump |
| `scripts/db-dump.ts` / `db-restore.ts` | `.json.gz` | Bun | هر جا، مستقل از ابزار سیستم |

هر دو فرمت با `scripts/restore.sh` بازیابی می‌شوند.

## بکاپ‌گیری

```bash
DATABASE_URL=postgresql://... bash scripts/backup.sh
# → backups/jonubix-20261115-121630.sql.gz   (یا .json.gz)
# نگهداشت: ۱۴ نسخه‌ی آخر هر فرمت
```

**بکاپ خودکار (کرون، VPS):**

```cron
0 3 * * * cd /opt/jonubix && DATABASE_URL=$(grep ^DATABASE_URL .env | cut -d= -f2) bash scripts/backup.sh >> backups/backup.log 2>&1
```

**بکاپ فایل‌های آپلودشده (media):** فایل‌ها در `public/uploads` هستند — با rsync هم‌زمان بکاپ بگیرید:

```bash
rsync -a public/uploads/ /backup/uploads/
```

## بازیابی

⚠️ **بازیابی پایگاه داده مقصد را بازنویسی می‌کند.** روی دیتابیس تولید فقط با تأیید صریح (`RESTORE`) اجرا کنید.

```bash
# 1) روی دیتابیس مقصد، مایگریشن‌ها باید اعمال شده باشند
DATABASE_URL=postgresql://...هدف... bunx prisma migrate deploy

# 2) بازیابی
DATABASE_URL=postgresql://...هدف... bash scripts/restore.sh backups/jonubix-....json.gz
# یا: scripts/restore.sh backups/jonubix-....sql.gz   (نیازمند psql)
```

ابزار داخلی (`db-restore.ts`):
- جداول را به‌ترتیب وابستگی FK (مرتب‌سازی توپولوژیک) پاک و درج می‌کند
- آرایه‌های خالی را با cast صریح نوع درج می‌کند
- پس از پایان، شمارش ردیف همه‌ی جداول را با فایل بکاپ مقایسه می‌کند و در صورت مغایرت با خطا متوقف می‌شود
- DDL شامل نمی‌شود — ساختار از مایگریشن‌ها می‌آید

## آزمون بازیابی (توصیه‌شده‌ی دوره‌ای)

الگوی آزمون‌شده در v1.4.0 (۶۹ جدول/۸۰۴ ردیف — تطابق کامل تأیید شد):

```bash
# 1) بکاپ از دیتابیس مبدا
DATABASE_URL=postgresql://...مبدأ... bash scripts/backup.sh

# 2) دیتابیس آزمون جداگانه بسازید (هرگز روی دیتابیس واقعی!)
#    و مایگریشن را اعمال کنید
DATABASE_URL=postgresql://...آزمون... bunx prisma migrate deploy

# 3) بازیابی روی دیتابیس آزمون
DATABASE_URL=postgresql://...آزمون... bun run scripts/db-restore.ts backups/jonubix-....json.gz --yes

# 4) تطابق شمارش‌ها به‌صورت خودکار در انتهای ابزار بررسی می‌شود
```

قانون طلایی: **بکاپی که هرگز بازیابی نشده، بکاپ نیست.** هر چند ماه یک‌بار بازیابی آزمایشی انجام دهید.

## محتویات فایل `.json.gz` (ابزار داخلی)

```json
{ "tool": "jonubix-db-dump", "version": 1, "createdAt": "...",
  "tables": ["..."], "totalRows": 804, "data": { "<جدول>": [ {...ردیف‌ها} ] } }
```

- تاریخ‌ها ISO، بایت‌ها base64، BigInt رشته‌ای ذخیره می‌شوند و هنگام بازیابی بازسازی می‌شوند.
- فرمت نسخه‌دار است؛ تغییر ساختار در `version` اعمال می‌شود.

## چک‌لیست بازیابی فاجعه (VPS)

1. سرور/دامنه را بالا بیاورید (PRODUCTION_DEPLOYMENT_FA.md)
2. `.env` را از نگهداری رازهای خودتان بازیابی کنید (در بکاپ نیست — عمداً)
3. `bunx prisma migrate deploy`
4. `scripts/restore.sh <آخرین بکاپ سالم>`
5. `public/uploads` را از بکاپ rsync برگردانید
6. `bun run doctor` → همه READY
7. تست دود: ورود مدیر + یک صفحه‌ی محصول + `/api/health`
