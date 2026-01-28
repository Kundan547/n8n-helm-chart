# n8n Helm Chart

A production-ready Helm chart for deploying n8n workflow automation platform with PostgreSQL database on Kubernetes.

## Features

- ✅ n8n deployed as a Deployment with configurable replicas
- ✅ PostgreSQL deployed as a StatefulSet for data persistence
- ✅ Persistent storage with PV and PVC for both n8n and PostgreSQL
- ✅ Secrets management for passwords and encryption keys
- ✅ Configurable resources, replicas, and storage sizes
- ✅ Optional Ingress support
- ✅ Health checks and probes
- ✅ Namespace isolation
- ✅ Fully customizable through values.yaml

## Prerequisites

- Kubernetes 1.19+
- Helm 3.0+
- StorageClass configured in your cluster (default: `standard`)

## Installation

### Quick Start

1. Clone or download this Helm chart
2. Review and customize `values.yaml` to match your requirements
3. Install the chart:

```bash
helm install n8n ./n8n-helm-chart
```

### Custom Installation

Install with custom values:

```bash
helm install n8n ./n8n-helm-chart -f my-values.yaml
```

Install in a specific namespace:

```bash
helm install n8n ./n8n-helm-chart --namespace n8n-production --create-namespace
```

## Configuration

### Important: Update Secrets

Before deploying to production, **you must update the secrets** in `values.yaml`:

```bash
# Generate base64 encoded password
echo -n 'your_secure_password' | base64

# Generate base64 encoded encryption key
echo -n 'your_secure_encryption_key_32_chars_min' | base64
```

Update these values in `values.yaml`:
```yaml
secrets:
  postgresPassword: "<your_base64_password>"
  encryptionKey: "<your_base64_encryption_key>"
```

### Key Configuration Options

| Parameter | Description | Default |
|-----------|-------------|---------|
| `namespace.name` | Kubernetes namespace | `n8n-system` |
| `namespace.create` | Create namespace automatically | `true` |
| `n8n.replicaCount` | Number of n8n replicas | `1` |
| `n8n.image.repository` | n8n Docker image | `n8nio/n8n` |
| `n8n.image.tag` | n8n image tag | `latest` |
| `n8n.persistence.size` | n8n storage size | `5Gi` |
| `postgresql.replicaCount` | Number of PostgreSQL replicas | `1` |
| `postgresql.image.tag` | PostgreSQL version | `15-alpine` |
| `postgresql.persistence.size` | PostgreSQL storage size | `10Gi` |
| `postgresql.database.name` | Database name | `n8n` |
| `postgresql.database.user` | Database user | `n8nuser` |

### Storage Configuration

The chart uses PersistentVolumes with `hostPath` by default. For production use, consider:

1. **Change storage class** to use cloud provider storage:
```yaml
n8n:
  persistence:
    storageClass: "gp2"  # AWS EBS
    # storageClass: "standard-rwo"  # GCP
    # storageClass: "default"  # Azure
```

2. **Adjust storage sizes** based on your needs:
```yaml
n8n:
  persistence:
    size: 20Gi

postgresql:
  persistence:
    size: 50Gi
```

### Resource Configuration

Adjust resources based on your workload:

```yaml
n8n:
  resources:
    requests:
      memory: "1Gi"
      cpu: "500m"
    limits:
      memory: "2Gi"
      cpu: "1000m"
```

### Ingress Configuration

To enable external access through Ingress:

```yaml
ingress:
  enabled: true
  className: "nginx"
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
  hosts:
    - host: n8n.yourdomain.com
      paths:
        - path: /
          pathType: Prefix
  tls:
    - secretName: n8n-tls
      hosts:
        - n8n.yourdomain.com
```

## Accessing n8n

### Port Forward (Development)

```bash
kubectl port-forward -n n8n-system svc/n8n 5678:5678
```

Then visit: http://localhost:5678

### NodePort (Testing)

Change service type to NodePort:
```yaml
n8n:
  service:
    type: NodePort
```

### LoadBalancer (Cloud)

Change service type to LoadBalancer:
```yaml
n8n:
  service:
    type: LoadBalancer
```

### Ingress (Production)

Enable and configure Ingress as shown above.

## Upgrading

```bash
helm upgrade n8n ./n8n-helm-chart
```

With custom values:
```bash
helm upgrade n8n ./n8n-helm-chart -f my-values.yaml
```

## Uninstalling

```bash
helm uninstall n8n
```

**Note:** This will not delete PersistentVolumes by default (they have a `Retain` policy). Delete them manually if needed:

```bash
kubectl delete pv n8n-pv postgresql-pv
```

## Troubleshooting

### Check Pod Status

```bash
kubectl get pods -n n8n-system
```

### View Logs

n8n logs:
```bash
kubectl logs -f -n n8n-system -l app.kubernetes.io/component=n8n
```

PostgreSQL logs:
```bash
kubectl logs -f -n n8n-system -l app.kubernetes.io/component=postgresql
```

### Check PVC Status

```bash
kubectl get pvc -n n8n-system
```

### Database Connection Issues

If n8n can't connect to PostgreSQL:
1. Check PostgreSQL pod is running
2. Verify secret values are correct
3. Check network policies aren't blocking communication

### Storage Issues

If pods are in `Pending` state due to storage:
1. Verify StorageClass exists: `kubectl get storageclass`
2. Check PV and PVC bindings: `kubectl get pv,pvc -n n8n-system`
3. Ensure sufficient storage is available on nodes (for hostPath)

## Security Considerations

1. **Change default secrets** before production deployment
2. Use **strong encryption keys** (minimum 32 characters)
3. Enable **TLS/SSL** through Ingress
4. Consider using **external secrets management** (e.g., HashiCorp Vault, AWS Secrets Manager)
5. Review and adjust **network policies** as needed
6. Regularly **update images** to get security patches

## Architecture

```
┌─────────────────────────────────────────┐
│         Kubernetes Cluster              │
│  ┌───────────────────────────────────┐  │
│  │     Namespace: n8n-system         │  │
│  │                                   │  │
│  │  ┌─────────────┐  ┌────────────┐ │  │
│  │  │  n8n Pod    │  │PostgreSQL  │ │  │
│  │  │ (Deployment)│→ │   Pod      │ │  │
│  │  │             │  │(StatefulSet)│ │  │
│  │  └──────┬──────┘  └─────┬──────┘ │  │
│  │         │                │        │  │
│  │    ┌────▼────┐      ┌───▼────┐   │  │
│  │    │ n8n-pvc │      │ pg-pvc │   │  │
│  │    └────┬────┘      └───┬────┘   │  │
│  │         │                │        │  │
│  │    ┌────▼────┐      ┌───▼────┐   │  │
│  │    │ n8n-pv  │      │ pg-pv  │   │  │
│  │    └─────────┘      └────────┘   │  │
│  │                                   │  │
│  │         ┌────────────┐            │  │
│  │         │  Secrets   │            │  │
│  │         └────────────┘            │  │
│  └───────────────────────────────────┘  │
└─────────────────────────────────────────┘
```

## Support

For issues related to:
- **n8n**: Visit https://community.n8n.io/
- **This Helm Chart**: Open an issue in the repository
- **Kubernetes**: Consult Kubernetes documentation

## License

This Helm chart is provided as-is for deploying n8n. Please refer to n8n's license for the application itself.