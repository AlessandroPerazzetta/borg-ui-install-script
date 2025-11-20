#!/usr/bin/env bash
set -e

# Check for root privileges
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root"
  exit 1
fi

#--------------------
# Function: create borg user/group
#--------------------
create_borg_user() {
    # Create borg group with GID 1001 if it doesn't exist
    if ! getent group borg > /dev/null; then
        groupadd --gid 1001 borg
    else
        echo "Group 'borg' already exists."
    fi

    # Create borg user with UID 1001 if it doesn't exist
    if ! id -u borg >/dev/null 2>&1; then
        useradd -m -u 1001 -g borg -s /bin/bash borg
        echo "User 'borg' created with UID 1001 and GID 1001."
    else
        echo "User 'borg' already exists."
    fi

    # Add borg to sudo group (if 'sudo' exists)
    if getent group sudo > /dev/null; then
        usermod -aG sudo borg
        echo "'borg' added to sudo group."
    fi

    # Add sudoers rule if not present
    SUDOERS_LINE="borg ALL=(ALL) NOPASSWD: /usr/bin/borg, /usr/bin/crontab"
    if ! grep -Fxq "$SUDOERS_LINE" /etc/sudoers; then
        echo "$SUDOERS_LINE" >> /etc/sudoers
        echo "Added borg sudoers rule."
    fi
}

apt-get update

#--------------------
# Step 1: Install Node.js and build frontend
#--------------------
echo "Installing Node.js 18.x (frontend build step)..."
curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
apt-get install -y nodejs

echo "Building frontend..."
cd frontend
npm install
npm run build
cd ..

#--------------------
# Step 2: Install Python 3.x and dependencies; Install backend Python requirements
#--------------------
# Get current Python 3.x version available in the repository and install
echo "Installing Python 3.x and build tools..."
apt-get install -y python3 python3-venv python3-dev python3-pip \
    gcc g++ make libffi-dev libssl-dev build-essential

# echo "Upgrading pip, setuptools, wheel..."
# python3 -m pip install --break-system-packages --upgrade pip setuptools wheel

echo "Installing backend Python requirements..."
python3 -m pip install --break-system-packages --no-cache-dir -r requirements.txt

#--------------------
# Step 3: System Packages for production runtime and extra tools
#--------------------
echo "Installing system dependencies and tools..."
apt-get install -y \
    cron \
    curl \
    wget \
    gnupg \
    lsb-release \
    gosu \
    libacl1-dev \
    libssl-dev \
    liblz4-dev \
    libzstd-dev \
    libxxhash-dev \
    build-essential \
    pkg-config \
    rsync \
    openssh-client \
    python3-pip \
    python3-dev \
    htop \
    iotop \
    net-tools \
    iputils-ping \
    tree \
    ncdu \
    sshpass

#--------------------
# Step 4: Install BorgBackup
#--------------------
echo "Installing borgbackup (1.4.x)..."
python3 -m pip install --break-system-packages --no-cache-dir 'borgbackup>=1.4.2,<1.5.0'
# echo "Installing borgbackup (>1.2.x) from system packages..."
# apt-get install borgbackup -y

#--------------------
# Step 5: Create users, groups, directories, and set permissions
#--------------------
create_borg_user

echo "Setting up directories..."
mkdir -p /app/app             # Backend and static files
mkdir -p /app/app/static      # Frontend build output
mkdir -p /data
mkdir -p /data/ssh_keys
mkdir -p /data/logs
mkdir -p /data/config
mkdir -p /backups
mkdir -p /var/log/borg
mkdir -p /etc/borg
mkdir -p /home/borg/.ssh
mkdir -p /etc/cron.d

#--------------------
# Step 6: Copy application files
#--------------------
echo "Copying backend code..."
cp -r app/* /app/app/

echo "Copying frontend build output..."
cp -r frontend/build/* /app/app/static/

echo "Copy VERSION file..."
cp VERSION /app/VERSION

echo "Copy entrypoint script..."
cp entrypoint.sh /app/entrypoint.sh
chmod +x /app/entrypoint.sh

#--------------------
# Step 7: Set permissions and ownerships
#--------------------
chown -R borg:borg /app /data /backups /var/log/borg /etc/borg /etc/cron.d /home/borg/.ssh
chmod -R 755 /app /data /backups /var/log/borg /etc/borg /etc/cron.d
chmod 700 /home/borg/.ssh

#--------------------
# Step 8: Set environment variables (as file for systemd or manual export)
#--------------------
echo "Setting environment variables in /etc/borg-ui.env..."
cat > /etc/borg-ui.env <<EOF
PYTHONPATH=/app
DATA_DIR=/data
DATABASE_URL=sqlite:////data/borg.db
BORG_BACKUP_PATH=/backups
ENABLE_CRON_BACKUPS=false
PORT=8081
APP_VERSION=dev
EOF

#--------------------
# Step 9: Replace exec gosu borg in /app/entrypoint.sh with sudo -u borg
#--------------------
sed -i 's|^exec gosu borg|sudo -u borg|g' /app/entrypoint.sh

#--------------------
# Final message
#--------------------

echo "Installation complete. Start the application as:"
echo "sudo -u borg /app/entrypoint.sh"
