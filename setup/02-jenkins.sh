#!/usr/bin/env bash
# Installe les plugins de Jenkins et charge sa configuration (jenkins/jenkins.yaml). A lancer en root.
# Usage : 02-jenkins.sh <url-du-depot-git> <fichier-ou-noter-les-acces>
set -euo pipefail
step() { echo "[$(date +%H:%M:%S)] ==== $*"; }
SRC="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$1"; NOTE="$2"
SECRETS=/opt/devops-secrets.env

step "Mots de passe locaux (generes une seule fois)"
if [ ! -f $SECRETS ]; then
  gen() { echo "Dv$(openssl rand -hex 6)7."; }
  ( umask 077; { echo "JENKINS_ADMIN_PASSWORD=$(gen)"; echo "SONAR_ADMIN_PASSWORD=$(gen)"; echo "GRAFANA_PASSWORD=$(gen)"; } > $SECRETS )
fi
. $SECRETS
cat > "$NOTE" <<CONF
Acces locaux du projet DevOps (ne pas mettre sur GitHub)
Jenkins      http://localhost:8080   admin / $JENKINS_ADMIN_PASSWORD
SonarQube    http://localhost:9000   admin / $SONAR_ADMIN_PASSWORD
Grafana      http://localhost:3000   admin / $GRAFANA_PASSWORD
Prometheus   http://localhost:9090
Alertmanager http://localhost:9093
E-mails      http://localhost:8025
Application  http://localhost:30080     API : http://localhost:30081/entreprises
CONF
( umask 077; echo "GRAFANA_PASSWORD=$GRAFANA_PASSWORD" > "$SRC/monitoring/.env" )

step "Jenkins : plugins"
systemctl stop jenkins || true
if [ ! -f /opt/jpm.jar ]; then
  U=$(curl -fsSL --retry 10 https://api.github.com/repos/jenkinsci/plugin-installation-manager-tool/releases/latest | jq -r '[.assets[].browser_download_url | select(endswith(".jar"))][0]')
  curl -fsSL --retry 20 --retry-all-errors -o /opt/jpm.jar "$U"
fi
install -d -o jenkins -g jenkins /var/lib/jenkins/plugins /var/lib/jenkins/casc
java -jar /opt/jpm.jar --war /usr/share/java/jenkins.war --plugin-file "$SRC/jenkins/plugins.txt" --plugin-download-directory /var/lib/jenkins/plugins 2>&1 | tail -3
chown -R jenkins:jenkins /var/lib/jenkins/plugins
echo "$(ls /var/lib/jenkins/plugins | wc -l) plugins"

step "Jenkins : configuration en code"
install -o jenkins -g jenkins -m 600 "$SRC/jenkins/jenkins.yaml" /var/lib/jenkins/casc/jenkins.yaml
( umask 077; cat > /opt/jenkins.env <<CONF
JENKINS_ADMIN_PASSWORD=$JENKINS_ADMIN_PASSWORD
GIT_REPO_URL=$REPO
CASC_JENKINS_CONFIG=/var/lib/jenkins/casc/jenkins.yaml
CONF
)
mkdir -p /etc/systemd/system/jenkins.service.d
cat > /etc/systemd/system/jenkins.service.d/override.conf <<'CONF'
[Service]
EnvironmentFile=/opt/jenkins.env
Environment="JAVA_OPTS=-Djava.awt.headless=true -Djenkins.install.runSetupWizard=false -Duser.timezone=Africa/Tunis -Xms256m -Xmx640m"
TimeoutStartSec=900
CONF
systemctl daemon-reload
systemctl enable jenkins >/dev/null 2>&1 || true
systemctl restart jenkins
J=http://localhost:8080
for i in $(seq 1 60); do [ "$(curl -s -o /dev/null -w '%{http_code}' $J/login || true)" = 200 ] && break; sleep 5; done
echo "Jenkins repond : $(curl -s -o /dev/null -w '%{http_code}' $J/login)"
step "TERMINE"
