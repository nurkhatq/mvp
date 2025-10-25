#!/bin/bash
# SAMGA EDUCATION - БЫСТРАЯ УСТАНОВКА
# Просто скопируйте эту команду и вставьте в терминал

echo "╔════════════════════════════════════════════════════════╗"
echo "║                                                        ║"
echo "║         🎓 SAMGA EDUCATION PLATFORM                   ║"
echo "║         Платформа подготовки к магистратуре           ║"
echo "║                                                        ║"
echo "╚════════════════════════════════════════════════════════╝"
echo ""

# Проверка зависимостей
echo "🔍 Проверка зависимостей..."

if ! command -v docker &> /dev/null; then
    echo "❌ Docker не установлен!"
    echo "   macOS: brew install docker"
    echo "   Windows: https://docs.docker.com/desktop/install/windows-install/"
    echo "   Linux: curl -fsSL https://get.docker.com | sh"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose не установлен!"
    exit 1
fi

echo "✅ Все зависимости установлены"
echo ""

# Запуск
echo "🚀 Запуск платформы..."
./start.sh

echo ""
echo "╔════════════════════════════════════════════════════════╗"
echo "║                  ✅ ГОТОВО!                            ║"
echo "╚════════════════════════════════════════════════════════╝"
echo ""
echo "📍 Откройте браузер:"
echo "   🌐 http://localhost:3000"
echo ""
echo "👤 Войдите как:"
echo "   📧 student@samga.kz"
echo "   🔑 student123"
echo ""
echo "📚 Документация: README.md"
echo "🔧 Разработка: DEVELOPMENT.md"
echo ""
