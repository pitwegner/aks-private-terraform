terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.58.0"
    }

    wireguard = {
      source  = "OJFord/wireguard"
      version = "0.4.0"
    }

    random = {
      source  = "hashicorp/random"
      version = "3.8.1"
    }

    cloudinit = {
      source = "hashicorp/cloudinit"
      version = "2.3.7"
    }
  }

  # Replace with favourite backend: https://developer.hashicorp.com/terraform/language/backend
  backend "local" {}
}

provider "azurerm" {
  features {}
}

provider "wireguard" {}

provider "random" {}

provider "cloudinit" {}
