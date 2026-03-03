provider "aws" {
  region = var.ava_zone
}

# VPC
resource "aws_vpc" "pst_vpc" {
  cidr_block = var.vpc_cidr
}

# Public Subnets (ACL and NAT)
resource "aws_subnet" "pst_public_subnet_1" {
  vpc_id                  = aws_vpc.pst_vpc.id
  cidr_block              = var.public_subnet_cidr_1
  availability_zone       = var.ava_zone_a
  map_public_ip_on_launch = true
}

resource "aws_subnet" "pst_public_subnet_2" {
  vpc_id                  = aws_vpc.pst_vpc.id
  cidr_block              = var.public_subnet_cidr_2
  availability_zone       = var.ava_zone_b
  map_public_ip_on_launch = true
}

# Private Subnets
resource "aws_subnet" "pst_private_subnet_1" {
  vpc_id            = aws_vpc.pst_vpc.id
  cidr_block        = var.private_subnet_cidr_1
  availability_zone = var.ava_zone_a
}

resource "aws_subnet" "pst_private_subnet_2" {
  vpc_id            = aws_vpc.pst_vpc.id
  cidr_block        = var.private_subnet_cidr_2
  availability_zone = var.ava_zone_b
}

# Internet Gateway
resource "aws_internet_gateway" "pst_igw" {
  vpc_id = aws_vpc.pst_vpc.id
}

# Public Route Table
resource "aws_route_table" "pst_public_rt" {
  vpc_id = aws_vpc.pst_vpc.id
  route {
    cidr_block = var.rt_cidr
    gateway_id = aws_internet_gateway.pst_igw.id
  }
}

resource "aws_route_table_association" "pst_public_rt_asso_1" {
  subnet_id      = aws_subnet.pst_public_subnet_1.id
  route_table_id = aws_route_table.pst_public_rt.id
}

resource "aws_route_table_association" "pst_public_rt_asso_2" {
  subnet_id      = aws_subnet.pst_public_subnet_2.id
  route_table_id = aws_route_table.pst_public_rt.id
}

# NAT
resource "aws_eip" "pst_eip" {
  domain = "vpc"
}

resource "aws_nat_gateway" "pst_nat" {
  allocation_id = aws_eip.pst_eip.id
  subnet_id     = aws_subnet.pst_public_subnet_1.id
}

# Private Route Table
resource "aws_route_table" "pst_private_rt" {
  vpc_id = aws_vpc.pst_vpc.id

  route {
    cidr_block     = var.rt_cidr
    nat_gateway_id = aws_nat_gateway.pst_nat.id
  }
}

resource "aws_route_table_association" "pst_private_rt_asso_1" {
  subnet_id      = aws_subnet.pst_private_subnet_1.id
  route_table_id = aws_route_table.pst_private_rt.id
}

resource "aws_route_table_association" "pst_private_rt_asso_2" {
  subnet_id      = aws_subnet.pst_private_subnet_2.id
  route_table_id = aws_route_table.pst_private_rt.id
}

# Security Groups
resource "aws_security_group" "pst_alb_sg" {
  vpc_id = aws_vpc.pst_vpc.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "pst_ec2_sg" {
  vpc_id = aws_vpc.pst_vpc.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.pst_alb_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# EC2 
resource "aws_instance" "pst_web" {
  count                  = 2
  ami                    = var.ami
  instance_type          = "t3.micro"
  subnet_id              = count.index == 0 ? aws_subnet.pst_private_subnet_1.id : aws_subnet.pst_private_subnet_2.id
  vpc_security_group_ids = [aws_security_group.pst_ec2_sg.id]

  user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y nginx
    systemctl enable nginx
    systemctl start nginx
    echo "Hello from instance ${count.index}" > /usr/share/nginx/html/index.html  
  EOF
}

# ALB
resource "aws_lb" "pst_lb" {
  name               = "pst-alb"
  load_balancer_type = "application"
  subnets            = [aws_subnet.pst_public_subnet_1.id, aws_subnet.pst_public_subnet_2.id]
  security_groups    = [aws_security_group.pst_alb_sg.id]
}

# Target Group
resource "aws_lb_target_group" "pst_tg" {
  name     = "pst-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.pst_vpc.id
}

resource "aws_lb_target_group_attachment" "pst_tg_attachment" {
  count            = 2
  target_group_arn = aws_lb_target_group.pst_tg.arn
  target_id        = aws_instance.pst_web[count.index].id
  port             = 80
}

resource "aws_lb_listener" "pst_listener" {
  load_balancer_arn = aws_lb.pst_lb.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.pst_tg.arn
  }
}
