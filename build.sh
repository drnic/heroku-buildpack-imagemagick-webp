#!/bin/bash
# Usage: ./build.sh <stack version>
#   ./build.sh 24   # builds build/imagemagick-heroku-24.tar.gz

# set -x
set -e

VERSION=${1:-24}
IMAGE="heroku-buildpack-imagemagick-webp:heroku-$VERSION"

docker build --load -t "$IMAGE" --build-arg "STACK_VERSION=$VERSION" -f Dockerfile .
mkdir -p build

docker run --rm -v "$PWD/build:/data" "$IMAGE" sh -c 'cp -f /usr/src/imagemagick/build/*.tar.gz /data/'
