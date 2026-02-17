#!/bin/bash

mkdir -p ./certs
cd ./certs

create_user() {
    local username=$1
    local group=$2
    
    openssl genrsa -out ${username}.key 2048
    openssl req -new -key ${username}.key -out ${username}.csr -subj "/CN=${username}/O=${group}"
    openssl x509 -req -in ${username}.csr -CA ~/.minikube/ca.crt -CAkey ~/.minikube/ca.key -CAcreateserial -out ${username}.crt -days 365
    
    kubectl config set-credentials ${username} \
        --client-certificate=${username}.crt \
        --client-key=${username}.key
    
    kubectl config set-context ${username}-context \
        --cluster=minikube \
        --user=${username}
}

create_user "alice-dev" "developers"
create_user "bob-client-admin" "client-services-admins"
create_user "charlie-viewer" "viewers"
create_user "diana-data-admin" "data-services-admins"
create_user "eve-tenant-admin" "tenant-services-admins"
create_user "frank-finance-admin" "finance-services-admins"
create_user "grace-auth-admin" "auth-services-admins"
create_user "henry-dev" "developers"

cd ..
sleep 10000
