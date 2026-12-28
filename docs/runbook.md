# Runbook — Orchestration & IaC (Semaine 4)

## 1. Prérequis vérifiés

```
docker --version                 # Docker version 29.6.1
docker info --format "Type={{.OSType}} | Serveur={{.ServerVersion}}"
# Type=linux | Serveur=29.6.1
```
Docker Desktop doit être démarré (moteur Linux) avant toute commande minikube.

## 2. Outils installés

`kubectl` était déjà fourni par Docker Desktop. `minikube`, `helm` et `terraform` ont été installés via `winget` :
```
winget install -e --id Kubernetes.minikube
winget install -e --id Helm.Helm
winget install -e --id Hashicorp.Terraform
```

## 3. Démarrage du cluster

```
minikube config set driver docker
minikube start --driver=docker --cpus=2 --memory=3000
```
> Mémoire réduite à 3000 Mo (au lieu de 4096 recommandés dans le sujet) car le poste ne disposait que de ~3,6 Go de RAM libre au moment du TP. Le cluster a démarré sans problème avec ce réglage.

Vérification : `minikube status` (host/kubelet/apiserver `Running`), `kubectl get nodes` (`minikube` à l'état `Ready`), `kubectl get pods -n kube-system` (tous `Running`). Voir `preuves/01-cluster.png`.

## 4. Namespace et déploiement déclaratif

```
kubectl apply -f namespace.yaml
kubectl config set-context --current --namespace=devops-s4
kubectl apply -f k8s/nginx-deployment.yaml
kubectl apply -f k8s/nginx-service.yaml
kubectl rollout status deployment/nginx-deployment -n devops-s4
```
Résultat : Deployment `2/2` disponibles, ReplicaSet correspondant, Service `nginx-service` en `ClusterIP`.

## 5. Accès à l'application (port-forward)

```
kubectl port-forward service/nginx-service 8081:80 -n devops-s4
Invoke-WebRequest http://localhost:8081 -UseBasicParsing
```
**Difficulté réelle rencontrée** : le port 8080 proposé par le sujet était déjà occupé sur ce poste par un service Oracle `TNSLSNR` préexistant (diagnostiqué via `Get-NetTCPConnection -LocalPort 8080`), provoquant l'erreur `bind: Une seule utilisation de chaque adresse de socket... est habituellement autorisée`. Plutôt que de toucher à ce service tiers, le port a été changé en **8081** pour l'ensemble du TP. Résultat confirmé : `StatusCode 200`, page `Welcome to nginx!`, `kubectl get pods` montre 2 Pods `Running 1/1`. Voir `preuves/02-acces-app.png`.

## 6. Scaling et self-healing

```
kubectl scale deployment nginx-deployment --replicas=4 -n devops-s4
kubectl delete pod <nom-du-pod> -n devops-s4
kubectl get pods -n devops-s4 -w
```
Après suppression d'un Pod, le ReplicaSet en recrée un nouveau immédiatement pour revenir au nombre de répliques souhaité (boucle de réconciliation état réel / état déclaré).

## 7. Mise à jour, rollback, panne contrôlée

```
kubectl set image deployment/nginx-deployment nginx=nginx:1.27-alpine -n devops-s4
kubectl rollout status deployment/nginx-deployment -n devops-s4
kubectl rollout undo deployment/nginx-deployment -n devops-s4
```
Rolling update réussi (bascule progressive, aucune interruption), puis rollback vers `nginx:1.25-alpine` confirmé par `kubectl describe deployment ... | Select-String Image`.

Panne contrôlée :
```
kubectl set image deployment/nginx-deployment nginx=nginx:image-inexistante -n devops-s4
kubectl describe pod <pod-en-erreur> -n devops-s4
```
Le Pod passe par `ErrImagePull` puis `ImagePullBackOff` ; `kubectl describe` affiche l'évènement `Failed to pull image ... not found`. Restauré avec `kubectl rollout undo`.

## 8. Métriques

```
minikube addons enable metrics-server
kubectl top nodes
kubectl top pods -n devops-s4
```
**Point d'attention** : juste après l'activation, `kubectl top` répond `Metrics API not available` et le Pod `metrics-server` affiche des échecs de readiness probe (`connection refused` puis `HTTP 500`) pendant une vingtaine de secondes — le temps que le serveur de métriques termine son démarrage. Une nouvelle tentative après quelques secondes fonctionne normalement. Voir `preuves/03-metrics.png`.

## 9. Packaging Helm

```
helm create helm/nginx-app
# values.yaml : replicaCount: 2, image.repository: nginx, image.tag: "1.25-alpine", service.type: ClusterIP, service.port: 80
helm lint helm/nginx-app
helm upgrade --install nginx-release helm/nginx-app -n devops-s4 --create-namespace
helm upgrade nginx-release helm/nginx-app -n devops-s4 --set image.tag=1.27-alpine
helm history nginx-release -n devops-s4
helm rollback nginx-release 1 -n devops-s4
```
Historique Helm obtenu : révision 1 (install), révision 2 (upgrade 1.27-alpine), révision 3 (rollback vers la révision 1, statut `deployed`).

## 10. Terraform (namespace `iac-demo`)

```
cd terraform
terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
kubectl get namespace iac-demo --show-labels
terraform state list
```
Le plan annonce la création d'un namespace, l'apply le crée effectivement (`kubectl get namespace iac-demo` confirme les labels `managed-by=terraform`), et `terraform state list` liste la ressource gérée.

## 11. Nettoyage

```
terraform destroy          # dans terraform/
helm uninstall nginx-release -n devops-s4
kubectl delete -f k8s/nginx-service.yaml -f k8s/nginx-deployment.yaml -f namespace.yaml
minikube stop
```
`minikube stop` conserve le profil (redémarrage possible plus tard) ; `minikube delete` supprimerait tout le cluster, non utilisé ici pour ne pas perdre l'environnement de travail.
