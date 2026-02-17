#!/bin/bash

echo "=== Полный анализ безопасности Kubernetes ==="

echo "1. Настройка minikube..."
./setup-minku-audit.sh

echo "2. Симуляция инцидентов..."
./simulate-incident.sh

echo "3. Ожидание записи событий..."
sleep 30

echo "4. Получение audit.log..."
./get-audit-log.sh

echo "5. Анализ событий..."
./analyze-audit.sh audit.log

