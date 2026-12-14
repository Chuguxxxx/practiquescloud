# Configuración del proveedor de AWS

# Indica la versión de Terraform y el proveedor que necesita el proyecto.
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# El proveedor utiliza la variable region. Las credenciales se leen del archivo
# ~/.aws/credentials, por lo que no se escriben aquí.
provider "aws" {
  region = var.region
}
