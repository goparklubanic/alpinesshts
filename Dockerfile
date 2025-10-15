FROM alpine:latest

# Install packages
RUN apk add --no-cache \
    openssh-server \
    sudo \
    curl \
    tzdata \
    tailscale

# === SSH Setup ===
RUN mkdir -p /run/openrc && touch /run/openrc/softlevel && \
    ssh-keygen -A && \
    echo "Port 20122" >> /etc/ssh/sshd_config && \
    echo "PermitRootLogin no" >> /etc/ssh/sshd_config && \
    echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config && \
    echo "AllowUsers ${USER_NAME}" >> /etc/ssh/sshd_config

# Create user '${USER_NAME}'
RUN adduser -D -s /bin/sh ${USER_NAME} && \
    echo "${USER_NAME}:${USER_PASSWORD}" | chpasswd

# Grant sudo privileges
RUN echo "${USER_NAME} ALL=(ALL) NOPASSWD: ALL" >> /etc/sudoers

# === Enable IP forwarding in sysctl.conf (will be applied at runtime) ===
RUN echo 'net.ipv4.ip_forward = 1' >> /etc/sysctl.conf && \
    echo 'net.ipv6.conf.all.forwarding = 1' >> /etc/sysctl.conf

    # === Tailscale Setup ===
# Enable community repo (required for Tailscale)
RUN echo "https://dl-cdn.alpinelinux.org/alpine/v$(cat /etc/alpine-release | cut -d. -f1,2)/main" >> /etc/apk/repositories && \
    echo "https://dl-cdn.alpinelinux.org/alpine/v$(cat /etc/alpine-release | cut -d. -f1,2)/community" >> /etc/apk/repositories && \
    apk update

# Ensure Tailscale state dir exists
RUN mkdir -p /var/lib/tailscale && chown ${USER_NAME}:${USER_NAME} /var/lib/tailscale

# Expose SSH port
EXPOSE ${SSH_PORT}

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]