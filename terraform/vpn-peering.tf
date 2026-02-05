resource "azurerm_virtual_network_peering" "vpn_to_dev" {
  name                      = "vpn-to-dev"
  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.vpn.name
  remote_virtual_network_id = azurerm_virtual_network.dev.id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
  use_remote_gateways       = false
}

resource "azurerm_virtual_network_peering" "dev_to_vpn" {
  name                      = "dev-to-vpn"
  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.dev.name
  remote_virtual_network_id = azurerm_virtual_network.vpn.id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
  use_remote_gateways       = false
}

resource "azurerm_virtual_network_peering" "vpn_to_stg" {
  name                      = "vpn-to-stg"
  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.vpn.name
  remote_virtual_network_id = azurerm_virtual_network.stg.id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
  use_remote_gateways       = false
}

resource "azurerm_virtual_network_peering" "stg_to_vpn" {
  name                      = "stg-to-vpn"
  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.stg.name
  remote_virtual_network_id = azurerm_virtual_network.vpn.id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
  use_remote_gateways       = false
}

resource "azurerm_virtual_network_peering" "vpn_to_prd" {
  name                      = "vpn-to-prd"
  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.vpn.name
  remote_virtual_network_id = azurerm_virtual_network.prd.id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
  use_remote_gateways       = false
}

resource "azurerm_virtual_network_peering" "prd_to_vpn" {
  name                      = "prd-to-vpn"
  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.prd.name
  remote_virtual_network_id = azurerm_virtual_network.vpn.id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
  use_remote_gateways       = false
}

# Development AKS private DNS
resource "azurerm_private_dns_zone_virtual_network_link" "vpn_dev_aks" {
  name                  = "link-vpn-dev-aks"
  resource_group_name   = azurerm_resource_group.dev.name
  private_dns_zone_name = azurerm_private_dns_zone.dev.name
  virtual_network_id    = azurerm_virtual_network.vpn.id
  registration_enabled  = false
}

# Staging AKS private DNS
resource "azurerm_private_dns_zone_virtual_network_link" "vpn_staging_aks" {
  name                  = "link-vpn-staging-aks"
  resource_group_name   = azurerm_resource_group.staging.name
  private_dns_zone_name = azurerm_private_dns_zone.staging_aks.name
  virtual_network_id    = azurerm_virtual_network.vpn.id
  registration_enabled  = false
}

# Production AKS private DNS
resource "azurerm_private_dns_zone_virtual_network_link" "vpn_prod_aks" {
  name                  = "link-vpn-prod-aks"
  resource_group_name   = azurerm_resource_group.prod.name
  private_dns_zone_name = azurerm_private_dns_zone.prod_aks.name
  virtual_network_id    = azurerm_virtual_network.vpn.id
  registration_enabled  = false
}

locals {
  # Allowed ports for VPN access
  vpn_allowed_ports = {
    http  = "80"
    https = "443"
  }
}

# Add outbound rules to WireGuard NSG to allow traffic to the peered VNets
resource "azurerm_network_security_rule" "wireguard_to_dev" {
  name                        = "allow-to-dev"
  priority                    = 300
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_ranges     = values(local.vpn_allowed_ports)
  source_address_prefix       = var.wireguard_peer_cidr
  destination_address_prefix  = tolist(azurerm_virtual_network.dev.address_space)[0]
  resource_group_name         = azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.wireguard.name
}

resource "azurerm_network_security_rule" "wireguard_to_stg" {
  name                        = "allow-to-staging"
  priority                    = 310
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_ranges     = values(local.vpn_allowed_ports)
  source_address_prefix       = var.wireguard_peer_cidr
  destination_address_prefix  = tolist(azurerm_virtual_network.stg.address_space)[0]
  resource_group_name         = azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.wireguard.name
}

resource "azurerm_network_security_rule" "wireguard_to_prod" {
  name                        = "allow-to-production"
  priority                    = 320
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_ranges     = values(local.vpn_allowed_ports)
  source_address_prefix       = var.wireguard_peer_cidr
  destination_address_prefix  = tolist(azurerm_virtual_network.prd.address_space)[0]
  resource_group_name         = azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.wireguard.name
}
