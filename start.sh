#!/bin/bash
set -e

terraform init
terraform apply -auto-approve

IP=$(terraform output -raw instance_ip)
echo "Server IP: $IP"

echo "Waiting for SSH"
while ! nc -z $IP 22; do   
  sleep 2 
done
sleep 5 

echo "Synchronizing files and starting containers"
ANSIBLE_HOST_KEY_CHECKING=False ansible-playbook -i "$IP," -u ubuntu --private-key deploy-key.pem playbook.yml

echo "Deployment complete! Check your app at http://$IP"
echo "Run integration tests via nginx:  npx newman run DMS.postman_collection.json --working-dir . --env-var baseUrl=http://$IP/api"
echo "Run integration tests direct API: npx newman run DMS.postman_collection.json --working-dir . --env-var baseUrl=http://$IP:8080"