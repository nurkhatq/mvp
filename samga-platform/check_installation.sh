#!/bin/bash
# Проверка установки

echo "🔍 Проверка установки Samga Platform..."
echo ""

errors=0

# Проверка структуры
echo "📁 Проверка структуры файлов..."
required_files=(
    "docker-compose.yml"
    "backend/Dockerfile"
    "backend/requirements.txt"
    "backend/app/main.py"
    "frontend/Dockerfile"
    "frontend/package.json"
    "frontend/src/app/layout.tsx"
    "start.sh"
    "stop.sh"
)

for file in "${required_files[@]}"; do
    if [ ! -f "$file" ]; then
        echo "❌ Отсутствует: $file"
        ((errors++))
    else
        echo "✅ $file"
    fi
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $errors -eq 0 ]; then
    echo "✅ Все файлы на месте!"
    echo ""
    echo "🚀 Готово к запуску:"
    echo "   ./start.sh"
else
    echo "❌ Найдено ошибок: $errors"
    echo ""
    echo "⚠️  Пожалуйста, запустите все 4 части установки!"
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
