{{- define "app.selectorLabels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "app.labels" -}}
{{ include "app.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end }}

{{- define "app.image" -}}
{{ .Values.image.repository }}:{{ .Values.image.tag }}{{ with .Values.image.digest }}@{{ . }}{{ end }}
{{- end }}

{{- define "app.databaseEnv" -}}
- name: PGHOST
  value: {{ .Values.database.host | quote }}
- name: PGPORT
  value: {{ .Values.database.port | quote }}
- name: PGDATABASE
  value: {{ .Values.database.name | quote }}
- name: PGSSLMODE
  value: {{ .Values.database.sslmode | quote }}
- name: PGSSLROOTCERT
  value: /etc/internal-ca/ca.crt
- name: PGUSER
  valueFrom:
    secretKeyRef:
      name: {{ .Values.database.secretName }}
      key: username
- name: DB_PASSWORD_FILE
  value: /etc/db-credentials/password
{{- end }}

{{- define "app.databaseMounts" -}}
- name: internal-ca
  mountPath: /etc/internal-ca
  readOnly: true
- name: db-credentials
  mountPath: /etc/db-credentials
  readOnly: true
{{- end }}

{{- define "app.databaseVolumes" -}}
- name: internal-ca
  configMap:
    name: {{ .Values.database.caConfigMap }}
- name: db-credentials
  secret:
    secretName: {{ .Values.database.secretName }}
    defaultMode: 0440
    items:
      - key: password
        path: password
{{- end }}

{{- define "app.containerSecurityContext" -}}
allowPrivilegeEscalation: false
readOnlyRootFilesystem: true
capabilities:
  drop: [ALL]
{{- end }}

{{- define "app.podSecurityContext" -}}
runAsNonRoot: true
runAsUser: 10001
runAsGroup: 10001
fsGroup: 10001
seccompProfile:
  type: RuntimeDefault
{{- end }}
