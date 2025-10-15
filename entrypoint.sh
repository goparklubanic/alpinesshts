#!/bin/sh
set -e

# Apply sysctl settings (requires CAP_NET_ADMIN or --privileged)
# This may fail silently in restricted containers, but won't break startup
if sysctl -p /etc/sysctl.conf; then
  echo "IP forwarding enabled via sysctl."
else
  echo "Warning: Failed to apply sysctl settings (need --cap-add=NET_ADMIN or --privileged)."
fi

# Start SSH
/usr/sbin/sshd -D -e &

# Start tailscaled with userspace networking
tailscaled \
  --state=/var/lib/tailscale/tailscaled.state \
  --socket=/run/tailscale/tailscaled.sock \
  --tun=userspace-networking &

# Wait for Tailscale socket
while [ ! -S /run/tailscale/tailscaled.sock ]; do
  echo "Waiting for tailscaled..."
  sleep 1
done

echo "Ready: SSH on port ${SSH_PORT}, Tailscale running."
echo "Run 'tailscale up' inside the container to authenticate."

# Keep container alive
tail -f /dev/null