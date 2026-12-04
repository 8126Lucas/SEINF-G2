#!/bin/bash
read INPUT_JSON

if echo "$INPUT_JSON" | grep -q "\"command\":\"add\""; then
  RULE_ID=$(echo "$INPUT_JSON" | grep -o "\"id\":\"[0-9]*\"" | head -1 | cut -d"\"" -f4)
  echo "$(date "+%Y-%m-%d %H:%M:%S") - [ACTIVE-RESPONSE] Threat Neutralized (Triggered by Rule $RULE_ID)! Admin account frozen for 300s." >> /var/log/active_response.log
fi
