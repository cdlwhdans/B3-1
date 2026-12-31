resource "aws_key_pair" "lab" {
  key_name   = "b3-tf-key"
  public_key = file("/keys/b3-tf.pub")
}

data "aws_ami" "ubuntu" {
  owners      = ["099720109477"]
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_instance" "web" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.web.id]
  key_name                    = aws_key_pair.lab.key_name
  associate_public_ip_address = true

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 8
    delete_on_termination = true
  }

  volume_tags = {
    Project = "B3-1-Terraform"
  }

  metadata_options {
    http_tokens = "required"
  }

  user_data = <<-EOF
    #!/bin/bash
    set -e
    apt-get -o Acquire::Retries=3 update
    apt-get -o Acquire::Retries=3 install -y nginx
    systemctl enable --now nginx
  EOF

  depends_on = [aws_route_table_association.public]

  tags = {
    Name = "b3-web"
  }
}