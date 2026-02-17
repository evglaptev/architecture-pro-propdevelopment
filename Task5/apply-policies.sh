#!/bin/bash

kubectl apply -f ./default-deny-all.yml
kubectl apply -f ./non-admin-api-allow.yml
kubectl apply -f ./admin-api-allow.yml

echo "Policies applied. Check:"
kubectl get networkpolicies

  ##  kubectl run test-$RANDOM --rm -i -t --image=alpine -- sh
   ## / # wget -qO- --timeout=2 http://apiserver