provider "aws" {
  region = var.ava_zone
}

# VPC
resource "aws_vpc" "ead_vpc" {
  cidr_block = var.vpc_cidr
}

# Subnet
resource "aws_subnet" "public_1" {
  vpc_id                  = aws_vpc.ead_vpc.id
  cidr_block              = var.subnet1_cidr
  availability_zone       = var.ava_zone_a
  map_public_ip_on_launch = true
}

resource "aws_subnet" "public_2" {
  vpc_id                  = aws_vpc.ead_vpc.id
  cidr_block              = var.subnet2_cidr
  availability_zone       = var.ava_zone_b
  map_public_ip_on_launch = true
}

# Internet Gateway
resource "aws_internet_gateway" "ead_igw" {
  vpc_id = aws_vpc.ead_vpc.id
}

# Route Table
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.ead_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.ead_igw.id
  }
}

resource "aws_route_table_association" "subnet1_assoc" {
  subnet_id      = aws_subnet.public_1.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table_association" "subnet2_assoc" {
  subnet_id      = aws_subnet.public_2.id
  route_table_id = aws_route_table.public_rt.id
}

# Security Group
resource "aws_security_group" "open_sg" {
  vpc_id = aws_vpc.ead_vpc.id
  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_key_pair" "ec2_key" {
  key_name   = "ead-ec2-key"
  public_key = file("~/.ssh/id_rsa.pub")
}

# EC2 Instances
resource "aws_instance" "web" {
  count                  = 2
  ami                    = "ami-0ac0e4288aa341886"
  instance_type          = "t3.micro"
  subnet_id              = count.index == 0 ? aws_subnet.public_1.id : aws_subnet.public_2.id
  vpc_security_group_ids = [aws_security_group.open_sg.id]

  user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y nginx
    systemctl enable nginx
    systemctl start nginx
    echo "Hello from instance ${count.index}" > /usr/share/nginx/html/index.html  
  EOF
}

# Load Balancer
resource "aws_lb" "alb" {
  name               = "ead-alb"
  load_balancer_type = "application"
  subnets            = [aws_subnet.public_1.id, aws_subnet.public_2.id]
  security_groups    = [aws_security_group.open_sg.id]
}

# Target Group
resource "aws_lb_target_group" "tg" {
  name     = "ead-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.ead_vpc.id
}

resource "aws_lb_target_group_attachment" "attach" {
  count            = 2
  target_group_arn = aws_lb_target_group.tg.arn
  target_id        = aws_instance.web[count.index].id
  port             = 80
}

# Listener
resource "aws_lb_listener" "listener" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tg.arn
  }
}
