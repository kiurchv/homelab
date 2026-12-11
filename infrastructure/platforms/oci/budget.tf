# Cost guard: a monthly budget on the whole tenancy with an alert on any
# actual spend. Always Free usage costs nothing, so an email means something
# billable was created (relevant after upgrading to Pay As You Go).

resource "oci_budget_budget" "tenancy" {
  count = var.budget_alert_email == "" ? 0 : 1

  compartment_id = var.tenancy_ocid
  display_name   = "${var.compartment_name}-tenancy"
  description    = "Alert on any spend above Always Free (managed by Terraform)"
  amount         = var.budget_amount
  reset_period   = "MONTHLY"
  target_type    = "COMPARTMENT"
  targets        = [var.tenancy_ocid]
}

resource "oci_budget_alert_rule" "any_spend" {
  count = var.budget_alert_email == "" ? 0 : 1

  budget_id      = oci_budget_budget.tenancy[0].id
  display_name   = "any-actual-spend"
  type           = "ACTUAL"
  threshold      = 0.01
  threshold_type = "ABSOLUTE"
  recipients     = var.budget_alert_email
  message        = "OCI tenancy has billable usage: something above Always Free is running."
}
