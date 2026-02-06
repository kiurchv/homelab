provider "onepassword" {
  account = data.dotenv.config.entries["OP_ACCOUNT"]
}
