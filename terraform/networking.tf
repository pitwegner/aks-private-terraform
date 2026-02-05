resource "azurerm_virtual_network" "vpn" {
  name                = "vpn"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  address_space       = [var.wireguard_peer_cidr]
}

resource "azurerm_subnet" "vpn" {
  name                 = "vpn"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vpn.name
  address_prefixes     = [var.wireguard_peer_cidr]
}

resource "azurerm_network_security_group" "wireguard" {
  name                = "wireguard"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_network_security_rule" "wireguard_inbound" {
  name                        = "allow-wireguard"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Udp"
  source_port_range           = "*"
  destination_port_range      = var.wireguard_port
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.wireguard.name
}

resource "azurerm_network_security_rule" "wireguard_ssh" {
  name                        = "allow-ssh"
  priority                    = 200
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.wireguard.name
}

resource "azurerm_subnet_network_security_group_association" "wireguard" {
  subnet_id                 = azurerm_subnet.vpn.id
  network_security_group_id = azurerm_network_security_group.wireguard.id
}

resource "azurerm_virtual_network" "dev" {
  name                = "dev"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  address_space       = [var.subnets["dev"]]
}

resource "azurerm_subnet" "dev" {
  name                 = "dev"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.dev.name
  address_prefixes     = [var.subnets.dev]
}

resource "azurerm_virtual_network" "stg" {
  name                = "stg"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  address_space       = [var.subnets["stg"]]
}

resource "azurerm_subnet" "stg" {
  name                 = "stg"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.stg.name
  address_prefixes     = [var.subnets.stg]
}

resource "azurerm_virtual_network" "prd" {
  name                = "prd"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  address_space       = [var.subnets["prd"]]
}

resource "azurerm_subnet" "prd" {
  name                 = "prd"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.prd.name
  address_prefixes     = [var.subnets.prd]
}
