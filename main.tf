terraform {
  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
  }
}

provider "digitalocean" {}

data "digitalocean_ssh_key" "wireguard" {
  name = "wireguard_do"
}

data "digitalocean_vpc" "default" {
  region = var.region
}

resource "digitalocean_droplet" "vpn" {
  image   = var.droplet_image
  name    = var.dropblet_name
  region  = var.region
  size    = var.dropblet_size
  vpc_uuid = data.digitalocean_vpc.default.id
  ssh_keys = [data.digitalocean_ssh_key.wireguard.id]
  user_data = file("${path.module}/scripts/wg-setup.sh")
  tags = [
    "vpn",
    "managed-by:terraform"
  ]
}

resource "digitalocean_firewall" "wireguard" {
  name = "wireguard-node-fw"

  droplet_ids = [digitalocean_droplet.vpn.id]

  inbound_rule {
    protocol = "icmp"
    source_addresses = ["0.0.0.0/0", "::/0"]
  }

  inbound_rule {
    protocol = "tcp"
    port_range = "22"
    source_addresses = var.allowed_ssh_ips
  }

  inbound_rule {
    protocol = "udp"
    port_range = var.wireguard_port
    source_addresses = var.allowed_wireguard_ips
  }

  outbound_rule {
    protocol = "icmp"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol = "tcp"
    port_range = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol = "udp"
    port_range = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  tags = [
    "vpn",
    "managed-by:terraform"
  ]
}
