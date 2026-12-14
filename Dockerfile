# Build with: ./build.sh <stack version>, e.g. ./build.sh 24
ARG STACK_VERSION=24
FROM heroku/heroku:${STACK_VERSION}-build
ARG STACK_VERSION
ARG DEBIAN_FRONTEND=noninteractive

# heroku-24+ build images default to a non-root user
USER root

# See env vars below to update package versions
# * $LIBIMAGEMAGICK_VERSION
# * $LIBWEBP_VERSION
# * $LIBHIEF_VERSION
# * $LIBDE265_VERSION

# libheif-dev stopped pulling in the codec -dev packages on heroku-26. Without
# them libheif builds with no HEIC decoder/encoder, so list them explicitly.
# The CMake files in libaom-dev refer to files that Ubuntu does not package with it
# (aomdec, libyuv, libwebm). Remove them so libheif finds libaom with pkg-config.
RUN apt-get update && apt-get install -y \
  autoconf automake libtool pkg-config cmake \
  libde265-dev libx265-dev libaom-dev \
  libheif-dev libjpeg-dev libpng-dev libtiff-dev libgif-dev libomp-dev \
  && rm -rf /usr/lib/*/cmake/AOM

# https://github.com/strukturag/libde265/releases
ENV LIBDE265_VERSION=1.1.3

RUN curl -fL https://github.com/strukturag/libde265/releases/download/v$LIBDE265_VERSION/libde265-$LIBDE265_VERSION.tar.gz | tar zx \
  && cd libde265-$LIBDE265_VERSION \
  && cmake -S . -B build \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr/src/imagemagick \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DENABLE_SDL=OFF \
  && cmake --build build --parallel 4 \
  && cmake --install build

# https://github.com/strukturag/libheif/releases
ENV LIBHIEF_VERSION=1.23.7

# Codecs are linked in rather than loaded as plugins, because the plugin directory
# is an absolute path that does not exist on a dyno. PKG_CONFIG_PATH and
# CMAKE_PREFIX_PATH select the libde265 built above over the Ubuntu package.
RUN curl -fL https://github.com/strukturag/libheif/releases/download/v$LIBHIEF_VERSION/libheif-$LIBHIEF_VERSION.tar.gz | tar zx \
  && cd libheif-$LIBHIEF_VERSION \
  && PKG_CONFIG_PATH=/usr/src/imagemagick/lib/pkgconfig cmake -S . -B build \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr/src/imagemagick \
    -DCMAKE_PREFIX_PATH=/usr/src/imagemagick \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DENABLE_PLUGIN_LOADING=OFF \
    -DWITH_X264=OFF \
    -DWITH_OpenH264_DECODER=OFF \
    -DWITH_GDK_PIXBUF=OFF \
    -DBUILD_TESTING=OFF \
    -DBUILD_DOCUMENTATION=OFF \
  && cmake --build build --parallel 4 \
  && cmake --install build

# https://github.com/webmproject/libwebp/tags
ENV LIBWEBP_VERSION=1.4.0

RUN cd /opt \
  &&   curl -L https://storage.googleapis.com/downloads.webmproject.org/releases/webp/libwebp-$LIBWEBP_VERSION.tar.gz | tar zx \
  && cd libwebp-$LIBWEBP_VERSION \
  && ./configure  \
  && make \
  && make install


ENV PATH="/usr/src/imagemagick/bin:$PATH:\$PATH"
ENV CPPPATH="/usr/src/imagemagick/include:$CPPPATH"
ENV CPATH="/usr/src/imagemagick/include:$CPATH"
ENV LIBRARY_PATH="/usr/src/imagemagick/lib:$LIBRARY_PATH"
ENV LD_LIBRARY_PATH="/usr/src/imagemagick/lib:$LD_LIBRARY_PATH"

# Remove libwebp from heroku image
RUN ldconfig /usr/src/imagemagick/lib/

# https://github.com/ImageMagick/Website/blob/main/ChangeLog.md
ENV IMAGEMAGICK_VERSION=7.1.1-30

RUN cd /usr/src/ \
  && curl -fL https://github.com/ImageMagick/ImageMagick/archive/refs/tags/$IMAGEMAGICK_VERSION.tar.gz | tar zx \
  && cd ImageMagick-7* \
  && ./configure --with-heic=yes --with-webp=yes --prefix=/usr/src/imagemagick \
  && make \
  && make install

# Additional copy of libwebp that will be included in the .tar.gz for Heroku
RUN curl -L https://storage.googleapis.com/downloads.webmproject.org/releases/webp/libwebp-$LIBWEBP_VERSION.tar.gz | tar zx \
  && cd libwebp-$LIBWEBP_VERSION \
  && ./configure --prefix=/usr/src/imagemagick \
  && make \
  && make install

RUN cd /usr/src/imagemagick \
  && rm -rf build \
  && mkdir build \
  && tar czf \
  /usr/src/imagemagick/build/imagemagick-heroku-${STACK_VERSION}.tar.gz bin include lib etc share
CMD ["tail", "-f", "/dev/null"]
