# Availability Zone
variable "ava_zone" {
  default = "ap-southeast-1"
}

variable "ava_zone_a" {
  default = "ap-southeast-1a"
}

variable "ava_zone_b" {
  default = "ap-southeast-1b"
}

# CIDR
variable "rt_cidr" {
  default = "0.0.0.0/0"
}

variable "vpc_cidr" {
  default = "10.0.0.0/16"
}

variable "public_subnet_cidr_1" {
  default = "10.0.1.0/24"
}

variable "public_subnet_cidr_2" {
  default = "10.0.2.0/24"
}

variable "private_subnet_cidr_1" {
  default = "10.0.3.0/24"
}

variable "private_subnet_cidr_2" {
  default = "10.0.4.0/24"
}

# AMI
variable "ami" {
  default = "ami-0ac0e4288aa341886"
}
