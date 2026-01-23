#!/usr/bin/env bash
set -euo pipefail

# Jenkins plugin installer
# Runs jenkins-plugin-cli in the running Jenkins container to install plugins

if [ ! -f /var/jenkins_home/plugins.txt ]; then
  echo "ERROR: /var/jenkins_home/plugins.txt not found" >&2
  exit 1
fi

echo "Installing Jenkins plugins..."

# Try as default user first
set +e
docker exec jenkins bash -lc "export JENKINS_HOME=/var/jenkins_home; export JAVA_HOME=\${JAVA_HOME:-/opt/java/openjdk}; export PATH=\"\$JAVA_HOME/bin:\$PATH\"; jenkins-plugin-cli --plugin-file /var/jenkins_home/plugins.txt"
rc_default=$?

if [ $rc_default -ne 0 ]; then
  echo "Default user failed, retrying as root..." >&2
  docker exec -u root jenkins bash -lc "export JENKINS_HOME=/var/jenkins_home; export JAVA_HOME=\${JAVA_HOME:-/opt/java/openjdk}; export PATH=\"\$JAVA_HOME/bin:\$PATH\"; jenkins-plugin-cli --plugin-file /var/jenkins_home/plugins.txt"
  rc_root=$?
else
  rc_root=0
fi
set -e

# Fail if both attempts failed
if [ ${rc_default:-0} -ne 0 ] && [ ${rc_root:-0} -ne 0 ]; then
  echo "ERROR: Plugin installation failed" >&2
  exit 2
fi

echo "Plugins installed successfully"
exit 0
