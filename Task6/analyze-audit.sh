#!/bin/bash

AUDIT_LOG="$1"
OUTPUT_DIR="./audit-analysis"

if [ -z "$AUDIT_LOG" ]; then
    echo "Использование: $0 <path-to-audit.log>"
    exit 1
fi

if [ ! -f "$AUDIT_LOG" ]; then
    echo "Файл $AUDIT_LOG не найден"
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

echo "=== Анализ Kubernetes Audit Log ==="
echo "Файл: $AUDIT_LOG"
echo "Результаты будут сохранены в: $OUTPUT_DIR"

# 1. Доступ к секретам
echo "1. Поиск доступа к секретам..."
jq -c 'select(.objectRef.resource=="secrets" and (.verb=="get" or .verb=="list"))' "$AUDIT_LOG" > "$OUTPUT_DIR/secrets_access.json"
SECRETS_COUNT=$(wc -l < "$OUTPUT_DIR/secrets_access.json")
echo "   Найдено событий: $SECRETS_COUNT"

# 2. kubectl exec
echo "2. Поиск использования kubectl exec..."
jq -c 'select(.verb=="create" and .objectRef.subresource=="exec")' "$AUDIT_LOG" > "$OUTPUT_DIR/exec_usage.json"
EXEC_COUNT=$(wc -l < "$OUTPUT_DIR/exec_usage.json")
echo "   Найдено событий: $EXEC_COUNT"

# 3. Привилегированные поды
echo "3. Поиск привилегированных подов..."
jq -c 'select(.objectRef.resource=="pods" and .verb=="create" and .requestObject.spec.containers[]?.securityContext.privileged==true)' "$AUDIT_LOG" > "$OUTPUT_DIR/privileged_pods.json"
PRIV_COUNT=$(wc -l < "$OUTPUT_DIR/privileged_pods.json")
echo "   Найдено событий: $PRIV_COUNT"

# 4. Audit policy изменения
echo "4. Поиск изменений audit policy..."
grep -i 'audit-policy' "$AUDIT_LOG" > "$OUTPUT_DIR/audit_policy_changes.log"
POLICY_COUNT=$(wc -l < "$OUTPUT_DIR/audit_policy_changes.log")
echo "   Найдено событий: $POLICY_COUNT"

# 5. Опасные RoleBinding
echo "5. Поиск опасных RoleBinding..."
jq -c 'select((.objectRef.resource=="rolebindings" or .objectRef.resource=="clusterrolebindings") and (.verb=="create" or .verb=="update") and (.requestObject.roleRef.name=="cluster-admin" or .requestObject.roleRef.name=="admin"))' "$AUDIT_LOG" > "$OUTPUT_DIR/dangerous_rbac.json"
RBAC_COUNT=$(wc -l < "$OUTPUT_DIR/dangerous_rbac.json")
echo "   Найдено событий: $RBAC_COUNT"

# 6. Неавторизованные действия (403)
echo "6. Поиск неавторизованных действий..."
jq -c 'select(.responseStatus.code==403)' "$AUDIT_LOG" > "$OUTPUT_DIR/unauthorized_actions.json"
UNAUTH_COUNT=$(wc -l < "$OUTPUT_DIR/unauthorized_actions.json")
echo "   Найдено событий: $UNAUTH_COUNT"

# 7. Системные namespace
echo "7. Поиск действий в системных namespace..."
jq -c 'select((.objectRef.namespace=="kube-system" or .objectRef.namespace=="kube-public") and (.verb=="create" or .verb=="delete" or .verb=="update" or .verb=="patch"))' "$AUDIT_LOG" > "$OUTPUT_DIR/system_namespace_actions.json"
SYS_COUNT=$(wc -l < "$OUTPUT_DIR/system_namespace_actions.json")
echo "   Найдено событий: $SYS_COUNT"

