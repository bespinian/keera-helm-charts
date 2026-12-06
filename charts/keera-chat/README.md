# Keera Chat Helm Chart

Installs Keera Chat in a Kubernetes cluster.

**Homepage:** <https://keera.ch/en/chat>

Keera Chat is a chat in the browser for the people behind a [Keera Gateway](../keera-gateway). People sign in with their Keera account, and every message goes through the gateway with their own key. Keera Chat keeps no state: conversations stay in the browser, so it needs no database or volume and runs as any number of replicas.

## Quickstart

This installs Keera Chat in the namespace `keera-chat`, next to a gateway installed with the keera-gateway chart in the namespace `keera-gateway`.

1. Create a namespace and a Secret holding a randomly generated secret key:

   ```sh
   kubectl create namespace keera-chat

   kubectl create secret generic keera-chat-credentials \
     --namespace keera-chat \
     --from-literal=KEERA_CHAT_SECRET_KEY="$(openssl rand -hex 32)"
   ```

   The key name matches the default of `credentials.existingSecret.secretSecretKey`.

2. Let people sign in to Keera Chat by setting `chatUrl` on the gateway, the `publicUrl` below:

   ```sh
   helm upgrade keera-gateway oci://ghcr.io/bespinian/keera-helm-charts/keera-gateway \
     --namespace keera-gateway \
     --reset-then-reuse-values \
     --set chatUrl=https://chat.example.ch
   ```

3. Install the chart, referencing that Secret and exposing Keera Chat at `publicUrl`:

   ```sh
   helm upgrade --install keera-chat oci://ghcr.io/bespinian/keera-helm-charts/keera-chat \
     --version 0.1.0 \
     --namespace keera-chat \
     --set publicUrl=https://chat.example.ch \
     --set gateway.url=https://keera.example.ch \
     --set gateway.internalUrl=http://keera-gateway.keera-gateway.svc \
     --set credentials.existingSecret.name=keera-chat-credentials \
     --set ingress.enabled=true \
     --set ingress.hostname=chat.example.ch \
     --set ingress.tls=true
   ```

4. Wait for Keera Chat to become ready, then visit <https://chat.example.ch>:

   ```sh
   kubectl --namespace keera-chat rollout status deployment/keera-chat
   ```

Signing in sends the browser back to `publicUrl`, so Keera Chat works only there, not through a port-forward.

## Exposing Keera Chat

People reach Keera Chat at `publicUrl`, which must match `chatUrl` on the gateway. Expose it through `ingress` or `httpRoute`, and keep in mind:

- Keera Chat runs at the root of its own host. Its addresses take no path.
- Each request carries the whole conversation and its files, up to `maxBodyBytes` (32 MiB by default). Let the proxy accept that much, such as with `nginx.ingress.kubernetes.io/proxy-body-size: 32m` for ingress-nginx, whose default is 1 MiB.
- Replies stream for as long as the model writes. The proxy must not buffer them or cut them short, such as with `nginx.ingress.kubernetes.io/proxy-buffering: "off"` and `nginx.ingress.kubernetes.io/proxy-read-timeout: "600"` for ingress-nginx.

Set `gateway.internalUrl` and `agents.internalUrl` to the in-cluster Services to skip the public route.

