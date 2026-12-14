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
RUN apt-get update && apt-get install -y \
  autoconf automake libtool pkg-config \
  libde265-dev libx265-dev libaom-dev libdav1d-dev \
  libheif-dev libjpeg-dev libpng-dev libtiff-dev libgif-dev libomp-dev

# https://github.com/strukturag/libde265/releases
ENV LIBDE265_VERSION=1.0.15

RUN curl -L https://github.com/strukturag/libde265/releases/download/v$LIBDE265_VERSION/libde265-$LIBDE265_VERSION.tar.gz | tar zx \
  && cd libde265-$LIBDE265_VERSION \
  && ./autogen.sh \
  && ./configure --prefix=/usr/src/imagemagick \
  && make \
  && make install

# https://github.com/strukturag/libheif/releases
ENV LIBHIEF_VERSION=1.15.2

RUN curl -L https://github.com/strukturag/libheif/releases/download/v$LIBHIEF_VERSION/libheif-$LIBHIEF_VERSION.tar.gz | tar zx \
  && cd libheif-$LIBHIEF_VERSION \
  && ./autogen.sh \
  && ./configure --prefix=/usr/src/imagemagick \
  && make \
  && make install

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
