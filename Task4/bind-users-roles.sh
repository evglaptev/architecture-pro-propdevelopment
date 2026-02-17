#!/bin/bash

kubectl create rolebinding alice-dev-client-binding \
    --role=developer-role \
    --user=alice-dev \
    --namespace=client-services

kubectl create rolebinding henry-dev-tenant-binding \
    --role=developer-role \
    --user=henry-dev \
    --namespace=tenant-services

kubectl create rolebinding bob-client-admin-binding \
    --role=client-services-admin-role \
    --user=bob-client-admin \
    --namespace=client-services

kubectl create clusterrolebinding charlie-viewer-binding \
    --clusterrole=viewer-role \
    --user=charlie-viewer

kubectl create rolebinding diana-data-admin-binding \
    --role=data-services-admin-role \
    --user=diana-data-admin \
    --namespace=data-services

kubectl create rolebinding eve-tenant-admin-binding \
    --role=tenant-services-admin-role \
    --user=eve-tenant-admin \
    --namespace=tenant-services

kubectl create rolebinding frank-finance-admin-binding \
    --role=finance-services-admin-role \
    --user=frank-finance-admin \
    --namespace=finance-services

kubectl create rolebinding grace-auth-admin-binding \
    --role=auth-services-admin-role \
    --user=grace-auth-admin \
    --namespace=auth-services

kubectl create clusterrolebinding developers-group-binding \
    --clusterrole=viewer-role \
    --group=developers

kubectl create clusterrolebinding viewers-group-binding \
    --clusterrole=viewer-role \
    --group=viewers
