Step 1)
Use the below commands to install kubectl::::
	sudo apt update
	sudo apt install -y curl apt-transport-https gnupg

	curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
	kubectl version --client

Step 2)
Use the below command to Install minikube:::::
	curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube
	minikube version

Step 4)
Use the below command to start stop and delete the kubernetes cluster::
To start:: minikube start (if you have docker already installed)
	   minikube start --driver=docker (if docker is not installed)

To stop:  minikube stop
To delete: minikube delete


step 3)
verify the cluster (minikube and kubectl) using below command:::
	kubectl get nodes
	minikube status

Step 4)
To install the dashboard use the below command:
	minikube dashboard




