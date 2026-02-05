resource "azurerm_private_dns_zone" "prod_aks" {
  name                = "${var.private_dns_prefix}-prd.privatelink.${var.region}.azmk8s.io"
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "prod_aks" {
  name                  = "link-${azurerm_subnet.prod_aks.name}"
  resource_group_name   = azurerm_resource_group.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.prod_aks.name
  virtual_network_id    = azurerm_virtual_network.prd.id
}

resource "azurerm_user_assigned_identity" "prod" {
  name                = "prod"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
}

resource "azurerm_role_assignment" "prod_dns" {
  scope                = azurerm_private_dns_zone.prod_aks.id
  role_definition_name = "Private DNS Zone Contributor"
  principal_id         = azurerm_user_assigned_identity.prod.principal_id
}

resource "azurerm_role_assignment" "prod_network" {
  scope                = azurerm_subnet.prod_aks.id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.prod.principal_id
}

resource "azurerm_kubernetes_cluster" "prod" {
  name                      = "prod"
  location                  = azurerm_resource_group.rg.location
  resource_group_name       = azurerm_resource_group.rg.name
  dns_prefix                = "prd"
  automatic_upgrade_channel = "patch"
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  default_node_pool {
    name           = "default"
    node_count     = 3
    vm_size        = "Standard_D4as_v4"
    vnet_subnet_id = azurerm_subnet.prd.id
    upgrade_settings {
      drain_timeout_in_minutes      = 0
      max_surge                     = "10%"
      node_soak_duration_in_minutes = 0
    }
  }


  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    pod_cidr            = "172.20.0.0/16"
    service_cidr        = "172.21.0.0/16"
    dns_service_ip      = "172.21.0.10"
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.prod.id]
  }

  web_app_routing {
    dns_zone_ids = [
      azurerm_private_dns_zone.prod_aks.id
    ]
    default_nginx_controller = "Internal"
  }

  private_cluster_enabled = true
  private_dns_zone_id     = azurerm_private_dns_zone.prod_aks.id

  depends_on = [
    azurerm_private_dns_zone_virtual_network_link.prod_aks,
    azurerm_role_assignment.prod_dns,
    azurerm_role_assignment.prod_network,
  ]
}

resource "azurerm_role_assignment" "prod_web_app_routing" {
  scope                = azurerm_private_dns_zone.prod_aks.id
  role_definition_name = "Private DNS Zone Contributor"
  principal_id         = azurerm_kubernetes_cluster.prod.web_app_routing[0].web_app_routing_identity[0].object_id
}
