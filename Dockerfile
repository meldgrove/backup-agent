# Meldgrove Backup Agent: one Go binary without dependencies, and pg_dump
# (README.md).
FROM golang:1.27-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS build
WORKDIR /src
COPY go.mod ./
COPY *.go ./
RUN go vet ./... && CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o /backup-agent .

# Alpine 3.25 ships pg_dump 18, which dumps PostgreSQL 18 and older servers.
# The release workflow starts the image with uname, id and printenv.
FROM alpine:3.25@sha256:69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc
RUN apk add --no-cache postgresql18-client
COPY --from=build /backup-agent /usr/local/bin/backup-agent
# nobody: reads the volumes (mounted read-only) and writes only the dump to
# BACKUP_TMP_DIR (/tmp). It opens no port.
USER 65534:65534
# Set by the Release workflow; the agent reports it to Backup.
ARG APP_VERSION=""
ENV APP_VERSION=${APP_VERSION}
ENTRYPOINT ["/usr/local/bin/backup-agent"]
