# PrestaShop Deployment on AWS Free Tier
## Bincom ICT Recruitment — Practical Assessment

---

## Architecture

```
Internet
    |
    ▼
EC2 #1 — prestashop-app (t3.micro)
  - Ubuntu 24.04 LTS
  - Apache2 + PHP 8.3
  - PrestaShop 8.2.1
  - Public IP: 13.48.42.135
    |
    | Port 3306 (Private VPC only)
    ▼
EC2 #2 — prestashop-db (t3.micro)
  - Ubuntu 24.04 LTS
  - MySQL 8.0
  - Private IP: 172.31.41.241
  - NO public access to DB
```

> Database is intentionally NOT hosted on the same server as the application.
> This follows separation of concerns — a core production principle.

---

## AWS Services Used
- EC2 (x2 instances) — Free Tier t3.micro
- VPC — Default VPC eu-north-1
- Security Groups — Firewall rules per instance
- EC2 Instance Connect — Browser-based SSH access

---

## Security Group Configuration

### prestashop-app
| Type  | Port | Source    |
|-------|------|-----------|
| SSH   | 22   | 0.0.0.0/0 |
| HTTP  | 80   | 0.0.0.0/0 |
| HTTPS | 443  | 0.0.0.0/0 |

### prestashop-db
| Type         | Port | Source        |
|--------------|------|---------------|
| SSH          | 22   | 0.0.0.0/0     |
| MySQL/Aurora | 3306 | 172.31.0.0/16 |

> DB port 3306 only accessible from within the VPC — not from the internet.

---

## Installation Steps

### App Server (prestashop-app)

```bash
# 1. Update and install LAMP stack
sudo apt update -y && sudo apt install apache2 php php-mysql \
php-curl php-gd php-intl php-zip php-xml php-mbstring \
libapache2-mod-php unzip -y

# 2. Download PrestaShop
cd /tmp
wget https://github.com/PrestaShop/PrestaShop/releases/download/8.1.7/prestashop_8.1.7.zip
sudo unzip prestashop_8.1.7.zip -d /var/www/html/prestashop
sudo chown -R www-data:www-data /var/www/html/prestashop
sudo chmod -R 755 /var/www/html/prestashop

# 3. Configure Apache Virtual Host
sudo bash -c 'cat > /etc/apache2/sites-available/prestashop.conf << EOF
<VirtualHost *:80>
    DocumentRoot /var/www/html/prestashop
    <Directory /var/www/html/prestashop>
        AllowOverride All
        Require all granted
    </Directory>
</VirtualHost>
EOF'

sudo a2ensite prestashop.conf
sudo a2enmod rewrite
sudo a2dissite 000-default.conf
sudo systemctl restart apache2
```

### DB Server (prestashop-db)

```bash
# 1. Install MySQL
sudo apt update -y && sudo apt install mysql-server -y

# 2. Create database and user
sudo mysql << EOF
CREATE DATABASE IF NOT EXISTS prestashop;
CREATE USER IF NOT EXISTS 'psuser'@'%' IDENTIFIED WITH mysql_native_password BY 'Pass12345';
GRANT ALL PRIVILEGES ON prestashop.* TO 'psuser'@'%';
FLUSH PRIVILEGES;
EXIT;
EOF

# 3. Allow remote connections
sudo sed -i 's/127.0.0.1/0.0.0.0/' /etc/mysql/mysql.conf.d/mysqld.cnf
sudo systemctl restart mysql
```

---

## PrestaShop Web Installer Config

| Field                   | Value              |
|-------------------------|--------------------|
| Database server address | 172.31.41.241      |
| Database name           | prestashop         |
| Database login          | psuser             |
| Tables prefix           | ps_                |

---

## Live URL

```
http://13.48.42.135
```

---

## Key Engineering Decisions

1. **Separate DB server** — App and DB on different EC2 instances. If app is compromised, DB is not directly exposed.
2. **MySQL native password** — Used `mysql_native_password` auth plugin for PHP 8.3 PDO compatibility.
3. **VPC CIDR source for DB** — Port 3306 restricted to `172.31.0.0/16` (VPC internal only), not open to internet.
4. **Private IP for DB connection** — App connects to DB via private IP, not public. Faster and more secure.
5. **Free Tier only** — Both instances are t3.micro, within AWS Free Tier limits.

---

## Author
Edwin Jonathan Chibuike
Role Applied: DevOps Engineer / System Administrator
