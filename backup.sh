# shellcheck shell=bash disable=SC2034  # sourced by borg-backup.sh, which reads these variables
# Borg backup definition for Immich, read by borg/borg-backup.sh of the home-server repo.
# deploy.sh fills in the library path and installs it to
# ~/.config/borg-backup/services.d/immich.sh.
#
# Following https://docs.immich.app/guides/template-backup-script: Immich keeps running;
# only its database needs a consistent dump, the library is plain files.

BACKUP_NAME=immich

# shellcheck disable=SC2153  # deploy.sh replaces the variable with the path (envsubst)
upload_location="${UPLOAD_LOCATION}"
# The /./ makes the archive paths start at `library/`.
BACKUP_PATHS=("${upload_location%/*}/./${upload_location##*/}")
# Immich can regenerate these.
BACKUP_EXCLUDES=(
    "$upload_location/thumbs/*"
    "$upload_location/encoded-video/*"
)

# Dump the database into the library so that it is archived with it. On failure the
# previous dump stays in place and is archived instead (and the backup reports an error).
backup_pre() {
    local dir="$upload_location/backups/database-cli"
    local dump="$dir/immich-database.sql"
    mkdir -p "$dir"

    log_info "Dumping the Immich database..."
    # Write to a temporary file and only replace the last good dump once this one is
    # complete. No `-t`: a TTY would mix stderr into the dump and may alter line endings.
    if podman exec systemd-immich-database \
            pg_dumpall --clean --if-exists --username=postgres > "$dump.tmp"; then
        mv "$dump.tmp" "$dump"
    else
        rm -f "$dump.tmp"
        return 1
    fi
}
