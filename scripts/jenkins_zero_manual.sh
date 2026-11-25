#!/usr/bin/env bash
# set -euo pipefail
export DEBIAN_FRONTEND=noninteractive


echo "installing java..."
sudo apt-get update -qq
sudo apt-get install -qq -y fontconfig openjdk-21-jre
java -version

echo "installing jenkins..."
sudo install -d -m 0755 /etc/apt/keyrings
sudo wget -qO /etc/apt/keyrings/jenkins-keyring.asc \
  https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
  | sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null
sudo apt-get update -qq
sudo apt-get install -qq -y jenkins

echo "writing admin env file..."
sudo install -m 600 /dev/null /etc/jenkins-admin.env
printf 'JENKINS_ADMIN_PASSWORD=%s\n' "admin" \
  | sudo tee /etc/jenkins-admin.env > /dev/null

echo "creating groovy init script..."
sudo install -d -o jenkins -g jenkins /var/lib/jenkins/init.groovy.d
sudo tee /var/lib/jenkins/init.groovy.d/first-run.groovy > /dev/null <<'GROOVY'
import jenkins.model.Jenkins
import jenkins.install.InstallState
import hudson.security.HudsonPrivateSecurityRealm
import hudson.security.FullControlOnceLoggedInAuthorizationStrategy

def j = Jenkins.get()
def realm = new HudsonPrivateSecurityRealm(false)
realm.createAccount("admin", "admin")
j.setSecurityRealm(realm)

def auth = new FullControlOnceLoggedInAuthorizationStrategy()
auth.setAllowAnonymousRead(false)
j.setAuthorizationStrategy(auth)
j.setInstallState(InstallState.INITIAL_SETUP_COMPLETED)
j.save()
GROOVY
sudo chown jenkins:jenkins /var/lib/jenkins/init.groovy.d/first-run.groovy
sudo chmod 600 /var/lib/jenkins/init.groovy.d/first-run.groovy

echo "configuring systemd to load the env file..."
sudo mkdir -p /etc/systemd/system/jenkins.service.d
sudo tee /etc/systemd/system/jenkins.service.d/override.conf > /dev/null <<'EOF'
[Service]
EnvironmentFile=/etc/jenkins-admin.env
EOF

echo "installing jenkins plugins..."
curl -sSL -o /tmp/jenkins-plugin-manager.jar \
  https://github.com/jenkinsci/plugin-installation-manager-tool/releases/download/2.13.2/jenkins-plugin-manager-2.13.2.jar
sudo install -d -o jenkins -g jenkins /var/lib/jenkins/plugins
sudo java -jar /tmp/jenkins-plugin-manager.jar \
  --war /usr/share/java/jenkins.war \
  --plugin-download-directory /var/lib/jenkins/plugins \
  --plugins \
    pipeline-stage-view \
    docker-plugin \
    docker-workflow \
    git-client \
    git \
    aws-credentials  \
    generic-webhook-trigger \
    dependency-check-jenkins-plugin \
    sonar \
    htmlpublisher \
    build-history-manager \
    email-ext
sudo chown -R jenkins:jenkins /var/lib/jenkins/plugins

echo "starting jenkins..."
sudo systemctl daemon-reload
sudo systemctl enable --now jenkins
sudo systemctl restart jenkins

echo "systemctl is-active jenkins ? "
sudo systemctl is-active jenkins
# sudo ufw allow 8080
# sudo ufw reload
