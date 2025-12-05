PREREQUISITES AND INSTALLATION

Install Docker:
sudo apt update
sudo apt install docker.io -y
sudo usermod -aG docker $USER
newgrp docker

Install kubectl:
curl -LO "https://storage.googleapis.com/kubernetes-release/release/$(curl
 -s https://storage.googleapis.com/kubernetes-release/release/stable.txt)/bin/linux/amd64/kubectl
"
chmod +x kubectl
sudo mv kubectl /usr/local/bin/

Install Minikube:
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64

sudo install minikube-linux-amd64 /usr/local/bin/minikube

Install Helm:
curl https://raw.githubusercontent.com/helm/helm/master/scripts/get-helm-3
 | bash

Install Python dependencies:
sudo apt install python3 python3-pip -y

Verify installations:
docker --version
kubectl version --client
minikube version
helm version
python3 --version

START KUBERNETES CLUSTER

Start Minikube:
minikube start --driver=docker

Enable Metrics Server (required for HPA):
minikube addons enable metrics-server

Verify cluster status:
kubectl get nodes
kubectl cluster-info

CREATE NAMESPACE

kubectl create namespace flaskapp

DEPLOY FLASK APPLICATION

Apply Deployment and Service:
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml

Check running pods:
kubectl get pods -n flaskapp

Access Flask application externally:
minikube service flask-hello -n flaskapp

CPU-BASED AUTOSCALING (Using HPA)

Apply HPA:
kubectl apply -f k8s/hpa.yaml

Observe HPA scaling:
kubectl get hpa -n flaskapp --watch

After testing, remove HPA :
kubectl delete hpa flask-hello-hpa -n flaskapp

INSTALL KEDA

Add KEDA Helm repo:
helm repo add kedacore https://kedacore.github.io/charts

helm repo update

Install KEDA operator:
kubectl create namespace keda
helm install keda kedacore/keda --namespace keda

Verify installation:
kubectl get pods -n keda

ENABLE HTTP-BASED AUTOSCALING USING KEDA

Apply HTTP ScaledObject:
kubectl apply -f k8s/flask-http-scaledobject.yaml

This enables autoscaling based on incoming HTTP traffic to the Flask service.

RUN LOAD TEST 

Run Python load testing script:
python3 load_test.py --url http://192.168.49.2:30297/ --concurrency 20 --requests 200

Check Minikube IP:
minikube ip

Find NodePort:
kubectl get svc -n flaskapp

Watch KEDA scaling pods:
kubectl get pods -n flaskapp --watch

Monitor KEDA operator logs:
kubectl logs -n keda -l app=keda-operator -f
