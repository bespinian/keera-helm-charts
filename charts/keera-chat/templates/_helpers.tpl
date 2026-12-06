{{/*
Expand the name of the chart.
*/}}
{{- define "keera-chat.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "keera-chat.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "keera-chat.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "keera-chat.labels" -}}
helm.sh/chart: {{ include "keera-chat.chart" . }}
{{ include "keera-chat.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "keera-chat.selectorLabels" -}}
app.kubernetes.io/name: {{ include "keera-chat.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "keera-chat.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "keera-chat.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Name of the Secret holding the credentials
*/}}
{{- define "keera-chat.credentials.secretName" -}}
{{- default (include "keera-chat.fullname" .) .Values.credentials.existingSecret.name }}
{{- end }}

{{/*
Fails on a missing or malformed setting, Keera Chat refuses to start with one
*/}}
{{- define "keera-chat.validate" -}}
{{- if not .Values.publicUrl }}
{{- fail "publicUrl is required, Keera Chat as a browser reaches it, such as https://chat.example.ch" }}
{{- end }}
{{- if not .Values.gateway.url }}
{{- fail "gateway.url is required, Keera Gateway as a browser reaches it, such as https://keera.example.ch" }}
{{- end }}
{{- range $setting, $url := dict "publicUrl" .Values.publicUrl "gateway.url" .Values.gateway.url "gateway.internalUrl" .Values.gateway.internalUrl "agents.internalUrl" .Values.agents.internalUrl }}
{{- with $url }}
{{- $u := urlParse (trimSuffix "/" .) }}
{{- if or (not (has $u.scheme (list "http" "https"))) (not $u.host) $u.userinfo $u.path $u.query $u.fragment }}
{{- fail (printf "%s must be an http or https address without a path, such as https://host.example.ch, not %q" $setting .) }}
{{- end }}
{{- end }}
{{- end }}
{{- if and (not .Values.credentials.existingSecret.name) (lt (len .Values.credentials.secretKey) 16) }}
{{- fail "credentials.secretKey must be at least 16 characters, or set credentials.existingSecret.name" }}
{{- end }}
{{- end }}
