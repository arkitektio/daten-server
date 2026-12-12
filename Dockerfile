# Stock official Postgres, pinned by digest as well as by tag. 19 GA has no SQL/PGQ, so
# kraph's property graphs need the last 19beta3 build, jhnnsrs/daten:1.2.0, not this one.
FROM postgres:19.0@sha256:4ea94de574c17f0372722806c949757050fbb1cd7648410fe45d6bba275cc00e

# Set by CI from the git tag. The major moves whenever the previous image's cluster cannot
# be opened by this one (a Postgres major, or 19beta3 → 19.0): dump there, restore here.
ARG VERSION="0.0.0"

LABEL org.opencontainers.image.title="daten" \
      org.opencontainers.image.description="PostgreSQL with multiple-database support" \
      org.opencontainers.image.source="https://github.com/arkitektio/daten-server" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${VERSION}" \
      io.arkitekt.postgres.major="19" \
      io.arkitekt.pgvector="1.0.0" \
      io.arkitekt.postgis="3.7.0"

# Postgres 18's official image moved the cluster: `PGDATA` became
# /var/lib/postgresql/<major>/docker (on 19: /var/lib/postgresql/19/docker) and its
# `VOLUME` became /var/lib/postgresql, where every earlier image used
# /var/lib/postgresql/data for both. Every deployment that mounts this image mounts the
# old path, so without this pin the mount would land beside the cluster rather than on
# it — the database would come up, write into the image's own anonymous volume, and
# backups would copy an empty directory while `down -v` threw the real data away.
#
# Holding PGDATA where it has always been is the whole point of a wrapper image: the major
# underneath may move, the contract with the deployment may not.
ENV PGDATA=/var/lib/postgresql/data

# pgvector (services' semantic `search` filters) and PostGIS (bank's `near` filters, no
# GeoDjango), from PGDG. Created per database by the init script and by each service's
# migration (not `trusted`: needs the superuser). Move these pins with the base.
ARG PGVECTOR_DEB=1.0.0-1.pgdg13+1
ARG POSTGIS_DEB=3.7.0+dfsg-3.pgdg13+1
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      postgresql-$PG_MAJOR-pgvector=$PGVECTOR_DEB \
      postgresql-$PG_MAJOR-postgis-3=$POSTGIS_DEB \
      postgresql-$PG_MAJOR-postgis-3-scripts=$POSTGIS_DEB \
 && rm -rf /var/lib/apt/lists/*

COPY ./create-multiple-databases.sh /docker-entrypoint-initdb.d/create-multiple-databases.sh
RUN chmod +x /docker-entrypoint-initdb.d/create-multiple-databases.sh
