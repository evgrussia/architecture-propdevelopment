#!/bin/bash
###############################################################################
# Скрипт 1: Создание пользователей Kubernetes для PropDevelopment
#
# Создаёт пользователей через сертификаты x509.
# Организация (O) в сертификате соответствует группе Kubernetes.
#
# Пользователи:
#   1. ivanov  — специалист по ИБ       → группа security-admins
#   2. petrov  — DevOps-инженер          → группа devops-team
#   3. sidorov — разработчик (домен ЖКУ) → группа developers
#   4. kozlov  — менеджер                → группа viewers
#
# Предусловия:
#   - Minikube запущен (minikube start)
#   - openssl установлен
#   - kubectl настроен для работы с minikube
###############################################################################

set -euo pipefail

# Директория для хранения сертификатов
CERTS_DIR="./k8s-users-certs"
mkdir -p "${CERTS_DIR}"

# Путь к CA Minikube
MINIKUBE_DIR="${HOME}/.minikube"
CA_CERT="${MINIKUBE_DIR}/ca.crt"
CA_KEY="${MINIKUBE_DIR}/ca.key"

# Проверка наличия CA
if [ ! -f "${CA_CERT}" ] || [ ! -f "${CA_KEY}" ]; then
    echo "ОШИБКА: CA-файлы Minikube не найдены."
    echo "Убедитесь, что Minikube запущен: minikube start"
    exit 1
fi

CLUSTER_NAME="minikube"
CLUSTER_SERVER=$(kubectl config view -o jsonpath='{.clusters[?(@.name=="minikube")].cluster.server}')

###############################################################################
# Функция: создать пользователя с сертификатом и настроить kubeconfig
#
# Аргументы:
#   $1 — имя пользователя (CN)
#   $2 — группа (O в сертификате = группа Kubernetes)
###############################################################################
create_user() {
    local USERNAME=$1
    local GROUP=$2

    echo "========================================="
    echo "Создание пользователя: ${USERNAME}"
    echo "Группа: ${GROUP}"
    echo "========================================="

    # 1. Генерация приватного ключа
    openssl genrsa -out "${CERTS_DIR}/${USERNAME}.key" 2048 2>/dev/null
    echo "[1/5] Приватный ключ создан: ${CERTS_DIR}/${USERNAME}.key"

    # 2. Создание запроса на подпись сертификата (CSR)
    #    CN = имя пользователя, O = группа Kubernetes
    openssl req -new \
        -key "${CERTS_DIR}/${USERNAME}.key" \
        -out "${CERTS_DIR}/${USERNAME}.csr" \
        -subj "/CN=${USERNAME}/O=${GROUP}" \
        2>/dev/null
    echo "[2/5] CSR создан: ${CERTS_DIR}/${USERNAME}.csr"

    # 3. Подпись сертификата с помощью CA Minikube (срок действия — 365 дней)
    openssl x509 -req \
        -in "${CERTS_DIR}/${USERNAME}.csr" \
        -CA "${CA_CERT}" \
        -CAkey "${CA_KEY}" \
        -CAcreateserial \
        -out "${CERTS_DIR}/${USERNAME}.crt" \
        -days 365 \
        2>/dev/null
    echo "[3/5] Сертификат подписан: ${CERTS_DIR}/${USERNAME}.crt"

    # 4. Добавление учётных данных пользователя в kubeconfig
    kubectl config set-credentials "${USERNAME}" \
        --client-certificate="${CERTS_DIR}/${USERNAME}.crt" \
        --client-key="${CERTS_DIR}/${USERNAME}.key" \
        --embed-certs=true
    echo "[4/5] Учётные данные добавлены в kubeconfig"

    # 5. Создание контекста для пользователя
    kubectl config set-context "${USERNAME}-context" \
        --cluster="${CLUSTER_NAME}" \
        --user="${USERNAME}"
    echo "[5/5] Контекст создан: ${USERNAME}-context"

    echo ""
}

###############################################################################
# Создание namespace для доменов
###############################################################################
echo "==========================================="
echo "Создание namespace для доменов PropDevelopment"
echo "==========================================="

kubectl create namespace sales    --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace zhku     --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace finance  --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace data     --dry-run=client -o yaml | kubectl apply -f -

echo "Namespace созданы: sales, zhku, finance, data"
echo ""

###############################################################################
# Создание пользователей
###############################################################################

# Пользователь 1: Специалист по ИБ (привилегированная группа)
create_user "ivanov" "security-admins"

# Пользователь 2: DevOps-инженер (группа настройки кластера)
create_user "petrov" "devops-team"

# Пользователь 3: Разработчик домена ЖКУ (группа разработки)
create_user "sidorov" "developers"

# Пользователь 4: Менеджер операционной команды (группа просмотра)
create_user "kozlov" "viewers"

###############################################################################
# Итоги
###############################################################################
echo "==========================================="
echo "Все пользователи успешно созданы!"
echo ""
echo "Для переключения на пользователя используйте:"
echo "  kubectl config use-context ivanov-context"
echo "  kubectl config use-context petrov-context"
echo "  kubectl config use-context sidorov-context"
echo "  kubectl config use-context kozlov-context"
echo ""
echo "Для возврата к admin-контексту:"
echo "  kubectl config use-context minikube"
echo "==========================================="
