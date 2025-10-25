#!/bin/bash
# Полная очистка (включая volumes)

echo "⚠️  ВНИМАНИЕ: Это удалит ВСЕ данные!"
read -p "Продолжить? (y/n) " -n 1 -r
echo

if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "🧹 Очистка..."
    docker-compose down -v
    rm -rf backend/uploads/docx/*
    rm -rf backend/uploads/temp/*
    echo "✅ Очистка завершена"
fi
