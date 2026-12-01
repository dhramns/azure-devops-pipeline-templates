terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  backend "azurerm" {}
}

provider "azurerm" {
  features {}
}

variable "environment" {
  type = string
}

variable "location" {
  type    = string
  default = "uksouth"
}

resource "azurerm_resource_group" "example" {
  name     = "rg-pipeline-demo-${var.environment}"
  location = var.location

  tags = {
    environment = var.environment
    managed_by  = "terraform"
  }
}
