# Network: one VCN with one public subnet
#
# Ingress is SSH from admin_cidrs (empty by default), ICMP for path MTU
# discovery, and any explicitly listed public_ports. This is the only
# firewall: cloud-init drops the host-level REJECT rules of Oracle's Ubuntu
# image. The tunnel home is initiated from here, so it needs no inbound
# rule.

resource "oci_core_vcn" "main" {
  compartment_id = local.compartment_id
  display_name   = "${var.hostname}-vcn"
  cidr_blocks    = [var.vcn_cidr]
  dns_label      = replace(var.hostname, "-", "")
}

resource "oci_core_internet_gateway" "main" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.hostname}-igw"
  enabled        = true
}

resource "oci_core_route_table" "public" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.hostname}-public"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.main.id
  }
}

resource "oci_core_security_list" "public" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.hostname}-public"

  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "all"
  }

  dynamic "ingress_security_rules" {
    for_each = var.admin_cidrs
    content {
      description = "SSH from admin"
      source      = ingress_security_rules.value
      protocol    = "6"
      tcp_options {
        min = 22
        max = 22
      }
    }
  }

  # ICMP type 3 code 4: "fragmentation needed", required for path MTU discovery.
  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "1"
    icmp_options {
      type = 3
      code = 4
    }
  }

  ingress_security_rules {
    source   = var.vcn_cidr
    protocol = "1"
    icmp_options {
      type = 3
    }
  }

  dynamic "ingress_security_rules" {
    for_each = [for p in var.public_ports : p if p.protocol == "6"]
    content {
      source   = "0.0.0.0/0"
      protocol = "6"
      tcp_options {
        min = ingress_security_rules.value.port
        max = ingress_security_rules.value.port
      }
    }
  }

  dynamic "ingress_security_rules" {
    for_each = [for p in var.public_ports : p if p.protocol == "17"]
    content {
      source   = "0.0.0.0/0"
      protocol = "17"
      udp_options {
        min = ingress_security_rules.value.port
        max = ingress_security_rules.value.port
      }
    }
  }

  # Security lists have no port options for SCTP: the rule opens the protocol.
  dynamic "ingress_security_rules" {
    for_each = length([for p in var.public_ports : p if p.protocol == "132"]) > 0 ? [1] : []
    content {
      source   = "0.0.0.0/0"
      protocol = "132"
    }
  }
}

resource "oci_core_subnet" "public" {
  compartment_id    = local.compartment_id
  vcn_id            = oci_core_vcn.main.id
  display_name      = "${var.hostname}-public"
  cidr_block        = var.subnet_cidr
  dns_label         = "public"
  route_table_id    = oci_core_route_table.public.id
  security_list_ids = [oci_core_security_list.public.id]
}
