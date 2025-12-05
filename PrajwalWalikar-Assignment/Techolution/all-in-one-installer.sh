#!/bin/bash

echo "Checking prerequisites..."

if ! command -v kubectl &> /dev/null
then
    echo "kubectl not found. Installing..."
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    chmod +x kubectl
    sudo mv kubectl /usr/local/bin/
else
    echo "kubectl found."
fi

if ! command -v minikube &> /dev/null
then
    echo "Minikube not found. Installing..."
    curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
    sudo install minikube-linux-amd64 /usr/local/bin/minikube
else
    echo "Minikube found."
fi

if ! command -v helm &> /dev/null
then
    echo "Helm not found. Installing..."
    curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
else
    echo "Helm found."
fi

echo "Starting Minikube..."
minikube start --driver=docker

minikube addons enable metrics-server

NAMESPACE="flaskapp"
kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -

echo "Deploying Flask app..."
kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: flask-hello
  namespace: $NAMESPACE
spec:
  replicas: 1
  selector:
    matchLabels:
      app: flask-hello
  template:
    metadata:
      labels:
        app: flask-hello
    spec:
      containers:
      - name: flask-hello
        image: prajwalwalikar07/flask-hello:v1
        ports:
        - containerPort: 5000
        resources:
          requests:
            cpu: "500m"
            memory: "500Mi"
          limits:
            cpu: "500m"
            memory: "500Mi"
EOF

kubectl apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: flask-hello
  namespace: $NAMESPACE
spec:
  selector:
    app: flask-hello
  ports:
  - protocol: TCP
    port: 80
    targetPort: 5000
  type: NodePort
EOF

echo "Setting up CPU-based HPA..."
kubectl apply -f - <<EOF
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: flask-hello-hpa
  namespace: $NAMESPACE
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: flask-hello
  minReplicas: 1
  maxReplicas: 3
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 10
EOF

sleep 10

echo "Removing CPU HPA and installing KEDA..."
kubectl delete hpa flask-hello-hpa -n $NAMESPACE

helm repo add kedacore https://kedacore.github.io/charts
helm repo update
kubectl create namespace keda --dry-run=client -o yaml | kubectl apply -f -
helm install keda kedacore/keda --namespace keda --create-namespace

echo "Waiting 20s for KEDA operator to initialize..."
sleep 20

echo "Deploying HTTP-based ScaledObject..."
kubectl apply -f - <<EOF
apiVersion: keda.sh/v1alpha1
kind: ScaledObject
metadata:
  name: flask-http-scaledobject
  namespace: $NAMESPACE
spec:
  scaleTargetRef:
    name: flask-hello
  minReplicaCount: 1
  maxReplicaCount: 3
  cooldownPeriod: 30
  pollingInterval: 5
  triggers:
  - type: external
    metadata:
      scalerAddress: "http://flask-hello.$NAMESPACE.svc.cluster.local:5000/scale-metric"
      threshold: "10"
EOF

echo "Creating Python load test script..."
cat > load_test.py <<'PYTHON'
import requests
import threading
import time
import argparse

parser = argparse.ArgumentParser()
parser.add_argument("--url", required=True)
parser.add_argument("--concurrency", type=int, default=10)
parser.add_argument("--requests", type=int, default=50)
args = parser.parse_args()

responses = []

def make_request(i):
    start = time.time()
    try:
        r = requests.get(args.url)
        elapsed = time.time() - start
        responses.append((r.status_code, elapsed))
    except:
        responses.append((0, 0))

threads = []
for i in range(args.requests):
    t = threading.Thread(target=make_request, args=(i,))
    threads.append(t)
    t.start()
    if len(threads) >= args.concurrency:
        for th in threads:
            th.join()
        threads = []

for th in threads:
    th.join()

for status, elapsed in responses:
    print(f"Status: {status}, Time: {elapsed:.2f}s")
PYTHON

echo "Load test script created. Run it like:"
echo "python load_test.py --url http://192.168.49.2:30297/ --concurrency 20 --requests 200"

echo "All automation steps completed!"

