#!/usr/bin/env bash
# Prepare SonarQube : mot de passe, projet, jeton range dans les credentials de Jenkins. A lancer en root, apres 02-jenkins.sh.
set -euo pipefail
step() { echo "[$(date +%H:%M:%S)] ==== $*"; }
SRC="$(cd "$(dirname "$0")/.." && pwd)"
SECRETS=/opt/devops-secrets.env
. $SECRETS
J=http://localhost:8080

step "SonarQube : conteneur avec memoire limitee"
if ! docker ps -a --format '{{.Names}}' | grep -qx sonarqube; then
  docker run -d --name sonarqube --cpus=4 -p 9000:9000 \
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
if ! grep -q SONAR_TOKEN $SECRETS; then
  T=$(curl -sf -u "$A" -X POST "$S/user_tokens/generate" -d name=jenkins -d type=USER_TOKEN | jq -r .token)
  echo "SONAR_TOKEN=$T" >> $SECRETS; echo "jeton SonarQube cree"
fi
. $SECRETS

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
curl -sg -u "admin:$JENKINS_ADMIN_PASSWORD" "$J/api/json?tree=jobs[name]"; echo
step "TERMINE"
