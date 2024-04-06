source "arm-image" "raspios-bullseye-arm64" {
  image_type      = "raspberrypi"
  iso_url         = "https://downloads.raspberrypi.org/raspios_lite_arm64/images/raspios_lite_arm64-2022-09-26/2022-09-22-raspios-bullseye-arm64-lite.img.xz"
  iso_checksum    = "sha256:72c773781a0a57160eb3fa8bb2a927642fe60c3af62bc980827057bcecb7b98b"
  output_filename = "images/raspios-bullseye-arm64-lite.img"
  # qemu_binary     = "qemu-aarch64-static"
}

# source "arm-image" "ubuntu-server-arm64" {
#   image_type      = "raspberrypi"
#   iso_url         = "https://cdimage.ubuntu.com/releases/22.04.1/release/ubuntu-22.04.1-preinstalled-server-arm64+raspi.img.xz"
#   iso_checksum    = "5d0661eef1a0b89358159f3849c8f291be2305e5fe85b7a16811719e6e8ad5d1"
#   output_filename = "images/ubuntu-22.04.1-preinstalled-server-arm64+raspi.img"
#   # qemu_binary     = "qemu-aarch64-static"
# }
