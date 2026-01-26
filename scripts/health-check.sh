echo "=== Cluster Status ==="
kubectl get nodes

echo -e "\n=== Namespaces ==="
kubectl get namespaces | grep -E "(application|ci-cd|monitoring|logging)"

echo -e "\n=== Application Namespace ==="
kubectl get all -n application

echo -e "\n=== CI/CD Namespace ==="
kubectl get all -n ci-cd

echo -e "\n=== Monitoring Namespace ==="
kubectl get all -n monitoring

echo -e "\n=== Logging Namespace ==="
kubectl get all -n logging

echo -e "\n=== PersistentVolumes ==="
kubectl get pv

echo -e "\n=== PersistentVolumeClaims ==="
kubectl get pvc -A

echo -e "\n=== Ingress ==="
kubectl get ingress -A

echo -e "\n=== DaemonSets ==="
kubectl get ds -A

echo -e "\n=== StatefulSets ==="
kubectl get sts -A