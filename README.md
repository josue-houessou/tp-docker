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

### 4. Lancer MySQL avec un volume et un mot de passe

On crée d'abord un volume nommé `mysql-data`. Il stocke les données de MySQL en dehors du conteneur : si le conteneur est supprimé, les données sont conservées.

```bash
docker volume create mysql-data
```

![Création du volume MySQL](screenshots/05-volume-create.png)

On lance ensuite MySQL sur le réseau `wp-network`, sous le nom `db`. Les variables d'environnement définissent le mot de passe root et créent automatiquement la base `wordpress` ainsi qu'un utilisateur `wp` dédié. Le volume est monté sur `/var/lib/mysql`, le dossier où MySQL stocke ses données. On utilise un tag fixe (`mysql:8.4`) plutôt que `latest`.

#### Erreur rencontrée n°1 : commande multi-lignes dans le mauvais terminal

![Erreur invalid reference format](screenshots/06-erreur-cmd-backtick.png)

**Pourquoi :** le terminal était l'Invite de commandes (`cmd`) et non PowerShell (le prompt ne commence pas par `PS`). L'accent grave `` ` `` qui permet d'écrire une commande sur plusieurs lignes n'existe que dans PowerShell. Dans `cmd`, chaque ligne a été exécutée séparément : Docker a reçu `` ` `` comme nom d'image (`invalid reference format`), puis `cmd` a essayé d'exécuter `-e` comme une commande (`'-e' n'est pas reconnu`). Aucun conteneur n'a été créé.

**Correction :** repasser dans PowerShell (commande `powershell`) et relancer la même commande.

#### Erreur rencontrée n°2 : échec du téléchargement de l'image

![Erreur de téléchargement](screenshots/07-erreur-telechargement.png)

**Pourquoi :** la commande était correcte, mais pendant le téléchargement des couches de l'image `mysql:8.4`, la connexion internet a été interrompue. Le PC n'a plus réussi à résoudre l'adresse du serveur de Docker Hub (`lookup production.cloudfront.docker.com: no such host`, un échec DNS). L'image étant incomplète, aucun conteneur n'a été créé.

**Correction :** vérifier la connexion internet, puis relancer la même commande. Docker a repris le téléchargement et créé le conteneur.

```powershell
docker run -d --name db --network wp-network `
  -e MYSQL_ROOT_PASSWORD=root123 `
  -e MYSQL_DATABASE=wordpress `
  -e MYSQL_USER=wp `
  -e MYSQL_PASSWORD=pass123 `
  -v mysql-data:/var/lib/mysql `
  mysql:8.4
```

![Lancement de MySQL](screenshots/08-mysql-run.png)

On vérifie que le conteneur tourne :

```bash
docker ps
```

![Conteneur MySQL actif](screenshots/09-mysql-ps.png)

On consulte les logs pour s'assurer que MySQL a terminé son initialisation et accepte les connexions (`ready for connections`) :

```bash
docker logs db
```

![Logs MySQL (début)](screenshots/10a-mysql-logs.png)

![Logs MySQL (fin, ready for connections)](screenshots/10b-mysql-logs.png)

### 5. Lancer WordPress et le connecter à MySQL

On crée un volume dédié à WordPress, nommé `wp-data`. Il conserve les fichiers du site (thèmes, plugins, médias uploadés, `wp-config.php`) stockés dans `/var/www/html`. Les articles eux-mêmes sont enregistrés dans MySQL, donc les deux volumes sont nécessaires pour ne rien perdre.

```bash
docker volume create wp-data
```

![Création du volume WordPress](screenshots/11-wp-volume-create.png)

On lance WordPress sur le même réseau `wp-network` que MySQL. Les variables `WORDPRESS_DB_*` indiquent comment se connecter à la base : `WORDPRESS_DB_HOST=db:3306` utilise le **nom** du conteneur MySQL, que le DNS interne de Docker traduit en adresse IP. L'utilisateur, le mot de passe et le nom de la base correspondent à ceux définis au lancement de MySQL. Le port 80 du conteneur est publié sur le port 3000 de la machine (`-p 3000:80`). On utilise un tag fixe (`wordpress:7.2`).

