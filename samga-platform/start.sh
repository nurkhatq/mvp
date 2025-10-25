#!/bin/bash
# Samga Education Platform - Startup Script

echo "🎓 Запуск Samga Education Platform..."
echo ""

# Проверка Docker
if ! command -v docker &> /dev/null; then
    echo "❌ Docker не установлен!"
    echo "   Установите Docker: https://docs.docker.com/get-docker/"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose не установлен!"
    echo "   Установите Docker Compose: https://docs.docker.com/compose/install/"
    exit 1
fi

echo "✅ Docker установлен"
echo ""

# Создаем .env файл если его нет
if [ ! -f backend/.env ]; then
    echo "📝 Создание .env файла..."
    cp backend/.env.example backend/.env
fi

# Запуск контейнеров
echo "🚀 Запуск контейнеров..."
docker-compose up -d --build

# Ждем запуска БД
echo "⏳ Ожидание запуска базы данных..."
sleep 10

# Создание пользователей
echo "👥 Создание тестовых пользователей..."
docker-compose exec -T backend python -m app.scripts.create_superuser

# Инициализация данных
echo "📚 Инициализация тестовых данных..."
docker-compose exec -T backend python -m app.scripts.init_data

echo ""
echo "✅ Платформа успешно запущена!"
echo ""
echo "📍 Доступ к приложению:"
echo "   🌐 Frontend: http://localhost:3000"
echo "   🔧 Backend API: http://localhost:8000"
echo "   📖 API Docs: http://localhost:8000/docs"
echo ""
echo "👤 Тестовые пользователи:"
echo "   🔴 Admin: admin@samga.kz / admin123"
echo "   🔵 Методист: methodist@samga.kz / method123"
echo "   🟢 Студент: student@samga.kz / student123"
echo ""
echo "📊 Просмотр логов:"
echo "   docker-compose logs -f"
echo ""
echo "🛑 Остановка:"
echo "   docker-compose down"
echo ""
