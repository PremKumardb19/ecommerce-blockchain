#!/bin/bash

BUILD_INFO=$(find artifacts/build-info -name "*.json" | head -n 1)

if [ ! -f "$BUILD_INFO" ]; then
  echo " No build-info file found."
  exit 1
fi

echo " Using build info file: $BUILD_INFO"
echo

for FILE in contracts/*.sol; do
  # Extract contract name (filename without path and extension)
  FILENAME=$(basename "$FILE")
  CONTRACT_NAME="${FILENAME%.sol}"
  SOURCE_PATH="contracts/$FILENAME"

  echo "Extracting metadata for $CONTRACT_NAME..."

  METADATA_STRING=$(jq -r \
    ".output.contracts[\"$SOURCE_PATH\"][\"$CONTRACT_NAME\"].metadata" \
    "$BUILD_INFO")

  if [ "$METADATA_STRING" == "null" ] || [ -z "$METADATA_STRING" ]; then
    echo " Metadata not found for $CONTRACT_NAME"
    continue
  fi

  echo "$METADATA_STRING" | jq '.' > "${CONTRACT_NAME}-metadata.json"
  echo " Saved ${CONTRACT_NAME}-metadata.json"
  echo
done
