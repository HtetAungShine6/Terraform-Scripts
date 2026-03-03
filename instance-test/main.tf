provider "aws" {
  region = "ap-southeast-1"
}

resource "aws_instance" "test_instance_server" {
  ami           = "ami-0ac0e4288aa341886"
  instance_type = "t2.micro"

  tags = {
    Name = "instance-test-server"
  }
}

