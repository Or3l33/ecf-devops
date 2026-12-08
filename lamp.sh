#!/usr/bin/env bash
# lamp.sh - Crée automatiquement un serveur LAMP sur Debian 13
# Usage : sudo bash lamp.sh
set -euo pipefail

DB_NAME="lamp_test"
DB_USER="lamp_user"
DB_PASS="${DB_PASS:-$(openssl rand -base64 12)}"
WEB_ROOT="/var/www/html"
LOG="/var/log/lamp-install.log"
CREDS="/root/lamp-credentials.txt"

# 0. Droits root et journalisation de toute l'exécution
if [[ $EUID -ne 0 ]]; then
  echo "Erreur : lancez ce script avec sudo : sudo bash $0" >&2
  exit 1
fi
exec > >(tee -a "$LOG") 2>&1
echo "=== Début de l'installation : $(date) ==="

etape() { echo; echo "==> $1"; }

# 1. Mise à jour du système
etape "Mise à jour du système"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get upgrade -y -q

# 2. Installation des paquets (L déjà présent, A + M + P)
etape "Installation d'Apache, MariaDB et PHP"
apt-get install -y -q apache2 mariadb-server php libapache2-mod-php php-mysql

# 3. Configuration d'Apache
etape "Configuration d'Apache"
echo "ServerName $(hostname)" > /etc/apache2/conf-available/servername.conf
a2enconf -q servername
apache2ctl configtest
systemctl enable --now apache2 mariadb
systemctl reload apache2

# 4. Sécurisation de MariaDB (équivalent de mariadb-secure-installation)
etape "Sécurisation de MariaDB"
mariadb <<'SQL'
DELETE FROM mysql.global_priv WHERE User='';
DELETE FROM mysql.global_priv WHERE User='root' AND Host NOT IN ('localhost','127.0.0.1','::1');
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';
FLUSH PRIVILEGES;
SQL

# 5. Base, utilisateur dédié (moindre privilège) et donnée de test
etape "Création de la base $DB_NAME et de l'utilisateur $DB_USER"
mariadb <<SQL
CREATE DATABASE IF NOT EXISTS $DB_NAME;
CREATE USER IF NOT EXISTS '$DB_USER'@'localhost';
ALTER USER '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';
GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';
FLUSH PRIVILEGES;
CREATE TABLE IF NOT EXISTS $DB_NAME.message (id INT PRIMARY KEY, texte VARCHAR(100));
REPLACE INTO $DB_NAME.message VALUES (1, 'La pile LAMP fonctionne !');
SQL
install -m 600 /dev/null "$CREDS"
printf 'Base : %s\nUtilisateur : %s\nMot de passe : %s\n' "$DB_NAME" "$DB_USER" "$DB_PASS" > "$CREDS"

# 6. Page de test PHP qui lit la base
etape "Création de la page de test"
cat > "$WEB_ROOT/test.php" <<'PHP'
<?php
$db = new mysqli('localhost', '__USER__', '__PASS__', '__DB__');
if ($db->connect_error) { die('Erreur de connexion : ' . $db->connect_error); }
$ligne = $db->query('SELECT texte FROM message')->fetch_assoc();
echo '<h1>' . htmlspecialchars($ligne['texte']) . '</h1>';
echo '<p>PHP ' . phpversion() . ' – ' . $db->server_info . '</p>';
PHP
sed -i "s|__USER__|$DB_USER|; s|__PASS__|$DB_PASS|; s|__DB__|$DB_NAME|" "$WEB_ROOT/test.php"

# 7. Vérifications automatiques
etape "Vérification des services"
ECHECS=0
verifier() {
  local description=$1; shift
  if "$@" >/dev/null 2>&1; then
    echo "OK : $description"
  else
    echo "ERREUR : $description"
    ECHECS=$((ECHECS + 1))
  fi
}
verifier "Apache est actif"                 systemctl is-active --quiet apache2
verifier "Apache démarre au boot"           systemctl is-enabled --quiet apache2
verifier "MariaDB est actif"                systemctl is-active --quiet mariadb
verifier "MariaDB démarre au boot"          systemctl is-enabled --quiet mariadb
verifier "Apache écoute sur le port 80"     bash -c "ss -tln | grep -q ':80 '"
verifier "$DB_USER se connecte à la base"   mariadb -u "$DB_USER" -p"$DB_PASS" -e "SELECT 1" "$DB_NAME"
verifier "La page PHP lit la base"          bash -c "curl -fs http://localhost/test.php | grep -q 'La pile LAMP fonctionne'"

# 8. Nettoyage : la page de test expose des identifiants
rm -f "$WEB_ROOT/test.php"

echo
if (( ECHECS > 0 )); then
  echo "=== $ECHECS vérification(s) en échec, voir $LOG ==="
  exit 1
fi
echo "=== Serveur LAMP opérationnel : http://$(hostname -I | awk '{print $1}') ==="
echo "Identifiants de la base : $CREDS (lisible par root uniquement)"
