#!/usr/bin/env bash
# Demarre le cluster et donne a Jenkins le droit de l'utiliser. A lancer avec l'utilisateur normal (pas root).
set -euo pipefail
# --ports publie les deux NodePorts du cluster sur la machine : http://localhost:30080 et :30081
minikube start --driver=docker --cpus=2 --memory=2200 --disk-size=20g --ports=30080:30080 --ports=30081:30081
sudo install -d -o jenkins -g jenkins -m 700 /var/lib/jenkins/.kube
kubectl config view --minify --flatten | sudo tee /var/lib/jenkins/.kube/config >/dev/null
sudo chown jenkins:jenkins /var/lib/jenkins/.kube/config && sudo chmod 600 /var/lib/jenkins/.kube/config
kubectl get nodes -o wide
