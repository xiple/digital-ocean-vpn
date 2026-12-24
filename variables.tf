variable "dropblet_name" {
  description = "Droplet name"
  type = string
  default = "vpn-01"
}

variable "dropblet_size" {
  description = "Droplet size slug"
  type = string
  default = "s-1vcpu-1gb"
}

variable "droplet_image" {
  description = "Droplet image slug"
  type = string
  default = "ubuntu-26-04-x64"
}

variable "region" {
  description = "Region for ressource creation"
  type = string
  default = "ams3"
}

variable "allowed_ssh_ips" {
  description = "Public IP(s) allowed to connect VPN server via SSH"
  type = list(string)
  default = [ "0.0.0.0/0", "::/0" ]
}

variable "wireguard_port" {
  description = "Wireguard port for client and server"
  type = number
  default = 51820
}

variable "allowed_wireguard_ips" {
  description = "Public IP(s) allowed to send wireguard traffic to VPN server"
  type = list(string)
  default = [ "0.0.0.0/0", "::/0" ]
}