#!/bin/bash

# 🚀 Script completo para deploy do n8n no Kind Kubernetes
# Autor: Assistant
# Data: $(date)

set -e

echo "🚀 Iniciando deploy completo do n8n no Kind Kubernetes..."
echo "=================================================="

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Função para log colorido
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

# 1. Verificar pré-requisitos
log "🔍 Verificando pré-requisitos..."

# Verificar Docker
if ! command -v docker &> /dev/null; then
    error "Docker não está instalado. Instale primeiro: https://docs.docker.com/get-docker/"
fi

# Verificar se Docker está rodando
if ! docker info &> /dev/null; then
    error "Docker não está rodando. Inicie o Docker primeiro."
fi

# Verificar Kind
if ! command -v kind &> /dev/null; then
    error "Kind não está instalado. Instale com: brew install kind"
fi

# Verificar kubectl
if ! command -v kubectl &> /dev/null; then
    error "kubectl não está instalado. Instale com: brew install kubectl"
fi

log "✅ Pré-requisitos verificados"

# 2. Limpar ambiente anterior (se existir)
log "🧹 Limpando ambiente anterior..."
kind delete cluster --name n8n-cluster 2>/dev/null || true
docker system prune -f > /dev/null 2>&1 || true

# 3. Criar diretório de trabalho
WORK_DIR="/home/administrator"
cd "$WORK_DIR"

# 4. Criar arquivos de configuração
log "📝 Criando arquivos de configuração..."

# kind-config.yaml
cat > kind-config.yaml << 'EOF'
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
- role: control-plane
  kubeadmConfigPatches:
  - |
    kind: InitConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        node-labels: "ingress-ready=true"
  extraPortMappings:
  - containerPort: 80
    hostPort: 80
    protocol: TCP
  - containerPort: 443
    hostPort: 443
    protocol: TCP
  - containerPort: 5678
    hostPort: 5678
    protocol: TCP
- role: worker
- role: worker
EOF

# namespace.yaml
cat > namespace.yaml << 'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: n8n
  labels:
    name: n8n
EOF

# configmap.yaml
cat > configmap.yaml << 'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: n8n-config
  namespace: n8n
data:
  N8N_HOST: "n8n.local"
  N8N_PORT: "5678"
  N8N_PROTOCOL: "http"
  WEBHOOK_URL: "http://n8n.local/"
  GENERIC_TIMEZONE: "America/Sao_Paulo"
  N8N_LOG_LEVEL: "info"
  N8N_LOG_OUTPUT: "console"
  N8N_METRICS: "true"
  N8N_DISABLE_UI: "false"
  N8N_DISABLE_PRODUCTION_MAIN_PROCESS: "false"
  N8N_BASIC_AUTH_ACTIVE: "false"
  N8N_ENCRYPTION_KEY: "n8n-encryption-key-change-this-in-production"
  DB_SQLITE_POOL_SIZE: "1"
  N8N_RUNNERS_ENABLED: "true"
  N8N_GIT_NODE_DISABLE_BARE_REPOS: "true"
  N8N_BLOCK_ENV_ACCESS_IN_NODE: "false"
  N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS: "true"
EOF

# pvc.yaml
cat > pvc.yaml << 'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: n8n-data
  namespace: n8n
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 10Gi
  storageClassName: standard
EOF

# deployment.yaml
cat > deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: n8n
  namespace: n8n
  labels:
    app: n8n
spec:
  replicas: 1
  selector:
    matchLabels:
      app: n8n
  template:
    metadata:
      labels:
        app: n8n
    spec:
      containers:
      - name: n8n
        image: n8nio/n8n:latest
        imagePullPolicy: IfNotPresent
        ports:
        - containerPort: 5678
          name: http
        envFrom:
        - configMapRef:
            name: n8n-config
        volumeMounts:
        - name: n8n-data
          mountPath: /home/node/.n8n
        resources:
          requests:
            memory: "1Gi"
            cpu: "500m"
          limits:
            memory: "2Gi"
            cpu: "1000m"
        livenessProbe:
          httpGet:
            path: /healthz
            port: 5678
          initialDelaySeconds: 60
          periodSeconds: 30
          timeoutSeconds: 10
          failureThreshold: 3
        readinessProbe:
          httpGet:
            path: /healthz
            port: 5678
          initialDelaySeconds: 30
          periodSeconds: 10
          timeoutSeconds: 5
          failureThreshold: 3
        securityContext:
          runAsNonRoot: true
          runAsUser: 1000
          allowPrivilegeEscalation: false
          readOnlyRootFilesystem: false
      volumes:
      - name: n8n-data
        persistentVolumeClaim:
          claimName: n8n-data
      securityContext:
        fsGroup: 1000
EOF

# service.yaml
cat > service.yaml << 'EOF'
apiVersion: v1
kind: Service
metadata:
  name: n8n-service
  namespace: n8n
  labels:
    app: n8n
spec:
  type: NodePort
  ports:
  - port: 5678
    targetPort: 5678
    nodePort: 30000
    protocol: TCP
    name: http
  selector:
    app: n8n
EOF

