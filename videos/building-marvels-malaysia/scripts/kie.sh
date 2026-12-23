#!/bin/bash
# usage: kie.sh create '<json>' | get <id> | credit   (auth is injected by the environment's proxy)
B=https://api.kie.ai/api/v1
case $1 in
 create) curl -s -m 60 $B/jobs/createTask -H 'Content-Type: application/json' -d "$2";;
 get) curl -s -m 60 "$B/jobs/recordInfo?taskId=$2";;
 credit) curl -s $B/chat/credit;;
esac
