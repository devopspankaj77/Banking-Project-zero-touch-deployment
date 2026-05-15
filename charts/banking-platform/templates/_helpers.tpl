{{/*
Expand full image name
*/}}
{{- define "banking-platform.image" -}}
{{- $registry := default .root.Values.global.imageRegistry .image.registry -}}
{{- if $registry -}}{{- printf "%s/" $registry -}}{{- end -}}
{{- $tag := default .root.Values.global.imageTag .image.tag -}}
{{- .image.repository -}}:{{- default "latest" $tag }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "banking-platform.labels" -}}
app.kubernetes.io/part-of: banking-platform
app.kubernetes.io/managed-by: helm
{{- end }}

{{/*
Use Istio (default when mesh.provider is not linkerd)
*/}}
{{- define "banking-platform.istio" -}}
{{- if not .Values.mesh -}}
true
{{- else -}}
{{- if eq .Values.mesh.provider "linkerd" -}}

{{- else -}}
true
{{- end -}}
{{- end -}}
{{- end }}

{{/*
Use Linkerd
*/}}
{{- define "banking-platform.linkerd" -}}
{{- if .Values.mesh -}}
{{- if eq .Values.mesh.provider "linkerd" -}}
true
{{- end -}}
{{- end -}}
{{- end }}
