# Variables
variable "vpc_cidr" {
  default = "10.0.0.0/16"
}

variable "subnet1_cidr" {
  default = "10.0.1.0/24"
}

variable "subnet2_cidr" {
  default = "10.0.2.0/24"
}

variable "ava_zone" {
  default = "ap-southeast-1"
}

variable "ava_zone_a" {
  default = "ap-southeast-1a"
}

variable "ava_zone_b" {
  default = "ap-southeast-1b"
}