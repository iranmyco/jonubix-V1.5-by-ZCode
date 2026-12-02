# JONUBIX (جنوبیکس)

**فروشگاه آنلاین محصولات غذایی و آرایشی بین‌المللی — از آبادان و جنوب ایران، برای همه‌ی ایران.**

JONUBIX یک پلتفرم تجارت الکترونیک ماژولار است: فروشگاه واقعی متصل به پایگاه‌داده PostgreSQL، **CMS کامل (صفحه‌ساز خانه، صفحات، منوها، بنرها، رسانه، وبلاگ، سئو، تم)**، **هوش مشتری (پروفایل ۳۶۰، ردیابی رفتار رضایت‌محور، سگمنت‌بندی پویا، تحلیل و حریم خصوصی)**، پنل مدیریت عملیاتی (محصولات، خرید/تأمین، انبار با FEFO، سفارش‌ها، تنظیمات)، احراز هویت امن سمت سرور و پرداخت در جریان «انتظار/manual verification» بدون شبیه‌سازی درگاه.

> ⚠️ **وضعیت:** نسخه‌ی **۱.۵.۰** آماده‌ی نصب است — لوکال (با یا بدون Docker) و آنلاین (VPS با HTTPS). بازبینی امنیتی کامل، جریان بازیابی رمز عبور، نصاب خودکار و چک‌لیست‌های به‌روز در `docs/` موجودند. تا وقتی روش ارسال، روش پرداخت و اطلاعات واقعی کالا تأیید نشده‌اند، فروش عمومی را فعال نکنید.

---

## پشته‌ی فناوری

| لایه | فناوری |
| --- | --- |
| فریم‌ورک | Next.js 16 (App Router) + React 19 + TypeScript (strict + noImplicitAny) |
| استایل | Tailwind CSS 4 + shadcn/ui + Lucide + Vazirmatn (RTL کامل) |
| پایگاه‌داده | **PostgreSQL** + Prisma ORM 6 |
| اعتبارسنجی | Zod (همه‌ی APIها) |
| احراز هویت | bcrypt + JWT (jose) در کوکی HttpOnly — بدون NextAuth |
| مدیریت وضعیت کلاینت | Zustand (فقط سبد مهمان + علاقه‌مندی‌ها) |
| تست | bun test (۷۱ تست — قیمت‌گذاری، FEFO، انبار، سفارش، بلوک‌های CMS، ردیابی رویداد، سگمنت، نرمال‌سازی فارسی) |
| پکیج‌منیجر | Bun |

## راه‌اندازی سریع (Local)

### پیش‌نیازها
- Node.js 24+ / Bun 1.3+
- **PostgreSQL 14+** (یکی از این سه روش):
  1. `docker compose up -d` (پیشنهادی — فایل `docker-compose.yml` موجود است)
  2. PostgreSQL نصب‌شده روی سیستم
  3. در همین محیط sandbox: `bun run pg:start` (باینری embedded، بدون Docker)

### مراحل

```bash
# 1) نصب وابستگی‌ها
bun install

# 2) فایل محیط
cp .env.example .env
# سپس مقادیر را پر کنید:
#   DATABASE_URL     → postgresql://USER:PASS@HOST:5432/jonubix
#   SESSION_SECRET   → openssl rand -hex 32
#   ADMIN_BOOTSTRAP_EMAIL / ADMIN_BOOTSTRAP_PASSWORD  → مدیر اول
#   DEMO_MODE=true (برای دیتای نمونه)

# 3) مایگریشن + seed
bun run db:migrate      # prisma migrate dev
bun run db:seed         # ساخت مدیر اول + دیتای نمایشی (isDemo=true)

# 4) اجرا
bun run dev             # http://localhost:3000
```

### اسکریپت‌های مهم

| دستور | کار |
| --- | --- |
| `bun run dev` | سرور توسعه (پورت ۳۰۰۰) |
| `bun run build` / `bun run start` | build و اجرای production (standalone) |
| `bun run lint` | ESLint |
| `bun run typecheck` | tsc --noEmit (strict) |
| `bun test` | تست‌های خودکار (نیازمند DATABASE_URL) |
| `bun run db:migrate` | مایگریشن توسعه (ایمن — بدون accept-data-loss) |
| `bun run db:deploy` | مایگریشن production |
| `bun run db:seed` | مدیر اول + دیتای دمو (idempotent) |
| `bun run pg:start` | (فقط همین sandbox) اجرای PostgreSQL embedded |

## مستندات

| سند | محتوا |
| --- | --- |
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | معماری، لایه‌ها، جریان داده |
| [DATABASE_SCHEMA.md](docs/DATABASE_SCHEMA.md) | مدل داده و روابط |
| [DEPLOYMENT.md](docs/DEPLOYMENT.md) | اجرای محلی، خروجی گرفتن و استقرار آنلاین (Docker/Caddy) |
| [SECURITY.md](docs/SECURITY.md) | امنیت، نقش‌ها، چک‌لیست |
| [API_CONTRACTS.md](docs/API_CONTRACTS.md) | قرارداد همه‌ی endpointها |
| [BRAND_GUIDELINES.md](docs/BRAND_GUIDELINES.md) | هویت برند و لحن |
| [DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) | توکن‌های رنگ/تایپ/کامپوننت |
| [PRESENTATION_GUIDE.md](docs/PRESENTATION_GUIDE.md) | راهنمای کامل دمو |
| [CMS_AND_INTELLIGENCE.md](docs/CMS_AND_INTELLIGENCE.md) | سیستم مدیریت وب‌سایت و هوش مشتری (v1.2) |
| [DEVELOPMENT_ROADMAP.md](docs/DEVELOPMENT_ROADMAP.md) | فاز بعدی توسعه |
| [CHANGELOG.md](docs/CHANGELOG.md) | تاریخچه‌ی تغییرات |

## وضعیت قابلیت‌ها (خلاصه)

- ✅ پیاده‌سازی‌شده و تست‌شده: فروشگاه DB-محور، سبد با اعتبارسنجی سرور، ثبت سفارش تراکنشی با رزرو موجودی، مدیریت سفارش با چرخه‌ی وضعیت، خرید/رسید انبار، لات و FEFO، قیمت خرده/عمده، احراز هویت امن، پنل ادمین کامل، حالت DEMO.
- ✅ v1.2 — CMS وب‌سایت (صفحه‌ساز، صفحات، منوها، بنرها، رسانه، وبلاگ، سئو، تم) و هوش مشتری (۳۶۰، ردیابی رضایت‌محور، سگمنت، تحلیل، حریم خصوصی).
- ⚠️ جزئی: هزینه‌های ارسال تا تأیید صاحب فروشگاه غیرفعال‌اند (`shippingConfigured=false`).
- ❌ خارج از این نسخه: درگاه پرداخت واقعی، چندفروشندگی (marketplace)، اعلان پیامکی.

## مجوز

کد این پروژه صرفاً برای کسب‌وکار JONUBIX توسعه یافته است.
