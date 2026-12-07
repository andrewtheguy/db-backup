#!/bin/bash
# Dump a MongoDB deployment with mongodump and move the archive to the rclone
# remote "sftp", configured by the file mounted at /conf/rclone.conf.
set -euo pipefail
: "${MONGO_URI:?MONGO_URI is required}"
: "${BACKUP_DIR:?BACKUP_DIR is required}"

# A writable copy, so rclone can update it and the mount can stay read-only.
mkdir -p "$HOME/.config/rclone"
cp /conf/rclone.conf "$HOME/.config/rclone/rclone.conf"

rclone mkdir sftp:mongobackup
mongodump --uri="$MONGO_URI" --archive=/tmp/backup
rclone moveto /tmp/backup "sftp:/mongobackup/$BACKUP_DIR/$(date +%Y-%m-%d_%H-%M-%S).dump"
