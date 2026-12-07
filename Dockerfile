# One image for both workers; the container's command picks one:
#   backup-postgres   postgres/backup_postgres.py
#   backup-mongo      mongo/backup_mongo.sh
FROM docker.io/rclone/rclone:1.66 AS rclone

# Only its mongodump is used.
FROM docker.io/library/mongo:7.0.11-jammy AS mongo

FROM docker.io/library/python:3.12-slim-bookworm

LABEL org.opencontainers.image.source=https://github.com/andrewtheguy/db-backup

# Set environment variables to reduce output from debconf
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    wget \
    gnupg \
    lsb-release \
    tini \
    libgssapi-krb5-2 \
    && rm -rf /var/lib/apt/lists/*

RUN wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | gpg --dearmor -o /usr/share/keyrings/postgresql-archive-keyring.gpg

RUN echo "deb [signed-by=/usr/share/keyrings/postgresql-archive-keyring.gpg] http://apt.postgresql.org/pub/repos/apt $(lsb_release -cs)-pgdg main" > /etc/apt/sources.list.d/pgdg.list

RUN apt-get update && apt-get install -y --no-install-recommends \
    postgresql-client-16 \
    && rm -rf /var/lib/apt/lists/*

COPY --from=rclone /usr/local/bin/rclone /usr/local/bin/rclone
COPY --from=mongo /usr/bin/mongodump /usr/local/bin/mongodump

# Python dependencies from uv.lock, into the image's own Python
WORKDIR /tmp/workdir
COPY pyproject.toml uv.lock ./
ENV UV_PROJECT_ENVIRONMENT=/usr/local/
RUN --mount=from=ghcr.io/astral-sh/uv:0.11.8,source=/uv,target=/uv \
    /uv sync --locked --no-dev --no-install-project
WORKDIR /

COPY postgres/backup_postgres.py /usr/local/lib/db-backup/backup_postgres.py
COPY mongo/backup_mongo.sh /usr/local/bin/backup-mongo
RUN printf '#!/bin/sh\nexec python -u /usr/local/lib/db-backup/backup_postgres.py "$@"\n' > /usr/local/bin/backup-postgres \
    && chmod +x /usr/local/bin/backup-postgres /usr/local/bin/backup-mongo

ENTRYPOINT ["/usr/bin/tini", "--"]

CMD ["sh", "-c", "echo 'usage: give the command backup-postgres or backup-mongo' >&2; exit 2"]
