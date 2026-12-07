FROM docker.io/rclone/rclone:1.66 AS rclone

FROM docker.io/library/python:3.12-slim-bookworm

LABEL org.opencontainers.image.source=https://github.com/andrewtheguy/db_backup

# Set environment variables to reduce output from debconf
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    wget \
    gnupg \
    lsb-release \
    tini \
    && rm -rf /var/lib/apt/lists/*

RUN wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | gpg --dearmor -o /usr/share/keyrings/postgresql-archive-keyring.gpg

RUN echo "deb [signed-by=/usr/share/keyrings/postgresql-archive-keyring.gpg] http://apt.postgresql.org/pub/repos/apt $(lsb_release -cs)-pgdg main" > /etc/apt/sources.list.d/pgdg.list

RUN apt-get update && apt-get install -y --no-install-recommends \
    postgresql-client-16 \
    && rm -rf /var/lib/apt/lists/*

COPY --from=rclone /usr/local/bin/rclone /usr/local/bin/rclone

# Python dependencies from uv.lock, into the image's own Python
WORKDIR /tmp/workdir
COPY pyproject.toml uv.lock ./
ENV UV_PROJECT_ENVIRONMENT=/usr/local/
RUN --mount=from=ghcr.io/astral-sh/uv:0.11.8,source=/uv,target=/uv \
    /uv sync --locked --no-dev --no-install-project
WORKDIR /

COPY main.py /main.py

ENTRYPOINT ["/usr/bin/tini", "--"]

CMD [ "python", "-u", "/main.py" ]
