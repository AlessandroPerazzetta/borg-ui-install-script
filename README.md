# Borg UI Install Script

This repository provides an automated installation script for setting up the **Borg UI** backup management application on a Linux server. The script installs all required system packages, Node.js, Python dependencies, BorgBackup, and configures users, permissions, and environment variables for a production-ready deployment.

## Purpose

The `install_borg_ui.sh` script is designed to:

- Install Node.js and build the frontend application.
- Install Python 3.x and all backend dependencies.
- Install BorgBackup (version 1.4.x) for secure and efficient backups.
- Create a dedicated `borg` user and group with proper permissions.
- Set up necessary directories for application data, logs, SSH keys, and backups.
- Copy backend and frontend files to the appropriate locations.
- Configure environment variables for the Borg UI application.
- Set up permissions and ownerships for secure operation.
- Prepare the system for running Borg UI as the `borg` user.

## Usage

1. **Clone the Borg UI repository**:

   ```sh
   git clone https://github.com/karanhudia/borg-ui.git
   ```
2. **Change to the Borg UI directory**:

   ```sh
   cd borg-ui
   ```
3. **Clone the install script file** (if not already present):

   ```sh
   wget https://raw.githubusercontent.com/AlessandroPerazzetta/borg-ui-install-script/main/install_borg_ui.sh
   ```
4. **Make the script executable:**

   ```sh
   chmod +x install_borg_ui.sh
   ```
5. **Run the script as root:**

   ```sh
   sudo ./install_borg_ui.sh
   ```
6. **Follow any prompts during the installation process.**