#!/bin/bash
# Cloud-Init fuer die Bastion der Schulung (Deploy-per-SSH-Uebung in Block 7)
# Schlank: Benutzer tln1..tln20, Passwort-Login, Docker. Kein fail2ban (Teilnehmer teilen sich oft eine Quell-IP).
# Die Platzhalter werden von create-client.sh (Skill training-client-doks-cluster) ersetzt.

DIGITALOCEAN_TOKEN=ENTERTOKENHERE
SSH_PASS=REPLACE_PASS_HERE
DO_DNS_TOKEN=REPLACE_DNS_TOKEN_HERE

groupadd sshadmin
USERS="11trainingdo $(echo tln{1..20})"
for USER in $USERS
do
  useradd -s /bin/bash --create-home $USER
  usermod -aG sshadmin $USER
  echo "$USER:$SSH_PASS" | chpasswd
done
usermod -aG sudo 11trainingdo
usermod -aG sshadmin root

# Passwort-Login erlauben (Ubuntu 24.04: beide Dateien plus Hauptdatei)
for f in /etc/ssh/sshd_config.d/50-cloud-init.conf /etc/ssh/sshd_config.d/60-cloudimg-settings.conf /etc/ssh/sshd_config
do
  [ -f "$f" ] && sed -i "s/PasswordAuthentication no/PasswordAuthentication yes/g" "$f"
done

echo "AllowGroups sshadmin" >> /etc/ssh/sshd_config
echo "ClientAliveInterval 60" >> /etc/ssh/sshd_config
echo "ClientAliveCountMax 3" >> /etc/ssh/sshd_config

# Schutz gegen Bot-Flut auf der frischen IP, ohne Teilnehmer hinter einer gemeinsamen IP zu sperren
cat > /etc/ssh/sshd_config.d/10-training-hardening.conf <<EOF
MaxStartups 100:30:300
PerSourceMaxStartups 30
LoginGraceTime 20
EOF
systemctl restart ssh

# Docker (Ubuntu-Paket), alle Benutzer duerfen docker ohne sudo
apt-get update
apt-get install -y docker.io docker-compose-v2 tree curl
systemctl enable --now docker

# kubectl und helm (fuer Uebungen mit dem Kubernetes-Runner)
snap install --classic kubectl
snap install --classic helm
for USER in $USERS
do
  usermod -aG docker $USER
done

# DNS-Eintrag client-<name>.do.t3isp.de registrieren
cd /tmp
wget https://github.com/digitalocean/doctl/releases/download/v1.104.0/doctl-1.104.0-linux-amd64.tar.gz
tar xf doctl-*.tar.gz
mv doctl /usr/local/bin/
export HOME=/root
doctl auth init --access-token "${DIGITALOCEAN_TOKEN}" || echo "access token init failed"
HOSTNAME=$(hostname -s)
PUBLIC_IP=$(curl -s http://169.254.169.254/metadata/v1/interfaces/public/0/ipv4/address)
DOMAIN="do.t3isp.de"
RECORD_ID=$(doctl compute domain records list ${DOMAIN} --format ID,Name --no-header | grep " ${HOSTNAME}$" | awk '{print $1}')
if [ -n "$RECORD_ID" ]; then
  doctl compute domain records update ${DOMAIN} --record-id ${RECORD_ID} --record-data ${PUBLIC_IP}
else
  doctl compute domain records create ${DOMAIN} --record-type A --record-name "${HOSTNAME}" --record-data ${PUBLIC_IP} --record-ttl 300
fi
# Token danach von der Maschine entfernen
doctl auth remove --context default 2>/dev/null || true
echo "DNS: ${HOSTNAME}.${DOMAIN} -> ${PUBLIC_IP}"

# Fuer die Deploy-Uebungen (09-praxisprojekt-java) nach dem Hochfahren zusaetzlich ausfuehren:
#   ssh root@client-<name>.do.t3isp.de 'bash -s -- client-<name>.do.t3isp.de' < infra/jumphost-deploy-prepare.sh
