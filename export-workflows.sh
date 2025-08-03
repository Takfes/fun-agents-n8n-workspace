#!/bin/bash

# Load variables
set -a
source .env
set +a

# Check if container is running
if [ "$(docker ps -q -f name=$CONTAINER_NAME)" ]; then
    echo "[*] Container '$CONTAINER_NAME' is running. Proceeding..."
else
    echo "[!] Container '$CONTAINER_NAME' is NOT running. Please start it."
    exit 1
fi

# File-based export (not directory)
EXPORT_FILENAME="exported_workflows.json"
CONTAINER_EXPORT_PATH="/home/node/.n8n/${EXPORT_FILENAME}"
FULL_EXPORT_PATH="${SHARED_VOLUME_PATH}/${EXPORT_FILENAME}"

# Remove old export
rm -f "$FULL_EXPORT_PATH"

# Run export inside container
echo "[*] Exporting workflows to $CONTAINER_EXPORT_PATH..."
docker exec "$CONTAINER_NAME" \
    n8n export:workflow --output="$CONTAINER_EXPORT_PATH" --all

# Check if file was created
if [ ! -f "$FULL_EXPORT_PATH" ]; then
    echo "[!] Export failed or file not found at $FULL_EXPORT_PATH"
    exit 1
fi

# Copy to desired export directory
mkdir -p "$WORKFLOW_EXPORT_DIR"
cp "$FULL_EXPORT_PATH" "$WORKFLOW_EXPORT_DIR/"

echo "[✓] Workflows exported to $WORKFLOW_EXPORT_DIR/$EXPORT_FILENAME"
