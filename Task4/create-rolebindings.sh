#!/bin/bash
###############################################################################
# Скрипт 3: Привязка пользователей к ролям в Kubernetes для PropDevelopment
#
# Создаёт ClusterRoleBinding и RoleBinding для связывания пользователей
# (и их групп) с ролями, определёнными в create-roles.sh.
#
# Привязки:
#   1. security-admins  → security-admin      (ClusterRoleBinding)
#   2. devops-team      → cluster-configurator (ClusterRoleBinding)
#   3. developers       → namespace-developer  (RoleBinding в namespace домена)
#   4. viewers          → cluster-viewer       (ClusterRoleBinding)
#
# Предусловия:
#   - Minikube запущен
#   - Выполнен create-users.sh (созданы пользователи и namespace)
#   - Выполнен create-roles.sh (созданы ClusterRole)
###############################################################################

set -euo pipefail

echo "==========================================="
echo "Привязка пользователей к ролям"
echo "==========================================="

###############################################################################
# Привязка 1: security-admins → security-admin
#
# ClusterRoleBinding — привязка по группе.
# Все пользователи с O=security-admins в сертификате получают
# полный доступ ко всем ресурсам кластера.
###############################################################################
echo "[1/7] ClusterRoleBinding: security-admins → security-admin"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: security-admins-binding
  labels:
    app.kubernetes.io/part-of: propdevelopment
subjects:
  # Привязка по группе — все пользователи с O=security-admins
  - kind: Group
    name: security-admins
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: security-admin
  apiGroup: rbac.authorization.k8s.io
EOF

echo "   Группа security-admins привязана к роли security-admin (весь кластер)"

###############################################################################
# Привязка 2: devops-team → cluster-configurator
#
# ClusterRoleBinding — привязка по группе.
# DevOps-инженеры и инженеры по эксплуатации могут настраивать кластер.
###############################################################################
echo "[2/7] ClusterRoleBinding: devops-team → cluster-configurator"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: devops-team-binding
  labels:
    app.kubernetes.io/part-of: propdevelopment
subjects:
  - kind: Group
    name: devops-team
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: cluster-configurator
  apiGroup: rbac.authorization.k8s.io
EOF

echo "   Группа devops-team привязана к роли cluster-configurator (весь кластер)"

###############################################################################
# Привязки 3–6: developers → namespace-developer
#
# RoleBinding в каждом namespace домена.
# Разработчики получают доступ только к namespace своего домена.
# Используется привязка по группе developers.
# Дополнительно привязан конкретный пользователь sidorov к namespace zhku.
###############################################################################
echo "[3/7] RoleBinding: developers → namespace-developer (namespace: sales)"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developers-binding
  namespace: sales
  labels:
    app.kubernetes.io/part-of: propdevelopment
subjects:
  - kind: Group
    name: developers
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: namespace-developer
  apiGroup: rbac.authorization.k8s.io
EOF

echo "   Группа developers привязана к namespace sales"

echo "[4/7] RoleBinding: developers → namespace-developer (namespace: zhku)"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developers-binding
  namespace: zhku
  labels:
    app.kubernetes.io/part-of: propdevelopment
subjects:
  - kind: Group
    name: developers
    apiGroup: rbac.authorization.k8s.io
  # Дополнительно: конкретный пользователь sidorov привязан к namespace zhku
  - kind: User
    name: sidorov
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: namespace-developer
  apiGroup: rbac.authorization.k8s.io
EOF

echo "   Группа developers + пользователь sidorov привязаны к namespace zhku"

echo "[5/7] RoleBinding: developers → namespace-developer (namespace: finance)"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developers-binding
  namespace: finance
  labels:
    app.kubernetes.io/part-of: propdevelopment
subjects:
  - kind: Group
    name: developers
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: namespace-developer
  apiGroup: rbac.authorization.k8s.io
EOF

echo "   Группа developers привязана к namespace finance"

echo "[6/7] RoleBinding: developers → namespace-developer (namespace: data)"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developers-binding
  namespace: data
  labels:
    app.kubernetes.io/part-of: propdevelopment
subjects:
  - kind: Group
    name: developers
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: namespace-developer
  apiGroup: rbac.authorization.k8s.io
EOF

echo "   Группа developers привязана к namespace data"

###############################################################################
# Привязка 7: viewers → cluster-viewer
#
# ClusterRoleBinding — привязка по группе.
# Менеджеры, бизнес-аналитики, владельцы продуктов —
# только просмотр ресурсов во всех namespace.
###############################################################################
echo "[7/7] ClusterRoleBinding: viewers → cluster-viewer"

kubectl apply -f - <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: viewers-binding
  labels:
    app.kubernetes.io/part-of: propdevelopment
subjects:
  - kind: Group
    name: viewers
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: cluster-viewer
  apiGroup: rbac.authorization.k8s.io
EOF

echo "   Группа viewers привязана к роли cluster-viewer (весь кластер)"

###############################################################################
# Итоги
###############################################################################
echo ""
echo "==========================================="
echo "Все привязки успешно созданы!"
echo ""
echo "Проверка привязок:"
echo "  kubectl get clusterrolebindings -l app.kubernetes.io/part-of=propdevelopment"
echo "  kubectl get rolebindings -A -l app.kubernetes.io/part-of=propdevelopment"
echo ""
echo "Проверка доступа для конкретного пользователя:"
echo "  kubectl auth can-i --list --as=ivanov"
echo "  kubectl auth can-i get secrets --as=ivanov          # → yes"
echo "  kubectl auth can-i get secrets --as=petrov          # → no"
echo "  kubectl auth can-i create deployments --as=petrov   # → yes"
echo "  kubectl auth can-i create deployments --as=kozlov   # → no"
echo "  kubectl auth can-i get pods --as=kozlov             # → yes"
echo "  kubectl auth can-i get pods -n zhku --as=sidorov    # → yes"
echo "  kubectl auth can-i get secrets -n zhku --as=sidorov # → no"
echo "==========================================="
