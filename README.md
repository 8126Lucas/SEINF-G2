# SEINF-G2 - Wazuh SIEM & SOAR Lab (Docker)

A containerized Security Information and Event Management (SIEM) and automated incident response (SOAR) laboratory built with **Wazuh v4.9.2** and **Docker**. 

This project simulates a Security Operations Center (SOC) monitoring environment across two Linux endpoints (`web1` and `app1`), featuring custom chained decoders, temporal event correlation, MITRE ATT&CK tactical mapping, real-time File Integrity Monitoring (FIM), and closed-loop Active Response.

---

## Architecture

```text
+-----------------------------------+          +----------------------------------------+
|       Monitored Endpoints         |          |       Wazuh SIEM Stack (Docker)        |
|                                   |          |                                        |
|  +-----------------------------+  |          |  +----------------------------------+  |
|  | web1 (Debian / Nginx)       |  | 1514/TCP |  | Wazuh Manager (Analysisd/Execd)  |  |
|  | - Access/Error Logs         |--+--------->|  | - Custom Decoders & Rules        |  |
|  | - Real-time FIM (inotify)   |  |          |  | - Temporal Correlation & SOAR    |  |
|  +-----------------------------+  |          |  +----------------+-----------------+  |
|                                   |          |                   |                    |
|  +-----------------------------+  | 1514/TCP |                   v JSON Alerts        |
|  | app1 (Ubuntu / Custom App)  |  | (Logs &  |  +----------------------------------+  |
|  | - /var/log/app_custom.log   |<-+---AR)--->|  | Wazuh Indexer (OpenSearch 9200)  |  |
|  | - Active Response Script    |  |          |  +----------------+-----------------+  |
|  +-----------------------------+  |          |                   |                    |
+-----------------------------------+          |                   v Queries            |
                                               |  +----------------------------------+  |
                                               |  | Wazuh Dashboard (HTTPS 443)      |  |
                                               |  +----------------------------------+  |
                                               +----------------------------------------+
```

---

## Key Features Implemented

- **Chained Custom Decoders** (`manager/local_decoder.xml`): Extends the native `windows-date-format` parent decoder using `OS_Regex` to dynamically extract `app_level`, `db_error`, and `triggered_rule` fields from custom application and mitigation logs.
- **Detection, Correlation & MITRE ATT&CK** (`manager/local_rules.xml`):
    - **Rule `100010` (Level 15)**: Detects critical authentication failures (`T1110` - Brute Force).
    - **Rule `100011` (Level 12)**: Detects PostgreSQL connection timeouts (`T1499` - Endpoint Denial of Service).
    - **Rule `100012` (Level 15)**: Stateful temporal correlation rule triggering when 5 `100010` alerts occur within a 30-second window (`T1110.001` - Password Guessing).
    - **Rule `100013` (Level 5)**: Closed-loop SOAR audit rule confirming autonomous threat mitigation.
- **Closed-Loop Active Response** (`manager/ossec.conf` & `agents/app1/block_app_threat.sh`): Triggered automatically by Rule `100012` (`timeout: 300s`). Filters `wazuh-execd` JSON stdin payloads for `"command":"add"` to ensure idempotency and logs mitigation actions to `/var/log/active_response.log` for SIEM re-ingestion.
- **Real-Time File Integrity Monitoring** (`agents/web1/ossec.conf`): Uses Linux `inotify` (`realtime="yes"`, `report_changes="yes"`) on `/usr/share/nginx/html` to immediately detect web defacement (`T1565.001`).

---

## Repository Structure
```text
./
├── docker-compose.agents.yml       # Container definitions for web1 and app1
├── manager/
│   ├── ossec.conf                  # Full Wazuh Manager configuration (incl. SOAR)
│   ├── local_decoder.xml           # Custom OS_Regex decoders for app1 & SOAR logs
│   └── local_rules.xml             # Detection, correlation & MITRE ATT&CK rules
└── agents/
    ├── app1/
    │   ├── ossec.conf              # Full Wazuh Agent configuration for app1
    │   ├── app1_logger.sh          # Continuous security event generator
    │   └── block_app_threat.sh     # Idempotent Active Response script
    └── web1/
        └── ossec.conf              # Full Wazuh Agent configuration for web1 (FIM)
```

---

## Quick Start & Validation

1. **Deploy the Infrastructure**
    1.1. Start the official [Wazuh Docker single-node stack](https://github.com/wazuh/wazuh-docker) (`v4.9.2`).
    1.2. Start the monitored endpoint containers on the same Docker network:
    ```bash
    docker compose -f docker-compose.agents.yml up -d
    ```
    1.3. Copy the custom configurations to the Manager and Agent containers, then start/restart the services:
    ```bash
    # Manager rules, decoders, and configuration
    docker cp manager/local_decoder.xml single-node-wazuh.manager-1:/var/ossec/etc/decoders/
    docker cp manager/local_rules.xml single-node-wazuh.manager-1:/var/ossec/etc/rules/
    docker cp manager/ossec.conf single-node-wazuh.manager-1:/var/ossec/etc/ossec.conf
    docker exec single-node-wazuh.manager-1 /var/ossec/bin/wazuh-control restart
    
    # Agent configurations and Active Response script
    docker cp agents/app1/ossec.conf app1:/var/ossec/etc/ossec.conf
    docker cp agents/app1/block_app_threat.sh app1:/var/ossec/active-response/bin/
    docker exec app1 chmod +x /var/ossec/active-response/bin/block_app_threat.sh
    
    docker cp agents/web1/ossec.conf web1:/var/ossec/etc/ossec.conf
    
    # Start Wazuh agent daemons (no systemd in minimalist containers)
    docker exec web1 /var/ossec/bin/wazuh-control start
    docker exec app1 /var/ossec/bin/wazuh-control start
    ```
2. **Validate Decoders & Correlation (`wazuh-logtest`)**
Inject 5 consecutive critical authentication failures into `wazuh-logtest` to verify threshold escalation from Rule `100010` to Rule `100012`:
```bash
docker exec -i single-node-wazuh.manager-1 /var/ossec/bin/wazuh-logtest << 'EOF'
2026-12-04 21:00:01 - APP_CRITICAL - Authentication failure of user admin
2026-12-04 21:00:02 - APP_CRITICAL - Authentication failure of user admin
2026-12-04 21:00:03 - APP_CRITICAL - Authentication failure of user admin
2026-12-04 21:00:04 - APP_CRITICAL - Authentication failure of user admin
2026-12-04 21:00:05 - APP_CRITICAL - Authentication failure of user admin
EOF
```
3. **Simulate Web Defacement (FIM)**
Modify `/usr/share/nginx/html/index.html` inside `web1` to trigger an immediate Rule `550` integrity alert:
```bash
docker exec web1 bash -c 'echo "<!-- Defaced -->" >> /usr/share/nginx/html/index.html'
```

---

## License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.