#!/bin/bash

# Directory to store wallpapers

API_KEY="QQcOX9O7c3iCo7AAjj7vN9sAdKhr3eNXfkgKv42q"
WALLPAPER_DIR="$HOME/Pictures/apod"
mkdir -p "$WALLPAPER_DIR"

# NASA APOD API (free, no key needed for low usage)
API_URL="https://api.nasa.gov/planetary/apod?api_key=QQcOX9O7c3iCo7AAjj7vN9sAdKhr3eNXfkgKv42q"

# Get today's APOD info
APOD_DATA=$(curl -s --max-time 10 "$API_URL")

# Extract image URL, title, and explanation
IMAGE_URL=$(echo "$APOD_DATA" | grep -o '"hdurl":"[^"]*' | cut -d'"' -f4)
TITLE=$(echo "$APOD_DATA" | grep -o '"title":"[^"]*' | cut -d'"' -f4)
EXPLANATION=$(echo "$APOD_DATA" | python3 -c "import sys, json; data = json.load(sys.stdin); print(data.get('explanation', ''))" 2>/dev/null || echo "")

# If no hdurl, try regular url
if [ -z "$IMAGE_URL" ]; then
    IMAGE_URL=$(echo "$APOD_DATA" | grep -o '"url":"[^"]*' | cut -d'"' -f4)
fi

# Skip if it's a video (YouTube, vimeo, or common video formats)
if [[ "$IMAGE_URL" == *"youtube"* ]] || [[ "$IMAGE_URL" == *"vimeo"* ]] || \
   [[ "$IMAGE_URL" == *.mp4 ]] || [[ "$IMAGE_URL" == *.webm ]] || \
   [[ "$IMAGE_URL" == *.mov ]] || [[ "$IMAGE_URL" == *.avi ]] || \
   [[ "$IMAGE_URL" == *.mkv ]] || [[ "$IMAGE_URL" == *.flv ]] || \
   [[ "$IMAGE_URL" == *.m3u8 ]]; then
    echo "Today's APOD is a video, skipping wallpaper change"
    exit 0
fi

# Download the image
DATE=$(date +%Y-%m-%d)
FILENAME="$WALLPAPER_DIR/apod-$DATE.jpg"

