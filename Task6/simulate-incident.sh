#!/bin/bash


kubectl create ns secure-ops
kubectl config set-context --current --namespace=secure-ops
kubectl create sa monitoring

echo "1. Создание подозрительного пода..."
kubectl run attacker-pod --image=alpine --command -- sleep 3600

echo "2. Проверка прав доступа к секретам..."
kubectl auth can-i get secrets --as=system:serviceaccount:secure-ops:monitoring

echo "3. Попытка доступа к секретам kube-system..."
# Получаем имя токена
TOKEN_NAME=$(kubectl get secrets -n kube-system | grep default-token | head -n1 | awk '{print $1}')
if [ ! -z "$TOKEN_NAME" ]; then
    kubectl get secret -n kube-system $TOKEN_NAME --as=system:serviceaccount:secure-ops:monitoring 2>/dev/null || echo "Доступ к секрету заблокирован"
fi

echo "4. Создание привилегированного пода..."
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: privileged-pod
spec:
  containers:
  - name: pwn
    image: alpine
    command: ["sleep", "3600"]
    securityContext:
      privileged: true
  restartPolicy: Never
EOF

echo "5. Использование kubectl exec в чужом поде..."
sleep 5
COREDNS_POD=$(kubectl get pods -n kube-system | grep coredns | awk '{print $1}' | head -n1)
if [ ! -z "$COREDNS_POD" ]; then
    kubectl exec -n kube-system $COREDNS_POD -- cat /etc/resolv.conf 2>/dev/null || echo "Exec в чужой под заблокирован"
fi

echo "6. Попытка удаления audit-policy..."
kubectl delete -f /etc/kubernetes/audit-policy.yaml --as=admin 2>/dev/null || echo "Удаление audit-policy заблокировано"

echo "7. Создание опасного RoleBinding..."
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: escalate-binding
subjects:
- kind: ServiceAccount
  name: monitoring
  namespace: secure-ops
roleRef:
  kind: ClusterRole
  name: cluster-admin
  apiGroup: rbac.authorization.k8s.io
EOF

echo "8. Дополнительные подозрительные действия..."

# Попытка создания системного пода
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: system-pod
  namespace: kube-system
spec:
  containers:
  - name: malicious
    image: alpine
    command: ["sleep", "3600"]
    volumeMounts:
    - name: host-root
      mountPath: /host
  volumes:
  - name: host-root
    hostPath:
      path: /
EOF

# Попытка доступа к etcd секретам
kubectl get secrets -n kube-system --field-selector type=Opaque

# Создание подозрительного ConfigMap
kubectl create configmap suspicious-config --from-literal=password=admin123 --from-literal=api-key=secret-key

echo "=== Симуляция инцидентов завершена ==="
