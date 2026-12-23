# Container for running untrusted, LLM-generated scripts.
# The image only provides an unprivileged user. Most of the isolation comes from the
# `docker run` flags in the README, and `sandbox-check` verifies that they are set.
FROM alpine:3.25

LABEL maintainer="Ali Afzal Yousuf <hello@astrameld.com>"
LABEL description="Unprivileged container for running untrusted LLM-generated scripts."

RUN apk add --no-cache \
    bash \
    curl \
    ca-certificates \
    python3 \
    py3-pip \
    nodejs \
    npm \
    tini

# Fixed UID/GID: the tmpfs mounts in the README are owned by 1000:1000
RUN addgroup -g 1000 sandboxgroup \
    && adduser -D -u 1000 -G sandboxgroup -h /home/sandboxuser sandboxuser

# Executable bit is set in git, so this also builds without BuildKit
COPY sandbox-check.sh /usr/local/bin/sandbox-check

WORKDIR /sandbox
RUN chown sandboxuser:sandboxgroup /sandbox

# Numeric, so Kubernetes runAsNonRoot can verify it
USER 1000:1000

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["bash"]
