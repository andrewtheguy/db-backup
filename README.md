# db_backup

Docker images for backing up MongoDB and PostgreSQL and shipping the dumps to an rclone remote.

## Repo layout
- `mongo/`: MongoDB backup worker (image: `ghcr.io/andrewtheguy/db_backup`)
- `postgres/`: PostgreSQL backup worker (image: `ghcr.io/andrewtheguy/pg_backup`)

## Prerequisites
- Docker (with `buildx` if you plan to build/push)
- An rclone config file with the required remote(s)
- Database credentials via environment variables

## MongoDB backup worker
The container runs `mongodump` and uploads the archive to an rclone remote named `sftp`.

### Required env vars
- `MONGO_URI`: MongoDB connection string
- `BACKUP_DIR`: Subfolder under the remote `mongobackup/` prefix

### rclone config
The image expects the config at `/conf/rclone.conf` and copies it into the standard rclone config path at startup.

### Example
```bash
docker run --rm \
  -e MONGO_URI='mongodb://user:pass@host:27017/?authSource=admin' \
  -e BACKUP_DIR=prod \
  -v $(pwd)/rclone.conf:/conf/rclone.conf:ro \
  ghcr.io/andrewtheguy/db_backup
```

### Output path
```
sftp:/mongobackup/<BACKUP_DIR>/YYYY-MM-DD_HH-MM-SS.dump
```

## PostgreSQL backup worker
The container lists all non-template databases and dumps each one with `pg_dump`, then uploads to an rclone remote named `remote`.

### Required env vars
- `PGBACKUPDIR`: Remote prefix (for example `pgbackup`)

### Recommended env vars
- `PGHOST`, `PGPORT`, `PGUSER`, `PGPASSWORD` (used by `psql` and `pg_dump`)

### rclone config
The code calls rclone with `--config /notfound`, so you must mount your rclone config file at `/notfound` in the container (or update the path in `postgres/main.py`).

### Example
```bash
docker run --rm \
  -e PGBACKUPDIR=pgbackup \
  -e PGHOST=db.example.com \
  -e PGUSER=backup \
  -e PGPASSWORD=secret \
  -v $(pwd)/rclone.conf:/notfound:ro \
  ghcr.io/andrewtheguy/pg_backup
```

### Output path
```
remote:<PGBACKUPDIR>/YYYY/MM/DD/HH_MM_SS/<database>.sql
```

## Building and publishing
Each worker directory has a `build.sh` wrapper for `docker buildx bake`:

```bash
cd mongo && ./build.sh
cd ../postgres && ./build.sh
```

You can also override the tag by setting `TAG` when running `docker buildx bake -f docker-bake.hcl image-all`.