See [Run Keera Chat](https://docs.keera.ch/operate/chat/) for all settings.

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| affinity | object | `{}` | Affinity of the pods. |
| agents.internalUrl | string | `""` | Keera Agents as Keera Chat reaches it, such as http://keera-agents.keera-agents.svc. Empty is the gateway's agentsUrl. |
| autoscaling.enabled | bool | `false` | Create a HorizontalPodAutoscaler, which then sets the replicas. |
| autoscaling.maxReplicas | int | `100` | The most replicas. |
| autoscaling.minReplicas | int | `1` | The fewest replicas. |
| autoscaling.targetCPUUtilizationPercentage | int | `80` | CPU utilization to scale at. |
| credentials.existingSecret.name | string | `""` | Use this existing Secret instead. When set, secretKey above is ignored. |
| credentials.existingSecret.secretSecretKey | string | `"KEERA_CHAT_SECRET_KEY"` | Key in the existing Secret holding the secret key. |
| credentials.secretKey | string | `""` | Encrypts the sign-in cookie, at least 16 characters. Required unless existingSecret.name is set. |
| extraEnvVars | list | `[]` | Further environment variables of the Keera Chat container. |
| fullnameOverride | string | `""` | Overrides the full name of the release's resources. |
| gateway.internalUrl | string | `""` | Keera Gateway as Keera Chat reaches it, such as http://keera-gateway.keera-gateway.svc. Empty is gateway.url. |
| gateway.url | string | `""` | Required. Keera Gateway as a browser reaches it, such as https://keera.example.ch. |
| httpRoute.annotations | object | `{}` | Annotations of the HTTPRoute. |
| httpRoute.enabled | bool | `false` | Create an HTTPRoute. |
| httpRoute.hostnames | list | `[]` | Host names of the HTTPRoute. Empty matches any host. |
| httpRoute.labels | object | `{}` | Labels of the HTTPRoute. |
| httpRoute.parentRefs | list | `[]` | Gateways the route attaches to. |
| httpRoute.rules | list | `[{"matches":[{"path":{"type":"PathPrefix","value":"/"}}]}]` | Rules of the HTTPRoute. The backend is always the Keera Chat service; each rule may set matches, filters and timeouts. |
| image.pullPolicy | string | `"IfNotPresent"` | Image pull policy. |
| image.repository | string | `"ghcr.io/bespinian/keera-chat"` | Image of Keera Chat. |
| image.tag | string | `""` | Overrides the image tag whose default is the chart appVersion. |
| imagePullSecrets | list | `[]` | Secrets to pull the Keera Chat image with. See https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/ |
| ingress.annotations | object | `{}` | Annotations of the Ingress. |
| ingress.enabled | bool | `false` | Create an Ingress. |
| ingress.extraHosts | list | `[]` | Further host names. |
| ingress.extraTls | list | `[]` | Further TLS entries. |
| ingress.hostname | string | `""` | Host name of the Ingress. Empty matches any host. |
| ingress.ingressClassName | string | `""` | IngressClass of the Ingress. |
| ingress.labels | object | `{}` | Labels of the Ingress. |
| ingress.tls | bool | `false` | TLS for hostname and extraHosts from the Secret <fullname>-tls. |
| logFormat | string | `""` | text or json. Empty is text. |
| logLevel | string | `""` | debug, info, warn or error. Empty is info. |
| maxBodyBytes | string | `""` | The largest request in bytes, at least 1048576. Empty is 33554432, 32 MiB. |
| nameOverride | string | `""` | Overrides the chart name. |
| nodeSelector | object | `{}` | Node selector of the pods. |
| podAnnotations | object | `{}` | Annotations of the pods. |
| podLabels | object | `{}` | Labels of the pods. |
| podSecurityContext | object | `{"runAsNonRoot":true,"seccompProfile":{"type":"RuntimeDefault"}}` | Security context of the pods. |
| publicUrl | string | `""` | Required. The address a browser reaches Keera Chat on, without a path, such as https://chat.example.ch. Set it on Keera Gateway as chatUrl too. |
| replicaCount | int | `1` | Number of replicas. Keera Chat keeps no state, so any number works. |
| resources | object | `{}` | Resources of the Keera Chat container. |
| secureCookies | bool | true when publicUrl is https | Marks the sign-in cookie Secure. |
| securityContext | object | `{"allowPrivilegeEscalation":false,"capabilities":{"drop":["ALL"]},"readOnlyRootFilesystem":true}` | Security context of the Keera Chat container. |
| service.port | int | `80` | Port of the Service. |
| service.type | string | `"ClusterIP"` | Type of the Service. |
| serviceAccount.annotations | object | `{}` | Annotations of the ServiceAccount. |
| serviceAccount.automount | bool | `false` | Mount the ServiceAccount's API credentials. Keera Chat does not use them. |
| serviceAccount.create | bool | `true` | Create a ServiceAccount. |
| serviceAccount.name | string | `""` | Name of the ServiceAccount. Empty is the full name when create is true, and the namespace's default otherwise. |
| tolerations | list | `[]` | Tolerations of the pods. |
| volumeMounts | list | `[]` | Further volume mounts of the Keera Chat container. |
| volumes | list | `[]` | Further volumes of the pods. |
