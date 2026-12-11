# module "ingress" {
#   source = "./ingress"
# }

module "persistence" {
  source = "./persistence"
}

module "storage" {
  source = "./storage"

  infrastructure = var.infrastructure
}

# module "observability" {
#   source = "./observability"
# }

module "media-server" {
  source = "./media-server"
}
