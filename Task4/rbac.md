| Роль | Группа пользователей | Полномочия в Kubernetes | Namespace доступа |
|------|---------------------|------------------------|-------------------|
| cluster-admin | DevOps, Platform Engineers | Полный доступ ко всем ресурсам кластера | Все namespace |
| client-services-admin | Команда клиентских сервисов | Полный доступ к ресурсам в client-services namespace | client-services |
| tenant-services-admin | Команда ЖКУ сервисов | Полный доступ к ресурсам в tenant-services namespace | tenant-services |
| data-services-admin | Команда данных | Полный доступ к ресурсам в data-services namespace | data-services |
| finance-services-admin | Финансовая команда | Полный доступ к ресурсам в finance-services namespace | finance-services |
| auth-services-admin | Команда безопасности | Полный доступ к ресурсам в auth-services namespace | auth-services |
| developer | Разработчики | Создание, изменение, удаление подов, сервисов, deployments, configmaps | Назначенные namespace |
| viewer | Аналитики, QA, Менеджеры | Только просмотр ресурсов кроме секретов | Все namespace |


### Запуск скриптов

```bash
minikube delete
minikube start
chmod +x ./create-*
chmod +x ./bind-users-roles.sh
./create-users.sh
./create-roles.sh
./bind-users-roles.sh
```