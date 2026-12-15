# Heroku 22, 24 + 26 buildpack for Imagemagick 7.1, webp, and heif

This is a [Heroku buildpack](http://devcenter.heroku.com/articles/buildpacks) for vendoring the ImageMagick with WebP and HEIF support binaries into your project.

This buildpack works with the [Heroku stacks](https://devcenter.heroku.com/articles/stack) `heroku-22`, `heroku-24` and `heroku-26` (amd64).

The buildpack no longer supports `heroku-20`, because Heroku ended support for that stack in April 2025. If an app must stay on `heroku-20`, pin the buildpack URL to the last commit with a `heroku-20` build:

```plain
https://github.com/drnic/heroku-buildpack-imagemagick-webp#850360d
```

## Usage

Add this buildpack to your app:

```plain
heroku buildpacks:add https://github.com/drnic/heroku-buildpack-imagemagick-webp -i 1 -a <app name>
```

And add it into your `app.json`:

```json
  "buildpacks": [
    {
      "url": "https://github.com/drnic/heroku-buildpack-imagemagick-webp"
    },
    {
      "url": "heroku/ruby"
    }
  ],
```

## Sample apps and demonstration

See folder `test/sample_app` for an example app and instructions for deploying it to each supported stack.

## How it works?

The buildpack unpacks the pre-built `build/imagemagick-$STACK.tar.gz` file for your app's stack into your application's `vendor` folder. It then sets the relevant environment variables.

If you were to run a Heroku `bash` session you can investigate the dependencies:

```plain
$ heroku run -a <appname> bash

~ $ convert -version
Version: ImageMagick 7.1.2-38 Q16-HDRI x86_64 2de4aad3f:20261213 https://imagemagick.org
Copyright: (C) 1999 ImageMagick Studio LLC
License: https://imagemagick.org/license/
Features: Cipher DPC HDRI OpenMP(4.5)
Delegates (built-in): bzlib djvu fontconfig freetype heic jbig jng jp2 jpeg lcms lqr lzma openexr png tiff webp x xml zip zlib zstd
Compiler: gcc (13.3)

~ $ dwebp -version
1.4.0

~ $ heif-info --version
1.23.7
```

## Build script

To update the dependencies you have the following steps:

1. Update the versions in the `Dockerfile` (one file is shared by all stacks)
2. Re-build the `build/imagemagick-heroku-<version>.tar.gz` files

    ```plain
    ./build.sh 26
    ./build.sh 24
    ```

    The `heroku-22` file is frozen at ImageMagick 7.1.1-30, libheif 1.15.2 and libde265 1.0.15. Do not re-build it.

    To add a new stack, run `./build.sh <version>`. `bin/compile` picks up any `build/imagemagick-heroku-<version>.tar.gz` automatically. An architecture-specific build can be added as `build/imagemagick-heroku-<version>-arm64.tar.gz`.

3. Git the changes, including the tar.gz file, and push to your fork
4. Purge your Heroku application's cache

   ```plain
   heroku builds:cache:purge
   ```

5. Redeploy your application via the Heroku dashboard, or push a new commit.

### Credits

* <https://github.com/brandoncc/heroku-buildpack-vips>
* <https://github.com/steeple-dev/heroku-buildpack-imagemagick>
* <https://github.com/slagkryssaren/heroku-buildpack-imagemagick-heif>
