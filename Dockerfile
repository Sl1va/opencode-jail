# check=skip=InvalidDefaultArgInFrom
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

WORKDIR /workspace

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
	ca-certificates \
	curl \
	git \
	ripgrep \
    && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    USER_GID=1000; while getent group "${USER_GID}" >/dev/null 2>&1; do USER_GID=$((USER_GID + 1)); done; \
    USER_UID=1000; while getent passwd "${USER_UID}" >/dev/null 2>&1; do USER_UID=$((USER_UID + 1)); done; \
    groupadd --gid "${USER_GID}" opencode; \
    useradd --uid "${USER_UID}" --gid "${USER_GID}" --create-home --shell /bin/bash opencode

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

RUN npm install -g @opencode/cli@2.6.1

USER opencode
