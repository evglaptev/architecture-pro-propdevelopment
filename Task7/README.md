1. Alias для kubectl 

```bash
alias kubectl="minikube kubectl --" 
```

2. Запуск

```bash
minikube delete
minikube start
```

### 1. Установка OPA Gatekeeper

```bash
kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.14/deploy/gatekeeper.yaml
kubectl wait --for=condition=Ready pod -l control-plane=controller-manager -n gatekeeper-system --timeout=300s
```

### 2. Создание namespace с Pod Security Admission

```bash
kubectl apply -f 01-create-namespace.yaml
```

### 3. Настройка OPA Gatekeeper

```bash
kubectl apply -f gatekeeper/constraint-templates/
sleep 10;
kubectl apply -f gatekeeper/constraints/
```

### 4. Проверка работы системы

```bash
chmod +x verify/verify-admission.sh
./verify/verify-admission.sh
```

```bash
chmod +x verify/validate-security.sh
./verify/validate-security.sh
```