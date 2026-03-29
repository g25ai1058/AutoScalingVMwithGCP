#!/bin/bash

echo "As CPU threshold exceeded; Starting cloud instance in the Virtual Machine...."

INSTANCE="cloud-instance"
ZONE="us-central1-c"

# Start VM
gcloud compute instances start $INSTANCE --zone=$ZONE

echo "Waiting for VM to be ready..."

# Wait until SSH is available (better than fixed sleep)
until gcloud compute ssh $INSTANCE --zone=$ZONE --command="echo SSH ready" &>/dev/null
do
  echo "Waiting for 05 seconds for the SSH..."
  sleep 5
done

echo "VM is ready. Deploying app now..."

# Run deployment on VM
gcloud compute ssh $INSTANCE --zone=$ZONE --command="
  set -e

  echo 'Updating packages...'
  sudo apt update -y

  # Install Node only if not installed
  if ! command -v node > /dev/null
  then
    echo 'Installing Node.js...'
    sudo apt install -y nodejs npm
  else
    echo 'Node.js already installed'
  fi

  # Create app directory
  mkdir -p ~/sample-app1
  cd ~/sample-app1

  # Kill any existing app on port 3000
  sudo fuser -k 3000/tcp || true

  # Create app file
  cat > app.js << 'EOF'
const http = require('http');

http.createServer((req, res) => {
  res.write('Hello from Auto-Scaled Cloud VM!');
  res.end();
}).listen(3000, '0.0.0.0');

console.log('Server running on port 3000');
EOF

  # Run app in background (IMPORTANT FIX)
  nohup node app.js > app.log 2>&1 &

  echo 'App deployed and running in background'
"

echo "Ensuring firewall rule exists..."

# Create firewall rule (ignore error if exists)
gcloud compute firewall-rules create allow-3000 \
  --allow tcp:3000 \
  --target-tags=http-server \
  2>/dev/null || echo "Firewall rule already exists"

echo "Fetching external IP..."

EXTERNAL_IP=$(gcloud compute instances describe $INSTANCE \
  --zone=$ZONE \
  --format='get(networkInterfaces[0].accessConfigs[0].natIP)')

echo "======================================"
echo "The application (app.js) is live at: http://$EXTERNAL_IP:3000 and deployment is finally completed."
echo "======================================"