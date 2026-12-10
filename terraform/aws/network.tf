resource "aws_vpc" "main" {
  cidr_block           = "10.190.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = var.resource_prefix }
}

resource "aws_subnet" "public" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.190.1.0/24"
  availability_zone = var.availability_zone

  tags = { Name = "${var.resource_prefix}-public" }
}

resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.190.2.0/24"
  availability_zone = var.availability_zone

  tags = { Name = "${var.resource_prefix}-private" }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.resource_prefix}-igw" }
}

resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = { Name = "${var.resource_prefix}-nat" }
}

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public.id
  depends_on    = [aws_internet_gateway.main]

  tags = { Name = "${var.resource_prefix}-nat" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = { Name = "${var.resource_prefix}-public" }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }

  tags = { Name = "${var.resource_prefix}-private" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}

resource "aws_security_group" "nodes" {
  name        = "${var.resource_prefix}-nodes"
  description = "Traffic between the two k3s nodes and outbound HTTPS"
  vpc_id      = aws_vpc.main.id
}

resource "aws_security_group" "ingress" {
  name        = "${var.resource_prefix}-ingress"
  description = "Public HTTP for the k3s ingress controller"
  vpc_id      = aws_vpc.main.id
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.ingress.id
  description       = "Public Club Budgets ingress on the server"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "cluster" {
  for_each = {
    api     = { port = 6443, protocol = "tcp" }
    flannel = { port = 8472, protocol = "udp" }
    kubelet = { port = 10250, protocol = "tcp" }
  }

  security_group_id            = aws_security_group.nodes.id
  referenced_security_group_id = aws_security_group.nodes.id
  description                  = "Private k3s node traffic for ${each.key}"
  ip_protocol                  = each.value.protocol
  from_port                    = each.value.port
  to_port                      = each.value.port
}

resource "aws_vpc_security_group_egress_rule" "cluster" {
  security_group_id            = aws_security_group.nodes.id
  referenced_security_group_id = aws_security_group.nodes.id
  description                  = "Outbound traffic between trusted cluster nodes"
  ip_protocol                  = "-1"
}

# Lab exception: k3s bootstrap and public registries use HTTPS with changing addresses.
# Outbound access is limited to TCP 443. The private node still has no public IP.
#trivy:ignore:AVD-AWS-0104
resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.nodes.id
  description       = "HTTPS for bootstrap, registries and AWS APIs"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}
