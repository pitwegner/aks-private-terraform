variable "resource_group_name" {
  type        = string
  description = "Name of the resource group to deploy to"
}

variable "region" {
  type        = string
  description = "Name of the Azure region to deploy to. See https://learn.microsoft.com/en-us/azure/reliability/regions-list"
  default     = "westeurope"
}

variable "subnets" {
  type = object({
    dev = string
    stg = string
    prd = string
  })
  description = "Map of subnet CIDRs"
  default = {
    dev = "10.0.2.0/24"
    stg = "10.0.4.0/24"
    prd = "10.0.6.0/24"
  }
}

variable "admin_ssh_public_key" {
  type        = string
  description = "SSH public key to provision on the WireGuard VM"
}

variable "wireguard_peer_cidr" {
  type        = string
  description = "CIDR for the WireGuard network"
  default     = "10.0.0.0/24"
}

variable "wireguard_port" {
  type        = number
  description = "Port for the WireGuard server"
  default     = 51820
}

variable "wireguard_peers" {
  type = set(object({
    ip         = string       # in CIDR: 10.0.0.0/24
    identifier = string       # username/id
    subnets    = list(string) # e.g. dev, stg, prd
  }))
  description = "List of VPN clients"
}

variable "private_dns_prefix" {
  type        = string
  description = "Prefix for private DNS <private_dns_prefix>-<env>.privatelink.<region>.azmk8s.io. Must be unique in region."
}
