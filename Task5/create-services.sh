#!/bin/bash

kubectl create namespace network-policy-demo

kubectl config set-context --current --namespace=network-policy-demo

kubectl run front-end-app --image=nginx --labels role=front-end --expose --port 80
kubectl run back-end-api --image=nginx --labels role=back-end-api --expose --port 80
kubectl run admin-front-end --image=nginx --labels role=admin-front-end --expose --port 80
kubectl run admin-back-end-api --image=nginx --labels role=admin-back-end-api --expose --port 80

echo "Services created. Check:"
kubectl get pods --show-labels
kubectl get services
