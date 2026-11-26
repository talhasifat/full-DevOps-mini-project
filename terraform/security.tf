resource "aws_security_group" "prod" {
  name        = "nexora-${var.team}-prod-sg"
  description = "PROD single node: approved sources only"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "nexora-${var.team}-prod-sg" }
}

# --- Ingress: approved source ranges only ---

resource "aws_vpc_security_group_ingress_rule" "http" {
  for_each          = toset(var.approved_source_cidrs)
  security_group_id = aws_security_group.prod.id
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = var.http_port
  to_port           = var.http_port
  description       = "OpsFlow HTTP entry from approved source"

  tags = { Name = "nexora-${var.team}-prod-sg-http" }
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  for_each          = var.enable_ssh ? toset(var.approved_source_cidrs) : toset([])
  security_group_id = aws_security_group.prod.id
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  description       = "SSH from approved source, key login only"

  tags = { Name = "nexora-${var.team}-prod-sg-ssh" }
}

resource "aws_vpc_security_group_ingress_rule" "metrics" {
  for_each          = toset(var.approved_source_cidrs)
  security_group_id = aws_security_group.prod.id
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = var.metrics_port
  to_port           = var.metrics_port
  description       = "Metrics scrape from approved source"

  tags = { Name = "nexora-${var.team}-prod-sg-metrics" }
}

resource "aws_vpc_security_group_ingress_rule" "k8s_api" {
  for_each          = var.allow_k8s_api ? toset(var.approved_source_cidrs) : toset([])
  security_group_id = aws_security_group.prod.id
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 6443
  to_port           = 6443
  description       = "Kubernetes API from approved source only"

  tags = { Name = "nexora-${var.team}-prod-sg-k8s-api" }
}

# MySQL (3306): intentionally NO rule. It stays cluster-internal.

# --- Egress: only what package and image pulls need ---

resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.prod.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "HTTPS out: ECR, CloudWatch, packages"

  tags = { Name = "nexora-${var.team}-prod-sg-egress-https" }
}

resource "aws_vpc_security_group_egress_rule" "http" {
  security_group_id = aws_security_group.prod.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  description       = "HTTP out: OS package repositories"

  tags = { Name = "nexora-${var.team}-prod-sg-egress-http" }
}

resource "aws_vpc_security_group_egress_rule" "dns_udp" {
  security_group_id = aws_security_group.prod.id
  cidr_ipv4         = "${cidrhost(var.vpc_cidr, 2)}/32"
  ip_protocol       = "udp"
  from_port         = 53
  to_port           = 53
  description       = "DNS UDP out to VPC resolver"

  tags = { Name = "nexora-${var.team}-prod-sg-egress-dns-udp" }
}

resource "aws_vpc_security_group_egress_rule" "dns_tcp" {
  security_group_id = aws_security_group.prod.id
  cidr_ipv4         = "${cidrhost(var.vpc_cidr, 2)}/32"
  ip_protocol       = "tcp"
  from_port         = 53
  to_port           = 53
  description       = "DNS TCP out to VPC resolver"

  tags = { Name = "nexora-${var.team}-prod-sg-egress-dns-tcp" }
}
