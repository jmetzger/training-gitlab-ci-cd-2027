#!/bin/bash
# Bereitet den Jumphost fuer das Ausrollen per SSH vor (als root ausfuehren, mehrfach ausfuehrbar).
# Je Benutzer tlnN: eigenes Schluesselpaar fuer die Pipeline, Eintrag in authorized_keys,
# Verzeichnis ~/app und eine Info-Datei ~/deploy-info.txt. Vorhandene Schluessel bleiben erhalten.

set -euo pipefail

HOST=${1:-client-sab.do.t3isp.de}

for N in $(seq 1 20)
do
  U="tln$N"
  id "$U" >/dev/null 2>&1 || continue
  H=$(getent passwd "$U" | cut -d: -f6)

  install -d -m 700 -o "$U" -g "$U" "$H/.ssh"
  [ -f "$H/.ssh/deploy" ] || su - "$U" -c "ssh-keygen -q -t ed25519 -N '' -C 'pipeline-$U' -f ~/.ssh/deploy"
  touch "$H/.ssh/authorized_keys"
  grep -qxF "$(cat "$H/.ssh/deploy.pub")" "$H/.ssh/authorized_keys" || cat "$H/.ssh/deploy.pub" >> "$H/.ssh/authorized_keys"
  chown "$U:$U" "$H/.ssh/authorized_keys"
  chmod 600 "$H/.ssh/authorized_keys"

  install -d -m 750 -o "$U" -g "$U" "$H/app"
  cat > "$H/deploy-info.txt" <<EOF
VM_HOST = $HOST
VM_USER = $U
SSH_PRIVATE_KEY = Inhalt von ~/.ssh/deploy (Variable vom Typ File)
Test-URL: http://$HOST:$((8100 + N))
Prod-URL: http://$HOST:$((8200 + N))
EOF
  chown "$U:$U" "$H/deploy-info.txt"
  echo "$U fertig"
done
