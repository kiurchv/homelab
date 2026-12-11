terraform {
  required_providers {
    dotenv = {
      source  = "germanbrew/dotenv"
      version = "~> 1.0"
    }

    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }

    nomad = {
      source  = "hashicorp/nomad"
      version = "~> 2.4"
    }

    oci = {
      source  = "oracle/oci"
      version = "~> 9.16"
    }

    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }

    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }

    synology = {
      source  = "synology-community/synology"
      version = "~> 0.6"
    }
  }
  required_version = ">= 1.10"
}
