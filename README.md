# TP Kubernetes local (Minikube), Helm et Terraform — Semaine 4

## Structure
```
namespace.yaml              Namespace devops-s4
k8s/nginx-deployment.yaml   Deployment Nginx (2 replicas, probes, resources)
k8s/nginx-service.yaml      Service ClusterIP
helm/nginx-app/             Chart Helm (genere par helm create, valeurs adaptees)
terraform/main.tf           Namespace iac-demo gere par Terraform
docs/runbook.md             Procedure complete + diagnostic des pannes
docs/retour-experience.md   Retour d'experience
preuves/                    Captures d'ecran
```

## Demarrage rapide
```powershell
minikube start --driver=docker --cpus=2 --memory=3000
kubectl apply -f namespace.yaml
kubectl apply -f k8s/nginx-deployment.yaml -f k8s/nginx-service.yaml
kubectl port-forward service/nginx-service 8081:80 -n devops-s4   # 8080 occupe par un service Oracle local
```
Voir `docs/runbook.md` pour le déroulé complet (toutes les étapes A1 à A15) et le diagnostic des incidents rencontrés.
