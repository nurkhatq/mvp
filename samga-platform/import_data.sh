#!/bin/bash
# Wrapper для импорта данных

echo "📦 Импорт данных в Samga Education"
echo "=================================="
echo ""

# Проверка что платформа запущена
if ! docker-compose ps | grep -q "samga_backend"; then
    echo "⚠️  Платформа не запущена!"
    echo "   Запустите сначала: ./start.sh"
    echo ""
    exit 1
fi

# Получаем путь к данным на хосте
if [ -z "$1" ]; then
    echo "❓ Укажите путь к папке platform_data:"
    echo ""
    echo "Примеры:"
    echo "  ./import_data.sh /d/mvp/platform_data_v2"
    echo "  ./import_data.sh ../platform_data_v2"
    echo ""
    read -p "Путь к данным: " HOST_PATH
else
    HOST_PATH="$1"
fi

# Конвертируем Windows путь если нужно
if [[ "$HOST_PATH" =~ ^[A-Za-z]: ]]; then
    DRIVE_LETTER=$(echo "$HOST_PATH" | cut -c1 | tr '[:upper:]' '[:lower:]')
    REST_PATH=$(echo "$HOST_PATH" | cut -c4- | sed 's/\\/\//g')
    HOST_PATH="/$DRIVE_LETTER/$REST_PATH"
fi

# Преобразуем в абсолютный путь
HOST_PATH=$(realpath "$HOST_PATH" 2>/dev/null || echo "$HOST_PATH")

echo ""
echo "📂 Путь к данным на хосте: $HOST_PATH"

# Проверяем существует ли папка на хосте
if [ ! -d "$HOST_PATH" ]; then
    echo "❌ Папка не найдена: $HOST_PATH"
    echo "Текущая директория: $(pwd)"
    exit 1
fi

echo "✅ Папка найдена"
echo ""

# Проверяем наличие sorted_pairs.json
if [ ! -f "$HOST_PATH/sorted_pairs.json" ]; then
    echo "❌ Файл sorted_pairs.json не найден в папке"
    echo "   Убедитесь что указали правильный путь"
    exit 1
fi

echo "🔍 Найдены файлы:"
ls -lh "$HOST_PATH"/*.json 2>/dev/null || echo "   (нет JSON файлов)"
echo ""

# Подтверждение
echo "⚠️  ВНИМАНИЕ: Это добавит данные в базу!"
echo "   Существующие данные не будут удалены"
echo ""
read -p "Продолжить импорт? (y/n) " -n 1 -r
echo
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Импорт отменен"
    exit 0
fi

# Указываем путь внутри контейнера
# Здесь нужно прописать путь, как смонтирован volume
CONTAINER_PATH="/app/platform_data"

# Запускаем импорт внутри контейнера
echo "🚀 Запуск импорта..."
echo ""

docker-compose exec backend bash -c "python -m app.scripts.import_platform_data $CONTAINER_PATH"

echo ""
echo "✅ Готово!"
echo ""
echo "📍 Проверьте результат:"
echo "   http://localhost:3000/admin/courses"
echo ""
