#!/bin/bash

echo "🚀 Acessando n8n no Kind Kubernetes..."
echo ""
echo "Opções de acesso:"
echo "1. Via port-forward (recomendado):"
echo "   kubectl port-forward -n n8n svc/n8n-service 5678:5678"
echo "   Depois acesse: http://localhost:5678"
echo ""
echo "2. Via NodePort (se configurado):"
echo "   Acesse: http://localhost:5678"
echo ""
echo "3. Via Ingress (adicione ao /etc/hosts):"
echo "   echo '127.0.0.1 n8n.local' | sudo tee -a /etc/hosts"
echo "   Acesse: http://n8n.local"
echo ""

# Verificar se o cluster está rodando
if ! kubectl get pods -n n8n > /dev/null 2>&1; then
    echo "❌ Cluster n8n não encontrado. Execute:"
    echo "   kind create cluster --config kind-config.yaml --name n8n-cluster"
    exit 1
fi

# Verificar status dos pods
echo "📊 Status dos pods:"
kubectl get pods -n n8n

echo ""
echo "🔗 Iniciando port-forward..."
echo "   Pressione Ctrl+C para parar"
echo "   Acesse: http://localhost:5678"
echo ""

kubectl port-forward -n n8n svc/n8n-service 5678:5678

