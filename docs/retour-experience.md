# Retour d'expérience — Semaine 4

Cette activité a permis de manipuler un cluster Kubernetes local complet (Minikube sur Docker Desktop), de passer du déploiement déclaratif brut (manifests YAML) à un packaging Helm, puis à une gestion d'infrastructure via Terraform.

Trois points concrets méritent d'être retenus.

**Le conflit de port 8080** s'est reproduit à l'identique de la Semaine 3 : un service Oracle `TNSLSNR` déjà présent sur ce poste occupe ce port en permanence. Plutôt que d'arrêter un service tiers pour les besoins du TP, le choix a été de déplacer tout le port-forward sur 8081 — un rappel qu'un environnement de travail partagé impose de vérifier la disponibilité des ressources avant de les réserver, plutôt que de supposer qu'un port « par défaut » est libre.

**Le démarrage du metrics-server** a montré que l'indisponibilité temporaire d'une API (ici `kubectl top` répondant `Metrics API not available`) n'est pas toujours une erreur de configuration : certains composants ont un délai de démarrage interne (ici une vingtaine de secondes, visible dans les événements `Warning Unhealthy` du Pod) avant de répondre correctement. Savoir lire `kubectl describe pod` pour distinguer un vrai échec d'un simple délai de démarrage est une compétence de diagnostic directement réutilisable en production.

**La panne contrôlée** (déploiement d'une image inexistante) a bien confirmé le mécanisme attendu : le Pod passe par `ErrImagePull` puis se stabilise en `ImagePullBackOff` avec un back-off exponentiel, visible dans les événements. Le `kubectl rollout undo` restaure immédiatement l'état précédent sans intervention manuelle sur les manifests — illustrant concrètement l'intérêt de l'Infrastructure as Code : le dépôt Git reste la source de vérité, et non l'état courant du cluster.

Enfin, la RAM limitée du poste (3,6 Go libres) a imposé de réduire la mémoire allouée au cluster Minikube (3000 Mo au lieu des 4096 recommandés) ; cela n'a posé aucun problème pour une charge aussi légère que deux réplicas Nginx, mais aurait pu devenir bloquant avec une charge de travail plus importante.
