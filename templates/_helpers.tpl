{{- define "n8n.namespace" -}}
{{ .Values.global.namespace }}
{{- end }}

{{- define "n8n.secretName" -}}
{{ .Values.secret.name }}
{{- end }}

{{- define "n8n.fullname" -}}
{{ .Release.Name }}-{{ .Values.n8n.name }}
{{- end }}

{{- define "postgres.fullname" -}}
{{ .Release.Name }}-{{ .Values.postgres.name }}
{{- end }}