```powershell
docker run -d --name wordpress --network wp-network `
  -e WORDPRESS_DB_HOST=db:3306 `
  -e WORDPRESS_DB_USER=wp `
  -e WORDPRESS_DB_PASSWORD=pass123 `
  -e WORDPRESS_DB_NAME=wordpress `
  -v wp-data:/var/www/html `
  -p 3000:80 `
  wordpress:7.2
```

![Lancement de WordPress (début)](screenshots/12a-wp-run.png)

![Lancement de WordPress (fin)](screenshots/12b-wp-run.png)

On vérifie que les deux conteneurs tournent. La colonne PORTS montre que WordPress est accessible sur le port 3000 (`0.0.0.0:3000->80/tcp`), alors que MySQL n'est pas publié sur la machine (`3306/tcp` sans redirection) : il n'est joignable que depuis le réseau `wp-network`.

```bash
docker ps
```

![Conteneurs WordPress et MySQL actifs](screenshots/13-wp-ps.png)

### 6. Ouvrir et installer WordPress

On ouvre `http://localhost:3000` dans le navigateur. La requête arrive sur le port 3000 de la machine, que Docker redirige vers le port 80 du conteneur `wordpress`. WordPress se connecte à MySQL via le nom `db`, constate que la base `wordpress` est vide et affiche l'assistant d'installation. On choisit la langue :

![Choix de la langue](screenshots/14-wp-langue.png)

On renseigne les informations du site et du compte administrateur :

![Configuration du site](screenshots/15-wp-config-site.png)

L'installation réussit : WordPress a créé ses tables dans la base MySQL. Ces données sont stockées dans le volume `mysql-data`.

![Installation réussie](screenshots/16-wp-install-ok.png)

On se connecte avec le compte administrateur et on accède au tableau de bord :

![Tableau de bord WordPress](screenshots/17-wp-dashboard.png)

### 7. Créer un article WordPress

On crée un article qui servira de témoin pour vérifier la persistance des données : après la suppression puis la recréation des conteneurs, il devra toujours être présent. On rédige l'article depuis l'éditeur :

