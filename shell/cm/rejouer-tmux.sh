#!/usr/bin/env bash
# Rejoue les démonstrations du diaporama « tmux » (tmux.typ) et relève leurs sorties, dans l’ordre des diapos.
# Usage : ./rejouer-tmux.sh > sorties-tmux.txt 2>&1
# Le script se relance tout seul dans un conteneur alpine:3.22.8 (l’image de base de commun/terminal/construire-vm.sh ;
# Docker requis, réseau pour apk) : Bash, tmux et procps comme dans la VM du terminal des pages, le compte ada avec
# l’invite de la VM (commun/terminal/vm/profil.sh), la machine nommée « cours ».
# « Une fenêtre de terminal » est un pseudo-terminal tenu par un petit programme Python, où ada tape une ligne ;
# « la fenêtre se ferme » : ce programme est tué (SIGKILL), le pseudo-terminal se ferme, comme quand on clique sur la
# croix d’un émulateur de terminal ou qu’une connexion tombe.
# Derrière un proxy HTTPS qui réécrit TLS, TPTEST_CA (voir le README.md du dépôt) :
#   TPTEST_CA=/chemin/ca.crt HTTPS_PROXY=http://hôte:port ./rejouer-tmux.sh > sorties-tmux.txt 2>&1
# REJOUER_NOM (facultatif) : préfixe du nom du conteneur (défaut : rejeu-tmux).
set -u

if [ -z "${REJOUER_CONTENEUR:-}" ]; then
  depot=$(cd "$(dirname "$0")/../.." && pwd)
  command -v docker > /dev/null || { echo "Docker est nécessaire." >&2; exit 1; }
  reseau=(); apk_ca=""
  if [ -n "${TPTEST_CA:-}" ]; then
    : "${HTTPS_PROXY:?TPTEST_CA demande aussi HTTPS_PROXY}"
    reseau+=(--network host --env "HTTPS_PROXY=$HTTPS_PROXY" --volume "$TPTEST_CA:/run/ca-hote.crt:ro"); apk_ca="1"
  fi
  exec docker container run --rm --init --hostname cours --name "${REJOUER_NOM:-rejeu-tmux}-$$" "${reseau[@]}" \
    --env "APK_CA=$apk_ca" --volume "$depot/shell/cm:/opt/cm:ro" \
    --volume "$depot/commun/terminal/vm/profil.sh:/opt/profil.sh:ro" alpine:3.22.8 sh -euc '
      if [ -n "$APK_CA" ]; then cat /run/ca-hote.crt >> /etc/ssl/certs/ca-certificates.crt; fi
      apk add --no-cache -q bash tmux procps python3 > /dev/null
      install -m 0644 /opt/profil.sh /etc/profile.d/cours.sh
      adduser -D -s /bin/bash ada
      echo "# $(date -u -I) · $(uname -srm) · Alpine $(cat /etc/alpine-release) · $(tmux -V) · $(bash --version | head -1)"
      REJOUER_CONTENEUR=1 exec bash /opt/cm/rejouer-tmux.sh'
fi

titre() { printf '\n\n########## %s\n' "$1"; }
# Une commande d’ada, dans un shell de connexion (l’invite et le umask de la VM), depuis son répertoire personnel.
sur() { printf '\n%s\n' "ada@cours:~\$ $1"; su - ada -c "$1" 2>&1; }
# Une fenêtre de terminal où ada tape une ligne ; elle reste ouverte jusqu’à fermer.
cat > /tmp/fenetre.py <<'FIN'
import os, pty, sys, time
pid, fd = pty.fork()
if pid == 0:
    os.environ["TERM"] = "xterm-256color"   # comme un émulateur de terminal
    os.execvp("su", ["su", "-", "ada"])
time.sleep(1)
os.write(fd, (sys.argv[1] + "\n").encode())
while True:
    try:
        if not os.read(fd, 1024):
            break
    except OSError:
        break
FIN
fenetre() { printf '\n%s\n' "[fenêtre 1] ada@cours:~\$ $1"; python3 /tmp/fenetre.py "$1" & disown; sleep 2; }
fermer() { printf '\n%s\n' "[la fenêtre 1 se ferme]"; pkill -KILL -f fenetre.py; sleep 2; }

# ======================================================================
titre "tmux-probleme · sans tmux, fermer la fenêtre tue le travail"
fenetre 'sleep 600'
sur 'ps -C sleep -o pid,cmd'
fermer
sur 'ps -C sleep -o pid,cmd'

titre "tmux-survie · avec tmux, la session survit"
fenetre 'tmux new -s maj sleep 600'
fermer
sur 'tmux ls'
sur 'ps -C sleep -o pid,cmd'
sur 'tmux kill-session -t maj'

titre "tmux-commandes · session, fenêtres, panneaux"
sur 'tmux new -d -s admin -n edition'
sur 'tmux split-window -h -t admin:edition'
sur 'tmux new-window -t admin -n journaux'
sur 'tmux new -d -s perso'
sleep 1 # laisse le shell démarrer : le nom de fenêtre automatique devient « bash »
sur 'tmux ls'
sur "tmux list-panes -a -F '#{session_name}:#{window_index}.#{pane_index} #{window_name}'"

titre "tmux-script · send-keys, capture-pane"
sur "tmux send-keys -t admin:journaux 'hostname; whoami' Enter"
sleep 1
sur 'tmux capture-pane -p -t admin:journaux | head -n 4'
sur 'tmux kill-server'

titre "tmux-conf · configuration"
su - ada -c 'cat > ~/.tmux.conf' <<'FIN'
set -g mouse on
set -g history-limit 50000
setw -g mode-keys vi
set -g base-index 1
setw -g pane-base-index 1
bind | split-window -h
bind _ split-window -v
FIN
sur 'cat ~/.tmux.conf'
sur 'tmux new -d -s essai'
sur 'tmux show -g base-index; tmux show -gw mode-keys'
sur "tmux list-keys -T prefix '|'"
sur 'tmux list-keys -T prefix _'
sur 'tmux kill-server'
su - ada -c 'rm ~/.tmux.conf'

titre "exercice-tmux · corrigé"
sur 'tmux new -d -s atelier -n edition'
sur 'tmux split-window -h -t atelier:edition'
sur 'tmux new-window -t atelier -n surveillance top'
sleep 1
sur "tmux list-panes -s -t atelier -F '#{window_index}.#{pane_index} #{window_name} #{pane_current_command}'"
sur "tmux send-keys -t atelier:edition.1 'echo bonjour depuis le panneau de droite' Enter"
sleep 1
sur 'tmux capture-pane -p -t atelier:edition.1 | head -n 4'
sur 'tmux capture-pane -pJ -t atelier:edition.1 | head -n 3'
sur 'tmux ls'
sur 'tmux kill-server'

echo
echo "# fin"