# ingress.yaml
cat > ingress.yaml << 'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: n8n-ingress
  namespace: n8n
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
    nginx.ingress.kubernetes.io/ssl-redirect: "false"
spec:
  rules:
  - host: n8n.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: n8n-service
            port:
              number: 5678
EOF

log "✅ Arquivos de configuração criados"

# 5. Criar cluster Kind
log "🏗️ Criando cluster Kind..."
kind create cluster --config kind-config.yaml --name n8n-cluster

# Verificar se cluster está funcionando
kubectl cluster-info --context kind-n8n-cluster

log "✅ Cluster Kind criado com sucesso"

# 6. Instalar NGINX Ingress Controller
log "📦 Instalando NGINX Ingress Controller..."
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml

# Aguardar ingress controller estar pronto
log "⏳ Aguardando NGINX Ingress Controller estar pronto..."
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=120s

log "✅ NGINX Ingress Controller instalado"

# 7. Aplicar manifests do n8n
log "🚀 Deployando n8n..."

# Criar namespace
kubectl apply -f namespace.yaml

# Aplicar configurações
kubectl apply -f configmap.yaml
kubectl apply -f pvc.yaml
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml

# Aguardar ingress controller estar totalmente pronto
sleep 10
kubectl apply -f ingress.yaml

log "✅ Manifests do n8n aplicados"

# 8. Aguardar n8n estar pronto
log "⏳ Aguardando n8n estar pronto..."
kubectl wait -n n8n --for=condition=ready pod -l app=n8n --timeout=300s

# 9. Verificar status
log "🔍 Verificando status do deploy..."

echo ""
info "📊 Status dos recursos:"
kubectl get pods -n n8n
echo ""
kubectl get svc -n n8n
echo ""
kubectl get ingress -n n8n
echo ""
kubectl get pvc -n n8n

# 10. Testar acesso
log "🧪 Testando acesso ao n8n..."

# Aguardar um pouco mais para garantir que está totalmente pronto
sleep 10

# Testar health check
if curl -s http://localhost:5678/healthz > /dev/null; then
    log "✅ n8n está acessível via localhost:5678"
else
    warn "⚠️ n8n pode não estar totalmente pronto ainda"
fi

# 11. Criar script de acesso
cat > access-n8n.sh << 'EOF'
#!/bin/bash

echo "🚀 Acessando n8n no Kind Kubernetes..."
echo ""
echo "Opções de acesso:"
echo "1. Via port-forward (recomendado):"
echo "   kubectl port-forward -n n8n svc/n8n-service 5678:5678"
echo "   Depois acesse: http://localhost:5678"
echo ""
echo "2. Via NodePort:"
echo "   Acesse: http://localhost:5678"
echo ""
echo "3. Via Ingress (adicione ao /etc/hosts):"
echo "   echo '127.0.0.1 n8n.local' | sudo tee -a /etc/hosts"
echo "   Acesse: http://n8n.local"
echo ""

# Verificar se o cluster está rodando
if ! kubectl get pods -n n8n > /dev/null 2>&1; then
    echo "❌ Cluster n8n não encontrado. Execute:"
    echo "   ./deploy-n8n-from-scratch.sh"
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
EOF

chmod +x access-n8n.sh

# 12. Criar script de monitoramento
cat > monitor-n8n.sh << 'EOF'
#!/bin/bash

echo "🔍 n8n Status Monitor"
echo "==================="
echo "📊 Pods:"
kubectl get pods -n n8n
echo ""
echo "🌐 Services:"
kubectl get svc -n n8n
echo ""
echo "📦 PVC:"
kubectl get pvc -n n8n
echo ""
echo "🔗 Ingress:"
kubectl get ingress -n n8n
echo ""
echo "📈 Resources:"
kubectl top pods -n n8n 2>/dev/null || echo "Metrics server not available"
echo ""
echo "🔍 Recent logs:"
kubectl logs -n n8n deployment/n8n --tail=10
EOF

chmod +x monitor-n8n.sh

# 13. Criar script de limpeza
cat > cleanup-n8n.sh << 'EOF'
#!/bin/bash

echo "🧹 Limpando ambiente n8n..."

# Parar port-forwards
pkill -f "kubectl port-forward" 2>/dev/null || true

# Deletar cluster
kind delete cluster --name n8n-cluster

echo "✅ Ambiente limpo"
EOF

chmod +x cleanup-n8n.sh

# 14. Finalizar
echo ""
log "🎉 Deploy do n8n concluído com sucesso!"
echo ""
info "📋 Comandos úteis:"
echo "  ./access-n8n.sh          - Acessar n8n"
echo "  ./monitor-n8n.sh          - Monitorar status"
echo "  ./cleanup-n8n.sh          - Limpar ambiente"
echo ""
info "🌐 Acesso ao n8n:"
echo "  http://localhost:5678     - Via port-forward"
echo "  http://n8n.local         - Via ingress (adicione ao /etc/hosts)"
echo ""
info "📊 Status atual:"
kubectl get pods -n n8n
echo ""
log "✅ Pronto para usar! Execute './access-n8n.sh' para acessar o n8n"
