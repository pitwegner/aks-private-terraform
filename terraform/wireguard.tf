resource "azurerm_public_ip" "wireguard" {
  name                = "wireguard"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_interface" "wireguard" {
  name                = "wireguard"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.vpn.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.wireguard.id
  }
}

resource "azurerm_network_interface_security_group_association" "wireguard" {
  network_interface_id      = azurerm_network_interface.wireguard.id
  network_security_group_id = azurerm_network_security_group.wireguard.id
}

resource "wireguard_asymmetric_key" "server" {}

resource "wireguard_asymmetric_key" "peers" {
  for_each = {
    for _, peer in var.wireguard_peers :
    peer.identifier => peer
  }
  bind = each.value.ip
}

resource "local_file" "wireguard_configs" {
  for_each = wireguard_asymmetric_key.peers
  content  = <<EOF
[Interface]
PrivateKey = ${each.value.private_key}
Address = ${each.value.bind}/24
DNS = ${local.wireguard_internal_ip}

[Peer]
PublicKey = ${wireguard_asymmetric_key.server.public_key}
AllowedIPs = 10.0.0.0/16, ${local.wireguard_internal_ip}/32
Endpoint = ${azurerm_public_ip.wireguard.ip_address}:${var.wireguard_port}
EOF
  filename = "wireguard/${each.key}.conf"
}

data "cloudinit_config" "wireguard" {
  gzip          = false
  base64_encode = true

  part {
    filename     = "setup-wireguard.sh"
    content_type = "text/x-shellscript"
    content      = <<EOF
#!/bin/bash
apt-get update
apt-get install -y wireguard

# Enable IP routing
echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
sysctl -p

# Generate server keys
mkdir -p /etc/wireguard
chmod 700 /etc/wireguard

cat > /etc/wireguard/wg0.conf <<EOCFG
${local.wireguard_config}
EOCFG

systemctl enable wg-quick@wg0
systemctl start wg-quick@wg0

sed -i 's/^[#]*DNSStubListener=.*/DNSStubListener=no/' /etc/systemd/resolved.conf
systemctl restart systemd-resolved
apt-get install -y dnsmasq 
EOF
  }
}

resource "azurerm_linux_virtual_machine" "wireguard" {
  name                = "wireguard"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = "Standard_B1ms"
  admin_username      = "wgadmin"

  network_interface_ids = [
    azurerm_network_interface.wireguard.id
  ]

  admin_ssh_key {
    username   = "wgadmin"
    public_key = var.admin_ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }

  custom_data = data.template_cloudinit_config.wireguard.rendered

  # Prevent VM replacement when peer config changes
  lifecycle {
    ignore_changes = [custom_data]
  }
}

locals {
  wireguard_internal_ip = "${join(".", slice(split(".", var.wireguard_peer_cidr), 0, 3))}.1"
  wireguard_config      = <<EOCFG
[Interface]
Address = ${local.wireguard_internal_ip}/24
ListenPort = ${var.wireguard_port}
PrivateKey = ${wireguard_asymmetric_key.server.private_key}
PostUp   = iptables -t nat -A POSTROUTING -s ${var.wireguard_peer_cidr} -j MASQUERADE
PostDown = iptables -t nat -D POSTROUTING -s ${var.wireguard_peer_cidr} -j MASQUERADE
%{for peer in var.wireguard_peers}
PostUp   = iptables -A FORWARD -s ${peer.ip}/32 -d ${local.wireguard_internal_ip}/32 -j ACCEPT
PostDown = iptables -D FORWARD -s ${peer.ip}/32 -d ${local.wireguard_internal_ip}/32 -j ACCEPT
%{for subnet in peer.subnets}
PostUp   = iptables -A FORWARD -s ${peer.ip}/32 -d ${var.subnets[subnet]} -j ACCEPT
PostDown = iptables -D FORWARD -s ${peer.ip}/32 -d ${var.subnets[subnet]} -j ACCEPT
%{endfor}
PostUp   = iptables -A FORWARD -s ${peer.ip}/32 -j DROP
PostDown = iptables -D FORWARD -s ${peer.ip}/32 -j DROP
%{endfor}
%{for i, peer in wireguard_asymmetric_key.peers}
[Peer]
PublicKey = ${peer.public_key}
AllowedIPs = ${peer.bind}/32
%{endfor}
EOCFG
}

resource "azurerm_virtual_machine_run_command" "wireguard_config" {
  name               = "update-wireguard-config"
  location           = azurerm_resource_group.rg.location
  virtual_machine_id = azurerm_linux_virtual_machine.wireguard.id

  source {
    script = <<EOF
#!/bin/bash
set -e

# Write the new config
cat > /etc/wireguard/wg0.conf <<EOCFG
${local.wireguard_config}
EOCFG

shutdown -r now &
EOF
  }

  # This triggers the run command whenever the config changes
  tags = {
    config_hash = sha256(local.wireguard_config)
  }
}
