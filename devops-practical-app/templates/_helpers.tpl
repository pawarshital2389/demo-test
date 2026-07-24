{{/*
Application full name
*/}}
{{- define "app.fullname" -}}
{{ .Values.app.name }}
{{- end }}

{{/*
MongoDB full name
*/}}
{{- define "mongodb.fullname" -}}
{{ .Values.mongodb.name }}
{{- end }}