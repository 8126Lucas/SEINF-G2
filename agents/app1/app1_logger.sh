#!/bin/bash
while true; do
echo "$(date '+%Y-%m-%d %H:%M:%S') - APP_CRITICAL - Authentication failure of user admin" >> /var/log/app_custom.log
sleep 3
echo "$(date '+%Y-%m-%d %H:%M:%S') - [DB_TIMEOUT] PostgreSQL Connection Failure on Port 5432" >> /var/log/app_custom.log
sleep 3
done
