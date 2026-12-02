#!/usr/bin/env bash
# ============================================================
#  پوش کامل سورس JONUBIX به گیت‌هاب — نسخه پشتیبان
#  استفاده:   bash push-to-github.sh [مسیر پوشه پروژه]
#  پیش‌فرض:   پوشه جاری
#  مخزن مقصد: https://github.com/iranmyco/jonubix.git
# ============================================================
set -euo pipefail

REPO_URL="https://github.com/iranmyco/jonubix.git"
BRANCH="main"

SRC="${1:-.}"
cd "$SRC"

# ---------- بررسی‌های اولیه ----------
command -v git >/dev/null 2>&1 || { echo "X  git نصب نیست. اول git را نصب کنید."; exit 1; }
[ -f package.json ] || { echo "X  این پوشه پروژه JONUBIX نیست: $SRC"; exit 1; }

ERRFILE="$PWD/.git-push-err.log"

# ---------- فایل‌های حساس و قالب‌های env ----------
# .gitignore پروژه همه‌ی .env* را نادیده می‌گیرد؛ قالب‌های بدون رمز را نگه می‌داریم
if ! grep -qxF '!.env.example' .gitignore 2>/dev/null; then
  printf '\n# env templates (no secrets — keep them in repo)\n!.env.example\n!.env.production.example\n' >> .gitignore
fi

# ---------- ساخت مخزن محلی ----------
if [ ! -d .git ]; then
  git init -q -b "$BRANCH"
  echo "+ مخزن گیت محلی ساخته شد"
fi
git config user.name  >/dev/null 2>&1 || git config user.name  "iranmyco"
git config user.email >/dev/null 2>&1 || git config user.email "iran.mycoo@gmail.com"

git add -A
git commit -q -m "JONUBIX v1.5.0 — full source backup (local + online ready)" || echo "• تغییر جدیدی برای کامیت نبود"

git remote remove origin 2>/dev/null || true
git remote add origin "$REPO_URL"

# ---------- پوش ----------
echo "• در حال پوش به $REPO_URL ..."
if git push -u origin "$BRANCH" 2>"$ERRFILE"; then
  echo "Y پوش کامل با موفقیت انجام شد."
else
  if grep -qiE "fetch first|non-fast-forward|rejected" "$ERRFILE"; then
    echo "• مخزن از قبل محتوا دارد (مثلاً README). ادغام محتوای محلی و تلاش مجدد..."
    git pull origin "$BRANCH" --no-rebase --allow-unrelated-histories -X ours || true
    git push -u origin "$BRANCH" && echo "Y پوش کامل با موفقیت انجام شد."
  else
    cat "$ERRFILE"
    echo "X پوش ناموفق بود. اگر گیت‌هاب رمز خواست: پسورد اکانت کار نمی‌کند؛"
    echo "  باید Personal Access Token بدهید (Settings > Developer settings > Tokens)."
    rm -f "$ERRFILE"
    exit 1
  fi
fi
rm -f "$ERRFILE"

echo ""
echo "=== گام بعدی — سینک در اپ‌ها و دستگاه‌های دیگر ==="
echo "  git clone $REPO_URL"
echo "  cd jonubix && bun install"
echo ""
echo "=== به‌روزرسانی‌های بعدی از هر دستگاه ==="
echo "  git add -A && git commit -m \"توضیح تغییر\" && git push"
