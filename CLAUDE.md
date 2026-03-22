# CLAUDE.md — Project Context for web-viewer-sample

## Project Overview
NVIDIA Omniverse Web Viewer Sample — a React/Vite app (v1.5.2) that streams a Kit application to the browser via WebRTC. Served by nginx in production.

## Docker Images

| Image | Docker Hub Tag |
|-------|---------------|
| Web Viewer (nginx) | `dineshkrish93/dk-public-repo:web-viewer-sample-1.5.2` |
| Kit App (streaming) | `dineshkrish93/dk-public-repo:kit-app-editor-1-streaming` |

## Building

```bash
docker build -t web-viewer-sample .
```

- `stream.config.json` must be copied in the build (was missing initially, now fixed in Dockerfile)
- `.npmrc` is copied as-is (no secrets mount) — NVIDIA registry: `edge.urm.nvidia.com:443`
- Docker credential helper fix required on this machine:
  ```bash
  echo '{"auths": {}}' > ~/.docker/config.json
  ```

## Stream Configuration (`stream.config.json`)
- `source: "local"` — browser connects directly to Kit app via WebRTC
- `server` — IP the **browser** uses to reach the Kit app signaling port (NOT the nginx container)
- `signalingPort` — WebRTC signaling port the browser connects to
- For Kubernetes/minikube: set `server` to minikube node IP and `signalingPort` to the NodePort exposing kit-app port 49100

Current config (minikube):
```json
"local": {
    "server": "192.168.49.2",
    "signalingPort": 30100,
    "mediaPort": null
}
```

After changing `stream.config.json`, the web-viewer image **must be rebuilt and pushed** since the config is baked into the JS bundle at build time.

## Kit App Ports
| Port | Protocol | Purpose |
|------|----------|---------|
| 49100 | TCP | WebRTC signaling |
| 49000–49007 | UDP | WebRTC media |
| 47995–48012 | UDP | WebRTC media (extended range) |
| 8011 | TCP | Kit REST API |
| 8111 | TCP | Kit web UI |

## Docker Compose (local)

```bash
docker compose up -d     # start
docker compose down      # stop
```

Both containers in same compose network. Kit app needs `shm_size: 4gb` and `NVIDIA_VISIBLE_DEVICES=all`.

## Kubernetes / ArgoCD

### Manifest location
`k8s/deployment.yaml` — single file with Namespace, Deployment, and Service.

### Naming convention
`<object-type>-<username>-<object-name>` e.g.:
- Namespace: `namespace-dinesh`
- Deployment: `deployment-dinesh-omniverse-viewer`
- Service: `service-dinesh-omniverse-viewer`
- Containers: `container-dinesh-kit-app`, `container-dinesh-web-viewer`

### Accessing the app
```bash
minikube ip   # → 192.168.49.2
```
Web viewer: **http://192.168.49.2:30080**
Kit app signaling NodePort: **192.168.49.2:30100**

### GPU support
Minikube must be started with:
```bash
minikube start --gpus all --driver=docker
```
This auto-installs the `nvidia-device-plugin` addon. The deployment requests `nvidia.com/gpu: "1"`.

### imagePullPolicy
All containers use `imagePullPolicy: IfNotPresent`.

## Pushing large images to Docker Hub
The kit-app image is ~8GB. If the push fails mid-upload, use a retry loop:
```bash
until docker push dineshkrish93/dk-public-repo:kit-app-editor-1-streaming; do
  echo "Retrying..."; sleep 5
done
```
Docker caches already-uploaded layers so each retry only re-attempts the failed layer.
