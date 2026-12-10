# Code to create EC2 instance in AWS along with a Subnet, VPC, Security Group, Key Pair and elastic IP address.terraform {

terraform {
    required_providers {
      aws = {
        source = "hashicorp/aws"
        version  = "~> 6.0"
      }
    }
}

provider "aws" {
    region = "ap-south-1"
}

data "aws_caller_identity" "current" {}

data "aws_availability_zones" "availability" {}

output av_zones {
    value = data.aws_availability_zones.availability.names[0]
}

output "current_user" {
    value = data.aws_caller_identity.current
}

resource "aws_vpc" "terraform_vpc" {
    cidr_block = "10.0.0.0/16"
    tags = {
      name = "terraform_vpc"
    }

}

resource "aws_subnet" "terr-subnet" {
    vpc_id = aws_vpc.terraform_vpc.id
    cidr_block = "10.0.0.0/24"
    map_public_ip_on_launch = "true"
    tags = {
        name = "terraform_subnet"
    }
}

resource "aws_internet_gateway" "terr-igw" {
    vpc_id = aws_vpc.terraform_vpc.id
    tags = {
        name = "terraform-igw"
    }
}

resource "aws_route_table" "terr-sub-rt" {
    vpc_id = aws_vpc.terraform_vpc.id
    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.terr-igw.id
    }
    tags = {
        name = "terraform-RT"
    }
}

resource "aws_route_table_association" "terr-sub-tr-association" {
    route_table_id = aws_route_table.terr-sub-rt.id
    subnet_id = aws_subnet.terr-subnet.id
}

data "http" "my_public_ip" {
    url = "https://checkip.amazonaws.com"
}

locals {
    my_cidr = "${chomp(data.http.my_public_ip.response_body)}/32"
}

resource "aws_security_group" "terr-sg" {
    name = "terraform-SG"
    vpc_id = aws_vpc.terraform_vpc.id

    ingress {
        from_port = 22
        to_port = 22
        protocol = "tcp"
        cidr_blocks = [local.my_cidr]
    }

    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

resource "aws_key_pair" "terr-key-pair" {
    key_name = "terraform-spinup"
    public_key = file(pathexpand("~/.ssh/terraform-spinup.pub"))
}


data "aws_ami" "image" {
    most_recent = true
    owners = ["099720109477"] # Something like company ID for Ubuntu
    filter {
        name = "name"
        values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]

    }

}

resource "aws_eip" "terr-eip" {
    domain = "vpc"
    instance = aws_instance.terraform-ec2.id

    depends_on = [aws_internet_gateway.terr-igw]
}


output "elastic_ip" {
    value = aws_eip.terr-eip.public_ip
}


resource "aws_instance" "terraform-ec2" {
    ami = data.aws_ami.image.id
    instance_type = "m7i-flex.large"
    subnet_id = aws_subnet.terr-subnet.id
    vpc_security_group_ids = [aws_security_group.terr-sg.id]
    key_name = aws_key_pair.terr-key-pair.key_name

    instance_market_options {
      market_type = "spot"
    }

    root_block_device {
        volume_size = 30
        volume_type = "gp3"
    }
    tags = {
        name = "terraform-EC2"
    }
}


output "aws_image_names" {
    value = data.aws_ami.image.name
}

resource "local_file" "inventory_file_ans" {
    filename = "${path.module}/inventory.ini"
    content = "[terraform-instance]\n${aws_eip.terr-eip.public_ip} ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/terraform-spinup\n"
}



