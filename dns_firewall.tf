# Security groups and NACLs do not filter traffic to the VPC DNS resolver,
# so without a DNS firewall a container could tunnel data out (or receive
# commands) by making DNS queries. Only the S3 domains are resolvable.

resource "aws_route53_resolver_firewall_domain_list" "allowed" {
  name = "${var.name_prefix}-components-allowed"

  domains = [
    "s3.${data.aws_region.current.region}.amazonaws.com",
    "*.s3.${data.aws_region.current.region}.amazonaws.com",
    "s3.amazonaws.com",
    "*.s3.amazonaws.com",
  ]
}

resource "aws_route53_resolver_firewall_domain_list" "blocked" {
  name = "${var.name_prefix}-components-blocked"

  domains = ["*"]
}

resource "aws_route53_resolver_firewall_rule_group" "this" {
  name = "${var.name_prefix}-components"
}

resource "aws_route53_resolver_firewall_rule" "allow" {
  name                    = "${var.name_prefix}-components-allow"
  action                  = "ALLOW"
  firewall_domain_list_id = aws_route53_resolver_firewall_domain_list.allowed.id
  firewall_rule_group_id  = aws_route53_resolver_firewall_rule_group.this.id
  priority                = 100
}

resource "aws_route53_resolver_firewall_rule" "block" {
  name                    = "${var.name_prefix}-components-block"
  action                  = "BLOCK"
  block_response          = "NXDOMAIN"
  firewall_domain_list_id = aws_route53_resolver_firewall_domain_list.blocked.id
  firewall_rule_group_id  = aws_route53_resolver_firewall_rule_group.this.id
  priority                = 200
}

resource "aws_route53_resolver_firewall_rule_group_association" "this" {
  name                   = "${var.name_prefix}-components"
  firewall_rule_group_id = aws_route53_resolver_firewall_rule_group.this.id
  vpc_id                 = aws_vpc.this.id
  priority               = 101
  mutation_protection    = "DISABLED"
}

# Fail closed, if the firewall is unavailable DNS queries are blocked
resource "aws_route53_resolver_firewall_config" "this" {
  resource_id        = aws_vpc.this.id
  firewall_fail_open = "DISABLED"
}
