locals {
  dev = yamldecode(azurerm_kubernetes_cluster.dev.kube_config_raw)
  stg = yamldecode(azurerm_kubernetes_cluster.staging.kube_config_raw)
  prd = yamldecode(azurerm_kubernetes_cluster.prod.kube_config_raw)
}

output "kube_config" {
  value = yamlencode({
    apiVersion = "v1"
    kind       = "Config"
    clusters = [
      local.dev.clusters[0],
      local.stg.clusters[0],
      local.prd.clusters[0]
    ]
    contexts = [
      local.dev.contexts[0],
      local.stg.contexts[0],
      local.prd.contexts[0]
    ]
    current-context = local.dev.contexts[0].name
    users = [
      local.dev.users[0],
      local.stg.users[0],
      local.prd.users[0]
    ]
    preferences = {}
  })
  sensitive = true
}
