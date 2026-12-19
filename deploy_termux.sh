#!/usr/bin/env bash
set -euo pipefail

# Автоматическая отправка проекта NULL RUNNER: SHIFT в GitHub
# и запуск сборки Android APK/AAB в GitHub Actions из Termux.

REPO_NAME="${1:-null-runner-shift}"
VISIBILITY="${2:-public}" # public (бесплатные минуты Actions) или private

echo "=== NULL RUNNER: SHIFT — Auto Deploy (Termux → GitHub Actions) ==="

if ! command -v gh >/dev/null 2>&1; then
  echo "Устанавливаю GitHub CLI (gh)..."
  pkg install -y gh git python >/dev/null 2>&1 || {
    echo "Ошибка: установите gh вручную: pkg install gh git python"
    exit 1
  }
fi

if ! gh auth status >/dev/null 2>&1; then
  echo "Вы не авторизованы в GitHub CLI. Выполните один раз:"
  echo "  gh auth login"
  exit 1
fi

if command -v python3 >/dev/null 2>&1 && [ -f scripts/ci/validate_project.py ]; then
  python3 scripts/ci/validate_project.py
fi

GITHUB_USER="$(gh api user -q .login)"
REMOTE_URL="https://github.com/${GITHUB_USER}/${REPO_NAME}.git"

if gh repo view "${GITHUB_USER}/${REPO_NAME}" >/dev/null 2>&1; then
  echo "Репозиторий ${GITHUB_USER}/${REPO_NAME} уже существует — подключаюсь к нему."
else
  echo "Создаю репозиторий ${GITHUB_USER}/${REPO_NAME} (${VISIBILITY})..."
  gh repo create "${REPO_NAME}" "--${VISIBILITY}" --confirm >/dev/null 2>&1 || \
    gh repo create "${REPO_NAME}" "--${VISIBILITY}"
fi

if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "${REMOTE_URL}"
else
  git remote add origin "${REMOTE_URL}"
fi

git branch -M main
gh auth setup-git >/dev/null 2>&1 || true

echo "Отправляю код в GitHub (это автоматически запустит сборку APK в Actions)..."
git push -u origin main

echo ""
echo "ГОТОВО! Сборка запущена:"
echo "  https://github.com/${GITHUB_USER}/${REPO_NAME}/actions"
echo ""
echo "Когда сборка завершится, скачайте APK из раздела Artifacts."
