resource "aws_instance" "node" {
  for_each = {
    server = {
      subnet_id = aws_subnet.public.id
      public    = true
      groups    = [aws_security_group.nodes.id, aws_security_group.ingress.id]
    }
    agent = {
      subnet_id = aws_subnet.private.id
      public    = false
      groups    = [aws_security_group.nodes.id]
    }
  }

  ami                         = nonsensitive(data.aws_ssm_parameter.al2023.value)
  instance_type               = var.instance_type
  subnet_id                   = each.value.subnet_id
  private_ip                  = each.value.public ? "10.190.1.10" : "10.190.2.10"
  associate_public_ip_address = each.value.public
  vpc_security_group_ids      = each.value.groups
  iam_instance_profile        = "LabInstanceProfile"

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 25
  }

  credit_specification {
    cpu_credits = "standard"
  }

  user_data_replace_on_change = true
  user_data = replace(templatefile("${path.module}/bootstrap/k3s.sh.tftpl", {
    role         = each.key
    node_name    = "${var.resource_prefix}-${each.key}"
    server_ip    = "10.190.1.10"
    token_secret = aws_secretsmanager_secret.join.name
  }), "\r\n", "\n")

  depends_on = [
    aws_route_table_association.public,
    aws_route_table_association.private,
    aws_vpc_security_group_egress_rule.cluster,
    aws_vpc_security_group_egress_rule.https,
    aws_vpc_security_group_ingress_rule.cluster,
  ]

  tags = { Name = "${var.resource_prefix}-${each.key}" }
}
