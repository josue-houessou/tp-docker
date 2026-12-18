# TP Docker – WordPress + MySQL

Auteur : Josué Houessou – EPSI Toulouse

## Niveau 1 : Novice – WordPress + MySQL en CLI

### 1. Vérifier l'installation de Docker

On vérifie que Docker est installé et on affiche sa version.

```bash
docker --version
```

![Version de Docker](screenshots/01-docker-version.png)

### 2. Tester Docker avec hello-world

On lance un conteneur de test. Docker ne trouve pas l'image en local, il la télécharge depuis Docker Hub (pull), crée le conteneur et l'exécute. Le message « Hello from Docker! » confirme que tout fonctionne.

```bash
docker run hello-world
```

![Test hello-world](screenshots/02-hello-world.png)

### 3. Créer un réseau Docker dédié

On crée un réseau de type bridge nommé `wp-network`. Les conteneurs branchés dessus pourront communiquer entre eux en utilisant leur nom grâce au DNS interne de Docker : WordPress joindra MySQL via le nom `db`, sans avoir besoin de connaître son adresse IP.

```bash
docker network create wp-network
```

![Création du réseau](screenshots/03-network-create.png)

On vérifie que le réseau a bien été créé :

```bash
docker network ls
```

![Liste des réseaux](screenshots/04-network-ls.png)