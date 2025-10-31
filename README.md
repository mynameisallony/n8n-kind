# n8n no Kind Kubernetes

Este projeto configura um cluster Kind (Kubernetes in Docker) com n8n para automação de workflows.

## 🚀 Deploy Completo

### 🔧 Comandos Úteis

```bash
# Parar o cluster
kind delete cluster --name n8n-cluster

# Recriar o cluster
kind create cluster --config kind-config.yaml --name n8n-cluster

# Aplicar manifests
kubectl apply -f namespace.yaml
kubectl apply -f configmap.yaml -f pvc.yaml -f deployment.yaml -f service.yaml -f ingress.yaml

# Instalar NGINX Ingress
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
```

O deploy do n8n no Kind Kubernetes foi realizado com sucesso! 

### Arquivos Criados

- `kind-config.yaml` - Configuração do cluster Kind
- `namespace.yaml` - Namespace para o n8n
- `configmap.yaml` - Configurações do n8n
- `pvc.yaml` - Armazenamento persistente
- `deployment.yaml` - Deployment do n8n
- `service.yaml` - Serviço NodePort
- `ingress.yaml` - Ingress para acesso via hostname
- `access-n8n.sh` - Script para facilitar acesso

### 🎯 Como Acessar o n8n

#### Opção 1: Port Forward (Recomendado)
```bash
./access-n8n.sh
```
ou
```bash
kubectl port-forward -n n8n svc/n8n-service 3000:3000
```
Depois acesse: http://localhost:3000

#### Opção 2: Via Ingress
1. Adicione ao `/etc/hosts`:
```bash
echo '127.0.0.1 n8n.local' | sudo tee -a /etc/hosts
```
2. Acesse: http://n8n.local

### 📊 Verificar Status

```bash
# Ver pods
kubectl get pods -n n8n

# Ver serviços
kubectl get svc -n n8n

# Ver ingress
kubectl get ingress -n n8n

# Ver logs
kubectl logs -n n8n deployment/n8n
```

### 🗂️ Estrutura do Deploy

- **Namespace**: n8n
- **Storage**: 10Gi PVC com classe standard
- **Recursos**: 512Mi RAM, 250m CPU (requests)
- **Limites**: 1Gi RAM, 500m CPU
- **Porta**: 3000 (mapeada para localhost:3000)

### 🔧 Comandos Úteis

```bash
# Parar o cluster
kind delete cluster --name n8n-cluster

# Recriar o cluster
kind create cluster --config kind-config.yaml --name n8n-cluster

# Aplicar manifests
kubectl apply -f namespace.yaml
kubectl apply -f configmap.yaml -f pvc.yaml -f deployment.yaml -f service.yaml -f ingress.yaml

# Instalar NGINX Ingress
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
```

### 🎉 Status Atual

✅ Cluster Kind criado  
✅ NGINX Ingress instalado  
✅ n8n deployado e funcionando  
✅ Armazenamento persistente configurado  
✅ Acesso via port-forward funcionando  

O n8n está pronto para uso! 🚀

