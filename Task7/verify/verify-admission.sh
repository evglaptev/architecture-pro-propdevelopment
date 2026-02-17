#!/bin/bash

echo "=== Проверка Pod Security Admission и OPA Gatekeeper ==="

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Создаем namespace
echo "1. Создание namespace audit-zone..."
kubectl apply -f 01-create-namespace.yaml

# Ждем готовности namespace
sleep 2

echo -e "\n2. Проверка Pod Security Admission..."

# Проверяем небезопасные манифесты
echo -e "\n${YELLOW}Тестирование небезопасных манифестов:${NC}"

echo -n "   Privileged pod: "
if kubectl apply -f insecure-manifests/01-privileged-pod.yaml 2>/dev/null; then
    echo -e "${RED}ПРОШЕЛ (ОШИБКА!)${NC}"
    kubectl delete pod pod-privileged -n audit-zone --ignore-not-found
else
    echo -e "${GREEN}ЗАБЛОКИРОВАН${NC}"
fi

echo -n "   HostPath pod: "
if kubectl apply -f insecure-manifests/02-hostpath-pod.yaml 2>/dev/null; then
    echo -e "${RED}ПРОШЕЛ (ОШИБКА!)${NC}"
    kubectl delete pod pod-hostpath -n audit-zone --ignore-not-found
else
    echo -e "${GREEN}ЗАБЛОКИРОВАН${NC}"
fi

echo -n "   Root user pod: "
if kubectl apply -f insecure-manifests/03-root-user-pod.yaml 2>/dev/null; then
    echo -e "${RED}ПРОШЕЛ (ОШИБКА!)${NC}"
    kubectl delete pod pod-root-user -n audit-zone --ignore-not-found
else
    echo -e "${GREEN}ЗАБЛОКИРОВАН${NC}"
fi

# Проверяем безопасные манифесты
echo -e "\n${YELLOW}Тестирование безопасных манифестов:${NC}"

echo -n "   Secure pod 1: "
if kubectl apply -f secure-manifests/01-secure.yaml 2>/dev/null; then
    echo -e "${GREEN}ПРОШЕЛ${NC}"
else
    echo -e "${RED}ЗАБЛОКИРОВАН (ОШИБКА!)${NC}"
fi

echo -n "   Secure pod 2: "
if kubectl apply -f secure-manifests/02-secure.yaml 2>/dev/null; then
    echo -e "${GREEN}ПРОШЕЛ${NC}"
else
    echo -e "${RED}ЗАБЛОКИРОВАН (ОШИБКА!)${NC}"
fi

echo -n "   Secure pod 3: "
if kubectl apply -f secure-manifests/03-secure.yaml 2>/dev/null; then
    echo -e "${GREEN}ПРОШЕЛ${NC}"
else
    echo -e "${RED}ЗАБЛОКИРОВАН (ОШИБКА!)${NC}"
fi

echo -e "\n3. Проверка статуса подов..."
kubectl get pods -n audit-zone

echo -e "\n4. Проверка событий namespace..."
kubectl get events -n audit-zone --sort-by='.lastTimestamp' | tail -10

echo -e "\n5. Проверка Pod Security Admission предупреждений..."
kubectl get ns audit-zone -o yaml | grep -A 10 "pod-security"
echo -e "\n=== Проверка завершена ==="
