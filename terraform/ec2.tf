data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical official Ubuntu AMIs

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

resource "aws_key_pair" "prod" {
  key_name   = "nexora-${var.team}-prod-key"
  public_key = var.ssh_public_key

  tags = {
    Name = "nexora-${var.team}-prod-key"
  }
}

resource "aws_instance" "prod" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.prod.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2.name
  key_name                    = aws_key_pair.prod.key_name
  associate_public_ip_address = true

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size_gb
    encrypted             = true
    delete_on_termination = true
  }

  volume_tags = {
    Name        = "nexora-${var.team}-prod-ebs-root"
    Team        = "t04-rigel"
    Project     = "nexora-opsflow"
    Environment = "prod"
    Owner       = var.owner
    ManagedBy   = "terraform"
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  user_data                   = replace(file("${path.module}/scripts/k3s-bootstrap.sh"), "\r\n", "\n")
  user_data_replace_on_change = false

  tags = {
    Name = "nexora-${var.team}-prod-ec2"
  }
}

resource "aws_eip" "prod" {
  domain   = "vpc"
  instance = aws_instance.prod.id

  depends_on = [aws_internet_gateway.main]

  tags = {
    Name = "nexora-${var.team}-prod-eip"
  }
}