# kong-admin-tools

![Version: 1.12.0](https://img.shields.io/badge/Version-1.12.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 2.2](https://img.shields.io/badge/AppVersion-2.2-informational?style=flat-square)

The Cloud-Native Ingress and API-management

**Homepage:** <https://konghq.com/>

## Maintainers

| Name | Email | Url |
| ---- | ------ | --- |
| hbagdi | <harry@konghq.com> |  |
| rainest | <traines@konghq.com> |  |

## Source Code

* <https://konghq.com>

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| admin.annotations | object | `{}` |  |
| admin.enabled | bool | `false` |  |
| admin.http.containerPort | int | `8001` |  |
| admin.http.enabled | bool | `true` |  |
| admin.http.parameters | list | `[]` |  |
| admin.http.servicePort | int | `8001` |  |
| admin.ingress.annotations | object | `{}` |  |
| admin.ingress.enabled | bool | `false` |  |
| admin.ingress.hostname | string | `nil` |  |
| admin.ingress.path | string | `"/"` |  |
| admin.tls.containerPort | int | `8444` |  |
| admin.tls.enabled | bool | `false` |  |
| admin.tls.parameters[0] | string | `"http2"` |  |
| admin.tls.servicePort | int | `8444` |  |
| admin.type | string | `"NodePort"` |  |
| certificate.issuerName | string | `""` |  |
| certificate.sentinel.enabled | bool | `false` |  |
| cluster.annotations | object | `{}` |  |
| cluster.enabled | bool | `false` |  |
| cluster.externalIPs | list | `[]` |  |
| cluster.tls.containerPort | int | `8005` |  |
| cluster.tls.enabled | bool | `false` |  |
| cluster.tls.parameters | list | `[]` |  |
| cluster.tls.servicePort | int | `8005` |  |
| cluster.type | string | `"ClusterIP"` |  |
| clusterName | string | `"dev"` |  |
| clustertelemetry.annotations | object | `{}` |  |
| clustertelemetry.enabled | bool | `false` |  |
| clustertelemetry.externalIPs | list | `[]` |  |
| clustertelemetry.tls.containerPort | int | `8006` |  |
| clustertelemetry.tls.enabled | bool | `false` |  |
| clustertelemetry.tls.parameters | list | `[]` |  |
| clustertelemetry.tls.servicePort | int | `8006` |  |
| clustertelemetry.type | string | `"ClusterIP"` |  |
| container.resources.limits | object | `{}` |  |
| container.resources.requests | object | `{}` |  |
| db.port | int | `5432` |  |
| dblessConfig.config._format_version | string | `"1.1"` |  |
| dblessConfig.config.services | string | `nil` |  |
| dblessConfig.configMap | string | `""` |  |
| deployment | object | `{"kong":{"enabled":true}}` | --------------------------------------------------------------------------- |
| deploymentAnnotations."kuma.io/gateway" | string | `"enabled"` |  |
| deploymentAnnotations."traffic.sidecar.istio.io/includeInboundPorts" | string | `""` |  |
| enterprise | object | `{"enabled":false,"license_secret":"kong-enterprise-license","portal":{"enabled":false},"rbac":{"admin_gui_auth":"basic-auth","admin_gui_auth_conf_secret":"CHANGEME-admin-gui-auth-conf-secret","enabled":false,"session_conf_secret":"kong-session-config"},"smtp":{"admin_emails_from":"none@example.com","admin_emails_reply_to":"none@example.com","auth":{"smtp_password_secret":"CHANGEME-smtp-password","smtp_username":""},"enabled":false,"portal_emails_from":"none@example.com","portal_emails_reply_to":"none@example.com","smtp_admin_emails":"none@example.com","smtp_auth_type":"nil","smtp_host":"smtp.example.com","smtp_port":587,"smtp_ssl":"nil","smtp_starttls":true},"vitals":{"enabled":true}}` | --------------------------------------------------------------------------- Toggle Kong Enterprise features on or off RBAC and SMTP configuration have additional options that must all be set together Other settings should be added to the "env" settings below |
| env.admin_access_log | string | `"off"` |  |
| env.admin_error_log | string | `"/dev/stderr"` |  |
| env.admin_gui_access_log | string | `"off"` |  |
| env.admin_gui_error_log | string | `"/dev/stderr"` |  |
| env.database | string | `"off"` |  |
| env.headers | string | `"off"` |  |
| env.log_level | string | `"warn"` |  |
| env.nginx_http_client_header_buffer_size | string | `"256k"` |  |
| env.nginx_http_large_client_header_buffers | string | `"16 512k"` |  |
| env.nginx_main_env | string | `"REDIS_AUTH_SECRET; env REDIS_AUTH_USER; env REDIS_USE_TLS; env REDIS_SSL_VERIFY; env REDIS_SSL_CA_CERT; env REDIS_USE_MTLS; env REDIS_SSL_CERT; env REDIS_SSL_KEY; env OIDC_SESSION_SECRET"` |  |
| env.nginx_proxy_proxy_buffer_size | string | `"1024k"` |  |
| env.nginx_proxy_proxy_buffers | string | `"8 512k"` |  |
| env.nginx_proxy_proxy_busy_buffers_size | string | `"2048k"` |  |
| env.nginx_worker_processes | string | `"2"` |  |
| env.portal_api_access_log | string | `"off"` |  |
| env.portal_api_error_log | string | `"/dev/stderr"` |  |
| env.prefix | string | `"/kong_prefix/"` |  |
| env.proxy_access_log | string | `"off"` |  |
| env.proxy_error_log | string | `"/dev/stderr"` |  |
| env.vaults | string | `"env"` |  |
| eso.secretStore.kind | string | `"ClusterSecretStore"` |  |
| eso.secretStore.name | string | `"vault"` |  |
| extraConfigMaps | list | `[]` |  |
| extraSecrets | list | `[]` |  |
| extraTrafficExcludeOutboundPorts | string | `"6379,6380,9097,1337"` |  |
| global.deploymentStrategy | string | `"RollingUpdate"` |  |
| global.imagePullSecrets | list | `[]` |  |
| global.imageRegistry | string | `""` |  |
| hpa.enabled | bool | `false` |  |
| hpa.maxReplicas | int | `3` |  |
| hpa.minReplicas | int | `1` |  |
| image.pullPolicy | string | `"IfNotPresent"` |  |
| image.pullSecrets[0] | string | `"regcred"` |  |
| image.repository | string | `"kong"` |  |
| image.tag | string | `"2.2"` |  |
| ingressController | object | `{"admissionWebhook":{"enabled":false,"failurePolicy":"Fail","port":8080},"args":[],"clusterRole":{"create":true,"name":"kong-admin-tools-cluster-role"},"enabled":true,"env":{"kong_admin_tls_skip_verify":true,"log_level":"info","watch_namespace":{"valueFrom":{"fieldRef":{"apiVersion":"v1","fieldPath":"metadata.namespace"}}}},"image":{"repository":"kong/kubernetes-ingress-controller","tag":"2.7.0"},"ingressClass":"kong-admin-tools","installCRDs":false,"livenessProbe":{"failureThreshold":3,"httpGet":{"path":"/healthz","port":10254,"scheme":"HTTP"},"initialDelaySeconds":5,"periodSeconds":10,"successThreshold":1,"timeoutSeconds":5},"rbac":{"create":true},"readinessProbe":{"failureThreshold":30,"httpGet":{"path":"/healthz","port":10254,"scheme":"HTTP"},"initialDelaySeconds":25,"periodSeconds":10,"successThreshold":1,"timeoutSeconds":1},"resources":{},"serviceAccount":{"annotations":{},"create":true,"name":"kong-admin-tools"}}` | --------------------------------------------------------------------------- Kong Ingress Controller's primary purpose is to satisfy Ingress resources created in k8s.  It uses CRDs for more fine grained control over routing and for Kong specific configuration. |
| istio.requestsLimitsEnabled | bool | `true` |  |
| istio.sidecar.enabled | bool | `true` |  |
| istio.sidecar.resources.limits | object | `{}` |  |
| istio.sidecar.resources.requests | object | `{}` |  |
| kongIngress.connect_timeout | int | `60000` |  |
| kongIngress.name | string | `"kong-admin-tools-set-timeouts"` |  |
| kongIngress.read_timeout | int | `60000` |  |
| kongIngress.write_timeout | int | `60000` |  |
| lifecycle.preStop.exec.command[0] | string | `"/bin/sh"` |  |
| lifecycle.preStop.exec.command[1] | string | `"-c"` |  |
| lifecycle.preStop.exec.command[2] | string | `"/bin/sleep 15 && kong quit"` |  |
| livenessProbe.failureThreshold | int | `3` |  |
| livenessProbe.httpGet.path | string | `"/status"` |  |
| livenessProbe.httpGet.port | string | `"metrics"` |  |
| livenessProbe.httpGet.scheme | string | `"HTTP"` |  |
| livenessProbe.initialDelaySeconds | int | `5` |  |
| livenessProbe.periodSeconds | int | `10` |  |
| livenessProbe.successThreshold | int | `1` |  |
| livenessProbe.timeoutSeconds | int | `5` |  |
| logging | object | `{"kong":{"accessLogsEnabled":false}}` | --------------------------------------------------------------------------- Specify Kong configuration This chart takes all entries defined under `.env` and transforms them into into `KONG_*` environment variables for Kong containers. Their names here should match the names used in https://github.com/Kong/kong/blob/master/kong.conf.default See https://docs.konghq.com/latest/configuration also for additional details Values here take precedence over values from other sections of values.yaml, e.g. setting pg_user here will override the value normally set when postgresql.enabled is set below. In general, you should not set values here if they are set elsewhere. |
| manager.annotations | object | `{}` |  |
| manager.enabled | bool | `true` |  |
| manager.externalIPs | list | `[]` |  |
| manager.http.containerPort | int | `8002` |  |
| manager.http.enabled | bool | `true` |  |
| manager.http.parameters | list | `[]` |  |
| manager.http.servicePort | int | `8002` |  |
| manager.ingress.annotations | object | `{}` |  |
| manager.ingress.enabled | bool | `false` |  |
| manager.ingress.hostname | string | `nil` |  |
| manager.ingress.path | string | `"/"` |  |
| manager.tls.containerPort | int | `8445` |  |
| manager.tls.enabled | bool | `true` |  |
| manager.tls.parameters[0] | string | `"http2"` |  |
| manager.tls.servicePort | int | `8445` |  |
| manager.type | string | `"NodePort"` |  |
| migrations.annotations."kuma.io/sidecar-injection" | string | `"disabled"` |  |
| migrations.annotations."sidecar.istio.io/inject" | bool | `false` |  |
| migrations.jobAnnotations | object | `{}` |  |
| migrations.postUpgrade | bool | `true` |  |
| migrations.preUpgrade | bool | `true` |  |
| networkPolicy.enabled | bool | `true` |  |
| networkPolicy.extraIngressFrom | list | `[]` |  |
| networkPolicy.ingressFrom[0].podSelector.matchLabels.app | string | `"istio-ingressgateway"` |  |
| nodeSelector | object | `{}` |  |
| plugins.additional[0] | string | `"cors"` |  |
| plugins.additional[1] | string | `"oidc"` |  |
| plugins.oidc.secretName | string | `"oidc-session-token"` |  |
| podAnnotations | object | `{}` |  |
| podDisruptionBudget.enabled | bool | `false` |  |
| podDisruptionBudget.maxUnavailable | string | `"50%"` |  |
| podLabels | object | `{}` |  |
| podSecurityPolicy.enabled | bool | `false` |  |
| podSecurityPolicy.spec.allowPrivilegeEscalation | bool | `false` |  |
| podSecurityPolicy.spec.fsGroup.rule | string | `"RunAsAny"` |  |
| podSecurityPolicy.spec.hostIPC | bool | `false` |  |
| podSecurityPolicy.spec.hostNetwork | bool | `false` |  |
| podSecurityPolicy.spec.hostPID | bool | `false` |  |
| podSecurityPolicy.spec.privileged | bool | `false` |  |
| podSecurityPolicy.spec.readOnlyRootFilesystem | bool | `true` |  |
| podSecurityPolicy.spec.runAsGroup.rule | string | `"RunAsAny"` |  |
| podSecurityPolicy.spec.runAsUser.rule | string | `"RunAsAny"` |  |
| podSecurityPolicy.spec.seLinux.rule | string | `"RunAsAny"` |  |
| podSecurityPolicy.spec.supplementalGroups.rule | string | `"RunAsAny"` |  |
| podSecurityPolicy.spec.volumes[0] | string | `"configMap"` |  |
| podSecurityPolicy.spec.volumes[1] | string | `"secret"` |  |
| podSecurityPolicy.spec.volumes[2] | string | `"emptyDir"` |  |
| portal.annotations | object | `{}` |  |
| portal.enabled | bool | `true` |  |
| portal.externalIPs | list | `[]` |  |
| portal.http.containerPort | int | `8003` |  |
| portal.http.enabled | bool | `true` |  |
| portal.http.parameters | list | `[]` |  |
| portal.http.servicePort | int | `8003` |  |
| portal.ingress.annotations | object | `{}` |  |
| portal.ingress.enabled | bool | `false` |  |
| portal.ingress.hostname | string | `nil` |  |
| portal.ingress.path | string | `"/"` |  |
| portal.tls.containerPort | int | `8446` |  |
| portal.tls.enabled | bool | `true` |  |
| portal.tls.parameters[0] | string | `"http2"` |  |
| portal.tls.servicePort | int | `8446` |  |
| portal.type | string | `"NodePort"` |  |
| portalapi.annotations | object | `{}` |  |
| portalapi.enabled | bool | `true` |  |
| portalapi.externalIPs | list | `[]` |  |
| portalapi.http.containerPort | int | `8004` |  |
| portalapi.http.enabled | bool | `true` |  |
| portalapi.http.parameters | list | `[]` |  |
| portalapi.http.servicePort | int | `8004` |  |
| portalapi.ingress.annotations | object | `{}` |  |
| portalapi.ingress.enabled | bool | `false` |  |
| portalapi.ingress.hostname | string | `nil` |  |
| portalapi.ingress.path | string | `"/"` |  |
| portalapi.tls.containerPort | int | `8447` |  |
| portalapi.tls.enabled | bool | `true` |  |
| portalapi.tls.parameters[0] | string | `"http2"` |  |
| portalapi.tls.servicePort | int | `8447` |  |
| portalapi.type | string | `"NodePort"` |  |
| postgresql | object | `{"enabled":false,"postgresqlDatabase":"kong","postgresqlUsername":"kong","securityContext":{"enabled":true,"runAsUser":1001},"serviceAccount":{"enabled":true,"name":"kong-admin-tools"}}` | --------------------------------------------------------------------------- Kong can run without a database or use either Postgres or Cassandra as a backend datatstore for it's configuration. By default, this chart installs Kong without a database. If you would like to use a database, there are two options: - (recommended) Deploy and maintain a database and pass the connection   details to Kong via the `env` section. - You can use the below `postgresql` sub-chart to deploy a database   along-with Kong as part of a single Helm release. PostgreSQL chart documentation: https://github.com/helm/charts/blob/main/stable/postgresql/README.md |
| priorityClassName | string | `""` |  |
| proxy.annotations | object | `{}` |  |
| proxy.enabled | bool | `true` |  |
| proxy.externalIPs | list | `[]` |  |
| proxy.http.containerPort | int | `8000` |  |
| proxy.http.enabled | bool | `true` |  |
| proxy.http.parameters | list | `[]` |  |
| proxy.http.servicePort | int | `80` |  |
| proxy.ingress.annotations | object | `{}` |  |
| proxy.ingress.enabled | bool | `false` |  |
| proxy.ingress.hosts | list | `[]` |  |
| proxy.ingress.path | string | `"/"` |  |
| proxy.stream | object | `{}` |  |
| proxy.tls.containerPort | int | `8443` |  |
| proxy.tls.enabled | bool | `false` |  |
| proxy.tls.parameters[0] | string | `"http2"` |  |
| proxy.tls.servicePort | int | `443` |  |
| proxy.type | string | `"ClusterIP"` |  |
| readinessProbe.failureThreshold | int | `30` |  |
| readinessProbe.httpGet.path | string | `"/status"` |  |
| readinessProbe.httpGet.port | string | `"metrics"` |  |
| readinessProbe.httpGet.scheme | string | `"HTTP"` |  |
| readinessProbe.initialDelaySeconds | int | `25` |  |
| readinessProbe.periodSeconds | int | `10` |  |
| readinessProbe.successThreshold | int | `1` |  |
| readinessProbe.timeoutSeconds | int | `1` |  |
| replicas | int | `1` |  |
| secretVolumes | list | `[]` |  |
| securityContext | object | `{}` |  |
| sentinel.port | int | `26379` |  |
| sentinel.secret | string | `"redis-auth"` |  |
| sentinel.ssl.enabled | bool | `false` |  |
| sentinel.ssl.mtls.certSecret | string | `"redis-mtls-certs"` |  |
| sentinel.ssl.mtls.enabled | bool | `false` |  |
| sentinel.ssl.verify | bool | `false` |  |
| serviceMonitor.enabled | bool | `false` |  |
| serviceMonitor.interval | string | `"15s"` |  |
| serviceMonitor.kiali.enabled | bool | `false` |  |
| serviceMonitor.kiali.interval | string | `"15s"` |  |
| serviceMonitor.kiali.port | int | `15090` |  |
| serviceMonitor.kiali.scrapePath | string | `"/stats/prometheus"` |  |
| status.http.containerPort | int | `8100` |  |
| status.http.enabled | bool | `true` |  |
| status.tls.containerPort | int | `8543` |  |
| status.tls.enabled | bool | `false` |  |
| tolerations | list | `[]` |  |
| tracing.enabled | bool | `false` |  |
| tracing.samplingRate | string | `"1.0"` |  |
| updateStrategy | object | `{}` |  |
| waitImage | object | `{"pullPolicy":"IfNotPresent","repository":"bash","tag":5}` | --------------------------------------------------------------------------- |