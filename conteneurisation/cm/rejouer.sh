#!/usr/bin/env bash
# Rejoue les commandes du cours Docker dont la sortie est marquée « à rejouer » dans les notes de l'orateur,
# et relève les versions. À lancer sur un Debian 13 avec docker.io (26.1.5), AppArmor actif, utilisateur du
# groupe docker et accès sudo : ./rejouer.sh > sorties-conteneurisation.txt 2>&1
# Les commandes interactives (bash, ssh) ne sont pas rejouées ; tout est créé dans un dossier temporaire.
set -u
run() { printf '\n$ %s\n' "$1"; bash -c "$1" 2>&1; }
D=$(mktemp -d); cd "$D" || exit 1
echo "# $(date -I) · $(uname -srm) · $D"

# Versions
run 'docker version --format "{{.Server.Version}}"'
run 'docker compose version'
run 'docker buildx version'

# Bases
run 'docker container run --rm debian:13 /bin/ls'
run 'docker container run --name hw hello-world >/dev/null; docker container ls -a | head -3; docker container rm hw'
run 'docker container prune -f'
run 'docker container run ubuntu /bin/ps -eflH'
run 'docker info | grep -A3 "Security Options"'
run 'docker container run -d --name ctA alpine sleep infinity >/dev/null; docker container exec ctA ip route; docker container rm -f ctA'
run 'docker network create app && docker container run -d --network app --name web nginx && docker container run --rm --network app alpine nslookup web; docker container rm -f web; docker network rm app'
run 'docker container run -d --name web -p 8080:80 nginx:1.29-alpine >/dev/null; sleep 2; curl -s localhost:8080 >/dev/null; docker container logs web | tail -1; docker container rm -f web'

# Persistance : piège du montage écrit en root
run 'mkdir -p partage && docker container run --rm -v "$PWD/partage:/data" debian:13 sh -c "mkdir /data/build && touch /data/build/sortie" && ls -ln partage; rm -rf partage/build; sudo rm -rf partage'

# Persistance : ce qui survit à la suppression du conteneur (diapositive « Montages : trois pièges, corrigé (suite) »)
run 'mkdir -p vide && docker container run -d --name avec_dossier -v "$PWD/vide:/usr/share/nginx/html" nginx >/dev/null && docker container run -d --name avec_volume -v vide_nomme:/usr/share/nginx/html nginx >/dev/null && for c in avec_dossier avec_volume; do docker container exec $c touch /usr/share/nginx/html/essai /tmp/notes; done; docker container diff avec_volume | grep -e tmp -e html; docker container rm -f avec_dossier avec_volume; ls vide; docker container run --rm -v vide_nomme:/d alpine ls /d; docker volume rm vide_nomme; sudo rm -rf vide'

# Réseau : prédire (diapositives « Réseau : prédire »)
run 'docker container run -d --name srv nginx >/dev/null && docker container run -d --name cli alpine sleep infinity >/dev/null; docker container exec cli wget -qO- srv; ip=$(docker container inspect srv -f "{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}"); echo $ip; docker container exec cli wget -qO- $ip | grep title; docker container port srv; docker network create app >/dev/null && docker network connect app srv && docker network connect app cli && docker container exec cli wget -qO- srv | grep title; docker container run -d --name pub -p 8080:80 nginx >/dev/null; docker container ls --format "table {{.Names}}\t{{.Ports}}"; docker container rm -f srv cli pub; docker network rm app'

# Dockerfile : fil rouge hello
printf 'server {\n  listen 80;\n  default_type text/plain;\n  location / {\n    return 200 "Bonjour depuis $hostname\\n";\n  }\n}\n' > hello.conf
printf 'FROM nginx:1.29-alpine\nCOPY hello.conf /etc/nginx/conf.d/default.conf\nEXPOSE 80\nHEALTHCHECK --interval=5s \\\n  CMD wget -qO- http://localhost/ || exit 1\n' > Dockerfile
run 'DOCKER_BUILDKIT=0 docker image build -t hello-legacy .'
run 'docker image build -t hello . && docker image history --format "table {{.CreatedBy}}\t{{.Size}}" hello | head -5'
run 'sed -i s/Bonjour/Salut/ hello.conf && docker image build -q -t hello . && docker image ls -a && docker system df'
run 'docker image prune -f; docker builder prune -f'

# Variables dans un Dockerfile
mkdir -p var && printf 'FROM debian:13\nENV APP_DIR=/app\nWORKDIR ${APP_DIR}\nLABEL p="${PATH}" h="[${HOME}]"\n' > var/Dockerfile
run 'docker image build -q -t variables var && docker image inspect -f "{{json .Config.Labels}}" variables'

# Forme shell : ENTRYPOINT enregistré
mkdir -p fs && printf 'FROM debian:13\nENTRYPOINT echo HOME=$HOME bonjour\n' > fs/Dockerfile
run 'docker image build -q -t forme-shell fs && docker image inspect -f "{{json .Config.Entrypoint}}" forme-shell'

# Dockerfile ping
mkdir -p ping && printf 'FROM debian:13\nRUN apt-get update && apt-get install -y inetutils-ping && rm -rf /var/lib/apt/lists/*\nCMD ["ping", "-c", "2", "localhost"]\n' > ping/Dockerfile
run 'docker image build -q -t mon_image ping && docker container run --rm mon_image'

# Sécurité : no-new-privileges sur un binaire setuid
run 'docker container run --rm --security-opt no-new-privileges debian:13 sh -c "cp /bin/id /tmp/id && chmod u+s /tmp/id && ls -l /tmp/id && /tmp/id -u"'

# Orchestration : Swarm sur un seul nœud (sorties du cours relevées sur Docker Engine 29.10.0).
# Prérequis : Swarm inactif (docker info --format "{{.Swarm.LocalNodeState}}" répond « inactive »), port 8080 libre.
# Sur une machine à plusieurs adresses IP, docker swarm init demande --advertise-addr <adresse>.
sed -i s/Salut/Bonjour/ hello.conf
printf 'services:\n  hello:\n    image: hello:1.0\n    ports:\n      - "8080:80"\n    deploy:\n      replicas: 3\n' > compose.yaml
run 'docker image build -q -t hello:1.0 .'
# le jeton d'adhésion est un secret : il est masqué dans la sortie
run 'docker swarm init | sed "s/SWMTKN-[A-Za-z0-9-]*/SWMTKN-(masqué)/"'
run 'docker stack deploy -c compose.yaml boutique'
run 'sleep 15; docker service ls; docker network ls --filter driver=overlay'
# répartition de charge par le routing mesh (demande IPVS dans le noyau) : plusieurs conteneurs doivent répondre
run 'for i in 1 2 3 4; do curl -s --max-time 5 localhost:8080; done'
run 'docker service scale boutique_hello=5'
run 'docker container kill $(docker container ls -q --filter name=boutique_hello.2)'
run 'sleep 20; docker service ls; docker service ps boutique_hello'
run 'docker service inspect --format "{{json .Spec.UpdateConfig}}" boutique_hello'
# build: est-il ignoré par docker stack deploy ? (message attendu : « Ignoring unsupported options: build »)
printf 'services:\n  hello:\n    build: .\n    image: hello:1.0\n' > compose-build.yaml
run 'docker stack deploy -c compose-build.yaml essai; docker stack rm essai'
run 'docker stack rm boutique; sleep 8; docker swarm leave --force; docker network rm docker_gwbridge'

echo; echo '# Nettoyage'
docker image rm -f hello hello:1.0 hello-legacy variables forme-shell mon_image >/dev/null 2>&1
rm -rf "$D"
