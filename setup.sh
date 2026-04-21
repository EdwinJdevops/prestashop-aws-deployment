#!/bin/bash
# =============================================================
# PrestaShop AWS Deployment Script
# Author: Edwin Jonathan Chibuike
# Description: Automates PrestaShop installation on Ubuntu 24.04
# Usage: Run on EC2 App Server ONLY
# =============================================================

set -e  # Exit on any error

# ---- CONFIGURATION — Edit these before running ----
DB_PRIVATE_IP="172.31.41.241"
DB_NAME="prestashop"
DB_USER="psuser"
DB_PASS="Pass12345"
PRESTASHOP_VERSION="8.1.7"
# ---------------------------------------------------

echo "============================================"
echo " PrestaShop App Server Setup Starting..."
echo "============================================"

# Step 1 — Update system
echo "[1/6] Updating system packages..."
sudo apt update -y && sudo apt upgrade -y

# Step 2 — Install Apache + PHP
echo "[2/6] Installing Apache and PHP..."
sudo apt install -y apache2 php php-mysql php-curl php-gd \
  php-intl php-zip php-xml php-mbstring libapache2-mod-php unzip wget

# Step 3 — Download and extract PrestaShop
echo "[3/6] Downloading PrestaShop $PRESTASHOP_VERSION..."
cd /tmp
wget -q "https://github.com/PrestaShop/PrestaShop/releases/download/${PRESTASHOP_VERSION}/prestashop_${PRESTASHOP_VERSION}.zip"
sudo unzip -q "prestashop_${PRESTASHOP_VERSION}.zip" -d /var/www/html/prestashop
sudo chown -R www-data:www-data /var/www/html/prestashop
sudo chmod -R 755 /var/www/html/prestashop
echo "PrestaShop extracted to /var/www/html/prestashop"

# Step 4 — Configure Apache
echo "[4/6] Configuring Apache Virtual Host..."
sudo bash -c "cat > /etc/apache2/sites-available/prestashop.conf << EOF
<VirtualHost *:80>
    DocumentRoot /var/www/html/prestashop
    <Directory /var/www/html/prestashop>
        AllowOverride All
        Require all granted
    </Directory>
</VirtualHost>
EOF"

sudo a2ensite prestashop.conf
sudo a2enmod rewrite
sudo a2dissite 000-default.conf
sudo systemctl restart apache2
echo "Apache configured and restarted"

# Step 5 — Test DB connectivity
echo "[5/6] Testing database connectivity..."
sudo apt install -y mysql-client-core-8.0
if mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_PRIVATE_IP" "$DB_NAME" -e "exit" 2>/dev/null; then
  echo "SUCCESS: Database connection verified"
else
  echo "ERROR: Cannot connect to database at $DB_PRIVATE_IP"
  echo "Check: Security Group port 3306, MySQL bind-address, user credentials"
  exit 1
fi

# Step 6 — Final status
echo "[6/6] Verifying Apache is running..."
sudo systemctl status apache2 --no-pager | grep "Active"

echo ""
echo "============================================"
echo " Setup Complete!"
echo "============================================"
echo " Open browser: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)"
echo " Complete the web installer with these DB details:"
echo "   Server:   $DB_PRIVATE_IP"
echo "   Database: $DB_NAME"
echo "   User:     $DB_USER"
echo "   Password: $DB_PASS"
echo ""
echo " AFTER INSTALLATION — delete install folder:"
echo "   sudo rm -rf /var/www/html/prestashop/install"
echo "============================================"
