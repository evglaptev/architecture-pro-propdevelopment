#!/bin/bash

echo "=== Валидация конфигурации безопасности ==="

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Проверка установки Gatekeeper
echo -e "${BLUE}1. Проверка OPA Gatekeeper...${NC}"
if kubectl get namespace gatekeeper-system >/dev/null 2>&1; then
    echo -e "   ${GREEN}✓ Gatekeeper установлен${NC}"
    
    # Проверка подов Gatekeeper
    GATEKEEPER_PODS=$(kubectl get pods -n gatekeeper-system --no-headers | wc -l)
    RUNNING_PODS=$(kubectl get pods -n gatekeeper-system --no-headers | grep Running | wc -l)
    echo "   Поды Gatekeeper: $RUNNING_PODS/$GATEKEEPER_PODS запущены"
else
    echo -e "   ${RED}✗ Gatekeeper не установлен${NC}"
    echo "   Установка Gatekeeper..."
    kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.14/deploy/gatekeeper.yaml
    echo "   Ожидание готовности Gatekeeper..."
    kubectl wait --for=condition=Ready pod -l control-plane=controller-manager -n gatekeeper-system --timeout=300s
fi

echo -e "\n${BLUE}2. Применение Constraint Templates...${NC}"
kubectl apply -f gatekeeper/constraint-templates/
sleep 5

echo -e "\n${BLUE}3. Применение Constraints...${NC}"
kubectl apply -f gatekeeper/constraints/
sleep 5

echo -e "\n${BLUE}4. Проверка Constraint Templates...${NC}"
kubectl get constrainttemplates
echo ""

echo -e "${BLUE}5. Проверка Constraints...${NC}"
kubectl get constraints
echo ""

echo -e "${BLUE}6. Проверка статуса Constraints...${NC}"
echo "Privileged constraint:"
kubectl get k8srequiredprivileged must-not-be-privileged -o jsonpath='{.status.totalViolations}' 2>/dev/null && echo " нарушений"

echo "HostPath constraint:"
kubectl get k8srequiredhostpath must-not-use-hostpath -o jsonpath='{.status.totalViolations}' 2>/dev/null && echo " нарушений"

echo "RunAsNonRoot constraint:"
kubectl get k8srequiredrunasnonroot must-run-as-nonroot -o jsonpath='{.status.totalViolations}' 2>/dev/null && echo " нарушений"

echo -e "\n${BLUE}7. Тестирование политик Gatekeeper...${NC}"

# Создаем временный файл для тестирования
cat > /tmp/test-privileged.yaml << EOF
apiVersion: v1
kind: Pod
metadata:
  name: test-privileged
  namespace: audit-zone
spec:
  containers:
  - name: test
    image: alpine
    securityContext:
      privileged: true
EOF

echo -n "   Тест privileged constraint: "
if kubectl apply -f /tmp/test-privileged.yaml 2>/dev/null; then
    echo -e "${RED}FAILED (под создался)${NC}"
    kubectl delete pod test-privileged -n audit-zone --ignore-not-found
else
    echo -e "${GREEN}PASSED (под заблокирован)${NC}"
fi

# Создаем тест для hostPath
cat > /tmp/test-hostpath.yaml << EOF
apiVersion: v1
kind: Pod
metadata:
  name: test-hostpath
  namespace: audit-zone
spec:
  containers:
  - name: test
    image: alpine
    securityContext:
      runAsNonRoot: true
      runAsUser: 1000
      readOnlyRootFilesystem: true
  volumes:
  - name: host-vol
    hostPath:
      path: /tmp
EOF

echo -n "   Тест hostPath constraint: "
if kubectl apply -f /tmp/test-hostpath.yaml 2>/dev/null; then
    echo -e "${RED}FAILED (под создался)${NC}"
    kubectl delete pod test-hostpath -n audit-zone --ignore-not-found
else
    echo -e "${GREEN}PASSED (под заблокирован)${NC}"
fi

# Создаем тест для root user
cat > /tmp/test-root.yaml << EOF
apiVersion: v1
kind: Pod
metadata:
  name: test-root
  namespace: audit-zone
spec:
  containers:
  - name: test
    image: alpine
    securityContext:
      runAsUser: 0
      runAsNonRoot: false
EOF

echo -n "   Тест runAsNonRoot constraint: "
if kubectl apply -f /tmp/test-root.yaml 2>/dev/null; then
    echo -e "${RED}FAILED (под создался)${NC}"
    kubectl delete pod test-root -n audit-zone --ignore-not-found
else
    echo -e "${GREEN}PASSED (под заблокирован)${NC}"
fi

# Очистка временных файлов
rm -f /tmp/test-*.yaml

echo -e "\n${BLUE}8. Проверка нарушений в реальном времени...${NC}"
kubectl get k8srequiredprivileged,k8srequiredhostpath,k8srequiredrunasnonroot -A
#!/bin/bash

