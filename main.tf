module "infrastructure" {
  source = "./infrastructure"
}

module "cluster" {
  source = "./cluster"

  infrastructure = module.infrastructure
}
