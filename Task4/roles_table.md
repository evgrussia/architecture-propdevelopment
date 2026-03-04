# Таблица ролей и полномочий в Kubernetes для PropDevelopment

## Организационная структура → группы пользователей Kubernetes

| Должность в компании | Домен | Группа Kubernetes | Обоснование |
|----------------------|-------|-------------------|-------------|
| Специалист по ИБ | Все домены | `security-admins` | Единственный ИБ-специалист; нужен полный доступ, включая секреты и RBAC, для проведения аудита безопасности |
| DevOps-инженер | Продажи, ЖКУ, Финансы, Дата | `devops-team` | Настраивает кластер, управляет деплойментами, сервисами и инфраструктурными ресурсами |
| Инженер по эксплуатации | Продажи, ЖКУ, Финансы, Дата | `devops-team` | Эксплуатирует кластер совместно с DevOps |
| Разработчик | Продажи, ЖКУ, Финансы, Дата | `developers` | Деплоит приложения и просматривает логи в namespace своего домена |
| Владелец продукта | Продажи, ЖКУ, Финансы, Дата | `viewers` | Только просмотр состояния сервисов для мониторинга |
| Бизнес-аналитик | Продажи, ЖКУ, Финансы, Дата | `viewers` | Только просмотр состояния сервисов |
| Менеджер (операционная команда) | Продажи, ЖКУ, Финансы, Дата | `viewers` | Только просмотр для контроля операционной деятельности |

---

## Роли и полномочия

### 1. security-admin (ClusterRole) — Привилегированная группа

| Ресурс | get | list | watch | create | update | delete |
|--------|:---:|:----:|:-----:|:------:|:------:|:------:|
| pods | + | + | + | + | + | + |
| deployments | + | + | + | + | + | + |
| services | + | + | + | + | + | + |
| configmaps | + | + | + | + | + | + |
| **secrets** | **+** | **+** | **+** | **+** | **+** | **+** |
| namespaces | + | + | + | + | + | + |
| nodes | + | + | + | — | — | — |
| persistentvolumes | + | + | + | + | + | + |
| persistentvolumeclaims | + | + | + | + | + | + |
| ingresses | + | + | + | + | + | + |
| networkpolicies | + | + | + | + | + | + |
| **roles / clusterroles** | **+** | **+** | **+** | **+** | **+** | **+** |
| **rolebindings / clusterrolebindings** | **+** | **+** | **+** | **+** | **+** | **+** |
| serviceaccounts | + | + | + | + | + | + |
| events | + | + | + | — | — | — |
| pods/log | + | + | — | — | — | — |

**Группа:** `security-admins`
**Тип:** ClusterRole + ClusterRoleBinding (доступ ко всем namespace)
**Пользователи:** Специалист по ИБ

---

### 2. cluster-configurator (ClusterRole) — Группа настройки кластера

| Ресурс | get | list | watch | create | update | delete |
|--------|:---:|:----:|:-----:|:------:|:------:|:------:|
| pods | + | + | + | + | + | + |
| deployments | + | + | + | + | + | + |
| services | + | + | + | + | + | + |
| configmaps | + | + | + | + | + | + |
| **secrets** | **—** | **—** | **—** | **—** | **—** | **—** |
| namespaces | + | + | + | + | — | — |
| nodes | + | + | + | — | — | — |
| persistentvolumes | + | + | + | + | + | + |
| persistentvolumeclaims | + | + | + | + | + | + |
| ingresses | + | + | + | + | + | + |
| networkpolicies | + | + | + | + | + | + |
| roles / clusterroles | — | — | — | — | — | — |
| rolebindings / clusterrolebindings | — | — | — | — | — | — |
| serviceaccounts | + | + | + | + | + | + |
| events | + | + | + | — | — | — |
| pods/log | + | + | — | — | — | — |

**Группа:** `devops-team`
**Тип:** ClusterRole + ClusterRoleBinding (доступ ко всем namespace)
**Пользователи:** DevOps-инженеры, инженеры по эксплуатации

---

### 3. namespace-developer (ClusterRole) — Группа разработки

| Ресурс | get | list | watch | create | update | delete |
|--------|:---:|:----:|:-----:|:------:|:------:|:------:|
| pods | + | + | + | + | + | + |
| deployments | + | + | + | + | + | + |
| services | + | + | + | + | + | + |
| configmaps | + | + | + | + | + | + |
| **secrets** | **—** | **—** | **—** | **—** | **—** | **—** |
| persistentvolumeclaims | + | + | + | + | + | + |
| ingresses | + | + | + | + | + | + |
| events | + | + | + | — | — | — |
| pods/log | + | + | — | — | — | — |

**Группа:** `developers`
**Тип:** ClusterRole + RoleBinding (привязка к конкретным namespace по домену)
**Пользователи:** Разработчики
**Примечание:** Доступ ограничен namespace домена, к которому относится разработчик (sales, zhku, finance, data)

---

### 4. cluster-viewer (ClusterRole) — Группа просмотра

| Ресурс | get | list | watch | create | update | delete |
|--------|:---:|:----:|:-----:|:------:|:------:|:------:|
| pods | + | + | + | — | — | — |
| deployments | + | + | + | — | — | — |
| services | + | + | + | — | — | — |
| configmaps | + | + | + | — | — | — |
| **secrets** | **—** | **—** | **—** | **—** | **—** | **—** |
| namespaces | + | + | + | — | — | — |
| nodes | + | + | + | — | — | — |
| persistentvolumes | + | + | + | — | — | — |
| persistentvolumeclaims | + | + | + | — | — | — |
| ingresses | + | + | + | — | — | — |
| events | + | + | + | — | — | — |
| pods/log | + | + | — | — | — | — |

**Группа:** `viewers`
**Тип:** ClusterRole + ClusterRoleBinding (просмотр всех namespace)
**Пользователи:** Владельцы продуктов, бизнес-аналитики, менеджеры операционной команды

---

## Сводная таблица

| Роль | Группа K8s | Secrets | RBAC | Настройка | Просмотр | Область |
|------|-----------|:-------:|:----:|:---------:|:--------:|---------|
| security-admin | security-admins | + | + | + | + | Весь кластер |
| cluster-configurator | devops-team | — | — | + | + | Весь кластер |
| namespace-developer | developers | — | — | + | + | Namespace домена |
| cluster-viewer | viewers | — | — | — | + | Весь кластер |

## Namespace по доменам

| Namespace | Домен | Системы |
|-----------|-------|---------|
| `sales` | Продажи | Витрина продаж, client-tour-app, client-mart-app, client-crm-app, client-mart-estate-app |
| `zhku` | ЖКУ | Витрина ЖКУ, tenant-core-app, CRM собственников, мобильное приложение, smart-home-integration-service |
| `finance` | Финансы | accountant-service-1, служба каталогов |
| `data` | Дата | Хранилище данных, BI, отчётность |