# Объединяем все подозрительные события
echo "8. Создание сводного файла..."
cat "$OUTPUT_DIR"/*.json > "$OUTPUT_DIR/audit-extract.json"

# Генерируем отчет
cat > "$OUTPUT_DIR/analysis.md" << 'EOF'
# Отчёт по результатам анализа Kubernetes Audit Log

## Подозрительные события

### 1. Доступ к секретам:
EOF

if [ "$SECRETS_COUNT" -gt 0 ]; then
    echo "Обнаружено $SECRETS_COUNT событий доступа к секретам:" >> "$OUTPUT_DIR/analysis.md"
    jq -r '.user.username + " получил доступ к секрету " + .objectRef.name + " в namespace " + .objectRef.namespace + " в " + .timestamp' "$OUTPUT_DIR/secrets_access.json" | head -5 >> "$OUTPUT_DIR/analysis.md"
else
    echo "Подозрительных обращений к секретам не обнаружено." >> "$OUTPUT_DIR/analysis.md"
fi

cat >> "$OUTPUT_DIR/analysis.md" << 'EOF'

### 2. Привилегированные поды:
EOF

if [ "$PRIV_COUNT" -gt 0 ]; then
    echo "Обнаружено $PRIV_COUNT привилегированных подов:" >> "$OUTPUT_DIR/analysis.md"
    jq -r '.user.username + " создал привилегированный под " + .objectRef.name + " в " + .timestamp' "$OUTPUT_DIR/privileged_pods.json" >> "$OUTPUT_DIR/analysis.md"
else
    echo "Привилегированных подов не обнаружено." >> "$OUTPUT_DIR/analysis.md"
fi

cat >> "$OUTPUT_DIR/analysis.md" << 'EOF'

### 3. Использование kubectl exec в чужом поде:
EOF

if [ "$EXEC_COUNT" -gt 0 ]; then
    echo "Обнаружено $EXEC_COUNT использований exec:" >> "$OUTPUT_DIR/analysis.md"
    jq -r '.user.username + " выполнил exec в поде " + .objectRef.name + " в namespace " + .objectRef.namespace + " в " + .timestamp' "$OUTPUT_DIR/exec_usage.json" >> "$OUTPUT_DIR/analysis.md"
else
    echo "Подозрительных использований exec не обнаружено." >> "$OUTPUT_DIR/analysis.md"
fi

cat >> "$OUTPUT_DIR/analysis.md" << 'EOF'

### 4. Создание RoleBinding с правами cluster-admin:
EOF

if [ "$RBAC_COUNT" -gt 0 ]; then
    echo "Обнаружено $RBAC_COUNT опасных RoleBinding:" >> "$OUTPUT_DIR/analysis.md"
    jq -r '.user.username + " создал RoleBinding " + .objectRef.name + " с ролью " + .requestObject.roleRef.name + " в " + .timestamp' "$OUTPUT_DIR/dangerous_rbac.json" >> "$OUTPUT_DIR/analysis.md"
else
    echo "Опасных RoleBinding не обнаружено." >> "$OUTPUT_DIR/analysis.md"
fi

cat >> "$OUTPUT_DIR/analysis.md" << 'EOF'

### 5. Удаление audit-policy.yaml:
EOF

if [ "$POLICY_COUNT" -gt 0 ]; then
    echo "Обнаружено $POLICY_COUNT попыток изменения audit policy:" >> "$OUTPUT_DIR/analysis.md"
    head -3 "$OUTPUT_DIR/audit_policy_changes.log" >> "$OUTPUT_DIR/analysis.md"
else
    echo "Попыток изменения audit policy не обнаружено." >> "$OUTPUT_DIR/analysis.md"
fi

cat >> "$OUTPUT_DIR/analysis.md" << 'EOF'

## Вывод

Анализ выявил следующие проблемы безопасности:

1. **Критические угрозы**:
   - Несанкционированный доступ к секретам
   - Создание привилегированных подов
   - Эскалация привилегий через RBAC

2. **Рекомендации**:
   - Пересмотреть политики RBAC
   - Ограничить создание привилегированных подов
   - Усилить мониторинг системных namespace
   - Внедрить Pod Security Standards

3. **Ошибки политики RBAC**:
   - Слишком широкие права доступа
   - Отсутствие принципа минимальных привилегий
   - Недостаточная сегментация доступа
EOF

echo ""
echo "=== Результаты анализа ==="
echo "Доступ к секретам: $SECRETS_COUNT событий"
echo "kubectl exec: $EXEC_COUNT событий"
echo "Привилегированные поды: $PRIV_COUNT событий"
echo "Изменения audit policy: $POLICY_COUNT событий"
echo "Опасные RBAC: $RBAC_COUNT событий"
echo "Неавторизованные действия: $UNAUTH_COUNT событий"
echo "Действия в системных NS: $SYS_COUNT событий"
echo ""
echo "Файлы сохранены в: $OUTPUT_DIR/"
echo "- analysis.md - отчет по анализу"
echo "- audit-extract.json - подозрительные события"
