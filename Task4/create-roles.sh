#!/bin/bash
###############################################################################
# Скрипт 2: Создание ролей Kubernetes для PropDevelopment
#
# Создаёт 4 роли (ClusterRole) в соответствии с таблицей ролей:
#   1. security-admin      — полный доступ, включая secrets и RBAC
#   2. cluster-configurator — настройка кластера, без secrets и RBAC
#   3. namespace-developer  — разработка в namespace, без secrets
#   4. cluster-viewer       — только просмотр, без secrets
#
# Предусловия:
#   - Minikube запущен
#   - kubectl настроен (контекст minikube)
###############################################################################

set -euo pipefail

echo "==========================================="
echo "Создание ролей для PropDevelopment"
echo "==========================================="

###############################################################################
# Роль 1: security-admin (Привилегированная)
#
# Специалист по ИБ — полный доступ ко всем ресурсам кластера,
# включая secrets (просмотр секретов) и RBAC (управление ролями).
# Необходим для проведения аудита безопасности.
###############################################################################
echo "[1/4] Создание ClusterRole: security-admin"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: security-admin
  labels:
    app.kubernetes.io/part-of: propdevelopment
    propdevelopment/role-type: privileged
rules:
  # Полный доступ к основным ресурсам
  - apiGroups: [""]
    resources:
      - pods
      - services
      - configmaps
      - secrets
      - namespaces
      - nodes
      - persistentvolumes
      - persistentvolumeclaims
      - serviceaccounts
      - events
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  # Доступ к логам подов
  - apiGroups: [""]
    resources:
      - pods/log
    verbs: ["get", "list"]
  # Полный доступ к apps-ресурсам
  - apiGroups: ["apps"]
    resources:
      - deployments
      - replicasets
      - statefulsets
      - daemonsets
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  # Полный доступ к сетевым ресурсам
  - apiGroups: ["networking.k8s.io"]
    resources:
      - ingresses
      - networkpolicies
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  # Полный доступ к RBAC — ключевое отличие привилегированной группы
  - apiGroups: ["rbac.authorization.k8s.io"]
    resources:
      - roles
      - clusterroles
      - rolebindings
      - clusterrolebindings
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
EOF

echo "   ClusterRole security-admin создана"

###############################################################################
# Роль 2: cluster-configurator (Настройка кластера)
#
# DevOps-инженеры и инженеры по эксплуатации.
# Могут управлять деплойментами, сервисами, сетевыми политиками.
# НЕ имеют доступа к secrets и RBAC.
###############################################################################
echo "[2/4] Создание ClusterRole: cluster-configurator"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: cluster-configurator
  labels:
    app.kubernetes.io/part-of: propdevelopment
    propdevelopment/role-type: configurator
rules:
  # Управление основными ресурсами (без secrets)
  - apiGroups: [""]
    resources:
      - pods
      - services
      - configmaps
      - persistentvolumes
      - persistentvolumeclaims
      - serviceaccounts
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  # Просмотр namespace и nodes
  - apiGroups: [""]
    resources:
      - namespaces
      - nodes
      - events
    verbs: ["get", "list", "watch"]
  # Создание namespace (но не удаление)
  - apiGroups: [""]
    resources:
      - namespaces
    verbs: ["create"]
  # Доступ к логам подов
  - apiGroups: [""]
    resources:
      - pods/log
    verbs: ["get", "list"]
  # Полное управление apps-ресурсами
  - apiGroups: ["apps"]
    resources:
      - deployments
      - replicasets
      - statefulsets
      - daemonsets
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  # Управление сетевыми ресурсами
  - apiGroups: ["networking.k8s.io"]
    resources:
      - ingresses
      - networkpolicies
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  # secrets — ЗАПРЕЩЕНО (не указаны в правилах)
  # rbac — ЗАПРЕЩЕНО (не указаны в правилах)
EOF

echo "   ClusterRole cluster-configurator создана"

###############################################################################
# Роль 3: namespace-developer (Разработка в namespace)
#
# Разработчики — могут деплоить приложения и просматривать логи,
# но только в рамках namespace своего домена.
# НЕ имеют доступа к secrets, RBAC, nodes, PV.
###############################################################################
echo "[3/4] Создание ClusterRole: namespace-developer"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: namespace-developer
  labels:
    app.kubernetes.io/part-of: propdevelopment
    propdevelopment/role-type: developer
rules:
  # Управление подами, сервисами, configmaps в namespace
  - apiGroups: [""]
    resources:
      - pods
      - services
      - configmaps
      - persistentvolumeclaims
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  # Просмотр событий
  - apiGroups: [""]
    resources:
      - events
    verbs: ["get", "list", "watch"]
  # Доступ к логам подов
  - apiGroups: [""]
    resources:
      - pods/log
    verbs: ["get", "list"]
  # Управление деплойментами
  - apiGroups: ["apps"]
    resources:
      - deployments
      - replicasets
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  # Управление ingresses
  - apiGroups: ["networking.k8s.io"]
    resources:
      - ingresses
    verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
  # secrets — ЗАПРЕЩЕНО
  # nodes, namespaces, PV, networkpolicies, RBAC — ЗАПРЕЩЕНО
EOF

echo "   ClusterRole namespace-developer создана"

###############################################################################
# Роль 4: cluster-viewer (Только просмотр)
#
# Менеджеры, бизнес-аналитики, владельцы продуктов.
# Только просмотр ресурсов для мониторинга состояния сервисов.
# НЕ имеют доступа к secrets.
###############################################################################
echo "[4/4] Создание ClusterRole: cluster-viewer"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: cluster-viewer
  labels:
    app.kubernetes.io/part-of: propdevelopment
    propdevelopment/role-type: viewer
rules:
  # Просмотр основных ресурсов (без secrets)
  - apiGroups: [""]
    resources:
      - pods
      - services
      - configmaps
      - namespaces
      - nodes
      - persistentvolumes
      - persistentvolumeclaims
      - events
    verbs: ["get", "list", "watch"]
  # Просмотр логов подов
  - apiGroups: [""]
    resources:
      - pods/log
    verbs: ["get", "list"]
  # Просмотр apps-ресурсов
  - apiGroups: ["apps"]
    resources:
      - deployments
      - replicasets
      - statefulsets
      - daemonsets
    verbs: ["get", "list", "watch"]
  # Просмотр сетевых ресурсов
  - apiGroups: ["networking.k8s.io"]
    resources:
      - ingresses
      - networkpolicies
    verbs: ["get", "list", "watch"]
  # secrets — ЗАПРЕЩЕНО
  # Любые мутирующие операции — ЗАПРЕЩЕНЫ
EOF

echo "   ClusterRole cluster-viewer создана"

###############################################################################
# Итоги
###############################################################################
echo ""
echo "==========================================="
echo "Все роли успешно созданы!"
echo ""
echo "Проверка:"
echo "  kubectl get clusterroles -l app.kubernetes.io/part-of=propdevelopment"
echo "==========================================="
