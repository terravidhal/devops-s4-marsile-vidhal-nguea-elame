# ============================================================
# Semaine 4 - Script a executer TOI-MEME dans PowerShell, bloc par bloc.
# Colle un bloc, attends qu'il finisse, regarde le resultat, passe au suivant.
# Place-toi d'abord dans le dossier du projet :
#   Set-Location "D:\DCLIC_DEVOPS_07_12_2026\devops-s4-marsile-vidhal-nguea-elame"
# ============================================================

# --- BLOC 1 : verifier virtualisation + Docker ---
docker --version
docker info --format "Type={{.OSType}} | Serveur={{.ServerVersion}}"
docker ps

# --- BLOC 2 : outils (installe seulement ce qui manque) ---
kubectl version --client
minikube version
helm version
terraform version
# Si un outil manque :
# winget install -e --id Kubernetes.kubectl
# winget install -e --id Kubernetes.minikube
# winget install -e --id Helm.Helm
# choco install terraform

# --- BLOC 3 : demarrer le cluster (CPUs/memoire reduits vu la RAM dispo) ---
minikube config set driver docker
minikube start --driver=docker --cpus=2 --memory=3000
minikube status
kubectl config current-context
kubectl get nodes -o wide
kubectl get pods -n kube-system
# >>> CAPTURE OBLIGATOIRE 1 ICI : minikube status + kubectl get nodes (sauvegarde en preuves/01-cluster.png)

# --- BLOC 4 : namespace ---
kubectl apply -f namespace.yaml
kubectl get namespace devops-s4 --show-labels
kubectl config set-context --current --namespace=devops-s4

# --- BLOC 5 : deployer Nginx ---
kubectl apply -f k8s/nginx-deployment.yaml
kubectl apply -f k8s/nginx-service.yaml
kubectl rollout status deployment/nginx-deployment -n devops-s4
kubectl get deployment,replicaset,pods,service -n devops-s4 -o wide

# --- BLOC 6 : acceder a l'appli (garde ce terminal ouvert) ---
kubectl port-forward service/nginx-service 8080:80 -n devops-s4
# Dans un AUTRE PowerShell pendant que celui-ci tourne :
#   Invoke-WebRequest http://localhost:8080 -UseBasicParsing
# >>> CAPTURE OBLIGATOIRE 2 ICI : le terminal port-forward + le navigateur + kubectl get pods (preuves/02-acces-app.png)
# Arrete avec Ctrl+C quand t'as la capture.

# --- BLOC 7 : scaling + self-healing ---
kubectl scale deployment nginx-deployment --replicas=4 -n devops-s4
kubectl get pods -n devops-s4
$Pod = kubectl get pod -n devops-s4 -l app=nginx -o jsonpath="{.items[0].metadata.name}"
kubectl delete pod $Pod -n devops-s4
kubectl get pods -n devops-s4
# Remets a 2 replicas pour la suite :
kubectl scale deployment nginx-deployment --replicas=2 -n devops-s4

# --- BLOC 8 : mise a jour puis rollback ---
kubectl set image deployment/nginx-deployment nginx=nginx:1.27-alpine -n devops-s4
kubectl rollout status deployment/nginx-deployment -n devops-s4
kubectl rollout history deployment/nginx-deployment -n devops-s4
kubectl rollout undo deployment/nginx-deployment -n devops-s4
kubectl rollout status deployment/nginx-deployment -n devops-s4
kubectl describe deployment nginx-deployment -n devops-s4 | Select-String Image

# --- BLOC 9 : panne controlee + diagnostic ---
kubectl set image deployment/nginx-deployment nginx=nginx:image-inexistante -n devops-s4
kubectl get pods -n devops-s4
# note le nom du pod en erreur puis :
#   kubectl describe pod <nom-du-pod> -n devops-s4
kubectl rollout undo deployment/nginx-deployment -n devops-s4
kubectl rollout status deployment/nginx-deployment -n devops-s4

# --- BLOC 10 : metrics + dashboard ---
minikube addons enable metrics-server
kubectl top nodes
kubectl top pods -n devops-s4
# minikube dashboard   (ouvre un navigateur, optionnel)
# >>> CAPTURE OBLIGATOIRE 3 ICI si tu ouvres le dashboard (preuves/03-dashboard.png), sinon capture juste kubectl top

# --- BLOC 11 : Helm ---
helm create helm/nginx-app
# Edite helm/nginx-app/values.yaml : replicaCount: 2, image.repository: nginx, image.tag: "1.25-alpine", service.type: ClusterIP, service.port: 80
helm lint helm/nginx-app
helm upgrade --install nginx-release helm/nginx-app -n devops-s4 --create-namespace
helm list -n devops-s4
helm upgrade nginx-release helm/nginx-app -n devops-s4 --set image.tag=1.27-alpine
helm history nginx-release -n devops-s4
helm rollback nginx-release 1 -n devops-s4

# --- BLOC 12 : Terraform ---
Set-Location terraform
terraform fmt -check
terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
kubectl get namespace iac-demo --show-labels
terraform state list
Set-Location ..

# --- BLOC 13 : nettoyage (a faire en dernier, une fois tout documente) ---
Set-Location terraform
terraform plan -destroy
terraform destroy
Set-Location ..
helm uninstall nginx-release -n devops-s4
kubectl delete -f k8s/nginx-service.yaml
kubectl delete -f k8s/nginx-deployment.yaml
kubectl delete -f namespace.yaml
minikube stop
# minikube delete   (seulement si tu veux supprimer tout le cluster)
