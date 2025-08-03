#!/bin/bash

set -e

# Load .env variables and export to environment
set -a
source .env
set +a

# Defaults
REMOVE_AFTER_STOP=false
EXPOSE_NGROK=false

# Parse options
while [[ "$#" -gt 0 ]]; do
    case $1 in
    --rm) REMOVE_AFTER_STOP=true ;;
    --ngrok) EXPOSE_NGROK=true ;;
    *) echo "Unknown option: $1" ;;
    esac
    shift
done

# Start ngrok if requested
if [ "$EXPOSE_NGROK" = true ]; then
    # Kill any existing ngrok processes
    if pgrep -f ngrok >/dev/null; then
        echo "🔴 Stopping existing ngrok process..."
        pkill -f ngrok
        sleep 2
    else
        echo "✅ No existing ngrok process found."
    fi

    # Start ngrok in background
    echo "🔌 Starting ngrok tunnel..."
    ngrok http 5678 >/dev/null &

    # Wait for ngrok to initialize
    sleep 2

    # Fetch public ngrok URL
    NGROK_URL=$(curl -s http://127.0.0.1:4040/api/tunnels |
        jq -r '.tunnels[] | select(.proto=="https") | .public_url')

    if [ -z "$NGROK_URL" ]; then
        echo "❌ Failed to get ngrok URL."
        exit 1
    fi

    export WEBHOOK_URL="${NGROK_URL}/"
fi

# Display all key variables in a single table
echo
echo
echo -e "\n🔑 Key Variables:"
while IFS='=' read -r key _; do
    # Ignore comments and empty lines
    [[ "$key" =~ ^#.*$ || -z "$key" ]] && continue
    # Print variable name and its current value from environment
    printf "%-25s %s\n" "$key" "${!key}"
done <.env

# Build the docker run command as a multiline string
if [ "$REMOVE_AFTER_STOP" = true ]; then
    DOCKER_CMD=$(
        cat <<EOF
docker run -it --rm --name "$CONTAINER_NAME" \\
    -p 5678:5678 \\
    -v "${SHARED_VOLUME_PATH}:/home/node/.n8n" \\
    -e WEBHOOK_URL="$WEBHOOK_URL" \\
    --env-file .env \\
    n8nio/n8n
EOF
    )
else
    DOCKER_CMD=$(
        cat <<EOF
docker run -it --name "$CONTAINER_NAME" \\
    -p "${PORT}:${PORT}" \\
    -v "${SHARED_VOLUME_PATH}:/home/node/.n8n" \\
    -e WEBHOOK_URL="$WEBHOOK_URL" \\
    --env-file .env \\
    n8nio/n8n
EOF
    )
fi

# Launch n8n
echo -e "\n🚀 Running command:\n"
echo "$DOCKER_CMD"
echo
eval "$DOCKER_CMD"
