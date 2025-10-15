ARG DIR_CONTAINER=/container
ARG REDIS_VERSION=8.0.3


FROM docker.io/library/redis:${REDIS_VERSION}-bookworm AS base-generic
ARG DIR_CONTAINER

ARG DEBIAN_FRONTEND=noninteractive
RUN <<EOF
set -eux

apt update
apt install --no-install-recommends --no-install-suggests --yes \
  binutils \
  ca-certificates \
  netbase \
  pax-utils \
  tree \
  tzdata

mkdir --parents "${DIR_CONTAINER}"
find "/usr/local/bin" -type f -executable -exec lddtree --copy-to-tree "${DIR_CONTAINER}" {} \;
find "/usr/local/bin" -type f -executable -exec strip --strip-all {} \;
find "/usr/local/lib" -type f -name '*.so*' -exec lddtree --copy-to-tree "${DIR_CONTAINER}" {} \;

cp --archive --force --parents "/usr/local/bin" "${DIR_CONTAINER}"
cp --archive --force --parents "/usr/local/lib/redis" "${DIR_CONTAINER}" || true

chown root:root "${DIR_CONTAINER}"
chmod ugo=rx "${DIR_CONTAINER}"
EOF


FROM scratch AS release
ARG DIR_CONTAINER

## certificates
ENV CURL_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
COPY --from=base-generic \
  /etc/ssl/certs/ca-certificates.crt \
  /etc/ssl/certs/ca-certificates.crt
## netbase
COPY --from=base-generic \
  /etc/ethertypes \
  /etc/protocols \
  /etc/rpc \
  /etc/services \
  /etc/
## nsswitch
COPY --from=base-generic \
  /etc/nsswitch.conf \
  /etc/nsswitch.conf 
## timezone
ENV ZONEINFO=/usr/share/zoneinfo
COPY --from=base-generic \
  /usr/share/zoneinfo \
  /usr/share/zoneinfo

ARG REDIS_VERSION
LABEL org.opencontainers.image.description="Redis is the world’s fastest data platform for caching, vector search, and NoSQL databases."
LABEL org.opencontainers.image.title="Redis"
LABEL org.opencontainers.image.url="https://hub.docker.com/_/redis"
LABEL org.opencontainers.image.version=${REDIS_VERSION}

## redis
COPY --from=base-generic \
  ${DIR_CONTAINER} \
  /

EXPOSE 6379/tcp

USER 10000:10000

WORKDIR /data

ENTRYPOINT [ "/usr/local/bin/redis-server" ]