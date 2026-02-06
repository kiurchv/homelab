# Load environment variables from .env.local file
data "dotenv" "config" {
  filename = "${path.root}/.env.local"
}