![Rédaction de l'article](screenshots/18-wp-article-redaction.png)

Après publication, l'article est enregistré dans la table `wp_posts` de MySQL, donc dans le volume `mysql-data`. Il s'affiche sur le site :

![Article publié](screenshots/19-wp-article-publie.png)

### 8. Arrêter puis supprimer les conteneurs

On arrête proprement les deux conteneurs. `stop` laisse à MySQL le temps d'écrire ses données sur le disque avant de s'éteindre.

```bash
docker stop wordpress db
```

![Arrêt des conteneurs](screenshots/20-stop.png)

On supprime ensuite les conteneurs. Les volumes ne sont pas supprimés (pas d'option `-v`).

```bash
docker rm wordpress db
```

![Suppression des conteneurs](screenshots/21-rm.png)

On vérifie avec `docker ps -a`, qui affiche aussi les conteneurs arrêtés : `wordpress` et `db` n'existent plus.

```bash
docker ps -a
```

![Liste de tous les conteneurs](screenshots/22-ps-a.png)

Les volumes `mysql-data` et `wp-data` sont toujours présents : les données ont survécu à la suppression des conteneurs.

```bash
docker volume ls
```

![Volumes toujours présents](screenshots/23-volume-ls.png)

Sans conteneur pour répondre, le site n'est plus accessible :

![Site inaccessible](screenshots/24-site-inaccessible.png)

### 9. Relancer et vérifier que l'article est toujours présent

On recrée les deux conteneurs avec les mêmes commandes, en réutilisant les volumes existants. Au démarrage, MySQL détecte qu'une base existe déjà dans `/var/lib/mysql` : il ignore les variables d'initialisation et reprend les données telles quelles. WordPress retrouve son fichier `wp-config.php` dans le volume `wp-data`, il ne propose donc pas de nouvelle installation.

```powershell
docker run -d --name db --network wp-network `
  -e MYSQL_ROOT_PASSWORD=root123 `
  -e MYSQL_DATABASE=wordpress `
  -e MYSQL_USER=wp `
  -e MYSQL_PASSWORD=pass123 `
  -v mysql-data:/var/lib/mysql `
  mysql:8.4
```

![Relance de MySQL](screenshots/25-mysql-rerun.png)

```powershell
docker run -d --name wordpress --network wp-network `
  -e WORDPRESS_DB_HOST=db:3306 `
  -e WORDPRESS_DB_USER=wp `
  -e WORDPRESS_DB_PASSWORD=pass123 `
  -e WORDPRESS_DB_NAME=wordpress `
  -v wp-data:/var/www/html `
  -p 3000:80 `
  wordpress:7.2
```

![Relance de WordPress](screenshots/26-wp-rerun.png)

Les deux conteneurs tournent. Leurs identifiants sont différents de ceux du début : ce sont de nouveaux conteneurs.

```bash
docker ps
```

![Nouveaux conteneurs actifs](screenshots/27-rerun-ps.png)

Le site s'affiche directement, sans assistant d'installation, et l'article « Test de persistance Docker » est toujours présent :

![Article toujours présent après recréation](screenshots/28-article-toujours-present.png)

### Bilan du Niveau 1

- Un **réseau dédié** (`wp-network`) permet à WordPress de joindre MySQL par son nom (`db`) grâce au DNS interne de Docker, sans adresse IP.
- MySQL n'est pas exposé sur la machine : il n'est accessible que depuis le réseau Docker.
- Les **conteneurs sont jetables** : on peut les supprimer et les recréer à volonté.
- Les **volumes** (`mysql-data` et `wp-data`) conservent les données indépendamment des conteneurs. L'article a survécu à la suppression complète des deux conteneurs.



## Niveau 2 : Engineer

### 10. Mettre les mots de passe dans un fichier .env

Au Niveau 1, les mots de passe étaient écrits en clair dans les commandes. On les regroupe maintenant dans un fichier `.env`, qui sera passé aux conteneurs avec l'option `--env-file`. Ce fichier contient les vrais secrets : il est exclu du dépôt grâce au `.gitignore`.

Pour documenter les variables attendues, on versionne un fichier `.env.example` avec des valeurs factices. Pour lancer le projet, il suffit de le copier en `.env` et d'y mettre ses propres mots de passe.

```
MYSQL_ROOT_PASSWORD=changeme
MYSQL_DATABASE=wordpress
MYSQL_USER=wp
MYSQL_PASSWORD=changeme
WORDPRESS_DB_HOST=db:3306
WORDPRESS_DB_USER=wp
WORDPRESS_DB_PASSWORD=changeme
WORDPRESS_DB_NAME=wordpress
```

![Fichier .env.example](screenshots/29-env-example.png)

On vérifie que Git ne suit pas le fichier `.env` : seuls `.env.example` et `.gitignore` apparaissent dans les fichiers non suivis.

```bash
git status
```

![Le fichier .env est ignoré par Git](screenshots/30-git-status-env.png)

### 11. Créer un Dockerfile basé sur WordPress avec un health check

On crée notre propre image à partir de l'image officielle `wordpress:7.2`. On y ajoute un **health check** : toutes les 30 secondes, Docker exécute `curl` dans le conteneur pour vérifier que WordPress répond réellement. Si la page renvoie une erreur HTTP (par exemple une erreur 500 quand la base de données est inaccessible), le test échoue. Après 3 échecs consécutifs, le conteneur passe à l'état `unhealthy`. Le `start-period` laisse 30 secondes au démarrage avant de compter les échecs.

```dockerfile
FROM wordpress:7.2

LABEL maintainer="Josué Houessou" \
      description="WordPress pour le TP Docker EPSI"

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD curl -fs http://localhost/ > /dev/null || exit 1
```

![Dockerfile](screenshots/31-dockerfile.png)

Un fichier `.dockerignore` exclut du contexte de build les fichiers inutiles ou sensibles (`.env`, `.git`, `screenshots`, `README.md`), pour que les secrets ne soient jamais envoyés au moteur Docker.

On construit l'image et on la nomme `wordpress-tp:1.0` :

```bash
docker build -t wordpress-tp:1.0 .
```

![Construction de l'image](screenshots/32-docker-build.png)

`LABEL` et `HEALTHCHECK` n'ajoutent que des métadonnées : le build se résume à une seule étape, réutilisée depuis le cache.

```bash
docker images wordpress-tp
```

![Image wordpress-tp](screenshots/33-docker-images.png)

### 12. Restart policy, limite mémoire et lancement depuis notre image

Ces options se définissent à la création d'un conteneur. On supprime donc les conteneurs existants (les volumes sont conservés) pour les recréer.

```bash
docker stop wordpress db
```

![Arrêt des conteneurs](screenshots/34-stop.png)

```bash
docker rm wordpress db
```

![Suppression des conteneurs](screenshots/35-rm.png)

On relance MySQL. Les mots de passe ne figurent plus dans la commande : ils sont lus dans le fichier `.env` avec `--env-file`. La restart policy `unless-stopped` redémarre automatiquement le conteneur s'il s'arrête (plantage, redémarrage de la machine ou de Docker), sauf s'il a été arrêté volontairement avec `docker stop`.

```powershell
docker run -d --name db --network wp-network `
  --env-file .env `
  --restart unless-stopped `
  -v mysql-data:/var/lib/mysql `
  mysql:8.4
```

![Lancement de MySQL avec .env](screenshots/36-db-run-env.png)

On lance WordPress à partir de notre image `wordpress-tp:1.0`, avec la même restart policy et une mémoire limitée à 512 Mo (`--memory 512m`). Sans limite, un conteneur pourrait consommer toute la RAM de la machine.

```powershell
docker run -d --name wordpress --network wp-network `
  --env-file .env `
  --restart unless-stopped `
  --memory 512m `
  -v wp-data:/var/www/html `
  -p 3000:80 `
  wordpress-tp:1.0
```

![Lancement de WordPress depuis notre image](screenshots/37-wp-run-env.png)

Juste après un (re)démarrage, le health check est en cours : le statut affiché est `health: starting`.

```bash
docker restart wordpress
docker ps
```


![Conteneur healthy](screenshots/38-healthy.png)

On vérifie la restart policy et la limite mémoire dans la configuration du conteneur. 536 870 912 octets correspondent exactement à 512 Mo (512 × 1024 × 1024).

```powershell
docker inspect wordpress --format "Restart: {{.HostConfig.RestartPolicy.Name}} | Memoire: {{.HostConfig.Memory}} octets"
```

![Restart policy et limite mémoire](screenshots/39-inspect-restart-memory.png)

`docker stats` montre la limite en action : WordPress est plafonné à 512 Mo, alors que MySQL n'a pas de limite.

```bash
docker stats --no-stream wordpress db
```

![Consommation mémoire des conteneurs](screenshots/40-stats.png)

Les conteneurs ont été recréés une nouvelle fois, et l'article est toujours présent grâce aux volumes :

![Article toujours présent au Niveau 2](screenshots/41-article-niveau2.png)

### 13. Inspecter le réseau

`docker network inspect` affiche la configuration complète du réseau `wp-network` au format JSON.

```bash
docker network inspect wp-network
```

![Inspection du réseau (début)](screenshots/42a-network-inspect.png)

![Inspection du réseau (fin)](screenshots/42b-network-inspect.png)

On y lit :

- **Driver** : `bridge`, le réseau virtuel qui relie les conteneurs entre eux.
- **IPAM** : la plage d'adresses `172.23.0.0/16` et la passerelle `172.23.0.1`.
- **Containers** : les deux conteneurs branchés sur le réseau, `db` (`172.23.0.2`) et `wordpress` (`172.23.0.3`).

Ces adresses sont attribuées automatiquement et peuvent changer à chaque recréation d'un conteneur. C'est pour cela que WordPress utilise le nom `db` plutôt qu'une adresse IP. On le vérifie en interrogeant le DNS interne de Docker depuis le conteneur WordPress : le nom `db` est bien traduit en `172.23.0.2`, l'adresse vue dans l'inspection.

```bash
docker exec wordpress getent hosts db
```

![Résolution DNS du nom db](screenshots/43-dns-db.png)

### Bilan du Niveau 2

- Les **mots de passe** ne sont plus écrits dans les commandes : ils sont dans un fichier `.env` exclu du dépôt, documenté par un `.env.example`.
- Un **Dockerfile** crée notre propre image `wordpress-tp:1.0` à partir de l'image officielle, avec un **health check** qui vérifie que WordPress répond réellement.
- La **restart policy** `unless-stopped` relance automatiquement les conteneurs en cas d'arrêt imprévu.
- La **mémoire** de WordPress est limitée à 512 Mo.
- L'**inspection du réseau** montre les adresses IP attribuées par Docker, et la résolution DNS prouve que les conteneurs se trouvent par leur nom.



## Niveau 3 : Architect

### 14. Décrire toute la stack dans un docker-compose.yml

Le fichier `docker-compose.yml` décrit MySQL et WordPress avec tout ce qui était passé en options aux commandes `docker run` : réseau, volumes, ports, variables d'environnement lues dans le `.env`, restart policy et limite mémoire. Les volumes existants sont réutilisés (`external: true`), et un health check sur MySQL, combiné à `depends_on`, fait attendre WordPress jusqu'à ce que la base soit réellement prête.

```yaml
services:
  db:
    image: mysql:8.4
    restart: unless-stopped
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
      MYSQL_DATABASE: ${MYSQL_DATABASE}
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
    volumes:
      - mysql-data:/var/lib/mysql
    networks:
      - backend
    healthcheck:
      test: ["CMD-SHELL", "mysqladmin ping -h localhost -uroot -p$$MYSQL_ROOT_PASSWORD"]
      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 30s

  wordpress:
    build: .
    image: wordpress-tp:1.0
    restart: unless-stopped
    mem_limit: 512m
    depends_on:
      db:
        condition: service_healthy
    environment:
      WORDPRESS_DB_HOST: db:3306
      WORDPRESS_DB_USER: ${WORDPRESS_DB_USER}
      WORDPRESS_DB_PASSWORD: ${WORDPRESS_DB_PASSWORD}
      WORDPRESS_DB_NAME: ${WORDPRESS_DB_NAME}
    volumes:
      - wp-data:/var/www/html
    ports:
      - "3000:80"
    networks:
      - backend

volumes:
  mysql-data:
    external: true
  wp-data:
    external: true

networks:
  backend:
```

On vérifie que le fichier est valide et que les deux services sont bien reconnus. L'option `--services` évite d'afficher la configuration complète, qui contiendrait les mots de passe en clair.

```bash
docker compose config --services
```

![Validation du fichier Compose](screenshots/44-compose-config.png)

### 15. Lancer et arrêter la stack avec docker compose up / down

Les conteneurs lancés en ligne de commande au Niveau 2 occupent encore le port 3000. On les supprime d'abord : l'option `-f` les arrête et les supprime en une seule commande. Les volumes sont conservés.

```bash
docker rm -f wordpress db
```

![Suppression des conteneurs lancés en CLI](screenshots/45-rm-f.png)

Une seule commande crée le réseau `tp-docker_backend` et démarre les deux services. Grâce à `depends_on`, Compose attend que MySQL soit `Healthy` avant de démarrer WordPress.

```bash
docker compose up -d
```

![Lancement de la stack](screenshots/46-compose-up.png)

`docker compose ps` n'affiche que les conteneurs du projet. MySQL est `healthy`. WordPress a été créé en même temps que MySQL mais n'a démarré qu'une dizaine de secondes plus tard, une fois la base prête ; son propre health check est encore en cours (`health: starting`).

```bash
docker compose ps
```

![État de la stack](screenshots/47-compose-ps.png)

WordPress fonctionne avec Compose, et l'article créé au Niveau 1 est toujours présent :

![Article toujours présent avec Compose](screenshots/48-article-compose.png)

Une seule commande arrête et supprime les conteneurs ainsi que le réseau :

```bash
docker compose down
```

![Arrêt de la stack](screenshots/49-compose-down.png)

Plus aucun conteneur du projet n'existe :

```bash
docker compose ps
```

![Aucun conteneur après down](screenshots/50-compose-ps-vide.png)

Les volumes `mysql-data` et `wp-data` sont conservés, car `docker compose down` ne supprime pas les volumes externes. Un nouveau `docker compose up -d` relancerait la stack avec toutes ses données.

```bash
docker volume ls
```

![Volumes conservés après down](screenshots/51-volume-ls-compose.png)

### 16. Ajouter phpMyAdmin sur le port 8081

phpMyAdmin est une interface web pour gérer la base MySQL. On l'ajoute comme un nouveau service dans le `docker-compose.yml` : il rejoint le réseau `backend`, se connecte à MySQL par le nom du service (`PMA_HOST: db`), attend que la base soit prête (`depends_on`) et est publié sur le port 8081 de la machine.

```yaml
  phpmyadmin:
    image: phpmyadmin:5.2
    restart: unless-stopped
    depends_on:
      db:
        condition: service_healthy
    environment:
      PMA_HOST: db
    ports:
      - "8081:80"
    networks:
      - backend
```

On vérifie que le fichier contient bien trois services :

```bash
docker compose config --services
```

![Validation du fichier avec phpMyAdmin](screenshots/52-compose-config-pma.png)

On relance la stack. Compose ne recrée que ce qui a changé : seul le conteneur phpMyAdmin est créé, MySQL et WordPress continuent de tourner sans interruption.

```bash
docker compose up -d
```

![Lancement avec phpMyAdmin](screenshots/53-compose-up-pma.png)

Les trois services tournent. phpMyAdmin est publié sur le port 8081.

```bash
docker compose ps
```

![État de la stack avec phpMyAdmin](screenshots/54-compose-ps-pma.png)

On se connecte à phpMyAdmin sur `http://localhost:8081` avec l'utilisateur `wp` :

![Connexion à phpMyAdmin](screenshots/55a-phpmyadmin-login.png)

Dans la base `wordpress`, la table `wp_posts` contient bien l'article créé au Niveau 1 :

![Article dans la table wp_posts](screenshots/55b-phpmyadmin-wp-posts.png)

### 17. MySQL sans publication de port sur l'hôte

Le service `db` n'a pas de section `ports` dans le `docker-compose.yml` : MySQL n'est pas publié sur la machine hôte. WordPress et phpMyAdmin le joignent uniquement par le réseau interne `backend`. On réduit ainsi la surface d'attaque : aucun programme de la machine ni du réseau local ne peut se connecter directement à la base.

`docker port` liste les ports publiés d'un conteneur. Pour MySQL, la sortie est vide :

```bash
docker port tp-docker-db-1
```

![Aucun port publié pour MySQL](screenshots/56-port-db.png)

À titre de comparaison, WordPress est bien publié sur le port 3000 :

```bash
docker port tp-docker-wordpress-1
```

![Port publié pour WordPress](screenshots/57-port-wordpress.png)

On tente enfin de joindre le port 3306 depuis la machine. La machine répond (`PingSucceeded : True`), mais la connexion au port échoue, en IPv6 comme en IPv4 (`TcpTestSucceeded : False`) : MySQL est inaccessible depuis l'hôte.

```powershell
Test-NetConnection localhost -Port 3306
```

![Port 3306 inaccessible depuis l'hôte](screenshots/58-test-port-3306.png)

### Bilan du Niveau 3

- Toute la stack (MySQL, WordPress et phpMyAdmin) est décrite dans un seul fichier versionné, lisible et reproductible sur n'importe quelle machine.
- Une commande pour tout lancer (`docker compose up -d`), une pour tout arrêter (`docker compose down`). Après une modification du fichier, Compose ne recrée que les services qui ont changé.
- Le démarrage est ordonné grâce aux health checks et à `depends_on` : WordPress et phpMyAdmin attendent que MySQL soit prêt.
- La base de données n'est exposée qu'au réseau interne. Seuls WordPress (port 3000) et phpMyAdmin (port 8081) sont accessibles depuis la machine.
- Les données ont survécu à toutes les étapes du TP : l'article créé au Niveau 1 est toujours présent au Niveau 3.