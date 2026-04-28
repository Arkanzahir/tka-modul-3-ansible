#!/bin/bash
# Script to setup node-frontend and node-backend for Ansible
set -e

echo "Membersihkan node lama..."
docker rm -f node-frontend node-backend 2>/dev/null || true

echo "Membuat node-frontend..."
docker run -d --name node-frontend --privileged -p 2223:22 -p 3000:3000 -p 80:80 ubuntu:22.04 sleep infinity

echo "Membuat node-backend..."
docker run -d --name node-backend --privileged -p 2224:22 -p 8000:8000 ubuntu:22.04 sleep infinity

for NODE in node-frontend node-backend; do
    echo "Setup $NODE..."
    docker exec $NODE apt-get update -qq
    docker exec $NODE apt-get install -y -qq openssh-server sudo python3 >/dev/null 2>&1
    docker exec $NODE mkdir -p /var/run/sshd
    docker exec $NODE useradd -m -s /bin/bash ubuntu
    docker exec $NODE bash -c "echo 'ubuntu:ubuntu' | chpasswd"
    docker exec $NODE bash -c "echo 'ubuntu ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers"
    
    docker exec $NODE mkdir -p /home/ubuntu/.ssh
    docker exec $NODE chown ubuntu:ubuntu /home/ubuntu/.ssh
    docker exec $NODE chmod 700 /home/ubuntu/.ssh
    
    cat /root/.ssh/id_rsa.pub | docker exec -i $NODE bash -c "cat >> /home/ubuntu/.ssh/authorized_keys"
    docker exec $NODE chown ubuntu:ubuntu /home/ubuntu/.ssh/authorized_keys
    docker exec $NODE chmod 600 /home/ubuntu/.ssh/authorized_keys
    
    docker exec -d $NODE /usr/sbin/sshd
done

IP_FRONTEND=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' node-frontend)
IP_BACKEND=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' node-backend)

echo "==========================="
echo "Node Frontend IP : $IP_FRONTEND"
echo "Node Backend IP  : $IP_BACKEND"
echo "==========================="
