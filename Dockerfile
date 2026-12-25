ARG PY_VER=3.10
FROM python:${PY_VER}-trixie AS builder

ENV DEBIAN_FRONTEND="noninteractive"

RUN apt-get update && \
    apt-get upgrade -y && \
    echo 'apt: install deps' && \
    apt-get -qq install build-essential git pkg-config

ENV PATH="/opt/venv/bin:$PATH"

COPY requirements.txt /tmp/req.txt

RUN python -m venv /opt/venv && \
    pip install -U pip wheel setuptools && \
    echo 'pip: install deps' && \
    pip install ${PIP_ARGS} -r /tmp/req.txt

FROM python:${PY_VER}-slim-trixie

COPY --from=builder /opt/venv /opt/venv

ENV PATH="/opt/venv/bin:$PATH" \
    LANGUAGE="en_US.UTF-8" \
    LANG="en_US.UTF-8" \
    TERM="xterm" \
    PYTHONUNBUFFERED="1" \
    HOME="/home/abc" \
    MPLCONFIGDIR="/home/abc/.config/matplotlib" \
    PGPASSFILE="/home/abc/.pgpass"

RUN apt-get update && \
    apt-get upgrade -y && \
    echo '**** apt: install deps ****' && \
    DEBIAN_FRONTEND=noninteractive apt-get -y --no-install-recommends install \
        curl dumb-init locales texlive dvipng libffi-dev && \
    echo '**** user: Create abc user and group ****' && \
    groupadd --gid 1000 abc && useradd --create-home --gid 1000 --uid 1000 abc && \
    echo '**** locale setup ****' && \
    locale-gen en_US.UTF-8 && \
    echo "**** cleanup ****" && \
    apt-get clean && \
    rm -rf \
        /tmp/* \
        /var/lib/apt/lists/* \
        /var/tmp/*

COPY --chown=root:root --chmod=u=rwX,go=rX . /app
COPY --chown=root:root --chmod=755 docker/entrypoint.sh /entrypoint.sh

# Precompile bytecode so the read-only /app needs no __pycache__ writes at runtime
RUN python -m compileall -q /app

WORKDIR /app

USER abc

ENTRYPOINT [ "/usr/bin/dumb-init", "--", "/entrypoint.sh" ]
