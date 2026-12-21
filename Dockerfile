ARG BASE_IMAGE=ubuntu:26.10
FROM ${BASE_IMAGE}

WORKDIR /workspace

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
      ca-certificates \
      curl \
      git \
      build-essential \
      gettext-base \
    && rm -rf /var/lib/apt/lists/*

ARG TARGETARCH
ARG RG_VERSION=16.0.0
RUN case "${TARGETARCH}" in \
        amd64|x86_64) ARCH="x86_64" ;; \
        arm64|aarch64) ARCH="aarch64" ;; \
        *) ARCH="${TARGETARCH:-$(uname -m)}" ;; \
    esac \
    && RG_DIR="ripgrep-${RG_VERSION}-${ARCH}-unknown-linux-musl" \
    && RG_TAR="${RG_DIR}.tar.gz" \
    && curl -fL -O "https://github.com/BurntSushi/ripgrep/releases/download/${RG_VERSION}/${RG_TAR}" \
    && tar -xzvf "${RG_TAR}" \
    && cp "${RG_DIR}/rg" /usr/local/bin/rg \
    && chmod +x /usr/local/bin/rg \
    && rm -rf "${RG_DIR}" "${RG_TAR}"

ARG UID=1000
RUN useradd --uid "${UID}" --create-home --shell /bin/bash opencode

RUN mkdir -p \
	/home/opencode/.config/opencode/agents \
	/home/opencode/.local/state/opencode \
	/home/opencode/.local/share \
	/home/opencode/.cache \
    && chown -R opencode:opencode /home/opencode \
    && chown opencode:opencode /workspace

USER opencode
ENV HOME=/home/opencode

ARG NODE_RELEASE="v24.0.1"
RUN curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.3/install.sh | bash \
    && export NVM_DIR="$HOME/.nvm" \
    && . "$NVM_DIR/nvm.sh" \
    && nvm install ${NODE_RELEASE} \
    && nvm use ${NODE_RELEASE} \
    && nvm alias default ${NODE_RELEASE}
ENV PATH="/home/opencode/.nvm/versions/node/${NODE_RELEASE}/bin:${PATH}"

ARG PROXYCHAINS_VERSION=v4.18
RUN git clone --depth 1 --branch "${PROXYCHAINS_VERSION}" https://github.com/rofl0r/proxychains-ng \
    && cd proxychains-ng \
    && ./configure --prefix=/home/opencode/proxychains --sysconfdir=/home/opencode/proxychains \
    && make \
    && make install \
    && cd .. \
    && rm -rf proxychains-ng

ENV PATH="/home/opencode/proxychains/bin:${PATH}"
ENV PROXYCHAINS_QUIET_MODE=1

COPY ./proxychains.conf.in /etc/proxychains.conf.in

RUN npm install -g @opencode/cli@2.6.1

RUN find /usr/lib -name libc.so 2>/dev/null | head -n1 \
    | xargs -I LIBC cp LIBC /home/opencode/proxychains/lib/libproxychains4.so.ready
ENV LD_PRELOAD="/home/opencode/proxychains/lib/libproxychains4.so.ready"

COPY --chmod=0755 ./entrypoint.sh /usr/bin/entrypoint.sh
ENTRYPOINT ["/usr/bin/entrypoint.sh"]
