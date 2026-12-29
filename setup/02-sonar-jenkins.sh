#!/usr/bin/env bash
# Configure SonarQube puis Jenkins. Relancable sans risque. A lancer en root.
# Usage : 02-sonar-jenkins.sh <url-du-depot-git> <fichier-ou-noter-les-acces>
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

step "SonarQube : conteneur avec memoire limitee"
if ! docker ps -a --format '{{.Names}}' | grep -qx sonarqube; then
  docker run -d --name sonarqube -p 9000:9000 --add-host host.docker.internal:host-gateway \
    -v sonar-data:/opt/sonarqube/data -v sonar-ext:/opt/sonarqube/extensions \
    -e SONAR_WEB_JAVAOPTS="-Xmx384m -Xms128m" -e SONAR_CE_JAVAOPTS="-Xmx512m -Xms128m" \
    -e SONAR_SEARCH_JAVAOPTS="-Xmx512m -Xms512m" sonarqube:community >/dev/null
fi
bash "$SRC/scripts/sonarqube.sh" start
S=http://localhost:9000/api
if curl -s -u admin:admin $S/authentication/validate | grep -q '"valid":true'; then
  curl -sf -u admin:admin -X POST $S/users/change_password --data-urlencode login=admin --data-urlencode previousPassword=admin --data-urlencode "password=$SONAR_ADMIN_PASSWORD"
  echo "mot de passe SonarQube change"
fi
A="admin:$SONAR_ADMIN_PASSWORD"
curl -s -u "$A" $S/authentication/validate; echo
curl -s -u "$A" -X POST "$S/projects/create" -d project=gestion-projets-backend --data-urlencode "name=Gestion des projets - Back-End" -d mainBranch=main | cut -c1-160; echo
if ! curl -s -u "$A" "$S/webhooks/list" | grep -q sonarqube-webhook; then
  curl -s -u "$A" -X POST "$S/webhooks/create" -d name=jenkins --data-urlencode "url=http://host.docker.internal:8080/sonarqube-webhook/" | cut -c1-200; echo
fi
if ! grep -q SONAR_TOKEN $SECRETS; then
  T=$(curl -sf -u "$A" -X POST "$S/user_tokens/generate" -d name=jenkins -d type=USER_TOKEN | jq -r .token)
  echo "SONAR_TOKEN=$T" >> $SECRETS; echo "jeton SonarQube cree"
fi
. $SECRETS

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

step "Jenkins : jeton SonarQube range dans les credentials"
GR=$(mktemp); chmod 600 $GR
cat > $GR <<CONF
import com.cloudbees.plugins.credentials.*
import com.cloudbees.plugins.credentials.domains.Domain
import org.jenkinsci.plugins.plaincredentials.impl.StringCredentialsImpl
import hudson.util.Secret
def store = SystemCredentialsProvider.getInstance().getStore()
def old = store.getCredentials(Domain.global()).find { it.id == 'sonar-token' }
def c = new StringCredentialsImpl(CredentialsScope.GLOBAL, 'sonar-token', 'Jeton SonarQube', Secret.fromString('$SONAR_TOKEN'))
if (old) { store.updateCredentials(Domain.global(), old, c) } else { store.addCredentials(Domain.global(), c) }
println 'credentials : ' + store.getCredentials(Domain.global()).collect { it.id }
CONF
CJ=$(mktemp); C=$(curl -s -c $CJ -u "admin:$JENKINS_ADMIN_PASSWORD" $J/crumbIssuer/api/json | jq -r .crumb)
curl -s -b $CJ -u "admin:$JENKINS_ADMIN_PASSWORD" -H "Jenkins-Crumb: $C" --data-urlencode "script@$GR" $J/scriptText
rm -f $GR $CJ
curl -s -u "admin:$JENKINS_ADMIN_PASSWORD" "$J/api/json?tree=jobs[name]"; echo
step "TERMINE"
