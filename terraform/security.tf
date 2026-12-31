resource "aws_security_group" "web" {
  name   = "b3-web-sg"
  vpc_id = aws_vpc.main.id

  # 웹 페이지 접속
  ingress {
    protocol    = "tcp"
    from_port   = 80
    to_port     = 80
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH 접속
  ingress {
    protocol    = "tcp"
    from_port   = 22
    to_port     = 22
    cidr_blocks = ["${var.ssh_ip}/32"]
  }

  # EC2에서 외부로 나가는 통신
  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "b3-web-sg"
  }
}