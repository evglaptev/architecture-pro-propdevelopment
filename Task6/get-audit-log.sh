#!/bin/bash

echo "Получение audit.log из minikube..."

minikube ssh -- "sudo cat /var/lib/minikube/logs/audit.log" > audit.log

if [ -s audit.log ]; then
    echo "Audit.log успешно получен ($(wc -l < audit.log) строк)"
    echo "Размер файла: $(du -h audit.log | cut -f1)"
else
    echo "Ошибка: audit.log пуст или не найден"
    exit 1
fi

echo ""
echo "=== Последние записи audit.log ==="
tail -3 audit.log | jq -r '.timestamp + " " + .user.username + " " + .verb + " " + .objectRef.resource'
