# db-backup

One container image, `ghcr.io/andrewtheguy/db-backup`, for backing up PostgreSQL and MongoDB and
shipping the dumps to an rclone remote. The container's command picks the database:
`backup-postgres` or `backup-mongo` (with no command it prints usage and exits 2).

## Repo layout
- `postgres/backup_postgres.py`: the PostgreSQL worker (`backup-postgres`)
- `mongo/backup_mongo.sh`: the MongoDB worker (`backup-mongo`)
- `Dockerfile`, `pyproject.toml`, `uv.lock`: the image, with Python dependencies managed by uv

## PostgreSQL: `backup-postgres`
It lists all non-template databases and dumps each one with `pg_dump`, then uploads to an rclone remote named `remote`.

### Required env vars
- `PGBACKUPDIR`: Remote prefix (for example `pgbackup`)

### Recommended env vars
- `PGHOST`, `PGPORT`, `PGUSER`, `PGPASSWORD` (used by `psql` and `pg_dump`)

### rclone config
The code calls rclone with `--config /notfound`, so you must mount your rclone config file at `/notfound` in the container (or update the path in `postgres/backup_postgres.py`).

### Example
```bash
docker run --rm \
  -e PGBACKUPDIR=pgbackup \
  -e PGHOST=db.example.com \
  -e PGUSER=backup \
  -e PGPASSWORD=secret \
  -v $(pwd)/rclone.conf:/notfound:ro \
  ghcr.io/andrewtheguy/db-backup backup-postgres
```

### Output path
```
remote:<PGBACKUPDIR>/YYYY/MM/DD/HH_MM_SS/<database>.sql
```

## MongoDB: `backup-mongo`
It runs `mongodump` and uploads the archive to an rclone remote named `sftp`.

### Required env vars
- `MONGO_URI`: MongoDB connection string
- `BACKUP_DIR`: Subfolder under the remote `mongobackup/` prefix

### rclone config
Mount the config at `/conf/rclone.conf`; the worker copies it into the standard rclone config path before it runs.

### Example
```bash
docker run --rm \
  -e MONGO_URI='mongodb://user:pass@host:27017/?authSource=admin' \
  -e BACKUP_DIR=prod \
  -v $(pwd)/rclone.conf:/conf/rclone.conf:ro \
  ghcr.io/andrewtheguy/db-backup backup-mongo
```

### Output path
```
sftp:/mongobackup/<BACKUP_DIR>/YYYY-MM-DD_HH-MM-SS.dump
```

## Building and publishing
Releases are built on GitHub: bump `version` in `pyproject.toml` (and run `uv lock`), merge to
`main`, then run the **Release (Manual)** workflow from the Actions tab or with:

```sh
gh workflow run release.yml --ref main
```

It builds linux/amd64 and linux/arm64 on native runners, pushes
`ghcr.io/andrewtheguy/db-backup:v<version>` (and `latest` from `main`), and creates the
`v<version>` release. The image's `org.opencontainers.image.source` label links the package
to this repository. To build locally: `docker build -t db-backup .`.
