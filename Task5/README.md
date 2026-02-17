### Запуск

```bash
minikube delete
minikube start --cni=calico
chmod +x ./apply-policies.sh
chmod +x ./create-services.sh
./create-services.sh
./apply-policies.sh
```

### Проверить ограничения

```bash
kubectl exec front-end-app -n network-policy-demo -- curl -s --connect-timeout 2 http://admin-back-end-api
# Ошибка
```

```bash
kubectl exec admin-front-end -n network-policy-demo -- curl -s --connect-timeout 2 http://admin-back-end-api
# OK
```

```bash
kubectl exec front-end-app -n network-policy-demo -- curl -s --connect-timeout 2 http://back-end-api
# OK
```