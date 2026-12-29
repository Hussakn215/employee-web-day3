#!/bin/bash
set -euo pipefail
reply=$(curl -fsS -u "$TOMCAT_USER:$TOMCAT_PASSWORD" --upload-file target/employee-web.war \
 "$TOMCAT_URL/manager/text/deploy?path=/employee-web&update=true")
echo "$reply"
grep -q '^OK' <<<"$reply"
for i in {1..20}; do
  if curl -fsS "$TOMCAT_URL/employee-web/" | grep -Fq "Employee Web $GIT_REV"; then
    echo "Verified $GIT_REV"
    exit 0
  fi
  sleep 2
done
exit 1
