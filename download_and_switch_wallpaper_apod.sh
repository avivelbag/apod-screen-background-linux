#!/bin/bash

# Directory to store wallpapers

API_KEY="QQcOX9O7c3iCo7AAjj7vN9sAdKhr3eNXfkgKv42q"
WALLPAPER_DIR="$HOME/Pictures/apod"
mkdir -p "$WALLPAPER_DIR"

# NASA APOD API (free, no key needed for low usage)
API_URL="https://api.nasa.gov/planetary/apod?api_key=QQcOX9O7c3iCo7AAjj7vN9sAdKhr3eNXfkgKv42q"

# Get today's APOD info
APOD_DATA=$(curl -s "$API_URL")

# Extract image URL and title
IMAGE_URL=$(echo "$APOD_DATA" | grep -o '"hdurl":"[^"]*' | cut -d'"' -f4)
TITLE=$(echo "$APOD_DATA" | grep -o '"title":"[^"]*' | cut -d'"' -f4)

# If no hdurl, try regular url
if [ -z "$IMAGE_URL" ]; then
    IMAGE_URL=$(echo "$APOD_DATA" | grep -o '"url":"[^"]*' | cut -d'"' -f4)
fi

# Skip if it's a video (YouTube, etc.)
if [[ "$IMAGE_URL" == *"youtube"* ]] || [[ "$IMAGE_URL" == *"vimeo"* ]]; then
    echo "Today's APOD is a video, skipping wallpaper change"
    exit 0
fi

# Download the image
DATE=$(date +%Y-%m-%d)
FILENAME="$WALLPAPER_DIR/apod-$DATE.jpg"

if [ ! -z "$IMAGE_URL" ]; then
    curl -s "$IMAGE_URL" -o "$FILENAME"
    
    # Set wallpaper based on desktop environment
    if command -v gsettings &> /dev/null; then
        # GNOME/Pop!_OS
        gsettings set org.gnome.desktop.background picture-uri "file://$FILENAME"
        gsettings set org.gnome.desktop.background picture-uri-dark "file://$FILENAME"
    elif command -v plasma-apply-wallpaperimage &> /dev/null; then
        # KDE Plasma
        plasma-apply-wallpaperimage "$FILENAME"
    elif command -v feh &> /dev/null; then
        # Generic (works with many window managers)
        feh --bg-scale "$FILENAME"
    fi
    
    echo "Wallpaper set to: $TITLE"
else
    echo "Failed to get APOD image URL"
fi