#!/bin/bash
set -e

# ==============================================================================
# Configuration & Defaults
# ==============================================================================
DEF_IMAGE="aoc2026-env:latest"
DEF_CONTAINER="aoc2026-dev"
DEF_USER="darren"

IMG_NAME=${DEF_IMAGE}
CONT_NAME=${DEF_CONTAINER}
TARGET_USER=${DEF_USER}
MOUNT_ARGS=""

# ==============================================================================
# Help Menu
# ==============================================================================
usage() {
    echo "Usage: $0 {build|run|clean|rebuild} [OPTIONS]"
    echo ""
    echo "Commands:"
    echo "  build    - Compile the Docker image from Dockerfile"
    echo "  run      - Start and attach to the container (builds automatically if missing)"
    echo "  clean    - Remove the container and image completely"
    echo "  rebuild  - Execute clean then build"
    echo ""
    echo "Options:"
    echo "  -i, --image     Set Docker image name (Default: $DEF_IMAGE)"
    echo "  -c, --name      Set Container name (Default: $DEF_CONTAINER)"
    echo "  -u, --user      Set internal username (Default: $DEF_USER)"
    echo "  -m, --mount     Host path to bind mount into the workspace"
    exit 1
}

# ==============================================================================
# Argument Parsing
# ==============================================================================
ACTION=$1
[ -z "$ACTION" ] && usage
shift

while [[ "$#" -gt 0 ]]; do
    case $1 in
        -i|--image) IMG_NAME="$2"; shift ;;
        -c|--name)  CONT_NAME="$2"; shift ;;
        -u|--user)  TARGET_USER="$2"; shift ;;
        -m|--mount)
            ABS_DIR=$(realpath "$2")
            DIR_BASE=$(basename "$ABS_DIR")
            MOUNT_ARGS="$MOUNT_ARGS -v $ABS_DIR:/home/$TARGET_USER/workspace/$DIR_BASE"
            shift
            ;;
        *) echo "[Error] Unknown parameter: $1"; usage ;;
    esac
    shift
done

# ==============================================================================
# Execution Logic
# ==============================================================================
do_build() {
    if docker image inspect "$IMG_NAME" > /dev/null 2>&1; then
        echo "[Info] Image '$IMG_NAME' is already built."
    else
        echo "[Info] Initializing build process for '$IMG_NAME'..."
        HOST_U=$(id -u); HOST_G=$(id -g)
        [ "$HOST_U" -eq 0 ] && { HOST_U=1000; HOST_G=1000; }
        
        docker build \
            --build-arg USERNAME="$TARGET_USER" \
            --build-arg USER_UID="$HOST_U" \
            --build-arg USER_GID="$HOST_G" \
            -t "$IMG_NAME" .
    fi
}

do_run() {
    do_build

    if ! docker container inspect "$CONT_NAME" >/dev/null 2>&1; then
        echo "[Info] Container not found. Creating new container..."
        docker run -it -d --name "$CONT_NAME" --hostname aoc-env \
            $MOUNT_ARGS "$IMG_NAME" /bin/bash
    else
        if [ "$(docker inspect -f '{{.State.Running}}' "$CONT_NAME")" = "true" ]; then
            echo "[Info] Container already running."
        else
            echo "[Info] Starting existing container..."
            docker start "$CONT_NAME" >/dev/null
        fi
    fi

    echo "[Info] Attaching shell..."
    docker exec -it -u "$TARGET_USER" "$CONT_NAME" /bin/bash
}

do_clean() {
    echo "[Info] Wiping environment..."
    docker rm -f "$CONT_NAME" 2>/dev/null || true
    docker rmi -f "$IMG_NAME" 2>/dev/null || true
    echo "[Info] System clean."
}

case "$ACTION" in
    build) do_build ;;
    run) do_run ;;
    clean) do_clean ;;
    rebuild) do_clean; do_build ;;
    *) usage ;;
esac