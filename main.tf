module "infrastructure" {
  source = "./infrastructure"

  onepassword_vault_id = data.dotenv.config.entries["OP_VAULT_ID"]
}

# Cluster module - to be deployed in future phase
# module "cluster" {
#   source = "./cluster"
#
#   infrastructure = module.infrastructure
# }
