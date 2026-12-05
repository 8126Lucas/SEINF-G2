#!/bin/bash
set -e

echo "[*] Starting agent containers..."
docker compose -f docker-compose.agents.yml up -d

echo "[*] Deploying Manager decoders, rules, and config..."
docker cp manager/local_decoder.xml single-node-wazuh.manager-1:/var/ossec/etc/decoders/
docker cp manager/local_rules.xml single-node-wazuh.manager-1:/var/ossec/etc/rules/
docker cp manager/ossec.conf single-node-wazuh.manager-1:/var/ossec/etc/ossec.conf
docker exec single-node-wazuh.manager-1 chown root:wazuh /var/ossec/etc/ossec.conf
docker exec single-node-wazuh.manager-1 chmod 640 /var/ossec/etc/ossec.conf
docker exec single-node-wazuh.manager-1 /var/ossec/bin/wazuh-control restart

echo "[*] Deploying Agent configs and SOAR script..."
docker cp agents/app1/ossec.conf app1:/var/ossec/etc/ossec.conf
docker cp agents/app1/block_app_threat.sh app1:/var/ossec/active-response/bin/
docker exec app1 chmod +x /var/ossec/active-response/bin/block_app_threat.sh
docker cp agents/web1/ossec.conf web1:/var/ossec/etc/ossec.conf

echo "[*] Starting Wazuh agents..."
docker exec web1 /var/ossec/bin/wazuh-control start
docker exec app1 /var/ossec/bin/wazuh-control start

echo "[+] Deployment complete!"