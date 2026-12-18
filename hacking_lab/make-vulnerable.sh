#!/usr/bin/env bash
# make-vulnerable.sh: turns a fresh clone of an Ubuntu Server VM into "target", a deliberately weak lab machine
# (a Metasploitable-style target). LAB USE ONLY: run it on a VM you own, on an isolated network, never on a
# machine anyone depends on. It needs the internet once, to install packages; cut the VM off afterwards.
#
#   Weak on purpose:  FTP  vsftpd, anonymous login
#                     SSH  user "admin", password "password"
#                     SMB  share "public", guests read and write
#                     WEB  DVWA (Damn Vulnerable Web Application), security level "low"
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
export DEBIAN_FRONTEND=noninteractive
umask 022   # prlctl exec (Parallels) runs with umask 077: files would be root-only
log=/var/log/make-vulnerable.log
step() { printf '[%s] %s\n' "$1" "$2"; }
quiet() { "$@" >>"$log" 2>&1 || { echo "failed: $* (see $log)" >&2; exit 1; }; }

step 1/7 "new identity: hostname target, address 10.37.129.30, new machine id, new SSH host keys"
hostnamectl set-hostname target
sed -i 's/^127\.0\.1\.1.*/127.0.1.1 target/' /etc/hosts
rm -f /etc/machine-id /var/lib/dbus/machine-id
quiet systemd-machine-id-setup
rm -f /etc/ssh/ssh_host_*
quiet ssh-keygen -A
# The lab address, the same way lab-address.sh does it: networkd's own file, every wired interface (en*), so it
# works on Parallels (enp0s5), VirtualBox (enp0s3) and VMware (ens33), with or without the lab's install ISO.
cat > /etc/systemd/network/05-lab.network <<'NETWORK'
[Match]
Name=en*

[Network]
DHCP=ipv4
Address=10.37.129.30/24

[Link]
RequiredForOnline=no
NETWORK
quiet networkctl reload
for dev in /sys/class/net/en*; do quiet networkctl reconfigure "${dev##*/}"; done
for i in $(seq 1 30); do ip route | grep -q '^default' && break; sleep 1; done

step 2/7 "installing packages (vsftpd, samba, apache, php, mariadb)"
quiet apt-get update
quiet apt-get install -y vsftpd samba apache2 mariadb-server php php-mysql php-gd libapache2-mod-php git

step 3/7 "FTP: anonymous login on"
mkdir -p /srv/ftp/pub
echo "Nightly backups moved to the SMB share. -- IT" > /srv/ftp/pub/README.txt
sed -i -e 's/^#\?anonymous_enable=.*/anonymous_enable=YES/' -e 's/^#\?listen=.*/listen=YES/' \
       -e 's/^#\?listen_ipv6=.*/listen_ipv6=NO/' /etc/vsftpd.conf
grep -q '^anon_root=' /etc/vsftpd.conf || echo 'anon_root=/srv/ftp' >> /etc/vsftpd.conf
quiet systemctl restart vsftpd

step 4/7 "SSH: user admin with password \"password\""
id admin >/dev/null 2>&1 || quiet useradd -m -s /bin/bash admin
echo 'admin:password' | chpasswd
mkdir -p /etc/ssh/sshd_config.d
printf 'PasswordAuthentication yes\nKbdInteractiveAuthentication yes\n' > /etc/ssh/sshd_config.d/00-lab-weak.conf
quiet systemctl restart ssh

step 5/7 "SMB: share \"public\", guests can read and write"
mkdir -p /srv/samba/public
chmod 0777 /srv/samba/public
echo "Q3 payroll export goes here." > /srv/samba/public/notes.txt
grep -q '^\[public\]' /etc/samba/smb.conf || cat >> /etc/samba/smb.conf <<'EOF'

[public]
   path = /srv/samba/public
   guest ok = yes
   read only = no
   browseable = yes
EOF
sed -i 's/^\(\s*\)map to guest = .*/\1map to guest = bad user/' /etc/samba/smb.conf
quiet systemctl restart smbd

step 6/7 "WEB: DVWA, security level low"
# DVWA pinned to one commit (2026-12-11), so a later change upstream cannot break the steps below.
dvwa_commit=5c41a21910ff71d9aabfa356193c2fb9af035661
if [ ! -d /var/www/html/dvwa ]; then
  quiet git init -q /var/www/html/dvwa
  quiet git -C /var/www/html/dvwa fetch -q --depth 1 https://github.com/digininja/DVWA.git "$dvwa_commit"
  quiet git -C /var/www/html/dvwa checkout -q FETCH_HEAD
fi
cd /var/www/html/dvwa
cp config/config.inc.php.dist config/config.inc.php
sed -i "s/^\$_DVWA\[ 'default_security_level' \].*/\$_DVWA[ 'default_security_level' ] = 'low';/" config/config.inc.php
for ini in /etc/php/*/apache2/php.ini; do
  sed -i -e 's/^allow_url_include = .*/allow_url_include = On/' -e 's/^display_errors = .*/display_errors = On/' "$ini"
done
chown -R www-data:www-data /var/www/html/dvwa
quiet mysql -e "CREATE DATABASE IF NOT EXISTS dvwa; CREATE USER IF NOT EXISTS 'dvwa'@'localhost' IDENTIFIED BY 'p@ssw0rd'; GRANT ALL ON dvwa.* TO 'dvwa'@'localhost'; FLUSH PRIVILEGES;"
quiet systemctl restart apache2
jar=$(mktemp)
token=$(curl -s -c "$jar" -b "$jar" http://127.0.0.1/dvwa/setup.php | grep -o "name='user_token' value='[0-9a-f]*'" | grep -o '[0-9a-f]\{16,\}')
curl -s -c "$jar" -b "$jar" --data "create_db=Create+%2F+Reset+Database&user_token=$token" http://127.0.0.1/dvwa/setup.php >>"$log"
rm -f "$jar"
[ "$(mysql -N -e 'SELECT COUNT(*) FROM dvwa.users')" -gt 0 ] || { echo "DVWA database not created (see $log)" >&2; exit 1; }

step 7/7 "done. Listening now:"
ss -tlnH | awk '{print $4}' | grep -E ':(21|22|80|139|445)$' | sed 's/^/        /' | sort -u
