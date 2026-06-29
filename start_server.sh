#!/usr/bin/env bash
export DATABASE_URL="postgresql://neondb_owner:npg_2JofFd5EUtqD@ep-quiet-boat-at4ooikc-pooler.c-9.us-east-1.aws.neon.tech/neondb?sslmode=require"
export ADMIN_TOKEN="my-local-admin-token"
export HOME=/home/ahmadsaeed
cd /home/ahmadsaeed/code/gpu/kernelbot
nohup /home/ahmadsaeed/code/gpu/kernelbot/.venv/bin/python /home/ahmadsaeed/code/gpu/kernelbot/src/kernelbot/main.py --api-only > /tmp/kernelbot_api.log 2>&1 &
echo $! > /tmp/kernelbot_api.pid
echo "Started PID $(cat /tmp/kernelbot_api.pid)"
