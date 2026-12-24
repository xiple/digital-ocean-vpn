#!/bin/bash

set -euo pipefail
#set -x

# Call digital ocean metadata API to retrieve droplet public IPv4 address
WG_SERVER_ENDPOINT=$(curl -sX GET "http://169.254.169.254/metadata/v1/interfaces/public/0/ipv4/address")
WG_SERVER_PORT=51820
WG_DIR=/etc/wireguard
CLIENTS_DIR=/root/wireguard-clients
IPFW_DROPIN=/etc/sysctl.d/90-ip-forwarding.conf

apt update
apt -y upgrade

apt -y install wireguard qrencode

# Enable IP forwarding
echo 'net.ipv4.ip_forward = 1' | tee -a $IPFW_DROPIN
echo 'net.ipv6.conf.all.forwarding = 1' | tee -a $IPFW_DROPIN

sysctl -p $IPFW_DROPIN

mkdir -p $WG_DIR
mkdir -p $CLIENTS_DIR

# Generate server keys
wg genkey | (umask 0077 && tee ${WG_DIR}/server.key) | wg pubkey > ${WG_DIR}/server.pub

# Generate a client key
wg genkey | (umask 0077 && tee ${CLIENTS_DIR}/wg0.key) | wg pubkey > ${CLIENTS_DIR}/wg0.pub

# Generate pre-shared key for server and client
(umask 0077; wg genpsk > ${WG_DIR}/server-client01.psk)
cp -p ${WG_DIR}/server-client01.psk ${CLIENTS_DIR}


# Create server configuration
cat > ${WG_DIR}/wg0.conf <<EOF
[Interface]
Address = 10.10.10.1/24
ListenPort = ${WG_SERVER_PORT}
PrivateKey = $(cat ${WG_DIR}/server.key)
# Default FORWARD policy is accept on ubuntu. Only nat rules needed in this case.
PostUp = iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
PostDown = iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE

[Peer]
PublicKey = $(cat ${CLIENTS_DIR}/wg0.pub)
PresharedKey = $(cat ${WG_DIR}/server-client01.psk)
AllowedIPs = 10.10.10.2/32
EOF

# Create client configuration
cat > ${CLIENTS_DIR}/wg0.conf <<EOF
[Interface]
Address = 10.10.10.2/32
PrivateKey = $(cat ${CLIENTS_DIR}/wg0.key)
DNS = 1.1.1.1, 1.0.0.1, 2606:4700:4700::1111, 2606:4700:4700::1001

[Peer]
PublicKey = $(cat ${WG_DIR}/server.pub)
PresharedKey = $(cat ${CLIENTS_DIR}/server-client01.psk)
Endpoint = ${WG_SERVER_ENDPOINT}:${WG_SERVER_PORT}
# Route all IPv4 and IPv6 traffic to server
AllowedIPs = 0.0.0.0/0, ::/0
EOF

# Generate qr code for client on mobile device
qrencode -t ansiutf8 -r ${CLIENTS_DIR}/wg0.conf -o ${CLIENTS_DIR}/wg0.qr

# Make wg0 interface up at boot
systemctl enable wg-quick@wg0.service

# Start wg0 interface configuration
systemctl start wg-quick@wg0.service