if [ ! -z "$IMAGE_URL" ]; then
    # Download with timeout and check Content-Type to avoid downloading videos
    RESPONSE=$(curl -s -I --max-time 5 "$IMAGE_URL")
    CONTENT_TYPE=$(echo "$RESPONSE" | grep -i "content-type" | cut -d' ' -f2-)

    # Skip if Content-Type indicates video
    if [[ "$CONTENT_TYPE" == *"video"* ]]; then
        echo "Today's APOD is a video (Content-Type: $CONTENT_TYPE), skipping wallpaper change"
        exit 0
    fi

    # Download the actual image with timeout
    curl -s --max-time 30 "$IMAGE_URL" -o "$FILENAME"
    
    # Add text overlay if ImageMagick is installed
    if command -v convert &> /dev/null && [ ! -z "$TITLE" ]; then
        # Create a copy for the original
        ORIGINAL_FILENAME="$WALLPAPER_DIR/apod-$DATE-original.jpg"
        cp "$FILENAME" "$ORIGINAL_FILENAME"
        
        # Get image dimensions
        WIDTH=$(identify -format "%w" "$FILENAME")
        HEIGHT=$(identify -format "%h" "$FILENAME")

        # Calculate text dimensions
        USABLE_WIDTH=$((WIDTH - 120))  # 60px margin on each side for padding

        # Wrap explanation text - estimate optimal line width
        # Very conservative: 6 pixels per character to prevent side clipping
        CHARS_PER_LINE=$((USABLE_WIDTH / 6))
        [ "$CHARS_PER_LINE" -lt 50 ] && CHARS_PER_LINE=50
        [ "$CHARS_PER_LINE" -gt 100 ] && CHARS_PER_LINE=100
        WRAPPED_EXPLANATION=$(echo "$EXPLANATION" | fold -s -w "$CHARS_PER_LINE")

        # Count explanation lines
        EXPLANATION_LINES=$(echo "$WRAPPED_EXPLANATION" | wc -l)

        # Calculate dynamic font sizes based on content
        # Start with a reasonable size and adjust for line count
        BASE_POINTSIZE=28
        if [ "$EXPLANATION_LINES" -gt 5 ]; then
            EXPLANATION_POINTSIZE=18
            TITLE_POINTSIZE=24
        elif [ "$EXPLANATION_LINES" -gt 3 ]; then
            EXPLANATION_POINTSIZE=22
            TITLE_POINTSIZE=28
        else
            EXPLANATION_POINTSIZE=$BASE_POINTSIZE
            TITLE_POINTSIZE=38
        fi

        # Set minimum and maximum font sizes for readability
        [ "$EXPLANATION_POINTSIZE" -lt 16 ] && EXPLANATION_POINTSIZE=16
        [ "$EXPLANATION_POINTSIZE" -gt 36 ] && EXPLANATION_POINTSIZE=36
        [ "$TITLE_POINTSIZE" -lt 22 ] && TITLE_POINTSIZE=22
        [ "$TITLE_POINTSIZE" -gt 48 ] && TITLE_POINTSIZE=48

        # Calculate minimum height needed for text overlay
        # Height = title + explanation lines + spacing + padding
        EXPLANATION_HEIGHT=$((EXPLANATION_LINES * EXPLANATION_POINTSIZE + EXPLANATION_LINES * 3))
        TEXT_HEIGHT=$((TITLE_POINTSIZE + EXPLANATION_HEIGHT + 50))  # 50px padding

        # Ensure minimum and maximum heights
        [ "$TEXT_HEIGHT" -lt 120 ] && TEXT_HEIGHT=120
        [ "$TEXT_HEIGHT" -gt $((HEIGHT / 4)) ] && TEXT_HEIGHT=$((HEIGHT / 4))

        TEXT_Y=$((HEIGHT - TEXT_HEIGHT))
        AVAILABLE_HEIGHT=$((TEXT_HEIGHT - 50))


        # Create semi-transparent overlay with text
        # Draw the dark background rectangle
        convert "$FILENAME" \
            -gravity South \
            -fill 'rgba(0,0,0,0.6)' \
            -draw "rectangle 0,$TEXT_Y,$WIDTH,$HEIGHT" \
            "$FILENAME"

        # Add title text (positioned near bottom with padding)
        convert "$FILENAME" \
            -gravity South \
            -fill white \
            -font DejaVu-Sans-Bold \
            -pointsize "$TITLE_POINTSIZE" \
            -annotate +60+$((TEXT_HEIGHT - 20)) "$TITLE" \
            "$FILENAME"

        # Add explanation text (render each line separately to avoid newline issues)
        # Start explanation above the title with proper spacing
        # Calculate how much space we need for all explanation lines
        TOTAL_EXPLANATION_HEIGHT=$((EXPLANATION_LINES * EXPLANATION_POINTSIZE + EXPLANATION_LINES * 3))
        # Position explanation to end just above the title
        Y_OFFSET=$((TEXT_HEIGHT - TOTAL_EXPLANATION_HEIGHT - TITLE_POINTSIZE - 20))

        while IFS= read -r line; do
            convert "$FILENAME" \
                -gravity South \
                -fill white \
                -font DejaVu-Sans \
                -pointsize "$EXPLANATION_POINTSIZE" \
                -annotate +60+$Y_OFFSET "$line" \
                "$FILENAME"
            Y_OFFSET=$((Y_OFFSET + EXPLANATION_POINTSIZE + 3))
        done <<< "$WRAPPED_EXPLANATION"
        
        echo "Added text overlay to wallpaper"
    elif [ -z "$(command -v convert)" ]; then
        echo "Note: Install ImageMagick (sudo apt install imagemagick) to add title and explanation overlay"
    fi
    
    # Set wallpaper based on desktop environment
    if command -v gsettings &> /dev/null; then
        # GNOME/Pop!_OS
        gsettings set org.gnome.desktop.background picture-uri "file://$FILENAME"
        gsettings set org.gnome.desktop.background picture-uri-dark "file://$FILENAME"
        # Set picture-options to scale/fit the image to the screen
        gsettings set org.gnome.desktop.background picture-options "scaled"
    elif command -v plasma-apply-wallpaperimage &> /dev/null; then
        # KDE Plasma
        plasma-apply-wallpaperimage "$FILENAME"
    elif command -v feh &> /dev/null; then
        # Generic (works with many window managers)
        feh --bg-scale "$FILENAME"
    fi
    
    echo "Wallpaper set to: $TITLE"
else
    echo "Failed to get APOD image URL" >&2
    exit 1
fi