echo "=== Валидация конфигурации безопасности ==="

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Проверка установки Gatekeeper
echo -e "${BLUE}1. Проверка OPA Gatekeeper...${NC}"
if kubectl get namespace gatekeeper-system >/dev/null 2>&1; then
    echo -e "   ${GREEN}✓ Gatekeeper установлен${NC}"
    
    # Проверка подов Gatekeeper
    GATEKEEPER_PODS=$(kubectl get pods -n gatekeeper-system --no-headers | wc -l)
    RUNNING_PODS=$(kubectl get pods -n gatekeeper-system --no-headers | grep Running | wc -l)
    echo "   Поды Gatekeeper: $RUNNING_PODS/$GATEKEEPER_PODS запущены"
else
    echo -e "   ${RED}✗ Gatekeeper не установлен${NC}"
    echo "   Установка Gatekeeper..."
    kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.14/deploy/gatekeeper.yaml
    echo "   Ожидание готовности Gatekeeper..."
    kubectl wait --for=condition=Ready pod -l control-plane=controller-manager -n gatekeeper-system --timeout=300s
fi

echo -e "\n${BLUE}2. Применение Constraint Templates...${NC}"
kubectl apply -f gatekeeper/constraint-templates/
sleep 5

echo -e "\n${BLUE}3. Применение Constraints...${NC}"
kubectl apply -f gatekeeper/constraints/
sleep 5

echo -e "\n${BLUE}4. Проверка Constraint Templates...${NC}"
kubectl get constrainttemplates
echo ""

echo -e "${BLUE}5. Проверка Constraints...${NC}"
kubectl get constraints
echo ""

echo -e "${BLUE}6. Проверка статуса Constraints...${NC}"
echo "Privileged constraint:"
kubectl get k8srequiredprivileged must-not-be-privileged -o jsonpath='{.status.totalViolations}' 2>/dev/null && echo " нарушений"

echo "HostPath constraint:"
kubectl get k8srequiredhostpath must-not-use-hostpath -o jsonpath='{.status.totalViolations}' 2>/dev/null && echo " нарушений"

echo "RunAsNonRoot constraint:"
kubectl get k8srequiredrunasnonroot must-run-as-nonroot -o jsonpath='{.status.totalViolations}' 2>/dev/null && echo " нарушений"

echo -e "\n${BLUE}7. Тестирование политик Gatekeeper...${NC}"

# Создаем временный файл для тестирования
cat > /tmp/test-privileged.yaml << EOF
apiVersion: v1
kind: Pod
metadata:
  name: test-privileged
  namespace: audit-zone
spec:
  containers:
  - name: test
    image: alpine
    securityContext:
      privileged: true
EOF

echo -n "   Тест privileged constraint: "
if kubectl apply -f /tmp/test-privileged.yaml 2>/dev/null; then
    echo -e "${RED}FAILED (под создался)${NC}"
    kubectl delete pod test-privileged -n audit-zone --ignore-not-found
else
    echo -e "${GREEN}PASSED (под заблокирован)${NC}"
fi

# Создаем тест для hostPath
cat > /tmp/test-hostpath.yaml << EOF
apiVersion: v1
kind: Pod
metadata:
  name: test-hostpath
  namespace: audit-zone
spec:
  containers:
  - name: test
    image: alpine
    securityContext:
      runAsNonRoot: true
      runAsUser: 1000
      readOnlyRootFilesystem: true
  volumes:
  - name: host-vol
    hostPath:
      path: /tmp
EOF

echo -n "   Тест hostPath constraint: "
if kubectl apply -f /tmp/test-hostpath.yaml 2>/dev/null; then
    echo -e "${RED}FAILED (под создался)${NC}"
    kubectl delete pod test-hostpath -n audit-zone --ignore-not-found
else
    echo -e "${GREEN}PASSED (под заблокирован)${NC}"
fi

# Создаем тест для root user
cat > /tmp/test-root.yaml << EOF
apiVersion: v1
kind: Pod
metadata:
  name: test-root
  namespace: audit-zone
spec:
  containers:
  - name: test
    image: alpine
    securityContext:
      runAsUser: 0
      runAsNonRoot: false
EOF

echo -n "   Тест runAsNonRoot constraint: "
if kubectl apply -f /tmp/test-root.yaml 2>/dev/null; then
    echo -e "${RED}FAILED (под создался)${NC}"
    kubectl delete pod test-root -n audit-zone --ignore-not-found
else
    echo -e "${GREEN}PASSED (под заблокирован)${NC}"
fi

# Очистка временных файлов
rm -f /tmp/test-*.yaml

echo -e "\n${BLUE}8. Проверка нарушений в реальном времени...${NC}"
kubectl get k8srequiredprivileged,k8srequiredhostpath,k8srequiredrunasnonroot -A
