#!/usr/bin/env bash
# Installe la chaine DevOps sur Ubuntu 22.04 (WSL 2). Relancable sans risque. A lancer en root.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
step() { echo "[$(date +%H:%M:%S)] ==== $*"; }

step "1/7 Reglages noyau exiges par SonarQube (Elasticsearch)"
cat > /etc/sysctl.d/99-devops.conf <<'CONF'
vm.max_map_count=524288
vm.swappiness=30
fs.inotify.max_user_instances=512
# Garde de la memoire libre et non morcelee : sinon WSL refuse parfois les connexions depuis Windows
vm.min_free_kbytes=262144
vm.compaction_proactiveness=60
vm.watermark_scale_factor=200
CONF
sysctl -q -p /etc/sysctl.d/99-devops.conf || true

step "2/7 Paquets de base et Java 21"
apt-get update -qq
apt-get install -y -qq ca-certificates curl gnupg git unzip jq fontconfig openjdk-21-jdk-headless >/dev/null
java -version 2>&1 | sed -n 1p

step "3/7 Maven 3.9.16"
if [ ! -x /opt/maven/bin/mvn ]; then
  curl -fsSL --retry 20 --retry-all-errors -C - -o /tmp/maven.zip https://repo.maven.apache.org/maven2/org/apache/maven/apache-maven/3.9.16/apache-maven-3.9.16-bin.zip
  unzip -q -o /tmp/maven.zip -d /opt && ln -sfn /opt/apache-maven-3.9.16 /opt/maven
  ln -sf /opt/maven/bin/mvn /usr/local/bin/mvn
fi

step "4/7 Docker et Docker Compose"
apt-get install -y -qq docker.io docker-compose-v2 docker-buildx >/dev/null
systemctl enable --now docker
usermod -aG docker ali
docker --version

step "5/7 Jenkins LTS"
install -d -m 0755 /etc/apt/keyrings
curl -fsSL --retry 10 --retry-all-errors -o /etc/apt/keyrings/jenkins-keyring.asc https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" > /etc/apt/sources.list.d/jenkins.list
apt-get update -qq
for t in 1 2 3 4 5; do apt-get install -y -qq jenkins >/dev/null && break || sleep 5; done
usermod -aG docker jenkins
dpkg-query -W -f='jenkins ${Version}\n' jenkins

step "6/7 kubectl et Minikube"
if [ ! -x /usr/local/bin/kubectl ]; then
  V=$(curl -fsSL --retry 10 https://dl.k8s.io/release/stable.txt)
  curl -fsSL --retry 20 --retry-all-errors -o /tmp/kubectl "https://dl.k8s.io/release/${V}/bin/linux/amd64/kubectl"
  echo "$(curl -fsSL https://dl.k8s.io/release/${V}/bin/linux/amd64/kubectl.sha256)  /tmp/kubectl" | sha256sum -c -
  install -m 755 /tmp/kubectl /usr/local/bin/kubectl
fi
if [ ! -x /usr/local/bin/minikube ]; then
  curl -fsSL --retry 20 --retry-all-errors -o /tmp/minikube https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
  install -m 755 /tmp/minikube /usr/local/bin/minikube
fi

step "7/7 Images Docker"
for img in sonarqube:community mysql:8.0 eclipse-temurin:17-jre-alpine nginx:alpine node:22-alpine busybox:1.36 \
           prom/prometheus:latest prom/alertmanager:latest prom/node-exporter:latest axllent/mailpit:latest \
           grafana/grafana:latest aquasec/trivy:latest; do
  for t in 1 2 3 4 5 6; do docker pull -q "$img" >/dev/null && break || { echo "nouvel essai $img"; sleep 5; }; done
  echo "[$(date +%H:%M:%S)] image ok : $img"
done
step "TERMINE"
