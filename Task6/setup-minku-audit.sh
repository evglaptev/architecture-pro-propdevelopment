#!/bin/bash

minikube delete

mkdir -p ~/.minikube/files/etc/kubernetes/

cat <<EOF > ~/.minikube/files/etc/ssl/certs/audit-policy.yaml
apiVersion: audit.k8s.io/v1
kind: Policy
rules:
  - level: RequestResponse
    verbs: ["create", "delete", "update", "patch", "get", "list"]
    resources:
      - group: ""
        resources: ["pods", "secrets", "configmaps", "serviceaccounts", "roles", "rolebindings"]
  - level: Metadata
    resources:
      - group: ""
        resources: ["*"]
EOF

echo "Start minikube"
minikube start \
  --extra-config=apiserver.audit-log-path=/var/lib/minikube/logs/audit.log \
  --extra-config=apiserver.audit-policy-file=/etc/ssl/certs/audit-policy.yaml

echo "Copy overriden kube-apiserver.yaml config to minikube"
minikube cp ./overrides/kube-apiserver.yaml minikube:/etc/kubernetes/manifests/kube-apiserver.yaml
echo "Minikube is going to be restarted. Wait for 60sec..."

sleep 60
echo "Check if file exists"
minikube ssh -- "sudo ls -la /var/lib/minikube/logs/audit.log "
